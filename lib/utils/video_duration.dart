import 'dart:io';
import 'dart:typed_data';

/// Reads a video's duration by parsing the ISO Base Media container header
/// (mp4 / mov / m4v) directly.
///
/// Deliberately does NOT use a native decoder. Reading duration via
/// VideoPlayer/VideoCompress crashed the app natively on some devices, and a
/// native crash can't be caught from Dart — so the duration check was removed
/// entirely and over-long videos were only caught server-side, where they
/// surfaced as a bogus "adult content" rejection.
///
/// This walks the box tree with plain file reads instead: moov > mvhd, then
/// duration / timescale. Anything unexpected (unsupported container such as
/// avi/mkv, truncated file, unreadable path) returns null, meaning "unknown" —
/// callers should let the file through and leave it to the backend rather than
/// blocking on a failed read.
const Duration _sanityCeiling = Duration(hours: 24);

Future<Duration?> readVideoDuration(String path) async {
  RandomAccessFile? raf;
  try {
    final file = File(path);
    if (!await file.exists()) return null;
    final length = await file.length();
    raf = await file.open();

    final moov = await _findBox(raf, 'moov', 0, length);
    if (moov == null) return null;

    final mvhd = await _findBox(raf, 'mvhd', moov.contentStart, moov.end);
    if (mvhd == null) return null;

    return await _readMvhdDuration(raf, mvhd);
  } catch (_) {
    return null;
  } finally {
    try {
      await raf?.close();
    } catch (_) {
      // Closing a handle that never opened cleanly is not worth surfacing.
    }
  }
}

class _Box {
  const _Box({required this.contentStart, required this.end});

  /// First byte of the box payload (i.e. past its header).
  final int contentStart;

  /// One past the last byte of the box.
  final int end;
}

/// Scans the sibling boxes in [start, end) for [type], without recursing.
Future<_Box?> _findBox(
  RandomAccessFile raf,
  String type,
  int start,
  int end,
) async {
  var pos = start;
  // Each box is [4-byte size][4-byte type], so anything shorter is a trailer.
  while (pos + 8 <= end) {
    await raf.setPosition(pos);
    final header = await raf.read(8);
    if (header.length < 8) return null;

    final view = ByteData.sublistView(header);
    var size = view.getUint32(0);
    final boxType = String.fromCharCodes(header.sublist(4, 8));
    var contentStart = pos + 8;

    if (size == 1) {
      // 64-bit "largesize" lives in the 8 bytes after the header.
      final large = await raf.read(8);
      if (large.length < 8) return null;
      size = ByteData.sublistView(large).getUint64(0);
      contentStart = pos + 16;
    } else if (size == 0) {
      // A size of 0 means the box runs to the end of the enclosing range.
      size = end - pos;
    }

    // A size that can't hold its own header, or that overruns the parent,
    // means the file is malformed — stop rather than looping or reading wild.
    if (size < contentStart - pos) return null;
    final boxEnd = pos + size;
    if (boxEnd > end) return null;

    if (boxType == type) {
      return _Box(contentStart: contentStart, end: boxEnd);
    }
    pos = boxEnd;
  }
  return null;
}

Future<Duration?> _readMvhdDuration(RandomAccessFile raf, _Box mvhd) async {
  await raf.setPosition(mvhd.contentStart);
  // version (1 byte) + flags (3 bytes), then the times. v0 uses 32-bit
  // creation/modification/duration, v1 uses 64-bit for all but timescale.
  final head = await raf.read(4);
  if (head.length < 4) return null;
  final version = head[0];

  final int timescale;
  final int duration;
  if (version == 1) {
    final body = await raf.read(28); // 8 + 8 + 4 + 8
    if (body.length < 28) return null;
    final view = ByteData.sublistView(body);
    timescale = view.getUint32(16);
    duration = view.getUint64(20);
  } else {
    final body = await raf.read(16); // 4 + 4 + 4 + 4
    if (body.length < 16) return null;
    final view = ByteData.sublistView(body);
    timescale = view.getUint32(8);
    duration = view.getUint32(12);
  }

  if (timescale <= 0 || duration <= 0) return null;
  // 0xFFFFFFFF is the "unknown duration" sentinel for v0 headers.
  if (version != 1 && duration == 0xFFFFFFFF) return null;

  final seconds = duration / timescale;
  // A value this large means we misread the header, not that someone picked a
  // day-long clip. Report it as unknown so the caller lets the file through
  // and the backend decides — a bad parse must never reject a valid video.
  if (seconds > _sanityCeiling.inSeconds) return null;

  return Duration(microseconds: duration * 1000000 ~/ timescale);
}
