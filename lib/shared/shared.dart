import 'dart:io';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<void> sharePost({
  required String caption,
  required String appLink,
  required String? mediaUrl, // image or video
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
