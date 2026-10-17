import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Pins the decode cap added to ImageLoader.cachedNetworkImage.
///
/// The cap only ever narrows how large an image is decoded; it must never
/// change which image is shown, how it is laid out, or throw on the sizes the
/// app actually passes.
void main() {
  late double ratio;

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    final views = WidgetsBinding.instance.platformDispatcher.views;
    ratio = views.isEmpty ? 3.0 : views.first.devicePixelRatio;
  });

  group('sizes the app passes today', () {
    test('a known slot is capped at its pixel size', () {
      // The 44pt avatar in the chat app bar.
      expect(ImageLoader.decodeCapForTest(44), (44 * ratio).ceil());
    });

    test('the cap never decodes smaller than the slot', () {
      for (final size in [1.0, 44.0, 80.0, 250.0, 370.0, 620.0]) {
        final cap = ImageLoader.decodeCapForTest(size)!;
        expect(
          cap,
          greaterThanOrEqualTo(size.ceil()),
          reason: '$size would have been softened',
        );
      }
    });

    test('fractional ratios round up, never down', () {
      // A 1.5x or 2.75x screen must not get a blurrier image than it would
      // have had without the cap.
      final cap = ImageLoader.decodeCapForTest(37)!;
      expect(cap, greaterThanOrEqualTo((37 * ratio).floor()));
      expect(cap, (37 * ratio).ceil());
    });
  });

  group('falls back to the old behaviour when the slot is unknown', () {
    test('null size is not capped', () {
      expect(ImageLoader.decodeCapForTest(null), isNull);
    });

    test('an unbounded width is not capped and does not throw', () {
      // MediaPreview and the feed pass width: double.infinity. Multiplying
      // that and calling .ceil() would throw, so this is the case that would
      // have crashed the feed rather than merely slowed it.
      expect(ImageLoader.decodeCapForTest(double.infinity), isNull);
      expect(ImageLoader.decodeCapForTest(double.negativeInfinity), isNull);
    });

    test('NaN is not capped and does not throw', () {
      expect(ImageLoader.decodeCapForTest(double.nan), isNull);
    });

    test('zero and negative sizes are not capped', () {
      expect(ImageLoader.decodeCapForTest(0), isNull);
      expect(ImageLoader.decodeCapForTest(-10), isNull);
    });
  });

  test('the cap is a positive integer wherever it applies', () {
    for (final size in [0.1, 1.0, 44.0, 1000.0]) {
      final cap = ImageLoader.decodeCapForTest(size);
      if (cap != null) {
        expect(cap, greaterThan(0), reason: '$size produced $cap');
      }
    }
  });
}
