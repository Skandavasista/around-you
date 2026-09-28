import 'package:flutter_test/flutter_test.dart';

/// Mirrors the travel-hint flag on HomeCubit.
///
/// The real cubit cannot be constructed in a unit test — it holds a
/// `FirebaseFirestore.instance` field initializer, so `HomeCubit()` throws
/// [core/no-app] without a platform Firebase app. The three members below are
/// copied verbatim in behaviour from home_cubit.dart; keep them in step.
class HintOwner {
  bool _travelHintShown = false;

  bool shouldShowTravelHint() {
    if (_travelHintShown) return false;
    _travelHintShown = true;
    return true;
  }

  /// HomeCubit.clearHomeCubit, minus the emit. Called by logout and account
  /// deletion.
  void clearHomeCubit() {
    _travelHintShown = false;
  }
}

/// The FAB's onPressed as it stands now: hint gated on the cubit.
bool showsHint(HintOwner cubit, {required bool alreadyInTravelMode}) {
  if (alreadyInTravelMode) return false; // switching off never hinted.
  return cubit.shouldShowTravelHint();
}

/// The same handler before the fix: showTutorial() ran on every switch-on.
bool legacyShowsHint({required bool alreadyInTravelMode}) =>
    !alreadyInTravelMode;

void main() {
  group('the reported bug: the hint came back on every switch-on', () {
    test('legacy hinted on all three switch-ons', () {
      expect(
        [
          legacyShowsHint(alreadyInTravelMode: false),
          legacyShowsHint(alreadyInTravelMode: false),
          legacyShowsHint(alreadyInTravelMode: false),
        ],
        [true, true, true],
      );
    });

    test('now it hints on the first switch-on only', () {
      final cubit = HintOwner();
      expect(showsHint(cubit, alreadyInTravelMode: false), isTrue);
      expect(showsHint(cubit, alreadyInTravelMode: false), isFalse);
      expect(showsHint(cubit, alreadyInTravelMode: false), isFalse);
    });

    test('toggling off and on again does not bring it back', () {
      final cubit = HintOwner();
      expect(showsHint(cubit, alreadyInTravelMode: false), isTrue);
      // Switching off: never hinted, before or after the fix.
      expect(showsHint(cubit, alreadyInTravelMode: true), isFalse);
      expect(showsHint(cubit, alreadyInTravelMode: false), isFalse);
    });

    test('switching off is unchanged from legacy', () {
      final cubit = HintOwner();
      expect(
        showsHint(cubit, alreadyInTravelMode: true),
        legacyShowsHint(alreadyInTravelMode: true),
      );
    });
  });

  group('scoped to the login session', () {
    test('a new login sees the hint again', () {
      final cubit = HintOwner();
      expect(cubit.shouldShowTravelHint(), isTrue);
      expect(cubit.shouldShowTravelHint(), isFalse);

      // The cubit is root-provided and outlives a logout, so without the reset
      // inside clearHomeCubit the next account would never see the hint.
      cubit.clearHomeCubit();

      expect(cubit.shouldShowTravelHint(), isTrue);
      expect(cubit.shouldShowTravelHint(), isFalse);
    });

    test('a fresh cubit starts unshown, like a fresh launch', () {
      expect(HintOwner().shouldShowTravelHint(), isTrue);
      expect(HintOwner().shouldShowTravelHint(), isTrue);
    });
  });

  test('reading the flag is what consumes it', () {
    // Documents the trap: this is not a peek, so callers must use the result.
    final cubit = HintOwner();
    cubit.shouldShowTravelHint();
    expect(cubit.shouldShowTravelHint(), isFalse);
  });
}
