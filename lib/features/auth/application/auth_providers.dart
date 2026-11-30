import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/domain_models.dart';
import '../../../core/repositories/app_repositories.dart';
import '../../settings/data/firestore_preferences_repository.dart';
import '../data/firebase_auth_repository.dart';

/// Repository provider for authentication (overridable in unit/widget tests).
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return FirebaseAuthRepository();
});

/// Repository provider for user preferences (overridable in unit/widget tests).
final preferencesRepositoryProvider = Provider<PreferencesRepository>((ref) {
  return FirestorePreferencesRepository();
});

/// Emits the authenticated user's profile or null when signed out.
final authStateProvider = StreamProvider<UserProfile?>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return repository.authStateChanges();
});

/// Streams live user preferences for the signed-in user (or defaults when signed out).
final userPreferencesProvider = StreamProvider<UserPreferences>((ref) {
  final authState = ref.watch(authStateProvider);
  final user = authState.value;
  if (user == null) {
    return Stream<UserPreferences>.value(const UserPreferences());
  }
  final repo = ref.watch(preferencesRepositoryProvider);
  return repo.watchPreferences(user.uid);
});

/// Handles authentication and profile actions with loading and error tracking.
class AuthController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> signIn({required String email, required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).signInWithEmail(email, password);
    });
  }

  Future<void> register({
    required String displayName,
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(authRepositoryProvider)
          .registerWithEmail(
            displayName: displayName,
            email: email,
            password: password,
          );
    });
  }

  Future<void> sendPasswordReset(String email) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).sendPasswordResetEmail(email);
    });
  }

  Future<void> updateDisplayName(String displayName) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).updateDisplayName(displayName);
      ref.invalidate(authStateProvider);
    });
  }

  Future<void> signOut() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).signOut();
    });
  }

  Future<void> deleteAccount(String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(authRepositoryProvider)
          .deleteAccount(password: password);
    });
  }
}

final authControllerProvider = AsyncNotifierProvider<AuthController, void>(
  AuthController.new,
);
