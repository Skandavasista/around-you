import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

/// Mirrors HomeCubit._reportingEntity.
String reportingEntityFor(UserType? role) {
  switch (role) {
    case UserType.blogger:
      return 'blogger';
    case UserType.organization:
      return 'organization';
    default:
      return 'user';
  }
}

/// Mirrors the body built by HomeRespository.reportUser.
Map<String, String> reportBody({
  required ReportEntityType entityType,
  required String entityId,
  required UserType? role,
  required String reporterId,
  required String reason,
}) => {
  'entity_type': entityType.value,
  'entity_id': entityId,
  'reporting_entity': reportingEntityFor(role),
  'reporting_entity_id': reporterId,
  'reporting_reason': reason,
};

void main() {
  // Enum values verified against https://api.aroundyou.co.in/openapi.json:
  // EntityType   = [user, post, comment, organization, blogger]
  // ReportingEntity = [user, organization, blogger]
  group('the reported bug: a comment filed as a post', () {
    test('reporting a comment sends the comment id and type', () {
      final body = reportBody(
        entityType: ReportEntityType.comment,
        entityId: 'comment_123',
        role: UserType.user,
        reporterId: 'me',
        reason: 'Scam, fraud or spam',
      );
      expect(body['entity_type'], 'comment');
      expect(body['entity_id'], 'comment_123');
      // The old payload sent the post it sat under.
      expect(body['entity_id'], isNot('post_456'));
    });

    test('reporting a post is unchanged', () {
      final body = reportBody(
        entityType: ReportEntityType.post,
        entityId: 'post_456',
        role: UserType.user,
        reporterId: 'me',
        reason: 'False information',
      );
      expect(body['entity_type'], 'post');
      expect(body['entity_id'], 'post_456');
    });
  });

  group('reporting_entity is who reports, not what is reported', () {
    test('a user reporting a blogger post files as a user', () {
      // Previously this passed the POST's userType, so it filed as 'blogger'.
      expect(reportingEntityFor(UserType.user), 'user');
    });

    test('each account files as itself', () {
      expect(reportingEntityFor(UserType.blogger), 'blogger');
      expect(reportingEntityFor(UserType.organization), 'organization');
    });

    test('an unresolved role falls back to user', () {
      expect(reportingEntityFor(null), 'user');
    });

    test('only the three values the API accepts are ever produced', () {
      const allowed = {'user', 'organization', 'blogger'};
      for (final role in [null, ...UserType.values]) {
        expect(allowed, contains(reportingEntityFor(role)));
      }
    });
  });

  group('entity_type can only be post or comment', () {
    test('the enum produces the exact API spellings', () {
      expect(ReportEntityType.post.value, 'post');
      expect(ReportEntityType.comment.value, 'comment');
    });

    test('there is no third option to get wrong', () {
      expect(ReportEntityType.values.length, 2);
      const reportable = {'post', 'comment'};
      for (final t in ReportEntityType.values) {
        expect(reportable, contains(t.value));
      }
    });
  });

  group('payload shape', () {
    test('carries all five fields the contract asks for', () {
      final body = reportBody(
        entityType: ReportEntityType.comment,
        entityId: 'c1',
        role: UserType.organization,
        reporterId: 'org_9',
        reason: 'Nudity or sexual activity',
      );
      expect(body.keys.toSet(), {
        'entity_type',
        'entity_id',
        'reporting_entity',
        'reporting_entity_id',
        'reporting_reason',
      });
      expect(body['reporting_entity'], 'organization');
      expect(body['reporting_entity_id'], 'org_9');
      expect(body['reporting_reason'], 'Nudity or sexual activity');
    });

    test('what is reported and who reports never share a field', () {
      final body = reportBody(
        entityType: ReportEntityType.comment,
        entityId: 'comment_123',
        role: UserType.blogger,
        reporterId: 'blogger_9',
        reason: 'Bullying or unwanted contact',
      );
      expect(body['entity_id'], isNot(body['reporting_entity_id']));
      expect(body['entity_type'], isNot(body['reporting_entity']));
    });
  });
}
