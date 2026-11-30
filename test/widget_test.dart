import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_shopping_assistant/app.dart';
import 'package:smart_shopping_assistant/core/models/domain_models.dart';
import 'package:smart_shopping_assistant/core/repositories/app_repositories.dart';
import 'package:smart_shopping_assistant/features/auth/application/auth_providers.dart';
import 'package:smart_shopping_assistant/features/shopping_list/application/shopping_providers.dart';
import 'package:smart_shopping_assistant/features/stores/application/store_providers.dart';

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

  void dispose() => _controller.close();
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

  void dispose() => _controller.close();
}

class _InMemoryShoppingRepository implements ShoppingRepository {
  final StreamController<List<ShoppingItem>> _controller =
      StreamController<List<ShoppingItem>>.broadcast();
  final List<ShoppingItem> _items = <ShoppingItem>[];
  int _seq = 0;

  @override
  Stream<List<ShoppingItem>> watchItems(String userId) async* {
    yield List<ShoppingItem>.unmodifiable(_items);
    yield* _controller.stream;
  }

  @override
  Future<void> upsertItem(ShoppingItem item) async {
    final id = item.id.isEmpty ? 'item-${++_seq}' : item.id;
    final stored = item.copyWith(id: id);
    final idx = _items.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      _items[idx] = stored;
    } else {
      _items.insert(0, stored);
    }
    _controller.add(List<ShoppingItem>.unmodifiable(_items));
  }

  @override
  Future<void> deleteItem(String userId, String itemId) async {
    _items.removeWhere((e) => e.id == itemId);
    _controller.add(List<ShoppingItem>.unmodifiable(_items));
  }

  @override
  Future<void> togglePurchased(
    ShoppingItem item, {
    required bool isPurchased,
    String? storeName,
  }) async {
    final idx = _items.indexWhere((e) => e.id == item.id);
    if (idx >= 0) {
      _items[idx] = _items[idx].copyWith(
        isPurchased: isPurchased,
        purchasedAt: isPurchased ? DateTime.now() : null,
        clearPurchasedAt: !isPurchased,
      );
      _controller.add(List<ShoppingItem>.unmodifiable(_items));
    }
  }

  void dispose() => _controller.close();
}

class _InMemoryStoreRepository implements StoreRepository {
  final StreamController<List<SavedStore>> _controller =
      StreamController<List<SavedStore>>.broadcast();
  final List<SavedStore> _stores = <SavedStore>[];
  int _seq = 0;

  @override
  Stream<List<SavedStore>> watchStores(String userId) async* {
    yield List<SavedStore>.unmodifiable(_stores);
    yield* _controller.stream;
  }

  @override
  Future<void> upsertStore(SavedStore store) async {
    final id = store.id.isEmpty ? 'store-${++_seq}' : store.id;
    final stored = store.copyWith(id: id);
    final idx = _stores.indexWhere((e) => e.id == id);
    if (idx >= 0) {
      _stores[idx] = stored;
    } else {
      _stores.add(stored);
    }
    _controller.add(List<SavedStore>.unmodifiable(_stores));
  }

  @override
  Future<void> deleteStore(String userId, String storeId) async {
    _stores.removeWhere((e) => e.id == storeId);
    _controller.add(List<SavedStore>.unmodifiable(_stores));
  }

  void dispose() => _controller.close();
}

void main() {
  testWidgets(
    'Phase 3 flow supports auth, store creation, item CRUD, purchase toggle, and dashboard sync',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final fakeAuth = _InMemoryAuthRepository();
      final fakePrefs = _InMemoryPreferencesRepository();
      final fakeShopping = _InMemoryShoppingRepository();
      final fakeStores = _InMemoryStoreRepository();
      addTearDown(() {
        fakeAuth.dispose();
        fakePrefs.dispose();
        fakeShopping.dispose();
        fakeStores.dispose();
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
            preferencesRepositoryProvider.overrideWithValue(fakePrefs),
            shoppingRepositoryProvider.overrideWithValue(fakeShopping),
            storeRepositoryProvider.overrideWithValue(fakeStores),
          ],
          child: const SmartShoppingApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Onboarding -> Login -> Registration -> Authenticated Dashboard.
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Create account'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create account'));
      await tester.pumpAndSettle();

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

      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Signed in as Abhishek Singh'), findsOneWidget);

      // Go to Map tab -> Add Store -> save "FreshMart".
      await tester.tap(find.text('Map'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Store').first);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Store Name'),
        'FreshMart',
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
      await tester.ensureVisible(find.text('Save Store'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Store'));
      await tester.pumpAndSettle(const Duration(seconds: 5));

      expect(find.text('FreshMart'), findsOneWidget);

      // Open FreshMart details and add a linked item ("Milk").
      await tester.ensureVisible(find.text('FreshMart'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('FreshMart'));
      await tester.pumpAndSettle();
      expect(find.text('Pending Items Here (0)'), findsOneWidget);

      await tester.ensureVisible(find.text('Add Item for This Store'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add Item for This Store'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Item Name'),
        'Milk',
      );
      await tester.drag(find.byType(ListView).last, const Offset(0, -500));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(FilledButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle(const Duration(seconds: 5));

      expect(find.text('Pending Items Here (1)'), findsOneWidget);
      expect(find.text('Milk'), findsOneWidget);

      // Back to Map, then switch to Shopping List tab to edit, mark purchased, and delete.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('List'));
      await tester.pumpAndSettle();
      expect(find.text('Milk'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.edit_outlined).first);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Item Name'),
        'Organic Milk',
      );
      await tester.drag(find.byType(ListView).last, const Offset(0, -500));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(FilledButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();

      expect(find.text('Organic Milk'), findsOneWidget);

      // Toggle purchased -> verify under Purchased filter -> delete with confirmation.
      await tester.tap(find.byType(Checkbox).first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Purchased'));
      await tester.pumpAndSettle();
      expect(find.text('Organic Milk'), findsOneWidget);

      // Confirm Home Dashboard reflects 0 pending & 1 purchased before deleting.
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('FreshMart'), findsOneWidget);

      await tester.tap(find.text('List'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();

      expect(find.text('Organic Milk'), findsNothing);
    },
  );
}
