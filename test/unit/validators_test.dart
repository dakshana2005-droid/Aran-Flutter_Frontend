import 'package:flutter_test/flutter_test.dart';
import 'package:aran/core/utils/validators.dart';

void main() {
  group('AppValidators', () {
    test('required validator validates empty and non-empty values', () {
      expect(AppValidators.required(null), isNotNull);
      expect(AppValidators.required(''), isNotNull);
      expect(AppValidators.required('   '), isNotNull);
      expect(AppValidators.required('Valid text'), isNull);
    });

    test('email validator validates various email formats', () {
      expect(AppValidators.email(null), isNotNull);
      expect(AppValidators.email(''), isNotNull);
      expect(AppValidators.email('not-an-email'), isNotNull);
      expect(AppValidators.email('user@'), isNotNull);
      expect(AppValidators.email('@example.com'), isNotNull);
      expect(AppValidators.email('user@domain.com'), isNull);
      expect(AppValidators.email('user.name+tag@sub.example.com'), isNull);
    });

    test('phone validator validates Sri Lankan mobile numbers', () {
      expect(AppValidators.phone(null), isNotNull);
      expect(AppValidators.phone(''), isNotNull);
      expect(AppValidators.phone('12345'), isNotNull);
      expect(AppValidators.phone('0771234567'), isNull);
      expect(AppValidators.phone('+94771234567'), isNull);
      expect(AppValidators.phone('771234567'), isNull);
      expect(AppValidators.phone('071 234 5678'), isNull);
      expect(
        AppValidators.phone('0112345678'),
        isNotNull,
      ); // Landline not mobile
    });

    test('password validator enforces minimum length and complexity', () {
      expect(AppValidators.password(null), isNotNull);
      expect(AppValidators.password('short1'), isNotNull); // < 8
      expect(AppValidators.password('allletters'), isNotNull); // no digit
      expect(AppValidators.password('12345678'), isNotNull); // no letter
      expect(AppValidators.password('ValidPass1'), isNull);
    });

    test('confirmPassword validator enforces password equality', () {
      expect(AppValidators.confirmPassword('Pass1234', 'Pass1234'), isNull);
      expect(AppValidators.confirmPassword('Pass1234', 'Different'), isNotNull);
      expect(AppValidators.confirmPassword('', 'Pass1234'), isNotNull);
    });

    test('name validator validates minimum length', () {
      expect(AppValidators.name(null), isNotNull);
      expect(AppValidators.name('A'), isNotNull);
      expect(AppValidators.name('Amal Perera'), isNull);
    });

    test('otp validator checks length and digits only', () {
      expect(AppValidators.otp(null), isNotNull);
      expect(AppValidators.otp('12345'), isNotNull); // 5 digits
      expect(AppValidators.otp('1234567'), isNotNull); // 7 digits
      expect(AppValidators.otp('12345a'), isNotNull); // non-digit
      expect(AppValidators.otp('123456'), isNull); // exactly 6 digits
    });

    test('positiveNumber validates numeric input', () {
      expect(AppValidators.positiveNumber(null, fieldName: 'Fee'), isNotNull);
      expect(AppValidators.positiveNumber('abc', fieldName: 'Fee'), isNotNull);
      expect(AppValidators.positiveNumber('-50', fieldName: 'Fee'), isNotNull);
      expect(AppValidators.positiveNumber('0', fieldName: 'Fee'), isNull);
      expect(AppValidators.positiveNumber('250.50', fieldName: 'Fee'), isNull);
    });

    test('minSelection validates list item count', () {
      expect(AppValidators.minSelection<String>(null), isNotNull);
      expect(AppValidators.minSelection<String>([]), isNotNull);
      expect(AppValidators.minSelection<String>(['Plumbing']), isNull);
    });
  });
}
