import 'package:flutter_test/flutter_test.dart';

/// Mirrors the distanceRange handling in HomeCubit.
///
/// The real cubit cannot be constructed in a unit test — it holds a
/// `FirebaseFirestore.instance` field initializer — so the rules are restated
/// here. Keep them in step with home_cubit.dart.
const int kInitialDistanceRange = 15;

class Feed {
  int distanceRange = kInitialDistanceRange;
  bool isTraveledMode = false;

  /// What each fetch actually sends to the API.
  final List<int> requestedDistances = [];

  void onDistanceRangeChanged(int value) => distanceRange = value;

  /// HomeCubit.roleBasedAccess, as it now stands.
  void roleBasedAccess({required bool travelMode}) {
    isTraveledMode = travelMode;
    requestedDistances.add(distanceRange);
  }

  /// HomeCubit.onTraveledModeOn — still clears the filters on purpose.
  void onTraveledModeOn() {
    isTraveledMode = !isTraveledMode;
    distanceRange = kInitialDistanceRange;
  }
}

/// The same feed before the fix: roleBasedAccess emitted `distanceRange: 15`.
class LegacyFeed extends Feed {
  @override
  void roleBasedAccess({required bool travelMode}) {
    isTraveledMode = travelMode;
    distanceRange = kInitialDistanceRange; // the bug
    requestedDistances.add(distanceRange);
  }
}

void main() {
  group('the reported bug: 20 km reverted to 15 km', () {
    test('legacy reset the slider on pagination', () {
      final feed = LegacyFeed()..onDistanceRangeChanged(20);
      feed.roleBasedAccess(travelMode: false); // scrolled to the bottom
      expect(feed.distanceRange, 15);
    });

    test('the choice now survives pagination', () {
      final feed = Feed()..onDistanceRangeChanged(20);
      feed.roleBasedAccess(travelMode: false);
      expect(feed.distanceRange, 20);
    });

    test('it survives in travel mode too', () {
      final feed =
          Feed()
            ..isTraveledMode = true
            ..onDistanceRangeChanged(20);
      feed.roleBasedAccess(travelMode: true);
      expect(feed.distanceRange, 20);
      expect(feed.isTraveledMode, isTrue);
    });

    test('it survives repeated pagination', () {
      final feed = Feed()..onDistanceRangeChanged(20);
      for (var i = 0; i < 5; i++) {
        feed.roleBasedAccess(travelMode: false);
      }
      expect(feed.distanceRange, 20);
    });

    test('every radius is preserved, not just 20', () {
      for (final km in [5, 10, 15, 20, 25, 50]) {
        final feed = Feed()..onDistanceRangeChanged(km);
        feed.roleBasedAccess(travelMode: false);
        expect(feed.distanceRange, km, reason: '$km km was lost');
      }
    });
  });

  group('the silent data loss, which was the worse half', () {
    test('legacy fetched the next page at the wrong radius', () {
      final feed = LegacyFeed()..onDistanceRangeChanged(20);
      feed.roleBasedAccess(travelMode: false);
      // Posts between 15 km and 20 km were never requested.
      expect(feed.requestedDistances, [15]);
    });

    test('the fetch now uses what the user asked for', () {
      final feed = Feed()..onDistanceRangeChanged(20);
      feed.roleBasedAccess(travelMode: false);
      feed.roleBasedAccess(travelMode: false);
      expect(feed.requestedDistances, [20, 20]);
    });
  });

  group('nothing else changed', () {
    test('a fresh feed still starts at 15 km', () {
      expect(Feed().distanceRange, 15);
      // HomeState.init() supplies this; removing the reset must not change it.
      final feed = Feed()..roleBasedAccess(travelMode: false);
      expect(feed.distanceRange, 15);
    });

    test('toggling travel mode still clears the radius on purpose', () {
      final feed = Feed()..onDistanceRangeChanged(20);
      feed.onTraveledModeOn();
      expect(feed.distanceRange, 15, reason: 'onTraveledModeOn was untouched');
      expect(feed.isTraveledMode, isTrue);
    });

    test('travel mode state still tracks what was passed in', () {
      final feed = Feed();
      feed.roleBasedAccess(travelMode: true);
      expect(feed.isTraveledMode, isTrue);
      feed.roleBasedAccess(travelMode: false);
      expect(feed.isTraveledMode, isFalse);
    });

    test('legacy and new agree whenever the user never chose a radius', () {
      final now = Feed()..roleBasedAccess(travelMode: false);
      final before = LegacyFeed()..roleBasedAccess(travelMode: false);
      expect(now.distanceRange, before.distanceRange);
      expect(now.requestedDistances, before.requestedDistances);
    });
  });
}
