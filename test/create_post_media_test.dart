import 'package:flutter_test/flutter_test.dart';

/// Mirrors the media rules in CreatePostCubit.pickMedia and the delete wiring
/// between create_post.dart and video_s.dart.
///
/// The real cubit cannot be constructed in a unit test — it holds a
/// `FirebaseFirestore.instance` field initializer — so the rules are restated
/// here. Keep them in step with create_post_cubit.dart.
const List<String> imageExtensions = ['jpg', 'jpeg', 'png', 'gif', 'webp'];
const List<String> videoExtensions = ['mp4', 'mov', 'avi', 'mkv'];

String? mediaTypeOf(String? extension) {
  if (extension == null) return null;
  if (imageExtensions.contains(extension)) return 'image';
  if (videoExtensions.contains(extension)) return 'video';
  return null;
}

class F {
  const F(this.name, this.ext, {this.sizeMb = 1, this.seconds = 10});
  final String name;
  final String? ext;
  final int sizeMb;
  final int seconds;
  @override
  String toString() => name;
}

/// The picker as it now stands.
class Picker {
  String? selectedType;
  final List<F> selected = [];
  final List<String> messages = [];

  /// One multi-select batch.
  void pick(List<F> batch) {
    final alreadySelected = selected.length;
    final newFiles = <F>[];

    for (final file in batch) {
      final mediaType = mediaTypeOf(file.ext) ?? selectedType;
      selectedType ??= mediaType;

      if (mediaType != selectedType) {
        messages.add('not both');
        continue;
      }

      if (mediaType == 'image') {
        if (file.sizeMb > 30) {
          messages.add('image 30MB');
        } else if (alreadySelected + newFiles.length < 5) {
          newFiles.add(file);
        } else {
          messages.add('max 5 images');
        }
      } else if (mediaType == 'video') {
        if (alreadySelected == 0 && newFiles.isEmpty) {
          if (file.sizeMb > 50) {
            messages.add('video 50MB');
          } else if (file.seconds > 60) {
            messages.add('video 1 minute');
          } else {
            newFiles.add(file);
          }
        } else {
          messages.add('only 1 video');
        }
      }
    }

    selected.addAll(newFiles);
    if (selected.isEmpty) selectedType = null;
  }

  bool get isMixed {
    final types = selected.map((f) => mediaTypeOf(f.ext)).toSet();
    return types.length > 1;
  }
}

/// The picker before the fix: the branch was chosen by `selectedType`, which is
/// set from the first file of the batch only.
class LegacyPicker {
  String? selectedType;
  final List<F> selected = [];

  void pick(List<F> batch) {
    final alreadySelected = selected.length;
    final newFiles = <F>[];

    for (final file in batch) {
      if (selectedType == null) {
        if (imageExtensions.contains(file.ext)) {
          selectedType = 'image';
        } else if (videoExtensions.contains(file.ext)) {
          selectedType = 'video';
        }
      }

      if (selectedType == 'image') {
        if (file.sizeMb > 30) {
          // rejected
        } else if (alreadySelected + newFiles.length < 5) {
          newFiles.add(file);
        }
      } else if (selectedType == 'video') {
        if (alreadySelected == 0 && newFiles.isEmpty) {
          if (file.sizeMb <= 50 && file.seconds <= 60) newFiles.add(file);
        }
      }
    }

    selected.addAll(newFiles);
    if (selected.isEmpty) selectedType = null;
  }

  bool get isMixed {
    final types = selected.map((f) => mediaTypeOf(f.ext)).toSet();
    return types.length > 1;
  }
}

/// video_s.dart drew its own delete and always passed 0.
int legacyVideoDeleteIndex(List<F> files, F target) => 0;

/// It is now given the carousel's index, the same one the image branch uses.
int videoDeleteIndex(List<F> files, F target) => files.indexOf(target);

void main() {
  group('bug 2: a video could be added alongside images', () {
    test('legacy accepted a mixed batch and mislabelled the video', () {
      final legacy = LegacyPicker();
      legacy.pick([const F('a.jpg', 'jpg'), const F('clip.mp4', 'mp4')]);

      expect(legacy.selected.map((f) => f.name), ['a.jpg', 'clip.mp4']);
      expect(legacy.isMixed, isTrue, reason: 'both types got in');
    });

    test('the video now has to be refused', () {
      final picker = Picker();
      picker.pick([const F('a.jpg', 'jpg'), const F('clip.mp4', 'mp4')]);

      expect(picker.selected.map((f) => f.name), ['a.jpg']);
      expect(picker.isMixed, isFalse);
      expect(picker.messages, contains('not both'));
    });

    test('a long video no longer sneaks past the duration check', () {
      // The sharp edge of the old bug: on the image branch a video was
      // measured only against the 30 MB image cap, so anything under that got
      // in without ever meeting the 1-minute limit. A 20 MB, 10-minute clip
      // was accepted; a 45 MB one happened to be caught by the image cap, so
      // size alone did not expose this.
      const long = F('long.mp4', 'mp4', sizeMb: 20, seconds: 600);

      final legacy = LegacyPicker();
      legacy.pick([const F('a.jpg', 'jpg'), long]);
      expect(
        legacy.selected,
        contains(long),
        reason: '10-minute video got in unchecked',
      );

      final picker = Picker();
      picker.pick([const F('a.jpg', 'jpg'), long]);
      expect(picker.selected, isNot(contains(long)));
      expect(picker.messages, contains('not both'));
    });

    test('order does not matter any more', () {
      final videoFirst =
          Picker()..pick([const F('clip.mp4', 'mp4'), const F('a.jpg', 'jpg')]);
      final imageFirst =
          Picker()..pick([const F('a.jpg', 'jpg'), const F('clip.mp4', 'mp4')]);

      expect(videoFirst.isMixed, isFalse);
      expect(imageFirst.isMixed, isFalse);
      expect(videoFirst.selected.single.name, 'clip.mp4');
      expect(imageFirst.selected.single.name, 'a.jpg');
    });

    test('no combination of picks can produce a mixed selection', () {
      final kinds = [
        const F('a.jpg', 'jpg'),
        const F('b.png', 'png'),
        const F('c.mp4', 'mp4'),
        const F('d.mov', 'mov'),
      ];
      for (final first in kinds) {
        for (final second in kinds) {
          for (final third in kinds) {
            final picker =
                Picker()
                  ..pick([first, second])
                  ..pick([third]);
            expect(
              picker.isMixed,
              isFalse,
              reason: '$first + $second then $third => ${picker.selected}',
            );
          }
        }
      }
    });
  });

  group('no regression for selections that were always legal', () {
    test('several images behave exactly as before', () {
      final batch = [
        const F('1.jpg', 'jpg'),
        const F('2.jpg', 'jpg'),
        const F('3.png', 'png'),
      ];
      final picker = Picker()..pick(batch);
      final legacy = LegacyPicker()..pick(batch);
      expect(picker.selected, legacy.selected);
      expect(picker.selectedType, 'image');
    });

    test('the 5-image cap is unchanged', () {
      final six = List.generate(6, (i) => F('$i.jpg', 'jpg'));
      final picker = Picker()..pick(six);
      final legacy = LegacyPicker()..pick(six);
      expect(picker.selected.length, 5);
      expect(picker.selected, legacy.selected);
      expect(picker.messages, contains('max 5 images'));
    });

    test('a lone video behaves exactly as before', () {
      final batch = [const F('clip.mp4', 'mp4')];
      final picker = Picker()..pick(batch);
      final legacy = LegacyPicker()..pick(batch);
      expect(picker.selected, legacy.selected);
      expect(picker.selectedType, 'video');
    });

    test('the one-video cap is unchanged', () {
      final picker =
          Picker()..pick([const F('a.mp4', 'mp4'), const F('b.mp4', 'mp4')]);
      expect(picker.selected.length, 1);
      expect(picker.messages, contains('only 1 video'));
    });

    test('adding images across two picks still accumulates', () {
      final picker =
          Picker()
            ..pick([const F('1.jpg', 'jpg')])
            ..pick([const F('2.jpg', 'jpg')]);
      expect(picker.selected.map((f) => f.name), ['1.jpg', '2.jpg']);
    });

    test('size and duration limits still reject', () {
      final picker = Picker()..pick([const F('huge.jpg', 'jpg', sizeMb: 31)]);
      expect(picker.selected, isEmpty);
      expect(picker.messages, contains('image 30MB'));

      final long = Picker()..pick([const F('long.mp4', 'mp4', seconds: 61)]);
      expect(long.selected, isEmpty);
      expect(long.messages, contains('video 1 minute'));
    });

    test('a fully rejected batch releases the type lock', () {
      // Otherwise the next picker stays restricted to the rejected type.
      final picker = Picker()..pick([const F('long.mp4', 'mp4', seconds: 61)]);
      expect(picker.selectedType, isNull);
      picker.pick([const F('a.jpg', 'jpg')]);
      expect(picker.selected.single.name, 'a.jpg');
    });

    test('a null extension falls back to the lock, not dropped', () {
      // Android hands back null extensions for some content URIs; the picker
      // already filtered by extension, so the lock is the right guess.
      final picker =
          Picker()
            ..pick([const F('1.jpg', 'jpg')])
            ..pick([const F('unknown', null)]);
      expect(picker.selected.map((f) => f.name), ['1.jpg', 'unknown']);
    });
  });

  group('bug 1: the video delete removed the wrong item', () {
    test('it deleted the first image instead of the video', () {
      final files = [
        const F('1.jpg', 'jpg'),
        const F('2.jpg', 'jpg'),
        const F('clip.mp4', 'mp4'),
      ];
      final video = files[2];

      expect(legacyVideoDeleteIndex(files, video), 0);
      expect(files[legacyVideoDeleteIndex(files, video)].name, '1.jpg');

      expect(videoDeleteIndex(files, video), 2);
      expect(files[videoDeleteIndex(files, video)].name, 'clip.mp4');
    });

    test('whatever is tapped is what goes, at any position', () {
      final files = [
        const F('1.jpg', 'jpg'),
        const F('2.jpg', 'jpg'),
        const F('3.jpg', 'jpg'),
        const F('clip.mp4', 'mp4'),
      ];
      for (final file in files) {
        expect(files[videoDeleteIndex(files, file)], same(file));
      }
    });

    test('a lone video is unaffected, which is why this went unnoticed', () {
      final files = [const F('clip.mp4', 'mp4')];
      expect(
        videoDeleteIndex(files, files.first),
        legacyVideoDeleteIndex(files, files.first),
      );
    });

    test('removing one item leaves the rest in order', () {
      final files = [
        const F('1.jpg', 'jpg'),
        const F('2.jpg', 'jpg'),
        const F('3.jpg', 'jpg'),
      ];
      final remaining =
          List<F>.of(files)..removeAt(videoDeleteIndex(files, files[1]));
      expect(remaining.map((f) => f.name), ['1.jpg', '3.jpg']);
    });
  });
}
