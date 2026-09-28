import 'package:flutter_test/flutter_test.dart';

/// The stat as it renders in ProfileUpperCard.
class Stat {
  const Stat(this.label, this.count, {this.hidden = false, this.tappable = false});
  final String label;
  final int count;
  final bool hidden;
  final bool tappable;
  @override
  String toString() => hidden ? 'hidden' : '$label=$count tap=$tappable';
  @override
  bool operator ==(Object o) =>
      o is Stat && o.label == label && o.count == count &&
      o.hidden == hidden && o.tappable == tappable;
  @override
  int get hashCode => Object.hash(label, count, hidden, tappable);
}

Stat current({
  required bool myProfile,
  required bool isUserPost,
  required bool isBloggerProfile,
  required bool isOrganizationProfile,
  int myFollowedBloggers = 7,
  int? apiFollowers = 2,
}) {
  final showsFollowers = !isUserPost && isBloggerProfile;
  final label = showsFollowers ? 'Followers' : 'Following';
  final count = isUserPost
      ? myFollowedBloggers
      : showsFollowers
          ? (apiFollowers ?? 0)
          : 0;
  return Stat(label, count,
      hidden: isOrganizationProfile, tappable: myProfile);
}

Stat legacy({
  required bool myProfile,
  required bool isUserPost,
  required bool isBloggerProfile,
  required bool isOrganizationProfile,
  int myFollowedBloggers = 7,
}) {
  final count = isUserPost ? myFollowedBloggers : 0;
  return Stat('Following', count,
      hidden: isOrganizationProfile, tappable: myProfile);
}

void main() {
  // profile.dart derives each flag from a different id on ProfileParms, so
  // exactly one is ever true.
  const own      = (myProfile: true,  user: true,  blogger: false, org: false);
  const otherUsr = (myProfile: false, user: true,  blogger: false, org: false);
  const blogger  = (myProfile: false, user: false, blogger: true,  org: false);
  const orgProf  = (myProfile: false, user: false, blogger: false, org: true);

  Stat now(({bool myProfile, bool user, bool blogger, bool org}) c,
          {int? apiFollowers = 2}) =>
      current(
          myProfile: c.myProfile, isUserPost: c.user,
          isBloggerProfile: c.blogger, isOrganizationProfile: c.org,
          apiFollowers: apiFollowers);

  Stat before(({bool myProfile, bool user, bool blogger, bool org}) c) =>
      legacy(
          myProfile: c.myProfile, isUserPost: c.user,
          isBloggerProfile: c.blogger, isOrganizationProfile: c.org);

  group('unchanged', () {
    test('your own profile', () => expect(now(own), before(own)));
    test("another user's profile", () => expect(now(otherUsr), before(otherUsr)));
    test('organization profile stays hidden', () {
      expect(now(orgProf), before(orgProf));
      expect(now(orgProf).hidden, isTrue);
    });
  });

  group('the fix, and only here', () {
    test("a blogger's profile now shows the real follower count", () {
      expect(before(blogger), const Stat('Following', 0));
      expect(now(blogger), const Stat('Followers', 2));
    });

    test('exactly one of the four cases changed', () {
      final changed = [own, otherUsr, blogger, orgProf]
          .where((c) => now(c) != before(c))
          .toList();
      expect(changed.length, 1);
    });
  });

  group('no new failure modes', () {
    test('profile still loading renders 0, as it did before', () {
      expect(now(blogger, apiFollowers: null), const Stat('Followers', 0));
    });

    test('label and tap target never disagree', () {
      // Tapping opens "followed bloggers", so a "Followers" label must never
      // be tappable. myProfile:true is only ever built with a userId.
      for (final c in [own, otherUsr, blogger, orgProf]) {
        final s = now(c);
        if (s.label == 'Followers') expect(s.tappable, isFalse);
      }
    });
  });
}
