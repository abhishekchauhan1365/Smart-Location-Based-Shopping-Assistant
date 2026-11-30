import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/repositories/app_repositories.dart';
import 'package:smart_shopping_assistant/features/auth/application/auth_providers.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  group('AuthController', () {
    late _MockAuthRepository mockRepo;
    late StreamController<UserProfile?> authStreamController;

    setUp(() {
      mockRepo = _MockAuthRepository();
      authStreamController = StreamController<UserProfile?>.broadcast();
      when(
        () => mockRepo.authStateChanges(),
      ).thenAnswer((_) => authStreamController.stream);
    });

    tearDown(() async {
      await authStreamController.close();
    });

    ProviderContainer createContainer() {
      final container = ProviderContainer(
        overrides: [authRepositoryProvider.overrideWithValue(mockRepo)],
      );
      addTearDown(container.dispose);
      return container;
    }

    test('signs in user and captures AuthException on failure', () async {
      const profile = UserProfile(
        uid: 'u1',
        email: 'user@test.com',
        displayName: 'Test User',
      );
      when(
        () => mockRepo.signInWithEmail('user@test.com', 'pass123'),
      ).thenAnswer((_) async => profile);
      when(
        () => mockRepo.signInWithEmail('bad@test.com', 'wrong12'),
      ).thenThrow(const AuthException('Invalid credentials.'));

      final container = createContainer();
      final controller = container.read(authControllerProvider.notifier);

      await controller.signIn(email: 'user@test.com', password: 'pass123');
      expect(container.read(authControllerProvider).hasError, isFalse);

      await controller.signIn(email: 'bad@test.com', password: 'wrong12');
      final errorState = container.read(authControllerProvider);
      expect(errorState.hasError, isTrue);
      expect(errorState.error, isA<AuthException>());
    });

    test('registers, resets password, signs out, and deletes account', () async {
      const profile = UserProfile(
        uid: 'u2',
        email: 'new@test.com',
        displayName: 'New User',
      );
      when(
        () => mockRepo.registerWithEmail(
          displayName: 'New User',
          email: 'new@test.com',
          password: 'password1',
        ),
      ).thenAnswer((_) async => profile);
      when(
        () => mockRepo.sendPasswordResetEmail('new@test.com'),
      ).thenAnswer((_) async {});
      when(() => mockRepo.signOut()).thenAnswer((_) async {});
      when(
        () => mockRepo.deleteAccount(password: 'password1'),
      ).thenAnswer((_) async {});

      final container = createContainer();
      final controller = container.read(authControllerProvider.notifier);

      await controller.register(
        displayName: 'New User',
        email: 'new@test.com',
        password: 'password1',
      );
      await controller.sendPasswordReset('new@test.com');
      await controller.signOut();
      await controller.deleteAccount('password1');

      verify(
        () => mockRepo.registerWithEmail(
          displayName: 'New User',
          email: 'new@test.com',
          password: 'password1',
        ),
      ).called(1);
      verify(() => mockRepo.sendPasswordResetEmail('new@test.com')).called(1);
      verify(() => mockRepo.signOut()).called(1);
      verify(() => mockRepo.deleteAccount(password: 'password1')).called(1);
    });
  });
}
