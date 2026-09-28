import 'dart:io';
import 'dart:typed_data';

import 'package:around_you/utils/video_duration.dart';
import 'package:flutter_test/flutter_test.dart';

/// The cap enforced by CreatePostCubit at pick time.
const _maxVideoDuration = Duration(minutes: 1);

late Directory _tmp;

File _write(String name, List<int> bytes) =>
    File('${_tmp.path}/$name')..writeAsBytesSync(bytes);

List<int> _box(String type, List<int> payload, {bool large = false}) {
  final b = BytesBuilder();
  if (large) {
    b.add((ByteData(4)..setUint32(0, 1)).buffer.asUint8List());
    b.add(type.codeUnits);
    b.add(
      (ByteData(8)..setUint64(0, 16 + payload.length)).buffer.asUint8List(),
    );
  } else {
    b.add(
      (ByteData(4)..setUint32(0, 8 + payload.length)).buffer.asUint8List(),
    );
    b.add(type.codeUnits);
  }
  b.add(payload);
  return b.toBytes();
}

List<int> _mvhdV0(int timescale, int duration) {
  final d = ByteData(20);
  d.setUint8(0, 0); // version 0
  d.setUint32(12, timescale);
  d.setUint32(16, duration);
  return d.buffer.asUint8List();
}

List<int> _mvhdV1(int timescale, int duration) {
  final d = ByteData(32);
  d.setUint8(0, 1); // version 1
  // version+flags(4) creation(8) modification(8) timescale(4) duration(8)
  d.setUint32(20, timescale);
  d.setUint64(24, duration);
  return d.buffer.asUint8List();
}

List<int> _file(List<int> moovPayload, {bool large = false}) => [
  ..._box('ftyp', List.filled(16, 0)),
  ..._box('moov', moovPayload, large: large),
];

void main() {
  setUpAll(() => _tmp = Directory.systemTemp.createTempSync('vidtest'));
  tearDownAll(() => _tmp.deleteSync(recursive: true));

  group('parses duration', () {
    test('version 0 mvhd', () async {
      final f = _write('v0.mp4', _file(_box('mvhd', _mvhdV0(600, 18000))));
      expect(await readVideoDuration(f.path), const Duration(seconds: 30));
    });

    test('version 1 mvhd (64-bit)', () async {
      final f = _write('v1.mp4', _file(_box('mvhd', _mvhdV1(90000, 6930000))));
      expect(await readVideoDuration(f.path), const Duration(seconds: 77));
    });

    test('64-bit largesize box header', () async {
      final f = _write(
        'large.mp4',
        _file(_box('mvhd', _mvhdV1(90000, 6930000)), large: true),
      );
      expect(await readVideoDuration(f.path), const Duration(seconds: 77));
    });

    test('moov placed after mdat (recorder without faststart)', () async {
      final f = _write('tail.mp4', [
        ..._box('ftyp', List.filled(16, 0)),
        ..._box('mdat', List.filled(4096, 7)),
        ..._box('moov', _box('mvhd', _mvhdV0(600, 45000))),
      ]);
      expect(await readVideoDuration(f.path), const Duration(seconds: 75));
    });

    test('skips sibling boxes inside moov to reach mvhd', () async {
      final f = _write(
        'siblings.mp4',
        _file([
          ..._box('udta', List.filled(64, 1)),
          ..._box('mvhd', _mvhdV0(1000, 5000)),
        ]),
      );
      expect(await readVideoDuration(f.path), const Duration(seconds: 5));
    });
  });

  group('cap behaviour at the boundary', () {
    test('exactly 60s is allowed', () async {
      final f = _write('60.mp4', _file(_box('mvhd', _mvhdV0(600, 36000))));
      final d = await readVideoDuration(f.path);
      expect(d, const Duration(seconds: 60));
      expect(d! > _maxVideoDuration, isFalse);
    });

    test('just over 60s is rejected', () async {
      final f = _write('61.mp4', _file(_box('mvhd', _mvhdV0(600, 36600))));
      final d = await readVideoDuration(f.path);
      expect(d! > _maxVideoDuration, isTrue);
    });
  });

  // Every one of these must return null ("unknown"), because the caller treats
  // null as "let it through". A throw, a hang, or a bogus large value would
  // each break a flow that works today.
  group('degrades to unknown instead of failing', () {
    test('missing file', () async {
      expect(await readVideoDuration('${_tmp.path}/nope.mp4'), isNull);
    });

    test('empty file', () async {
      expect(await readVideoDuration(_write('empty.mp4', []).path), isNull);
    });

    test('truncated header', () async {
      final full = _file(_box('mvhd', _mvhdV0(600, 18000)));
      final f = _write('cut.mp4', full.sublist(0, 12));
      expect(await readVideoDuration(f.path), isNull);
    });

    test('non-ISO-BMFF bytes (avi/mkv stand-in)', () async {
      expect(
        await readVideoDuration(_write('junk.mp4', List.filled(5000, 0xAB)).path),
        isNull,
      );
    });

    test('no moov box', () async {
      final f = _write('nomoov.mp4', [
        ..._box('ftyp', List.filled(16, 0)),
        ..._box('mdat', List.filled(32, 0)),
      ]);
      expect(await readVideoDuration(f.path), isNull);
    });

    test('moov without mvhd', () async {
      final f = _write('nomvhd.mp4', _file(_box('trak', List.filled(8, 0))));
      expect(await readVideoDuration(f.path), isNull);
    });

    test('0xFFFFFFFF unknown-duration sentinel', () async {
      final f = _write(
        'sentinel.mp4',
        _file(_box('mvhd', _mvhdV0(600, 0xFFFFFFFF))),
      );
      expect(await readVideoDuration(f.path), isNull);
    });

    test('zero timescale does not divide by zero', () async {
      final f = _write('ts0.mp4', _file(_box('mvhd', _mvhdV0(0, 18000))));
      expect(await readVideoDuration(f.path), isNull);
    });

    test('absurd duration is treated as a misparse, not a rejection', () async {
      // 100 hours at timescale 1. Reporting this would wrongly block a video.
      final f = _write('absurd.mp4', _file(_box('mvhd', _mvhdV0(1, 360000))));
      expect(await readVideoDuration(f.path), isNull);
    });

    test('box size overrunning the file terminates', () async {
      final b = BytesBuilder()
        ..add((ByteData(4)..setUint32(0, 0xFFFFFF)).buffer.asUint8List())
        ..add('moov'.codeUnits)
        ..add(List.filled(20, 0));
      expect(
        await readVideoDuration(_write('overrun.mp4', b.toBytes()).path),
        isNull,
      );
    });

    test('box size smaller than its own header terminates', () async {
      final b = BytesBuilder()
        ..add((ByteData(4)..setUint32(0, 4)).buffer.asUint8List())
        ..add('moov'.codeUnits)
        ..add(List.filled(20, 0));
      expect(
        await readVideoDuration(_write('tiny.mp4', b.toBytes()).path),
        isNull,
      );
    });

    test('a directory path does not throw', () async {
      expect(await readVideoDuration(_tmp.path), isNull);
    });
  });
}
