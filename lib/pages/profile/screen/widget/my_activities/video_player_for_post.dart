import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/video_s.dart';
import 'package:flutter/material.dart';

class VideoPlayerForPost extends StatelessWidget {
  final String url;
  const VideoPlayerForPost({super.key, required this.url});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Column(
        children: [
          MediaPreview(
            url: url,
            isLocal: false,
            height: 600.heightMultiplier,
            autoPlay: true,
          ),
        ],
      ),
    );
  }
}
