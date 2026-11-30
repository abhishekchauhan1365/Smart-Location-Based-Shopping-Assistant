import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/auth/application/auth_providers.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/onboarding_screen.dart';
import '../../features/auth/presentation/screens/registration_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/user_profile_screen.dart';
import '../../features/dashboard/presentation/screens/home_dashboard_screen.dart';
import '../../features/history/presentation/screens/shopping_history_screen.dart';
import '../../features/settings/presentation/screens/location_settings_screen.dart';
import '../../features/settings/presentation/screens/notification_settings_screen.dart';
import '../../features/shopping_list/presentation/screens/add_edit_shopping_item_screen.dart';
import '../../features/shopping_list/presentation/screens/shopping_list_screen.dart';
import '../../features/stores/presentation/screens/map_screen.dart';
import '../../features/stores/presentation/screens/store_details_screen.dart';
import '../../features/stores/presentation/screens/store_discovery_screen.dart';
import '../providers/app_bootstrap_provider.dart';
import '../widgets/app_scaffold_shell.dart';
import 'app_routes.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  void refresh() => notifyListeners();
}

/// Provides the application's declarative GoRouter wiring all 14 screens and Firebase auth guards.
final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref
    ..listen(appBootstrapProvider, (_, _) => refreshNotifier.refresh())
    ..listen(authStateProvider, (_, _) => refreshNotifier.refresh())
    ..onDispose(refreshNotifier.dispose);

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final bootstrap = ref.read(appBootstrapProvider);
      final authState = ref.read(authStateProvider);
      final location = state.matchedLocation;

      if (bootstrap.isLoading || authState.isLoading) {
        return location == AppRoutes.splash ? null : AppRoutes.splash;
      }

      final onboardingCompleted = bootstrap.value?.onboardingCompleted ?? false;
      if (!onboardingCompleted) {
        return location == AppRoutes.onboarding ? null : AppRoutes.onboarding;
      }

      final isAuthenticated = authState.value != null;
      final isAuthRoute =
          location == AppRoutes.login || location == AppRoutes.register;

      if (!isAuthenticated) {
        return isAuthRoute ? null : AppRoutes.login;
      }

      if (location == AppRoutes.splash ||
          location == AppRoutes.onboarding ||
          isAuthRoute) {
        return AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) => const RegistrationScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return AppScaffoldShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.home,
                builder: (context, state) => const HomeDashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.shoppingList,
                builder: (context, state) => const ShoppingListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.map,
                builder: (context, state) => const MapScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.history,
                builder: (context, state) => const ShoppingHistoryScreen(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.shoppingItemForm,
        builder: (context, state) {
          final itemId = state.uri.queryParameters['itemId'];
          final storeId = state.uri.queryParameters['storeId'];
          return AddEditShoppingItemScreen(
            itemId: itemId,
            preselectedStoreId: storeId,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.storeDiscovery,
        builder: (context, state) {
          final storeId = state.uri.queryParameters['storeId'];
          return StoreDiscoveryScreen(editStoreId: storeId);
        },
      ),
      GoRoute(
        path: AppRoutes.storeDetails,
        builder: (context, state) {
          final storeId = state.pathParameters['storeId'] ?? 'unknown';
          return StoreDetailsScreen(storeId: storeId);
        },
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const UserProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.notificationSettings,
        builder: (context, state) => const NotificationSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.locationSettings,
        builder: (context, state) => const LocationSettingsScreen(),
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
