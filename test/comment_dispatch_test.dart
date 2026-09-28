import 'package:flutter_test/flutter_test.dart';

/// The comment endpoints, which are role-scoped rather than post-scoped.
enum CommentApi {
  usersComments, // /users/comments
  usersOrgComments, // /users/org_comments
  usersBlogComments, // /users/blog_comments
  orgsComments, // /orgs/comments
  blogsComments, // /blogs/comments
  none, // nothing happened — the bug
}

enum Role { user, blogger, organization }

/// Mirrors HomeCubit.submitCommentForPost / loadCommentsForPost.
CommentApi dispatch({required Role? role, required String postType}) {
  if (role == Role.organization) return CommentApi.orgsComments;
  if (role == Role.blogger) return CommentApi.blogsComments;
  // Signed in as a user (or a transient null role).
  final isOrg = postType == 'organization';
  final isBlogger = postType == 'blogger';
  if (isOrg) return CommentApi.usersOrgComments;
  if (isBlogger) return CommentApi.usersBlogComments;
  return CommentApi.usersComments;
}

/// What the by-id screen did before the fix.
///
/// isUserPost was `state.userType == UserType.user`, while isOrganizationPost
/// and isBloggerPost came from the POST (organizationName / bloggerHandle).
CommentApi legacyDispatch({required Role? role, required String postType}) {
  final isUserPost = role == Role.user;
  final isOrganizationPost = postType == 'organization';
  final isBloggerPost = postType == 'blogger';

  if (isUserPost) {
    // Repository fallback order: isUser -> isOrg -> else blogger endpoint.
    if (postType == 'user') return CommentApi.usersComments;
    if (postType == 'organization') return CommentApi.usersOrgComments;
    return CommentApi.usersBlogComments; // includes unknown/empty types
  }
  if (isOrganizationPost) return CommentApi.orgsComments;
  if (isBloggerPost) return CommentApi.blogsComments;
  return CommentApi.none; // no else branch existed
}

void main() {
  group('the reported bug: nothing happens on send', () {
    test('blogger opens a user post from a notification', () {
      expect(
        legacyDispatch(role: Role.blogger, postType: 'user'),
        CommentApi.none,
      );
      expect(
        dispatch(role: Role.blogger, postType: 'user'),
        CommentApi.blogsComments,
      );
    });

    test('organization opens a user post from a notification', () {
      expect(
        legacyDispatch(role: Role.organization, postType: 'user'),
        CommentApi.none,
      );
      expect(
        dispatch(role: Role.organization, postType: 'user'),
        CommentApi.orgsComments,
      );
    });

    test('a post whose type is missing is no longer silently mis-routed', () {
      // Repository falls through to the blogger endpoint when every flag is
      // false, so an absent `type` posted a user's comment to
      // /users/blog_comments whatever the post actually was.
      expect(
        legacyDispatch(role: Role.user, postType: ''),
        CommentApi.usersBlogComments,
      );
      expect(
        dispatch(role: Role.user, postType: ''),
        CommentApi.usersComments,
      );
    });

    test('a role that has not resolved yet still sends', () {
      expect(legacyDispatch(role: null, postType: 'user'), CommentApi.none);
      expect(dispatch(role: null, postType: 'user'), CommentApi.usersComments);
    });
  });

  group('wrong account family, now correct', () {
    test('blogger on an organization post no longer posts as the org', () {
      expect(
        legacyDispatch(role: Role.blogger, postType: 'organization'),
        CommentApi.orgsComments,
      );
      expect(
        dispatch(role: Role.blogger, postType: 'organization'),
        CommentApi.blogsComments,
      );
    });

    test('organization on a blogger post no longer posts as the blogger', () {
      expect(
        legacyDispatch(role: Role.organization, postType: 'blogger'),
        CommentApi.blogsComments,
      );
      expect(
        dispatch(role: Role.organization, postType: 'blogger'),
        CommentApi.orgsComments,
      );
    });
  });

  group('no regression: cases that already worked are unchanged', () {
    test('user on a user post', () {
      expect(
        legacyDispatch(role: Role.user, postType: 'user'),
        CommentApi.usersComments,
      );
      expect(
        dispatch(role: Role.user, postType: 'user'),
        CommentApi.usersComments,
      );
    });

    test('user on an organization post', () {
      expect(
        legacyDispatch(role: Role.user, postType: 'organization'),
        CommentApi.usersOrgComments,
      );
      expect(
        dispatch(role: Role.user, postType: 'organization'),
        CommentApi.usersOrgComments,
      );
    });

    test('user on a blogger post', () {
      expect(
        legacyDispatch(role: Role.user, postType: 'blogger'),
        CommentApi.usersBlogComments,
      );
      expect(
        dispatch(role: Role.user, postType: 'blogger'),
        CommentApi.usersBlogComments,
      );
    });

    test('every user case the old code got right is preserved', () {
      for (final postType in ['user', 'organization', 'blogger']) {
        expect(
          dispatch(role: Role.user, postType: postType),
          legacyDispatch(role: Role.user, postType: postType),
          reason: 'user + $postType changed behaviour',
        );
      }
    });
  });

  group('the send button always does something', () {
    test('no role and post-type combination resolves to none', () {
      for (final role in [null, Role.user, Role.blogger, Role.organization]) {
        for (final postType in [
          'user',
          'users',
          'organization',
          'blogger',
          '',
          'unexpected',
        ]) {
          expect(
            dispatch(role: role, postType: postType),
            isNot(CommentApi.none),
            reason: 'role=$role postType=$postType silently did nothing',
          );
        }
      }
    });

    test('an account only ever posts through its own family', () {
      for (final postType in ['user', 'organization', 'blogger', '']) {
        expect(
          dispatch(role: Role.blogger, postType: postType),
          CommentApi.blogsComments,
        );
        expect(
          dispatch(role: Role.organization, postType: postType),
          CommentApi.orgsComments,
        );
        expect(
          dispatch(role: Role.user, postType: postType),
          isIn([
            CommentApi.usersComments,
            CommentApi.usersOrgComments,
            CommentApi.usersBlogComments,
          ]),
        );
      }
    });
  });
}
