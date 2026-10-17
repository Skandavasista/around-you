import 'package:around_you/utils/geo_precision.dart';
import 'package:flutter_test/flutter_test.dart';

/// How a coordinate used to reach the API: the raw double, unrounded.
double? legacy(double? v) => v;

void main() {
  test('the cap is five places', () {
    expect(coordinateDecimals, 5);
  });

  group('the reported problem: full double precision went out', () {
    test('a GPS fix was sent with 15 places, now 5', () {
      const fix = 12.962912345678902;
      expect(legacy(fix).toString(), '12.962912345678902');
      expect(fix.asApiCoordinate, 12.96291);
    });

    test('nothing sent ever exceeds five places', () {
      final samples = <double>[
        12.962912345678902,
        77.57751234567,
        -12.962912345678902,
        -179.99999999999,
        89.12345678901234,
        0.123456789,
      ];
      for (final v in samples) {
        final sent = v.asApiCoordinate!.toString();
        final decimals = sent.contains('.') ? sent.split('.')[1].length : 0;
        expect(
          decimals,
          lessThanOrEqualTo(coordinateDecimals),
          reason: '$v was sent as $sent',
        );
        expect(sent, isNot(contains('e')), reason: '$v became exponential');
      }
    });
  });

  group('values that were already short are untouched', () {
    test('the hardcoded travel-mode defaults do not change', () {
      // Passing these through must not turn 12.9629 into 12.96290.
      expect(12.9629.asApiCoordinate, 12.9629);
      expect(77.5775.asApiCoordinate, 77.5775);
      expect(12.9629.asApiCoordinate.toString(), '12.9629');
    });

    test('exactly five places survives intact', () {
      expect(12.96291.asApiCoordinate, 12.96291);
    });

    test('whole degrees and zero are unchanged', () {
      expect(0.0.asApiCoordinate, 0.0);
      expect(90.0.asApiCoordinate, 90.0);
      expect((-180.0).asApiCoordinate, -180.0);
    });
  });

  group('it rounds rather than truncating', () {
    test('the sixth place carries correctly', () {
      // truncateToDecimalPlaces would give 12.9999999 here.
      expect(12.99999999999.asApiCoordinate, 13.0);
      expect((-12.99999999999).asApiCoordinate, -13.0);
    });

    test('rounding up at the boundary', () {
      expect(1.000009.asApiCoordinate, 1.00001);
      expect(12.962919.asApiCoordinate, 12.96292);
    });

    test('rounding down at the boundary', () {
      expect(1.000001.asApiCoordinate, 1.0);
      expect(12.962911.asApiCoordinate, 12.96291);
    });

    test('an exact half goes to the nearest representable double', () {
      // 1.000005 has no exact binary form, so which way it goes is decided by
      // the nearest double rather than by a half-up rule — here that lands
      // above, so it rounds up. Pinned because the direction is not something
      // to reason about from the decimal, and it flips with the number of
      // places. Either answer is far below GPS resolution anyway.
      expect(1.000005.asApiCoordinate, 1.00001);
    });
  });

  group('nothing is invented for values that are not coordinates', () {
    test('null stays null, so the removeWhere guards still drop it', () {
      const double? absent = null;
      expect(absent.asApiCoordinate, isNull);
    });

    test('NaN and infinity pass through instead of throwing', () {
      expect(double.nan.asApiCoordinate!.isNaN, isTrue);
      expect(double.infinity.asApiCoordinate, double.infinity);
      expect(double.negativeInfinity.asApiCoordinate, double.negativeInfinity);
    });

    test('zero is preserved exactly, so the zero guards still fire', () {
      // home_respository drops `value is double && value == 0.0`, and several
      // cubits compare the stored string against '0.0'.
      expect(0.0.asApiCoordinate, 0.0);
      expect(0.0.asApiCoordinate == 0.0, isTrue);
    });
  });

  test('the result is a number, not a string', () {
    // The API takes latitude/longitude as JSON numbers; a string would change
    // the request shape.
    expect(12.9629123456.asApiCoordinate, isA<double>());
  });

  test('applying it twice changes nothing further', () {
    const v = 12.962912345678902;
    final once = v.asApiCoordinate;
    expect(once.asApiCoordinate, once);
  });

  test('the whole coordinate range stays within five places', () {
    for (var i = -1800000000; i <= 1800000000; i += 7919) {
      final sent = (i / 1e7).asApiCoordinate!.toString();
      final decimals = sent.contains('.') ? sent.split('.')[1].length : 0;
      expect(decimals, lessThanOrEqualTo(coordinateDecimals), reason: sent);
    }
  });
}
