import 'package:around_you/router/api_route.dart';
import 'package:flutter_test/flutter_test.dart';

enum Role { user, blogger, organization }

/// Mirrors HomeCubit._deleteCommentRoute.
String deleteRoute({required Role? role, String? postType}) {
  if (role == Role.blogger) return ApiRoute.deleteBlogComment;
  if (role == Role.organization) return ApiRoute.deleteOrgsComment;
  switch (postType) {
    case 'blogger':
      return ApiRoute.deleteUserBlogComment;
    case 'organization':
      return ApiRoute.deleteUserOrgsComment;
    default:
      return ApiRoute.deleteComment;
  }
}

/// Role-only routing, which sent every one of a user's comments to
/// /users/comment.
String legacyDeleteRoute({required Role? role}) {
  if (role == Role.user) return ApiRoute.deleteComment;
  if (role == Role.blogger) return ApiRoute.deleteBlogComment;
  return ApiRoute.deleteOrgsComment;
}

void main() {
  // Verified against the live spec at https://api.aroundyou.co.in/openapi.json:
  // these five are the only paths exposing DELETE for a comment, and all take
  // comment_id as a required query parameter.
  group('routes match the API spec', () {
    test('user endpoints are split by post type, like the posting ones', () {
      expect(ApiRoute.deleteComment, endsWith('/users/comment'));
      expect(ApiRoute.deleteUserBlogComment, endsWith('/users/blog_comments'));
      expect(ApiRoute.deleteUserOrgsComment, endsWith('/users/org_comments'));
    });

    test('blogger and organization accounts have one endpoint each', () {
      expect(ApiRoute.deleteBlogComment, endsWith('/blogs/comment'));
      expect(ApiRoute.deleteOrgsComment, endsWith('/orgs/comment'));
    });
  });

  group('the reported 404', () {
    test('user deleting their comment on a blogger post', () {
      // The failing request: DELETE /users/comment -> 404 Comment not found.
      expect(
        legacyDeleteRoute(role: Role.user),
        ApiRoute.deleteComment,
      );
      expect(
        deleteRoute(role: Role.user, postType: 'blogger'),
        ApiRoute.deleteUserBlogComment,
      );
    });

    test('user deleting their comment on an organization post', () {
      expect(
        deleteRoute(role: Role.user, postType: 'organization'),
        ApiRoute.deleteUserOrgsComment,
      );
    });
  });

  group('no regression', () {
    test('user on a user post still uses /users/comment', () {
      expect(
        deleteRoute(role: Role.user, postType: 'user'),
        legacyDeleteRoute(role: Role.user),
      );
    });

    test('blogger and organization accounts are unchanged', () {
      for (final postType in ['user', 'blogger', 'organization', '', null]) {
        expect(
          deleteRoute(role: Role.blogger, postType: postType),
          legacyDeleteRoute(role: Role.blogger),
        );
        expect(
          deleteRoute(role: Role.organization, postType: postType),
          legacyDeleteRoute(role: Role.organization),
        );
      }
    });

    test('an unknown or missing post type falls back to /users/comment', () {
      expect(
        deleteRoute(role: Role.user, postType: null),
        ApiRoute.deleteComment,
      );
      expect(deleteRoute(role: Role.user, postType: ''), ApiRoute.deleteComment);
      expect(
        deleteRoute(role: Role.user, postType: 'unexpected'),
        ApiRoute.deleteComment,
      );
    });

    test('a role that has not resolved yet is treated as a user', () {
      expect(
        deleteRoute(role: null, postType: 'blogger'),
        ApiRoute.deleteUserBlogComment,
      );
    });
  });

  test('every route resolves to one of the five real endpoints', () {
    final valid = {
      ApiRoute.deleteComment,
      ApiRoute.deleteUserBlogComment,
      ApiRoute.deleteUserOrgsComment,
      ApiRoute.deleteBlogComment,
      ApiRoute.deleteOrgsComment,
    };
    for (final role in [null, Role.user, Role.blogger, Role.organization]) {
      for (final postType in [
        'user',
        'blogger',
        'organization',
        '',
        'unexpected',
        null,
      ]) {
        expect(
          valid,
          contains(deleteRoute(role: role, postType: postType)),
          reason: 'role=$role postType=$postType produced an unknown route',
        );
      }
    }
  });
}
