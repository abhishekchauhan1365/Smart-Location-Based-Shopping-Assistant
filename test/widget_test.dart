import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_shopping_assistant/app.dart';

void main() {
  testWidgets(
    'Phase 1 flow navigates onboarding -> login -> all main tabs & sub-screens',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(const ProviderScope(child: SmartShoppingApp()));
      await tester.pumpAndSettle();

      // First launch starts on OnboardingScreen.
      expect(find.text('Organize Everything You Need'), findsOneWidget);

      // Skip onboarding -> LoginScreen.
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      expect(find.text('Welcome Back'), findsOneWidget);

      // Validate empty sign-in shows validation errors.
      await tester.tap(find.text('Sign In'));
      await tester.pumpAndSettle();
      expect(find.text('Email address is required.'), findsOneWidget);
      expect(find.text('Password is required.'), findsOneWidget);

      // Navigate to RegistrationScreen and back.
      await tester.ensureVisible(find.text('Create account'));
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();
      expect(find.text('Join Smart Shopping Assistant'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Enter Phase 1 UI Shell Preview -> HomeDashboardScreen.
      await tester.ensureVisible(find.text('Preview App Shell (Phase 1)'));
      await tester.tap(find.text('Preview App Shell (Phase 1)'));
      await tester.pumpAndSettle();
      expect(find.text('Dashboard'), findsOneWidget);

      // Open Add/Edit Shopping Item form from Quick Add FAB.
      await tester.tap(find.text('Quick Add'));
      await tester.pumpAndSettle();
      expect(find.text('Add Shopping Item'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Open Profile -> Location Settings -> Notification Settings.
      await tester.tap(find.byIcon(Icons.account_circle_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Profile & Account'), findsOneWidget);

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

      // Return from Profile to Dashboard.
      await tester.pageBack();
      await tester.pumpAndSettle();

      // Switch across all Bottom Navigation tabs: List, Map, History.
      await tester.tap(find.text('List'));
      await tester.pumpAndSettle();
      expect(find.text('Shopping List'), findsOneWidget);

      await tester.tap(find.text('Map'));
      await tester.pumpAndSettle();
      expect(find.text('Store Map'), findsOneWidget);

      // Open StoreDiscoveryScreen from Map FAB, validate manual entry, and reach StoreDetailsScreen.
      await tester.tap(find.text('Add Store'));
      await tester.pumpAndSettle();
      expect(find.text('Add & Discover Stores'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Store Name'),
        'City Mart',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Store Address'),
        'Main Market Road',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Latitude'),
        '28.6139',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Longitude'),
        '77.2090',
      );
      await tester.drag(find.byType(ListView).last, const Offset(0, -350));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Validate & Preview Store'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Validate & Preview Store'));
      await tester.pumpAndSettle();
      expect(find.text('Store Details'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(find.text('Shopping History'), findsOneWidget);
    },
  );
}
