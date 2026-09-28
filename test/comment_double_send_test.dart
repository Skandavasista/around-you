import 'package:flutter_test/flutter_test.dart';

enum Status { int, loading, success, failed }

/// Models the send path, including the window the first fix missed.
///
/// A tap goes through the UI (button painted from the LAST rendered state,
/// which lags the cubit by a frame) and then the cubit's own checks.
class Composer {
  Status status = Status.int;
  String text = '';
  bool showSendButton = false;

  /// What the UI last painted. BlocBuilder rebuilds a frame behind the cubit,
  /// so a tap can be dispatched against a stale button.
  Status paintedStatus = Status.int;
  bool paintedShowSendButton = false;

  final List<String> posted = [];

  void type(String value) {
    text = value;
    showSendButton = value.isNotEmpty;
    repaint();
  }

  void repaint() {
    paintedStatus = status;
    paintedShowSendButton = showSendButton;
  }

  /// A tap only reaches the cubit if the painted button is there and enabled.
  bool tap() {
    if (!paintedShowSendButton) return false;
    if (paintedStatus == Status.loading) return false;
    return _send();
  }

  /// Mirrors postComment / postOrgsComment / postBloggerComment.
  bool _send() {
    final commentText = text.trim();
    if (commentText.isEmpty) return false; // nothing left to send
    if (status == Status.loading) return false; // in flight
    text = ''; // cleared before any await
    status = Status.loading;
    showSendButton = false;
    posted.add(commentText);
    return true;
  }

  /// The request returns. The UI has NOT repainted yet — this is the window.
  void requestSucceeds() => status = Status.success;

  void requestFails() {
    text = posted.last; // restored
    status = Status.failed;
    showSendButton = true;
  }
}

/// The first attempt at a fix: an in-flight guard only, with the text left in
/// the controller until the reload landed.
class GuardOnlyComposer {
  Status status = Status.int;
  String text = '';
  bool showSendButton = false;
  Status paintedStatus = Status.int;
  bool paintedShowSendButton = false;
  final List<String> posted = [];

  void type(String value) {
    text = value;
    showSendButton = value.isNotEmpty;
    repaint();
  }

  void repaint() {
    paintedStatus = status;
    paintedShowSendButton = showSendButton;
  }

  bool tap() {
    if (!paintedShowSendButton) return false;
    if (paintedStatus == Status.loading) return false;
    if (status == Status.loading) return false;
    status = Status.loading;
    posted.add(text.trim()); // text stays in the controller
    return true;
  }

  void requestSucceeds() {
    status = Status.success;
    showSendButton = false; // not painted yet
  }
}

void main() {
  group('the window the in-flight guard missed', () {
    test('guard-only still double-posted after the request returned', () {
      final c = GuardOnlyComposer()..type('hello');
      expect(c.tap(), isTrue);
      c.requestSucceeds(); // status is success, UI has not repainted
      expect(c.tap(), isTrue); // passes the guard, text still there
      expect(c.posted, ['hello', 'hello']);
    });

    test('clearing the text up front closes it', () {
      final c = Composer()..type('hello');
      expect(c.tap(), isTrue);
      c.requestSucceeds(); // same window
      expect(c.tap(), isFalse); // nothing left to send
      expect(c.posted, ['hello']);
    });

    test('continuous clicking through the whole lifecycle posts once', () {
      final c = Composer()..type('hello');
      var accepted = 0;
      for (var i = 0; i < 20; i++) {
        if (c.tap()) accepted++;
        if (i == 3) c.requestSucceeds(); // completes mid-spam
        if (i == 6) c.repaint(); // UI catches up later
      }
      expect(accepted, 1);
      expect(c.posted, ['hello']);
    });

    test('a tap while in flight is still rejected', () {
      final c = Composer()..type('hello');
      expect(c.tap(), isTrue);
      expect(c.tap(), isFalse);
      expect(c.posted.length, 1);
    });

    test('an empty composer never posts', () {
      final c = Composer()..type('');
      expect(c.tap(), isFalse);
      final blank = Composer()..type('   ');
      blank.paintedShowSendButton = true;
      expect(blank.tap(), isFalse);
      expect(blank.posted, isEmpty);
    });
  });

  group('normal use still works', () {
    test('two different comments both send', () {
      final c = Composer()..type('first');
      expect(c.tap(), isTrue);
      c.requestSucceeds();
      c.repaint();

      c.type('second');
      expect(c.tap(), isTrue);
      expect(c.posted, ['first', 'second']);
    });

    test('the same text can be sent again deliberately', () {
      final c = Composer()..type('hi');
      expect(c.tap(), isTrue);
      c.requestSucceeds();
      c.repaint();

      c.type('hi'); // typed again on purpose
      expect(c.tap(), isTrue);
      expect(c.posted, ['hi', 'hi']);
    });

    test('a failed send restores the text and can be retried', () {
      final c = Composer()..type('hello');
      expect(c.tap(), isTrue);
      c.requestFails();
      expect(c.text, 'hello'); // not lost
      expect(c.showSendButton, isTrue);
      c.repaint();
      expect(c.tap(), isTrue);
      expect(c.posted, ['hello', 'hello']); // deliberate retry
    });

    test('the guard never strands the composer', () {
      final c = Composer();
      for (var i = 0; i < 5; i++) {
        c.type('msg $i');
        expect(c.tap(), isTrue, reason: 'send $i blocked');
        c.requestSucceeds();
        c.repaint();
      }
      expect(c.posted.length, 5);
    });
  });
}
