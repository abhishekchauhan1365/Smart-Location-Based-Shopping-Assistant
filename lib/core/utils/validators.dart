/// Shared input validators used across authentication, shopping list, and store forms.
abstract final class AppValidators {
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email address is required.';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Enter a valid email address.';
    }
    return null;
  }

  static String? password(String? value) {
    final raw = value ?? '';
    if (raw.isEmpty) {
      return 'Password is required.';
    }
    if (raw.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    return null;
  }

  static String? confirmPassword(String? value, String expected) {
    if ((value ?? '').isEmpty) {
      return 'Please confirm your password.';
    }
    if (value != expected) {
      return 'Passwords do not match.';
    }
    return null;
  }

  static String? requiredText(String? value, {String fieldName = 'This field'}) {
    if ((value?.trim() ?? '').isEmpty) {
      return '$fieldName is required.';
    }
    return null;
  }

  static String? positiveInt(String? value, {String fieldName = 'Quantity'}) {
    final parsed = int.tryParse((value ?? '').trim());
    if (parsed == null || parsed <= 0) {
      return '$fieldName must be a positive whole number.';
    }
    return null;
  }

  static String? latitude(String? value) {
    final parsed = double.tryParse((value ?? '').trim());
    if (parsed == null || parsed < -90 || parsed > 90) {
      return 'Latitude must be between -90 and 90.';
    }
    return null;
  }

  static String? longitude(String? value) {
    final parsed = double.tryParse((value ?? '').trim());
    if (parsed == null || parsed < -180 || parsed > 180) {
      return 'Longitude must be between -180 and 180.';
    }
    return null;
  }
}
