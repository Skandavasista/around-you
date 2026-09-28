import 'package:flutter_test/flutter_test.dart';

/// Mirrors the mapping in listenToMessages: createdAt is pinned the first time
/// a message id is seen, so it never changes when the server stamps it.
class Mapper {
  final Map<String, DateTime> pinned = {};

  ({String id, DateTime createdAt, String text}) map({
    required String id,
    required DateTime? serverTimestamp,
    required String text,
    required DateTime nowFallback,
  }) {
    final createdAt =
        pinned.putIfAbsent(id, () => serverTimestamp ?? nowFallback);
    return (id: id, createdAt: createdAt, text: text);
  }

  void newChat() => pinned.clear();
}

/// The old behaviour: whatever the snapshot said, every time.
({String id, DateTime createdAt, String text}) legacyMap({
  required String id,
  required DateTime? serverTimestamp,
  required String text,
  required DateTime nowFallback,
}) => (id: id, createdAt: serverTimestamp ?? nowFallback, text: text);

void main() {
  final sentAt = DateTime.utc(2026, 9, 27, 12, 0, 0);
  final serverAt = DateTime.utc(2026, 9, 27, 12, 0, 1); // ~1s later

  group('the reported flicker: bubble vanishes then returns', () {
    test('createdAt used to change when the server confirmed', () {
      final pending = legacyMap(
          id: 'm1', serverTimestamp: null, text: 'hi', nowFallback: sentAt);
      final confirmed = legacyMap(
          id: 'm1', serverTimestamp: serverAt, text: 'hi', nowFallback: sentAt);
      expect(pending == confirmed, isFalse); // different object -> list replaced
    });

    test('it is now identical across both snapshots', () {
      final m = Mapper();
      final pending = m.map(
          id: 'm1', serverTimestamp: null, text: 'hi', nowFallback: sentAt);
      final confirmed = m.map(
          id: 'm1', serverTimestamp: serverAt, text: 'hi', nowFallback: sentAt);
      expect(pending, confirmed);
      expect(confirmed.createdAt, sentAt); // the local send time, as shown
    });

    test('repeated metadata snapshots never change it', () {
      final m = Mapper();
      final first = m.map(
          id: 'm1', serverTimestamp: null, text: 'hi', nowFallback: sentAt);
      for (var i = 0; i < 5; i++) {
        expect(
          m.map(
              id: 'm1',
              serverTimestamp: serverAt.add(Duration(seconds: i)),
              text: 'hi',
              nowFallback: sentAt),
          first,
        );
      }
    });
  });

  group('history and other chats are unaffected', () {
    test('a message loaded with a server time keeps that time', () {
      final m = Mapper();
      final msg = m.map(
          id: 'old', serverTimestamp: serverAt, text: 'earlier',
          nowFallback: sentAt);
      expect(msg.createdAt, serverAt);
    });

    test('distinct messages keep distinct times', () {
      final m = Mapper();
      final a = m.map(
          id: 'a', serverTimestamp: null, text: 'one', nowFallback: sentAt);
      final b = m.map(
          id: 'b', serverTimestamp: null, text: 'two',
          nowFallback: sentAt.add(const Duration(seconds: 5)));
      expect(a.createdAt, isNot(b.createdAt));
    });

    test('opening another chat starts clean', () {
      final m = Mapper();
      m.map(id: 'm1', serverTimestamp: null, text: 'hi', nowFallback: sentAt);
      expect(m.pinned, isNotEmpty);
      m.newChat();
      expect(m.pinned, isEmpty);
    });
  });
}
