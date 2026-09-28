import 'package:around_you/router/api_route.dart';
import 'package:flutter_test/flutter_test.dart';

enum Role { user, blogger, organization }

/// The fields the resolver reads off a post.
class Post {
  const Post({
    this.userType = '',
    this.isBloggerPost,
    this.isOrganizationPost,
  });
  final String userType;
  final bool? isBloggerPost;
  final bool? isOrganizationPost;
}

/// Mirrors HomeCubit._resolvePostType.
String resolvePostType(Post post) {
  switch (post.userType) {
    case 'blogger':
      return 'blogger';
    case 'organization':
      return 'organization';
    case 'user':
    case 'users':
      return 'user';
  }
  if (post.isBloggerPost == true) return 'blogger';
  if (post.isOrganizationPost == true) return 'organization';
  return 'user';
}

/// Mirrors HomeCubit._deleteCommentRoute.
String deleteRoute(Role? role, Post post) {
  if (role == Role.blogger) return ApiRoute.deleteBlogComment;
  if (role == Role.organization) return ApiRoute.deleteOrgsComment;
  switch (resolvePostType(post)) {
    case 'blogger':
      return ApiRoute.deleteUserBlogComment;
    case 'organization':
      return ApiRoute.deleteUserOrgsComment;
    default:
      return ApiRoute.deleteComment;
  }
}

/// Mirrors submitCommentForPost -> postComment's repository route choice.
String writeRoute(Role? role, Post post) {
  if (role == Role.blogger) return ApiRoute.postBlogsComment;
  if (role == Role.organization) return ApiRoute.postOrgsComment;
  switch (resolvePostType(post)) {
    case 'blogger':
      return ApiRoute.postBloggerComment;
    case 'organization':
      return ApiRoute.postUserOrgsComment;
    default:
      return ApiRoute.postUserComment;
  }
}

/// Mirrors loadCommentsForPost -> getPostComment's route choice.
String readRoute(Role? role, Post post) {
  // The GET reuses the same path constants as the POST for these accounts.
  if (role == Role.blogger) return ApiRoute.postBlogsComment;
  if (role == Role.organization) return ApiRoute.postOrgsComment;
  switch (resolvePostType(post)) {
    case 'blogger':
      return ApiRoute.postBloggerComment;
    case 'organization':
      return ApiRoute.postUserOrgsComment;
    default:
      return ApiRoute.postUserComment;
  }
}

const userPost = Post(userType: 'user');
const bloggerPost = Post(userType: 'blogger');
const orgPost = Post(userType: 'organization');

void main() {
  // The endpoint families, verified against
  // https://api.aroundyou.co.in/openapi.json.
  group('a user commenting: every post type', () {
    test('user post -> /users/*', () {
      expect(writeRoute(Role.user, userPost), endsWith('/users/comments'));
      expect(readRoute(Role.user, userPost), endsWith('/users/comments'));
      expect(deleteRoute(Role.user, userPost), endsWith('/users/comment'));
    });

    test('blogger post -> /users/blog_comments (the reported 404)', () {
      expect(
        writeRoute(Role.user, bloggerPost),
        endsWith('/users/blog_comments'),
      );
      expect(
        readRoute(Role.user, bloggerPost),
        endsWith('/users/blog_comments'),
      );
      expect(
        deleteRoute(Role.user, bloggerPost),
        endsWith('/users/blog_comments'),
      );
    });

    test('organization post -> /users/org_comments', () {
      expect(writeRoute(Role.user, orgPost), endsWith('/users/org_comments'));
      expect(readRoute(Role.user, orgPost), endsWith('/users/org_comments'));
      expect(deleteRoute(Role.user, orgPost), endsWith('/users/org_comments'));
    });

    test('read, write and delete always agree on the family', () {
      for (final post in [userPost, bloggerPost, orgPost]) {
        expect(
          readRoute(Role.user, post),
          writeRoute(Role.user, post),
          reason: 'read/write disagree for ${post.userType}',
        );
      }
      // Only the user-post case uses a differently named delete path
      // (/users/comment vs /users/comments); the other two reuse the family.
      expect(deleteRoute(Role.user, bloggerPost), writeRoute(Role.user, bloggerPost));
      expect(deleteRoute(Role.user, orgPost), writeRoute(Role.user, orgPost));
    });
  });

  group('blogger and organization accounts', () {
    test('a blogger always uses /blogs/*, whatever the post', () {
      for (final post in [userPost, bloggerPost, orgPost]) {
        expect(writeRoute(Role.blogger, post), endsWith('/blogs/comments'));
        expect(readRoute(Role.blogger, post), endsWith('/blogs/comments'));
        expect(deleteRoute(Role.blogger, post), endsWith('/blogs/comment'));
      }
    });

    test('an organization always uses /orgs/*, whatever the post', () {
      for (final post in [userPost, bloggerPost, orgPost]) {
        expect(writeRoute(Role.organization, post), endsWith('/orgs/comments'));
        expect(readRoute(Role.organization, post), endsWith('/orgs/comments'));
        expect(deleteRoute(Role.organization, post), endsWith('/orgs/comment'));
      }
    });
  });

  group('post type survives a missing or odd `type` field', () {
    test('the plural spelling the by-id payload uses', () {
      expect(resolvePostType(const Post(userType: 'users')), 'user');
    });

    test('falls back to the payload shape when type is absent', () {
      expect(
        resolvePostType(const Post(isBloggerPost: true)),
        'blogger',
      );
      expect(
        resolvePostType(const Post(isOrganizationPost: true)),
        'organization',
      );
      expect(resolvePostType(const Post()), 'user');
    });

    test('an absent type on a blogger post still routes correctly', () {
      // This is the notification/by-id case: `type` undocumented in the spec,
      // but bloggerHandle != null is unambiguous.
      const post = Post(isBloggerPost: true);
      expect(deleteRoute(Role.user, post), endsWith('/users/blog_comments'));
      expect(writeRoute(Role.user, post), endsWith('/users/blog_comments'));
    });

    test('an explicit type always wins over the shape flags', () {
      // Feed posts set both isUserPost and isOrganizationPost; userType is
      // what actually identifies the post.
      const post = Post(userType: 'organization', isBloggerPost: true);
      expect(resolvePostType(post), 'organization');
    });

    test('an unrecognised type degrades to user, never to a wrong family', () {
      const post = Post(userType: 'unexpected');
      expect(resolvePostType(post), 'user');
      expect(deleteRoute(Role.user, post), endsWith('/users/comment'));
    });
  });

  test('every role x post type resolves to a real endpoint', () {
    final validDeletes = {
      ApiRoute.deleteComment,
      ApiRoute.deleteUserBlogComment,
      ApiRoute.deleteUserOrgsComment,
      ApiRoute.deleteBlogComment,
      ApiRoute.deleteOrgsComment,
    };
    final validWrites = {
      ApiRoute.postUserComment,
      ApiRoute.postUserOrgsComment,
      ApiRoute.postBloggerComment,
      ApiRoute.postBlogsComment,
      ApiRoute.postOrgsComment,
    };
    final posts = [
      userPost,
      bloggerPost,
      orgPost,
      const Post(userType: 'users'),
      const Post(userType: 'unexpected'),
      const Post(),
      const Post(isBloggerPost: true),
      const Post(isOrganizationPost: true),
    ];
    for (final role in [null, Role.user, Role.blogger, Role.organization]) {
      for (final post in posts) {
        expect(validDeletes, contains(deleteRoute(role, post)));
        expect(validWrites, contains(writeRoute(role, post)));
      }
    }
  });
}
