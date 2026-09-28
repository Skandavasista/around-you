import 'package:flutter_test/flutter_test.dart';

/// Mirrors the duplicate-send guard in ChatCubit.sendMessage.
class Sender {
  String? _lastSentKey;
  DateTime? _lastSentAt;
  static const window = Duration(seconds: 2);

  final List<String> written = [];

  /// Returns true when the message was actually written.
  bool send(String chatId, String text, {required DateTime at, bool fails = false}) {
    final body = text.trim();
    if (body.isEmpty) return false;

    final key = '$chatId::$body';
    if (_lastSentKey == key &&
        _lastSentAt != null &&
        at.difference(_lastSentAt!) < window) {
      return false;
    }
    _lastSentKey = key;
    _lastSentAt = at;

    if (fails) {
      _lastSentKey = null; // retry must be possible
      return false;
    }
    written.add(body);
    return true;
  }
}

void main() {
  final t0 = DateTime(2026, 9, 27, 12, 0, 0);
  DateTime at(int ms) => t0.add(Duration(milliseconds: ms));

  group('the reported bug: two taps, two identical messages', () {
    test('a second tap during the permission check is swallowed', () {
      final s = Sender();
      expect(s.send('c1', 'hello', at: at(0)), isTrue);
      expect(s.send('c1', 'hello', at: at(120)), isFalse);
      expect(s.written, ['hello']);
    });

    test('a burst of taps still sends once', () {
      final s = Sender();
      for (var i = 0; i < 8; i++) {
        s.send('c1', 'hello', at: at(i * 60));
      }
      expect(s.written, ['hello']);
    });
  });

  group('genuine messages are never blocked', () {
    test('different text in quick succession all sends', () {
      final s = Sender();
      s.send('c1', 'one', at: at(0));
      s.send('c1', 'two', at: at(80));
      s.send('c1', 'three', at: at(160));
      expect(s.written, ['one', 'two', 'three']);
    });

    test('the same text again after the window sends', () {
      final s = Sender();
      s.send('c1', 'ok', at: at(0));
      s.send('c1', 'ok', at: at(2100));
      expect(s.written, ['ok', 'ok']);
    });

    test('same text to a different chat is not a duplicate', () {
      final s = Sender();
      s.send('c1', 'hi', at: at(0));
      s.send('c2', 'hi', at: at(50));
      expect(s.written, ['hi', 'hi']);
    });

    test('a failed send can be retried immediately', () {
      final s = Sender();
      expect(s.send('c1', 'hello', at: at(0), fails: true), isFalse);
      expect(s.send('c1', 'hello', at: at(100)), isTrue);
      expect(s.written, ['hello']);
    });
  });

  group('empty input', () {
    test('blank and whitespace never send', () {
      final s = Sender();
      expect(s.send('c1', '', at: at(0)), isFalse);
      expect(s.send('c1', '   ', at: at(10)), isFalse);
      expect(s.written, isEmpty);
    });

    test('text is trimmed before writing', () {
      final s = Sender();
      s.send('c1', '  hello  ', at: at(0));
      expect(s.written, ['hello']);
    });
  });
}
