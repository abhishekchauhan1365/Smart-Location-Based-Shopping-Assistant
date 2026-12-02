import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/constants/app_constants.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/application/auth_providers.dart';
import 'features/notifications/application/notification_providers.dart';

/// Root Material 3 widget wired with Riverpod, GoRouter, and background geofencing lifecycle.
class SmartShoppingApp extends ConsumerStatefulWidget {
  const SmartShoppingApp({super.key});

  @override
  ConsumerState<SmartShoppingApp> createState() => _SmartShoppingAppState();
}

class _SmartShoppingAppState extends ConsumerState<SmartShoppingApp>
    with WidgetsBindingObserver {
  StreamSubscription<String>? _routeSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future<void>.microtask(() async {
      if (!mounted) return;
      final coordinator = ref.read(geofenceCoordinatorProvider);
      _routeSub = coordinator.navigationRoutes.listen(_handleDeepLink);
      await coordinator.start();
    });
  }

  void _handleDeepLink(String route) {
    if (!mounted) return;
    if (ref.read(authStateProvider).value == null) return;
    ref.read(appRouterProvider).go(route);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(ref.read(geofenceCoordinatorProvider).onAppResumed());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _routeSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      routerConfig: router,
    );
  }
}
