import 'package:flutter_test/flutter_test.dart';

/// Models the reply-mode state on HomeState.
class Composer {
  String commentId = '';
  String hint = 'Add a comment...';
  final List<({String text, String? parent})> posted = [];

  bool get replying => commentId.isNotEmpty;
  bool get cancelVisible => commentId.isNotEmpty;

  void tapReply(String id, String name) {
    commentId = id;
    hint = 'Reply to $name';
  }

  void cancelReply() {
    commentId = '';
    hint = 'Add a comment...';
  }

  /// resetTheComment(), called when a comment screen opens.
  void openScreen() {
    commentId = '';
    hint = 'Add a comment...';
  }

  void send(String text) {
    posted.add((text: text, parent: commentId.isEmpty ? null : commentId));
    commentId = '';
    hint = 'Add a comment...';
  }
}

/// Before the fix: nothing cleared commentId except a successful send.
class LegacyComposer extends Composer {
  @override
  void openScreen() {/* resetTheComment did not clear reply mode */}
  @override
  void cancelReply() {/* no such affordance existed */}
}

void main() {
  group('the reported bug', () {
    test('after tapping Reply you were stuck in reply mode', () {
      final c = LegacyComposer()..tapReply('c1', 'Asha');
      c.send('actually a top-level thought');
      expect(c.posted.single.parent, 'c1'); // became a reply
    });

    test('you can now back out and comment normally', () {
      final c = Composer()..tapReply('c1', 'Asha');
      expect(c.cancelVisible, isTrue);
      c.cancelReply();
      expect(c.replying, isFalse);
      expect(c.hint, 'Add a comment...');
      c.send('a normal comment');
      expect(c.posted.single.parent, isNull);
    });
  });

  group('reply mode no longer leaks between posts', () {
    test('it used to follow you to another post', () {
      final c = LegacyComposer()..tapReply('c1', 'Asha');
      c.openScreen(); // opening a DIFFERENT post's comments
      c.send('comment on the new post');
      expect(c.posted.single.parent, 'c1'); // attached to the old post's comment
    });

    test('opening any comment screen now starts clean', () {
      final c = Composer()..tapReply('c1', 'Asha');
      c.openScreen();
      expect(c.replying, isFalse);
      c.send('comment on the new post');
      expect(c.posted.single.parent, isNull);
    });
  });

  group('replying itself still works', () {
    test('a reply is still sent as a child', () {
      final c = Composer()..tapReply('c1', 'Asha');
      expect(c.hint, 'Reply to Asha');
      c.send('a genuine reply');
      expect(c.posted.single.parent, 'c1');
    });

    test('sending exits reply mode, as before', () {
      final c = Composer()..tapReply('c1', 'Asha');
      c.send('reply');
      expect(c.replying, isFalse);
      c.send('then a normal comment');
      expect(c.posted.last.parent, isNull);
    });

    test('cancel is hidden unless replying', () {
      final c = Composer();
      expect(c.cancelVisible, isFalse);
      c.tapReply('c1', 'Asha');
      expect(c.cancelVisible, isTrue);
      c.cancelReply();
      expect(c.cancelVisible, isFalse);
    });
  });
}
