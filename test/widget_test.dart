import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_shopping_assistant/app.dart';
import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/repositories/app_repositories.dart';
import 'package:smart_shopping_assistant/features/auth/application/auth_providers.dart';

class _InMemoryAuthRepository implements AuthRepository {
  final StreamController<UserProfile?> _controller =
      StreamController<UserProfile?>.broadcast();
  UserProfile? _currentUser;

  @override
  UserProfile? get currentUser => _currentUser;

  @override
  Stream<UserProfile?> authStateChanges() async* {
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  Future<UserProfile> registerWithEmail({
    required String displayName,
    required String email,
    required String password,
  }) async {
    _currentUser = UserProfile(
      uid: 'test-uid',
      email: email,
      displayName: displayName,
      createdAt: DateTime(2026, 12, 1),
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<UserProfile> signInWithEmail(String email, String password) async {
    _currentUser = UserProfile(
      uid: 'test-uid',
      email: email,
      displayName: 'Test Shopper',
      createdAt: DateTime(2026, 12, 1),
    );
    _controller.add(_currentUser);
    return _currentUser!;
  }

  @override
  Future<void> sendPasswordResetEmail(String email) async {}

  @override
  Future<void> updateDisplayName(String displayName) async {
    if (_currentUser != null) {
      _currentUser = _currentUser!.copyWith(displayName: displayName);
      _controller.add(_currentUser);
    }
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }

  @override
  Future<void> deleteAccount({required String password}) async {
    _currentUser = null;
    _controller.add(null);
  }

  void dispose() {
    _controller.close();
  }
}

class _InMemoryPreferencesRepository implements PreferencesRepository {
  final StreamController<UserPreferences> _controller =
      StreamController<UserPreferences>.broadcast();
  UserPreferences _prefs = const UserPreferences();

  @override
  Stream<UserPreferences> watchPreferences(String userId) async* {
    yield _prefs;
    yield* _controller.stream;
  }

  @override
  Future<void> savePreferences(
    String userId,
    UserPreferences preferences,
  ) async {
    _prefs = preferences;
    _controller.add(_prefs);
  }

  void dispose() {
    _controller.close();
  }
}

void main() {
  testWidgets(
    'Phase 2 flow navigates onboarding -> register -> authenticated shell -> profile/settings -> sign out',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final fakeAuth = _InMemoryAuthRepository();
      final fakePrefs = _InMemoryPreferencesRepository();
      addTearDown(() {
        fakeAuth.dispose();
        fakePrefs.dispose();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
            preferencesRepositoryProvider.overrideWithValue(fakePrefs),
          ],
          child: const SmartShoppingApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Onboarding -> Skip -> LoginScreen.
      expect(find.text('Organize Everything You Need'), findsOneWidget);
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome Back'), findsOneWidget);

      // Login validation errors.
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();
      expect(find.text('Email address is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);

      // Navigate to RegistrationScreen and register a new user.
      await tester.ensureVisible(find.text('Create account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      expect(find.text('Join Smart Shopping Assistant'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Full Name'),
        'Abhishek Singh',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'abhishek@test.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'secret123',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Confirm Password'),
        'secret123',
      );
      await tester.ensureVisible(find.byType(FilledButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      // Automatically routed into authenticated HomeDashboardScreen.
      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Signed in as Abhishek Singh'), findsOneWidget);

      // Open Profile, verify account email, visit Location & Notification Settings.
      await tester.tap(find.byIcon(Icons.account_circle_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Profile & Account'), findsOneWidget);
      expect(find.text('abhishek@test.com'), findsOneWidget);

      await tester.ensureVisible(find.text('Location Settings'));
      await tester.tap(find.text('Location Settings'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Drive-By Detection Filter'),
        200,
      );
      expect(find.text('Drive-By Detection Filter'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Notification Settings'));
      await tester.tap(find.text('Notification Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Store Arrival Reminders'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Return to Dashboard and verify bottom navigation tabs + sub-screens.
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('List'));
      await tester.pumpAndSettle();
      expect(find.text('Shopping List'), findsOneWidget);

      await tester.tap(find.text('Map'));
      await tester.pumpAndSettle();
      expect(find.text('Store Map'), findsOneWidget);

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(find.text('Shopping History'), findsOneWidget);

      // Sign out via Profile -> returns to LoginScreen.
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.account_circle_outlined));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Sign Out'));
      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign Out').last);
      await tester.pumpAndSettle();
      expect(find.text('Welcome Back'), findsOneWidget);
    },
  );
}
