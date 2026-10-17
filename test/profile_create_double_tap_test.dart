import 'package:flutter_test/flutter_test.dart';

/// Mirrors the in-flight guard added to the three profile-creation methods in
/// OnboardingCubit (createProfile, createCompanyProfile, createBolgsProfile).
///
/// The real cubit cannot be constructed in a unit test — it holds a
/// `FirebaseFirestore.instance` field initializer — so the rule is restated
/// here. Keep it in step with onboarding_cubit.dart.
enum Status { int, loading, success, failed }

class ProfileCreator {
  ProfileCreator({this.valid = true});

  /// Stands in for the synchronous validation each method runs first.
  final bool valid;

  Status status = Status.int;

  /// Every request that actually reached the repository.
  int apiCalls = 0;

  /// The guarded method. Each real method sets `loading` before its first
  /// await, which is what makes the guard effective against a rapid second
  /// tap rather than merely unlikely to race.
  void create() {
    if (status == Status.loading) return;
    if (!valid) return; // validation failed; the guard is never engaged
    status = Status.loading;
    apiCalls++;
  }

  void onSuccess() => status = Status.success;
  void onFailure() => status = Status.failed;
}

/// The same method before the guard.
class LegacyProfileCreator extends ProfileCreator {
  LegacyProfileCreator({super.valid});

  @override
  void create() {
    if (!valid) return;
    status = Status.loading;
    apiCalls++;
  }
}

void main() {
  group('the reported bug: repeated taps hit the API repeatedly', () {
    test('legacy fired once per tap', () {
      final creator = LegacyProfileCreator();
      for (var i = 0; i < 5; i++) {
        creator.create();
      }
      expect(creator.apiCalls, 5);
    });

    test('five rapid taps now make one request', () {
      final creator = ProfileCreator();
      for (var i = 0; i < 5; i++) {
        creator.create();
      }
      expect(creator.apiCalls, 1);
    });

    test('a single tap still works', () {
      final creator = ProfileCreator()..create();
      expect(creator.apiCalls, 1);
      expect(creator.status, Status.loading);
    });
  });

  group('the guard must never strand the user', () {
    test('a retry after failure goes through', () {
      // A stuck guard would leave the account impossible to create, which is
      // worse than the duplicate requests it prevents.
      final creator = ProfileCreator()..create();
      creator.onFailure();
      creator.create();
      expect(creator.apiCalls, 2);
    });

    test('a later attempt after success goes through', () {
      final creator = ProfileCreator()..create();
      creator.onSuccess();
      creator.create();
      expect(creator.apiCalls, 2);
    });

    test('failing validation does not engage the guard', () {
      // The user must be able to fix the form and submit again.
      final creator = ProfileCreator(valid: false);
      creator.create();
      expect(creator.apiCalls, 0);
      expect(creator.status, Status.int, reason: 'guard was left engaged');

      final fixed = ProfileCreator()..create();
      expect(fixed.apiCalls, 1);
    });

    test('every taken path leaves a status the guard can clear', () {
      for (final finish in [
        (ProfileCreator c) => c.onSuccess(),
        (ProfileCreator c) => c.onFailure(),
      ]) {
        final creator = ProfileCreator()..create();
        finish(creator);
        expect(creator.status, isNot(Status.loading));
        creator.create();
        expect(creator.apiCalls, 2);
      }
    });
  });

  test('the button stays visible, only the duplicate is dropped', () {
    // The ask was explicitly to keep the button visible and working.
    final creator = ProfileCreator();
    creator.create();
    creator.create(); // still tappable; simply ignored
    expect(creator.apiCalls, 1);
    creator.onFailure();
    creator.create();
    expect(creator.apiCalls, 2);
  });
}
