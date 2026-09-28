import 'package:flutter_test/flutter_test.dart';

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

/// Mirrors the submit guard in createOrganizationalPost.
String? validateOffer({
  required String offer,
  required bool isEdit,
  required String startDate,
  required String endDate,
  DateTime? now,
}) {
  if (offer != 'Yes') return null;
  if (startDate.isEmpty || endDate.isEmpty) {
    return 'Please select both open and close dates for the offer.';
  }
  final today = _day(now ?? DateTime.now());
  // toLocal() matters: the stored string carries a +05:30 offset, which parses
  // to a UTC instant whose calendar day is the day before.
  final from = DateTime.tryParse(startDate)?.toLocal();
  final to = DateTime.tryParse(endDate)?.toLocal();

  if (!isEdit && from != null && _day(from).isBefore(today)) {
    return 'Offer start date cannot be in the past.';
  }
  if (from != null && to != null && _day(to).isBefore(_day(from))) {
    return 'Close date cannot be before the open date.';
  }
  return null;
}

/// minDate handed to the picker.
DateTime? pickerMinDate({required bool isEdit, required DateTime now}) =>
    isEdit ? null : now;

void main() {
  final now = DateTime(2026, 9, 21);
  // Exactly what DateRangePopup stores, offset and all.
  String d(int daysFromNow) {
    final x = now.add(Duration(days: daysFromNow));
    final ymd = '${x.year}-${x.month.toString().padLeft(2, '0')}'
        '-${x.day.toString().padLeft(2, '0')}';
    return '${ymd}T00:00:00+05:30';
  }

  group('the reported bug: offers starting in the past', () {
    test('yesterday is rejected on a new post', () {
      expect(
        validateOffer(offer: 'Yes', isEdit: false,
            startDate: d(-1), endDate: d(5), now: now),
        contains('past'),
      );
    });

    test('a month ago is rejected', () {
      expect(
        validateOffer(offer: 'Yes', isEdit: false,
            startDate: d(-30), endDate: d(-20), now: now),
        contains('past'),
      );
    });

    test('the picker no longer offers past days when creating', () {
      expect(pickerMinDate(isEdit: false, now: now), now);
    });
  });

  group('still allowed', () {
    test('starting today', () {
      expect(
        validateOffer(offer: 'Yes', isEdit: false,
            startDate: d(0), endDate: d(0), now: now),
        isNull,
      );
    });

    test('starting in the future', () {
      expect(
        validateOffer(offer: 'Yes', isEdit: false,
            startDate: d(3), endDate: d(10), now: now),
        isNull,
      );
    });

    test('a same-day offer, as before', () {
      expect(
        validateOffer(offer: 'Yes', isEdit: false,
            startDate: d(2), endDate: d(2), now: now),
        isNull,
      );
    });
  });

  group('editing is exempt, so existing offers stay editable', () {
    test('an offer that began last week can still be saved', () {
      expect(
        validateOffer(offer: 'Yes', isEdit: true,
            startDate: d(-7), endDate: d(7), now: now),
        isNull,
      );
    });

    test('the picker is unbounded when editing', () {
      expect(pickerMinDate(isEdit: true, now: now), isNull);
    });
  });

  group('existing rules unchanged', () {
    test('close before open is still rejected', () {
      expect(
        validateOffer(offer: 'Yes', isEdit: false,
            startDate: d(5), endDate: d(2), now: now),
        contains('Close date'),
      );
    });

    test('both dates still required', () {
      expect(
        validateOffer(offer: 'Yes', isEdit: false,
            startDate: '', endDate: d(2), now: now),
        contains('both'),
      );
    });

    test('no offer means no date rules at all', () {
      expect(
        validateOffer(offer: 'No', isEdit: false,
            startDate: d(-99), endDate: '', now: now),
        isNull,
      );
    });
  });
}
