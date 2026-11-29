import 'package:flutter_test/flutter_test.dart';
import 'package:smart_shopping_assistant/core/utils/validators.dart';

void main() {
  group('AppValidators', () {
    test('validates email addresses accurately', () {
      expect(AppValidators.email(''), isNotNull);
      expect(AppValidators.email('invalid-email'), isNotNull);
      expect(AppValidators.email('student@university.edu'), isNull);
    });

    test('validates passwords and password confirmation', () {
      expect(AppValidators.password('12345'), isNotNull);
      expect(AppValidators.password('secret123'), isNull);
      expect(
        AppValidators.confirmPassword('different', 'secret123'),
        isNotNull,
      );
      expect(AppValidators.confirmPassword('secret123', 'secret123'), isNull);
    });

    test('validates positive integers and geographic coordinates', () {
      expect(AppValidators.positiveInt('0'), isNotNull);
      expect(AppValidators.positiveInt('-3'), isNotNull);
      expect(AppValidators.positiveInt('2'), isNull);

      expect(AppValidators.latitude('95.0'), isNotNull);
      expect(AppValidators.latitude('-90.0'), isNull);
      expect(AppValidators.latitude('28.6139'), isNull);

      expect(AppValidators.longitude('181.0'), isNotNull);
      expect(AppValidators.longitude('77.2090'), isNull);
    });
  });
}
