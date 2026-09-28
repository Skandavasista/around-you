import 'package:flutter_test/flutter_test.dart';

/// Mirrors HomeCubit.myEntityIds / isMe, so the ownership rule that decides
/// Delete-vs-Report on a comment is pinned independently of Firebase.
///
/// `uid` is FirebaseAuth.instance.currentUser?.uid; the rest are the cached
/// profile models that the old `??` chain read.
Set<String> myEntityIds({
  String? uid,
  String? userProfileId,
  String? bloggerProfileId,
  String? orgProfileId,
  String? accountType,
}) {
  final ids = <String?>{
    uid,
    userProfileId,
    if (accountType == 'blogger') bloggerProfileId,
    if (accountType == 'organization') orgProfileId,
  };
  return ids.whereType<String>().where((id) => id.isNotEmpty).toSet();
}

bool isMe(String? entityId, Set<String> mine) =>
    entityId != null && entityId.isNotEmpty && mine.contains(entityId);

/// What the code did before the fix, for comparison.
String legacyCurrentUserId({
  String? userProfileId,
  String? bloggerProfileId,
  String? orgProfileId,
}) => userProfileId ?? bloggerProfileId ?? orgProfileId ?? '';

void main() {
  group('the reported bug', () {
    test(
      'user opens an org/blogger post without the user feed having loaded',
      () {
        // blogger_screen and organization_screen call roleBasedAccess with
        // isUserProfileNeedToCall: false, so userProfileModel is null here.
        const myComment = 'user_abc';

        // Before: no profile cached, so the id was empty and never matched.
        expect(legacyCurrentUserId(), '');
        expect(myComment == legacyCurrentUserId(), isFalse);

        // After: the uid identifies the account regardless of route.
        final mine = myEntityIds(uid: 'user_abc', accountType: 'user');
        expect(isMe(myComment, mine), isTrue);
      },
    );

    test('blogger deleting their own comment on the by-id screen', () {
      // That screen read userProfileModel alone, which is only ever populated
      // for a logged-in user — so this was impossible before.
      const myComment = 'blogger_xyz';

      expect(legacyCurrentUserId(userProfileId: null), '');

      final mine = myEntityIds(
        uid: 'blogger_xyz',
        bloggerProfileId: 'blogger_xyz',
        accountType: 'blogger',
      );
      expect(isMe(myComment, mine), isTrue);
    });

    test('organization deleting their own comment', () {
      final mine = myEntityIds(
        uid: 'org_1',
        orgProfileId: 'org_1',
        accountType: 'organization',
      );
      expect(isMe('org_1', mine), isTrue);
    });
  });

  group('no regression for cases that already worked', () {
    test('user on the user feed, profile cached', () {
      final mine = myEntityIds(
        uid: 'user_abc',
        userProfileId: 'user_abc',
        accountType: 'user',
      );
      expect(isMe('user_abc', mine), isTrue);
      expect(isMe('someone_else', mine), isFalse);
    });

    test('blogger whose delete worked via the fallback chain still works', () {
      // Previously resolved through `?? bloggersProfileModel.bloggerId`.
      expect(
        legacyCurrentUserId(bloggerProfileId: 'blogger_xyz'),
        'blogger_xyz',
      );
      final mine = myEntityIds(
        bloggerProfileId: 'blogger_xyz',
        accountType: 'blogger',
      );
      expect(isMe('blogger_xyz', mine), isTrue);
    });

    test('another account\'s comment is still reportable, never deletable', () {
      final mine = myEntityIds(uid: 'user_abc', accountType: 'user');
      expect(isMe('user_def', mine), isFalse);
    });

    test('uid missing falls back to the cached profile id', () {
      final mine = myEntityIds(userProfileId: 'user_abc', accountType: 'user');
      expect(isMe('user_abc', mine), isTrue);
    });
  });

  group('cross-account confusion the old chain allowed', () {
    test('a user is not the blogger whose profile happens to be cached', () {
      // Old: userProfileModel null -> fell through to the VIEWED blogger's id,
      // so that blogger's comment looked like the user's own and offered
      // Delete on someone else's comment.
      expect(
        legacyCurrentUserId(bloggerProfileId: 'blogger_xyz'),
        'blogger_xyz',
      );

      final mine = myEntityIds(
        uid: 'user_abc',
        bloggerProfileId: 'blogger_xyz',
        accountType: 'user',
      );
      expect(isMe('blogger_xyz', mine), isFalse);
      expect(isMe('user_abc', mine), isTrue);
    });
  });

  group('empty ids', () {
    test('an unidentified comment is never mine', () {
      // Old: '' == '' matched, so a comment with no author id offered Delete
      // whenever the identity was also unresolved.
      expect('' == legacyCurrentUserId(), isTrue);

      final mine = myEntityIds(uid: 'user_abc', accountType: 'user');
      expect(isMe('', mine), isFalse);
      expect(isMe(null, mine), isFalse);
    });

    test('nothing is mine when the account is unresolved', () {
      expect(isMe('user_abc', myEntityIds()), isFalse);
      expect(myEntityIds(uid: '', userProfileId: ''), isEmpty);
    });
  });
}
