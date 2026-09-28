import 'package:around_you/pages/chat/model/chat_guard_model.dart';
import 'package:around_you/pages/chat/repository/chat_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('response parsing', () {
    test('allowed peer', () {
      final r = ChatGuardResult.fromJson({
        'other_entity_id': 'uid_1',
        'allowed': true,
        'reason': null,
      });
      expect(r.otherEntityId, 'uid_1');
      expect(r.allowed, isTrue);
      expect(r.reason, isNull);
    });

    test('S2/S6 blocked', () {
      final r = ChatGuardResult.fromJson({
        'other_entity_id': 'uid_2',
        'allowed': false,
        'reason': 'blocked',
      });
      expect(r.allowed, isFalse);
      expect(r.reason, ChatGuardReason.blocked);
      expect(r.denialMessage, "You can't message this account.");
    });

    test('S7/S8 deleted', () {
      final r = ChatGuardResult.fromJson({
        'other_entity_id': 'uid_3',
        'allowed': false,
        'reason': 'deleted',
      });
      expect(r.reason, ChatGuardReason.deleted);
      expect(r.denialMessage, 'This account is no longer available.');
    });

    test('S11 self', () {
      final r = ChatGuardResult.fromJson({
        'other_entity_id': 'me',
        'allowed': false,
        'reason': 'self',
      });
      expect(r.reason, ChatGuardReason.self);
    });

    test('a reason added after this build ships still denies', () {
      final r = ChatGuardResult.fromJson({
        'other_entity_id': 'uid_4',
        'allowed': false,
        'reason': 'suspended',
      });
      expect(r.allowed, isFalse);
      expect(r.reason, ChatGuardReason.unknown);
      expect(r.denialMessage, isNotEmpty);
    });

    test('a missing allowed field is not treated as permission', () {
      final r = ChatGuardResult.fromJson({'other_entity_id': 'uid_5'});
      expect(r.allowed, isFalse);
    });

    test('unchecked (network failure) allows, so an outage never bricks chat', () {
      const r = ChatGuardResult.unchecked('uid_6');
      expect(r.allowed, isTrue);
      expect(r.reason, isNull);
    });
  });

  group('request batching', () {
    List<String> ids(int n) => [for (var i = 0; i < n; i++) 'uid_$i'];

    test('S15 a full page of 10 is one request', () {
      final chunks = ChatRepository.chunkIds(ids(10));
      expect(chunks.length, 1);
      expect(chunks.first.length, 10);
    });

    test('S17 11 ids split rather than 422', () {
      final chunks = ChatRepository.chunkIds(ids(11));
      expect(chunks.length, 2);
      expect(chunks[0].length, 10);
      expect(chunks[1].length, 1);
    });

    test('S18 100 threads cost 10 requests, not 100', () {
      final chunks = ChatRepository.chunkIds(ids(100));
      expect(chunks.length, 10);
      expect(chunks.every((c) => c.length == 10), isTrue);
    });

    test('never exceeds the cap for any size', () {
      for (var n = 0; n <= 105; n++) {
        final chunks = ChatRepository.chunkIds(ids(n));
        expect(
          chunks.every((c) => c.isNotEmpty && c.length <= 10),
          isTrue,
          reason: 'n=$n produced an empty or oversized chunk',
        );
        expect(
          chunks.fold<int>(0, (sum, c) => sum + c.length),
          n,
          reason: 'n=$n lost or duplicated ids',
        );
      }
    });

    test('empty and duplicate ids are dropped', () {
      final chunks = ChatRepository.chunkIds(['a', '', 'b', 'a', '']);
      expect(chunks, [
        ['a', 'b'],
      ]);
    });

    test('no ids means no request', () {
      expect(ChatRepository.chunkIds([]), isEmpty);
      expect(ChatRepository.chunkIds(['', '']), isEmpty);
    });
  });

  // Mirrors refreshInboxChatGuards' accounting: only ids whose verdict has
  // gone stale are chunked into requests. The chats listener re-fires on every
  // message in every thread, so without the cache an active conversation would
  // replay the whole batch continuously.
  group('inbox request cost', () {
    late Set<String> cache;

    setUp(() => cache = {});

    int callsFor(List<String> ids) {
      final stale = ids.where((id) => !cache.contains(id)).toList();
      cache.addAll(stale);
      return ChatRepository.chunkIds(stale).length;
    }

    List<String> peers(String prefix, int n) => [
      for (var i = 0; i < n; i++) '$prefix$i',
    ];

    test('S18 100 peers cost 10 calls on first load, not 100', () {
      expect(callsFor(peers('uid_', 100)), 10);
    });

    test('repeat snapshots inside the cache window cost nothing', () {
      final hundred = peers('uid_', 100);
      expect(callsFor(hundred), 10);
      for (var snapshot = 0; snapshot < 20; snapshot++) {
        expect(callsFor(hundred), 0);
      }
    });

    test('a single new thread costs one call, not a full re-check', () {
      final hundred = peers('uid_', 100);
      callsFor(hundred);
      expect(callsFor([...hundred, 'uid_new']), 1);
    });

    test('99 allowed + 1 blocked is still 10 calls, never 1 per peer', () {
      // The verdict has no bearing on cost: the batch asks about everyone and
      // the blocked one comes back denied inside its chunk.
      expect(callsFor(peers('uid_', 100)), 10);
    });

    test('each tab pays only for its own peers, once', () {
      final users = peers('u', 60);
      final bloggers = peers('b', 25);
      final orgs = peers('o', 15);

      expect(callsFor(users), 6); // open inbox on Users
      expect(callsFor(bloggers), 3); // switch to Bloggers
      expect(callsFor(orgs), 2); // switch to Orgs
      expect(callsFor(users), 0); // back to Users — served from cache
    });
  });
}
