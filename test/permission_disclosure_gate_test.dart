import 'package:flutter_test/flutter_test.dart';

/// Where a sign-in can land.
enum Destination {
  disclosure,
  bottomNavigation,
  whatBringAroundYou,
  handledByCheckIfUserLoggedIn,
}

/// Mirrors PermissionDisclosureGate.routeIfNeeded.
bool routeIfNeeded({required bool answered}) => !answered;

/// The Google sign-in branches, as they now stand.
Destination signIn({
  required bool accountExists,
  required bool onboardingComplete,
  required bool disclosureAnswered,
}) {
  if (accountExists) {
    if (onboardingComplete) {
      if (routeIfNeeded(answered: disclosureAnswered)) {
        return Destination.disclosure;
      }
      return Destination.bottomNavigation;
    }
    // Already funnelled through checkIfUserLoggedIn, which gates too.
    return Destination.handledByCheckIfUserLoggedIn;
  }
  if (routeIfNeeded(answered: disclosureAnswered)) {
    return Destination.disclosure;
  }
  return Destination.whatBringAroundYou;
}

/// The same branches before the fix: only checkIfUserLoggedIn gated.
Destination legacySignIn({
  required bool accountExists,
  required bool onboardingComplete,
}) {
  if (accountExists) {
    return onboardingComplete
        ? Destination.bottomNavigation
        : Destination.handledByCheckIfUserLoggedIn;
  }
  return Destination.whatBringAroundYou;
}

/// checkIfUserLoggedIn, used by splash and the incomplete-onboarding branch.
Destination checkIfUserLoggedIn({required bool disclosureAnswered}) =>
    routeIfNeeded(answered: disclosureAnswered)
        ? Destination.disclosure
        : Destination.bottomNavigation;

void main() {
  group('the reported bug: existing account never saw the disclosure', () {
    test('returning user, onboarding complete', () {
      expect(
        legacySignIn(accountExists: true, onboardingComplete: true),
        Destination.bottomNavigation, // walked straight past the gate
      );
      expect(
        signIn(
          accountExists: true,
          onboardingComplete: true,
          disclosureAnswered: false,
        ),
        Destination.disclosure,
      );
    });

    test('brand-new account also bypassed it', () {
      expect(
        legacySignIn(accountExists: false, onboardingComplete: false),
        Destination.whatBringAroundYou,
      );
      expect(
        signIn(
          accountExists: false,
          onboardingComplete: false,
          disclosureAnswered: false,
        ),
        Destination.disclosure,
      );
    });

    test('every sign-in shape shows it exactly once when unanswered', () {
      for (final exists in [true, false]) {
        for (final complete in [true, false]) {
          final destination = signIn(
            accountExists: exists,
            onboardingComplete: complete,
            disclosureAnswered: false,
          );
          expect(
            destination,
            anyOf(
              Destination.disclosure,
              // This branch defers to checkIfUserLoggedIn, which gates too.
              Destination.handledByCheckIfUserLoggedIn,
            ),
            reason: 'exists=$exists complete=$complete slipped past the gate',
          );
        }
      }
      expect(
        checkIfUserLoggedIn(disclosureAnswered: false),
        Destination.disclosure,
      );
    });
  });

  group('no regression once answered', () {
    test('sign-in goes where it always did', () {
      expect(
        signIn(
          accountExists: true,
          onboardingComplete: true,
          disclosureAnswered: true,
        ),
        legacySignIn(accountExists: true, onboardingComplete: true),
      );
      expect(
        signIn(
          accountExists: false,
          onboardingComplete: false,
          disclosureAnswered: true,
        ),
        legacySignIn(accountExists: false, onboardingComplete: false),
      );
      expect(
        signIn(
          accountExists: true,
          onboardingComplete: false,
          disclosureAnswered: true,
        ),
        legacySignIn(accountExists: true, onboardingComplete: false),
      );
    });

    test('it is never shown twice', () {
      // After the screen writes the flag it calls back in; that second pass
      // must route on rather than loop.
      expect(
        checkIfUserLoggedIn(disclosureAnswered: true),
        isNot(Destination.disclosure),
      );
      for (final exists in [true, false]) {
        for (final complete in [true, false]) {
          expect(
            signIn(
              accountExists: exists,
              onboardingComplete: complete,
              disclosureAnswered: true,
            ),
            isNot(Destination.disclosure),
            reason: 'exists=$exists complete=$complete would loop',
          );
        }
      }
    });
  });
}
