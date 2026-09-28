import 'package:around_you/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('rejected — these all reached the API before', () {
    test('empty', () => expect(Validators.phoneNumber(''), isNotNull));
    test('null', () => expect(Validators.phoneNumber(null), isNotNull));
    test('whitespace only', () => expect(Validators.phoneNumber('   '), isNotNull));
    test('too short', () {
      for (final v in ['1', '12345', '987654321']) {
        expect(Validators.phoneNumber(v), isNotNull, reason: v);
      }
    });
    test('too long', () => expect(Validators.phoneNumber('12345678901'), isNotNull));
    test('non-digits (paste/autofill bypasses the formatter)', () {
      for (final v in ['98765abcde', '+919876543', '98765 4321', '98765-4321']) {
        expect(Validators.phoneNumber(v), isNotNull, reason: v);
      }
    });
  });

  group('accepted', () {
    test('exactly 10 digits', () {
      for (final v in ['9876543210', '0000000000', '1234567890']) {
        expect(Validators.phoneNumber(v), isNull, reason: v);
      }
    });
    test('surrounding whitespace is tolerated', () {
      expect(Validators.phoneNumber('  9876543210  '), isNull);
    });
  });

  group('the message tells the user what to do', () {
    test('empty vs wrong length differ', () {
      expect(Validators.phoneNumber(''), contains('enter'));
      expect(Validators.phoneNumber('123'), contains('10 digits'));
    });
    test('length constant and message agree', () {
      expect(Validators.phoneNumberLength, 10);
      expect(
        Validators.phoneNumber('1' * (Validators.phoneNumberLength - 1)),
        contains('${Validators.phoneNumberLength} digits'),
      );
      expect(Validators.phoneNumber('1' * Validators.phoneNumberLength), isNull);
    });
  });
}
