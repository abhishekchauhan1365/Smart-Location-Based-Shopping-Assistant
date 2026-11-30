import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/models/domain_models.dart';
import '../../../core/repositories/app_repositories.dart';

/// Firebase-backed implementation of [AuthRepository] with isolated Firestore user records.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  static const List<String> _ownedCollections = <String>[
    'shopping_items',
    'stores',
    'shopping_history',
    'notification_history',
  ];

  @override
  Stream<UserProfile?> authStateChanges() {
    return _auth.authStateChanges().map(_mapFirebaseUser);
  }

  @override
  UserProfile? get currentUser => _mapFirebaseUser(_auth.currentUser);

  @override
  Future<UserProfile> signInWithEmail(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthException('Unable to complete sign-in. Please try again.');
      }
      await _ensureUserDocuments(user);
      return _mapFirebaseUser(user)!;
    } on FirebaseAuthException catch (e) {
      throw _mapAuthError(e);
    }
  }

  @override
  Future<UserProfile> registerWithEmail({
    required String displayName,
    required String email,
    required String password,
  }) async {
    final trimmedName = displayName.trim();
    final trimmedEmail = email.trim();

    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw const AuthException(
          'Account registration failed. Please try again.',
        );
      }

      await user.updateDisplayName(trimmedName);
      await user.reload();
      final refreshedUser = _auth.currentUser ?? user;

      await _ensureUserDocuments(
        refreshedUser,
        fallbackDisplayName: trimmedName,
      );

      return UserProfile(
        uid: refreshedUser.uid,
        email: refreshedUser.email ?? trimmedEmail,
        displayName: trimmedName,
        createdAt: refreshedUser.metadata.creationTime,
      );
    } on FirebaseAuthException catch (e) {
      throw _mapAuthError(e);
    }
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _mapAuthError(e);
    }
  }

  @override
  Future<void> updateDisplayName(String displayName) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException('No authenticated user found.');
    }
    final trimmedName = displayName.trim();
    try {
      await user.updateDisplayName(trimmedName);
      await _firestore.collection('users').doc(user.uid).set(
        <String, dynamic>{
          'uid': user.uid,
          'email': user.email ?? '',
          'displayName': trimmedName,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    } on FirebaseAuthException catch (e) {
      throw _mapAuthError(e);
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null || email.isEmpty) {
      throw const AuthException('No authenticated user found.');
    }

    try {
      // Re-authenticate first to satisfy Firebase Auth's recent-login requirement.
      final credential = EmailAuthProvider.credential(
        email: email,
        password: password,
      );
      await user.reauthenticateWithCredential(credential);

      await _deleteAllUserFirestoreData(user.uid);
      await user.delete();
    } on FirebaseAuthException catch (e) {
      throw _mapAuthError(e);
    }
  }

  Future<void> _ensureUserDocuments(
    User user, {
    String? fallbackDisplayName,
  }) async {
    final resolvedName =
        (user.displayName?.trim().isNotEmpty == true)
            ? user.displayName!.trim()
            : (fallbackDisplayName?.trim().isNotEmpty == true
                  ? fallbackDisplayName!.trim()
                  : _fallbackNameFromEmail(user.email));

    final userDocRef = _firestore.collection('users').doc(user.uid);
    final prefsDocRef = _firestore
        .collection('user_preferences')
        .doc(user.uid);

    final userSnap = await userDocRef.get();
    final batch = _firestore.batch();

    if (!userSnap.exists) {
      batch.set(userDocRef, <String, dynamic>{
        'uid': user.uid,
        'email': user.email ?? '',
        'displayName': resolvedName,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } else {
      batch.set(
        userDocRef,
        <String, dynamic>{
          'uid': user.uid,
          'email': user.email ?? '',
          'displayName': resolvedName,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );
    }

    final prefsSnap = await prefsDocRef.get();
    if (!prefsSnap.exists) {
      const defaults = UserPreferences();
      batch.set(prefsDocRef, <String, dynamic>{
        ...defaults.toFirestoreMap(user.uid),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }

  Future<void> _deleteAllUserFirestoreData(String uid) async {
    for (final collectionName in _ownedCollections) {
      while (true) {
        final querySnapshot = await _firestore
            .collection(collectionName)
            .where('userId', isEqualTo: uid)
            .limit(400)
            .get();
        if (querySnapshot.docs.isEmpty) break;

        final batch = _firestore.batch();
        for (final doc in querySnapshot.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
    }

    final rootBatch = _firestore.batch();
    rootBatch.delete(_firestore.collection('user_preferences').doc(uid));
    rootBatch.delete(_firestore.collection('users').doc(uid));
    await rootBatch.commit();
  }

  UserProfile? _mapFirebaseUser(User? user) {
    if (user == null) return null;
    final displayName = user.displayName?.trim();
    return UserProfile(
      uid: user.uid,
      email: user.email ?? '',
      displayName: (displayName != null && displayName.isNotEmpty)
          ? displayName
          : _fallbackNameFromEmail(user.email),
      createdAt: user.metadata.creationTime,
    );
  }

  String _fallbackNameFromEmail(String? email) {
    if (email == null || !email.contains('@')) return 'Shopper';
    return email.split('@').first;
  }

  AuthException _mapAuthError(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return AuthException(
          'Please enter a valid email address.',
          code: error.code,
        );
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return AuthException(
          'Invalid email or password. Please check and try again.',
          code: error.code,
        );
      case 'email-already-in-use':
        return AuthException(
          'An account already exists with that email address.',
          code: error.code,
        );
      case 'weak-password':
        return AuthException(
          'Choose a stronger password (at least 6 characters).',
          code: error.code,
        );
      case 'user-disabled':
        return AuthException(
          'This account has been disabled.',
          code: error.code,
        );
      case 'too-many-requests':
        return AuthException(
          'Too many attempts. Please wait a moment and try again.',
          code: error.code,
        );
      case 'requires-recent-login':
        return AuthException(
          'Please sign in again before deleting your account.',
          code: error.code,
        );
      case 'network-request-failed':
        return AuthException(
          'Network error. Check your internet connection and retry.',
          code: error.code,
        );
      default:
        return AuthException(
          error.message ?? 'Authentication error occurred.',
          code: error.code,
        );
    }
  }
}
