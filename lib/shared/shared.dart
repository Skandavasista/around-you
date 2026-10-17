import 'dart:io';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// True while a share is already being prepared.
///
/// Module level rather than per-widget so every caller is covered, including
/// ones added later.
bool _sharing = false;

Future<void> sharePost({
  required String caption,
  required String appLink,
  required String? mediaUrl, // image or video
}) async {
  // Ignore a second tap while the first share is still being prepared.
  //
  // The media is downloaded before the sheet opens, so on a slow connection
  // there are seconds in which nothing has visibly happened — tap again and
  // you got a second download and a second share sheet.
  //
  // Released in a finally so a failed download, or a share that throws, cannot
  // leave sharing permanently dead.
  if (_sharing) return;
  _sharing = true;
  try {
    await _sharePost(caption: caption, appLink: appLink, mediaUrl: mediaUrl);
  } finally {
    _sharing = false;
  }
}

Future<void> _sharePost({
  required String caption,
  required String appLink,
  required String? mediaUrl,
}) async {
  final String textToShare = "$caption\n\nDownload the app:\n$appLink";

  XFile? mediaFile;

  // 1️⃣ Download media (image / video)
  if (mediaUrl != null && mediaUrl.isNotEmpty) {
    try {
      final uri = Uri.parse(mediaUrl);
      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final tempDir = await getTemporaryDirectory();

        final isVideo = _isVideoUrl(mediaUrl);
        final extension = isVideo ? 'mp4' : 'jpg';
        final mimeType = isVideo ? 'video/mp4' : 'image/jpeg';

        final filePath = '${tempDir.path}/shared_media.$extension';
        final file = File(filePath);

        await file.writeAsBytes(response.bodyBytes);

        mediaFile = XFile(file.path, mimeType: mimeType);
      }
    } catch (e) {
      print("Media download error: $e");
    }
  }

  // 2️⃣ Copy text to clipboard (important for Instagram)
  await Clipboard.setData(ClipboardData(text: textToShare));

  // 3️⃣ Share
  if (mediaFile != null) {
    await Share.shareXFiles([
      mediaFile,
    ], text: Platform.isAndroid ? null : textToShare);
  } else {
    await Share.share(textToShare);
  }
}

bool _isVideoUrl(String url) {
  final lowerUrl = url.toLowerCase();
  return lowerUrl.contains('.mp4') ||
      lowerUrl.contains('.mov') ||
      lowerUrl.contains('.avi') ||
      lowerUrl.contains('.mkv');
}
