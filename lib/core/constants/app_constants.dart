import 'package:material_ui/material_ui.dart';

/// Application-wide constants and domain enumerations.
abstract final class AppConstants {
  static const String appName = 'Smart Shopping Assistant';
  static const String appTagline =
      'Location-aware reminders for everything still on your list.';

  static const double minGeofenceRadiusMeters = 50;
  static const double maxGeofenceRadiusMeters = 2000;
  static const double defaultGeofenceRadiusMeters = 250;

  static const int defaultCooldownMinutes = 240;
  static const double defaultMaxDriveBySpeedMps = 7.0;
  static const int defaultDwellSeconds = 60;
}

/// Standardized shopping item categories required across list filtering and store matching.
enum ShoppingCategory {
  groceries('Groceries', Icons.shopping_basket_outlined, Color(0xFF0F766E)),
  dairy('Dairy', Icons.egg_alt_outlined, Color(0xFF0284C7)),
  vegetables('Vegetables', Icons.eco_outlined, Color(0xFF15803D)),
  household('Household', Icons.cleaning_services_outlined, Color(0xFFB45309)),
  personalCare('Personal Care', Icons.spa_outlined, Color(0xFF7C3AED)),
  electronics('Electronics', Icons.devices_outlined, Color(0xFF1D4ED8)),
  medicines('Medicines', Icons.medication_outlined, Color(0xFFDC2626)),
  other('Other', Icons.category_outlined, Color(0xFF475569));

  const ShoppingCategory(this.label, this.icon, this.accentColor);

  final String label;
  final IconData icon;
  final Color accentColor;
}

/// High-level store types used to match category-linked items to saved stores.
enum StoreCategory {
  supermarket('Supermarket', Icons.local_grocery_store_outlined),
  groceryStore('Grocery Store', Icons.storefront_outlined),
  pharmacy('Pharmacy', Icons.local_pharmacy_outlined),
  departmentStore('Department Store', Icons.store_mall_directory_outlined),
  electronicsStore('Electronics Store', Icons.memory_outlined),
  bakery('Bakery', Icons.bakery_dining_outlined),
  other('Other', Icons.place_outlined);

  const StoreCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}
