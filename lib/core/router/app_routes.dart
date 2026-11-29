/// Named path constants for all 14 screens in the application.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String register = '/register';

  static const String home = '/home';
  static const String shoppingList = '/list';
  static const String shoppingItemForm = '/list/item';
  static const String map = '/map';
  static const String storeDiscovery = '/stores/discover';
  static const String storeDetails = '/stores/:storeId';
  static const String history = '/history';

  static const String profile = '/profile';
  static const String notificationSettings = '/settings/notifications';
  static const String locationSettings = '/settings/location';

  static String storeDetailsPath(String storeId) => '/stores/$storeId';
}
