import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/models/domain_models.dart';
import '../../../core/repositories/app_repositories.dart';

/// Cloud Firestore implementation of [PreferencesRepository] scoped per user UID.
class FirestorePreferencesRepository implements PreferencesRepository {
  FirestorePreferencesRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Stream<UserPreferences> watchPreferences(String userId) {
    return _firestore
        .collection('user_preferences')
        .doc(userId)
        .snapshots()
        .map((snapshot) {
          final data = snapshot.data();
          if (data == null) {
            return const UserPreferences();
          }
          return UserPreferences.fromMap(data);
        });
  }

  @override
  Future<void> savePreferences(
    String userId,
    UserPreferences preferences,
  ) async {
    await _firestore.collection('user_preferences').doc(userId).set(
      <String, dynamic>{
        ...preferences.toFirestoreMap(userId),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }
}
