import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

bool _sharing = false;

Future<void> sharePost({
  required String caption,
  required String appLink,
  required String? mediaUrl,
  List<String> mediaUrls = const [],
}) async {
  if (_sharing) return;
  _sharing = true;
  try {
    final textToShare = [
      if (caption.trim().isNotEmpty) caption.trim(),
      if (appLink.trim().isNotEmpty) 'Download the app:\n$appLink',
    ].join('\n\n');
    final urls = <String>{
      if (mediaUrl != null && mediaUrl.trim().isNotEmpty) mediaUrl.trim(),
      ...mediaUrls.map((url) => url.trim()).where((url) => url.isNotEmpty),
    };
    if (urls.isEmpty) {
      if (textToShare.isNotEmpty) await Share.share(textToShare);
      return;
    }
    final temp = await getTemporaryDirectory();
    final folder = await temp.createTemp('around_you_share_');
    final files = <XFile>[];
    final client = http.Client();
    try {
      for (final url in urls) {
        final uri = Uri.parse(url);
        final response = await client.get(uri).timeout(const Duration(seconds: 90));
        if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
          throw const HttpException('Unable to download post media');
        }
        final format = _mediaFormat(uri, response.headers['content-type']);
        final file = File('${folder.path}/media_${files.length + 1}.${format[0]}');
        await file.writeAsBytes(response.bodyBytes);
        files.add(XFile(file.path, mimeType: format[1]));
      }
    } catch (_) {
      await folder.delete(recursive: true);
      rethrow;
    } finally {
      client.close();
    }
    // Keep files available for the receiving app after the chooser closes.
    // Share media only so Android displays the native image preview.
    await Share.shareXFiles(files);
  } finally {
    _sharing = false;
  }
}

List<String> _mediaFormat(Uri uri, String? contentType) {
  const formats = <String, List<String>>{
    'jpg': ['jpg', 'image/jpeg'],
    'jpeg': ['jpg', 'image/jpeg'],
    'png': ['png', 'image/png'],
    'webp': ['webp', 'image/webp'],
    'gif': ['gif', 'image/gif'],
    'heic': ['heic', 'image/heic'],
    'heif': ['heif', 'image/heif'],
    'mp4': ['mp4', 'video/mp4'],
    'mov': ['mov', 'video/quicktime'],
    'avi': ['avi', 'video/x-msvideo'],
    'mkv': ['mkv', 'video/x-matroska'],
    'webm': ['webm', 'video/webm'],
  };
  final mime = contentType?.split(';').first.trim().toLowerCase();
  for (final format in formats.values) {
    if (format[1] == mime) return format;
  }
  final extension = uri.path.split('.').last.toLowerCase();
  if (formats.containsKey(extension)) return formats[extension]!;
  if (mime == 'image/jpg') return formats['jpg']!;
  // Do not label an unknown response (such as HTML) as a valid image.
  throw const FormatException('Unsupported shared media format');
}
