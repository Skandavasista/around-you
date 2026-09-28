import 'package:flutter_test/flutter_test.dart';

/// Mirrors HomeCubit._resolveApiPostType — the type of a post returned by the
/// single-post endpoint, whose response schema the API spec leaves untyped.
String resolveApiPostType({
  String? type,
  String? bloggerHandle,
  String? bloggerId,
  String? organizationHandle,
  String? organizationId,
}) {
  switch (type) {
    case 'blogger':
      return 'blogger';
    case 'organization':
      return 'organization';
    case 'user':
    case 'users':
      return 'user';
  }
  if (bloggerHandle != null || bloggerId != null) return 'blogger';
  if (organizationHandle != null || organizationId != null) {
    return 'organization';
  }
  return 'user';
}

/// What getPostById did before: straight off `type`.
String legacyPostType({String? type}) =>
    type == 'users' ? 'user' : type ?? '';

enum SecondaryType { user, blogger, organization }

SecondaryType secondaryFor(String resolved, SecondaryType current) {
  if (resolved == 'blogger') return SecondaryType.blogger;
  if (resolved == 'organization') return SecondaryType.organization;
  return current; // a user post leaves it untouched, as before
}

/// The follow button's render condition in CommonPostWidget.
bool followButtonVisible({
  required String postUserType,
  required SecondaryType secondary,
  bool formActivities = false,
}) =>
    formActivities ||
    (postUserType == 'blogger' && secondary == SecondaryType.blogger);

void main() {
  group('the reported bug: no follow button on post detail', () {
    test('a blogger post with no `type` used to hide the button', () {
      // getPostById does not set formActivities, so visibility rests entirely
      // on the type resolution.
      final legacy = legacyPostType(type: null);
      expect(legacy, '');
      expect(
        followButtonVisible(
          postUserType: legacy,
          secondary: secondaryFor(legacy, SecondaryType.user),
        ),
        isFalse,
      );
    });

    test('it now resolves from the blogger handle and shows', () {
      final resolved = resolveApiPostType(bloggerHandle: 'some_blogger');
      expect(resolved, 'blogger');
      expect(
        followButtonVisible(
          postUserType: resolved,
          secondary: secondaryFor(resolved, SecondaryType.user),
        ),
        isTrue,
      );
    });

    test('a blogger id alone is enough', () {
      final resolved = resolveApiPostType(bloggerId: 'abc');
      expect(resolved, 'blogger');
      expect(
        followButtonVisible(
          postUserType: resolved,
          secondary: secondaryFor(resolved, SecondaryType.user),
        ),
        isTrue,
      );
    });

    test('an unexpected type spelling still resolves', () {
      final resolved = resolveApiPostType(
        type: 'blogs',
        bloggerHandle: 'some_blogger',
      );
      expect(resolved, 'blogger');
    });
  });

  group('no regression', () {
    test('an explicit type is still honoured', () {
      expect(resolveApiPostType(type: 'blogger'), 'blogger');
      expect(resolveApiPostType(type: 'organization'), 'organization');
      expect(resolveApiPostType(type: 'user'), 'user');
      expect(resolveApiPostType(type: 'users'), 'user');
    });

    test('type wins over the identity fields', () {
      expect(
        resolveApiPostType(type: 'user', bloggerHandle: 'x'),
        'user',
      );
    });

    test('a user post leaves secondaryUserType untouched, as before', () {
      for (final current in SecondaryType.values) {
        expect(secondaryFor('user', current), current);
      }
    });

    test('the button stays hidden on user and organization posts', () {
      final org = resolveApiPostType(organizationHandle: 'acme');
      expect(org, 'organization');
      expect(
        followButtonVisible(
          postUserType: org,
          secondary: secondaryFor(org, SecondaryType.user),
        ),
        isFalse,
      );
      expect(
        followButtonVisible(
          postUserType: 'user',
          secondary: SecondaryType.user,
        ),
        isFalse,
      );
    });

    test('formActivities still shows the button on its own', () {
      expect(
        followButtonVisible(
          postUserType: 'user',
          secondary: SecondaryType.user,
          formActivities: true,
        ),
        isTrue,
      );
    });

    test('a bare payload with nothing to go on stays a user post', () {
      expect(resolveApiPostType(), 'user');
    });
  });
}
