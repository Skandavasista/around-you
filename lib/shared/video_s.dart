import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:http/http.dart' as http;
import 'package:visibility_detector/visibility_detector.dart';

class MediaPreviewController {
  final Function play;
  final Function pause;

  MediaPreviewController({required this.play, required this.pause});
}

/// Coordinates feed video playback so only ONE video plays at a time —
/// Instagram-style: the video most centered/visible in the viewport plays,
/// everything else pauses.
///
/// Smoothness is achieved with two techniques:
///   1. **Debounce** — visibility events fire in bursts while scrolling, so we
///      coalesce them and only act once the scroll settles for a moment. This
///      stops the rapid play/pause flicker.
///   2. **Hysteresis** — a video must be quite visible to *start* playing
///      ([_playThreshold]) but only stops once it drops well below that
///      ([_keepThreshold]). A challenger must also be clearly more visible than
///      the current video ([_switchMargin]) before it can steal playback. This
///      stops two half-visible videos from fighting over "active".
class _PlaybackManager {
  _PlaybackManager._();
  static final _PlaybackManager instance = _PlaybackManager._();

  final Map<_MediaPreviewState, double> _visibility = {};
  _MediaPreviewState? _active;
  Timer? _debounce;

  /// Must be at least this visible to BECOME the active/playing video.
  static const double _playThreshold = 0.7;

  /// The active video keeps playing until it drops below this.
  static const double _keepThreshold = 0.4;

  /// A different video must beat the active one by this margin to take over.
  static const double _switchMargin = 0.15;

  /// How long the scroll must settle before we (re)decide playback.
  static const Duration _settleDelay = Duration(milliseconds: 140);

  void register(_MediaPreviewState s) {
    _visibility.putIfAbsent(s, () => 0.0);
  }

  void unregister(_MediaPreviewState s) {
    _visibility.remove(s);
    if (_active == s) _active = null;
    _scheduleReevaluate();
  }

  /// Report visibility for a player and (debounced) pick the winner.
  void updateVisibility(_MediaPreviewState s, double fraction) {
    if (!_visibility.containsKey(s)) return;
    _visibility[s] = fraction;
    _scheduleReevaluate();
  }

  /// External request (e.g. an outer VisibilityDetector) — treat this player as
  /// fully visible and decide immediately.
  void requestPlay(_MediaPreviewState s) {
    _visibility[s] = 1.0;
    _reevaluate();
  }

  void requestPause(_MediaPreviewState s) {
    _visibility[s] = 0.0;
    if (_active == s) {
      s.pauseInternal();
      _active = null;
    }
    _scheduleReevaluate();
  }

  void _scheduleReevaluate() {
    _debounce?.cancel();
    _debounce = Timer(_settleDelay, _reevaluate);
  }

  void _reevaluate() {
    _debounce?.cancel();

    // Find the most-visible player overall.
    _MediaPreviewState? top;
    double topFraction = 0.0;
    _visibility.forEach((player, frac) {
      if (frac > topFraction) {
        top = player;
        topFraction = frac;
      }
    });

    final active = _active;
    final double activeFraction =
        active == null ? 0.0 : (_visibility[active] ?? 0.0);

    // Case 1: an active video is still visible enough — be sticky.
    if (active != null && activeFraction >= _keepThreshold) {
      final bool challengerWins =
          top != null &&
          top != active &&
          topFraction >= _playThreshold &&
          (topFraction - activeFraction) >= _switchMargin;

      if (!challengerWins) {
        active.playInternal();
        return;
      }
      // Hand over to the clearly-more-visible challenger.
      active.pauseInternal();
      _active = top;
      top!.playInternal();
      return;
    }

    // Case 2: no sticky active — start the top video only if it's visible
    // enough, otherwise pause whatever was playing.
    active?.pauseInternal();
    if (top != null && topFraction >= _playThreshold) {
      _active = top;
      top!.playInternal();
    } else {
      _active = null;
    }
  }
}

class MediaPreview extends StatefulWidget {
  final String url;
  final double? width;
  final double? height;
  final bool isLocal;
  final bool? showController;
  final bool? navigateToVideoPlayer;
  final double? bottom;
  final double? top;
  final double? right;
  final double? left;
  final bool autoPlay;
  final Function(MediaPreviewController)? onControllerReady;

  /// When set, a badge is shown at top-right on the media (image or video).
  final String? topRightBadgeLabel;

  /// When set, a delete button is drawn at top-right of a local video and this
  /// is called on tap.
  ///
  /// The caller supplies the action because only it knows which item this
  /// preview is. This used to be `removeImage(0)` hardcoded here, which
  /// deleted whatever happened to be first in the selection rather than the
  /// video the button belonged to.
  final VoidCallback? onDelete;

  const MediaPreview({
    Key? key,
    required this.url,
    this.isLocal = false,
    this.height,
    this.width,
    this.showController,
    this.navigateToVideoPlayer,
    this.bottom,
    this.left,
    this.right,
    this.top,
    required this.autoPlay,
    this.onControllerReady,
    this.topRightBadgeLabel,
    this.onDelete,
  }) : super(key: key);

  @override
  State<MediaPreview> createState() => _MediaPreviewState();
}

class _MediaPreviewState extends State<MediaPreview>
    with AutomaticKeepAliveClientMixin {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _isVideo = false;
  bool _typeResolved = false;
  bool _initializing = false;
  bool _initFailed = false;
  int _initAttempts = 0;
  double _lastVisibleFraction = 0.0;
  static const int _maxInitAttempts = 2;

  /// Visibility threshold at which we lazily create the decoder.
  static const double _initVisibility = 0.25;

  // Feed playback controls overlay.
  bool _controlsVisible = true;
  bool _muted = false;
  Timer? _controlsHideTimer;

  @override
  bool get wantKeepAlive => false; // don’t keep alive between screens

  @override
  void initState() {
    super.initState();
    _resolveType();
  }

  /// Cheaply decide whether this URL is a video. Does NOT create a decoder —
  /// the [VideoPlayerController] is only built lazily once the widget becomes
  /// visible (see [_ensureVideoInitialized]). This is critical on devices with
  /// a low hardware-codec limit (e.g. some Xiaomi/Redmi phones) where eagerly
  /// initializing every off-screen feed video throws MediaCodecVideoRenderer
  /// errors and leaves videos playing audio only.
  Future<void> _resolveType() async {
    final url = widget.url.toLowerCase();

    if (url.contains(".mp4") || url.contains(".mov") || url.contains(".mkv")) {
      _isVideo = true;
    } else if (url.contains(".jpg") ||
        url.contains(".jpeg") ||
        url.contains(".png") ||
        url.contains(".gif") ||
        url.contains(".webp")) {
      _isVideo = false;
    } else {
      try {
        final response = await http.head(Uri.parse(widget.url));
        final contentType = response.headers["content-type"] ?? "";
        _isVideo = contentType.startsWith("video");
      } catch (_) {
        _isVideo = false;
      }
    }

    if (_isVideo) {
      _PlaybackManager.instance.register(this);
      if (widget.onControllerReady != null) {
        widget.onControllerReady!(
          MediaPreviewController(
            play: () => _PlaybackManager.instance.requestPlay(this),
            pause: () => _PlaybackManager.instance.requestPause(this),
          ),
        );
      }
    }

    if (mounted) setState(() => _typeResolved = true);
  }

  /// Lazily create + initialize the video controller. Safe to call repeatedly.
  Future<void> _ensureVideoInitialized() async {
    if (!_isVideo) return;
    if (_videoController != null) return; // already (being) initialized
    if (_initializing) return;
    if (_initFailed && _initAttempts >= _maxInitAttempts) return;

    _initializing = true;
    _initAttempts++;

    final controller =
        widget.isLocal
            ? VideoPlayerController.file(File(widget.url))
            : VideoPlayerController.networkUrl(
              Uri.parse(widget.url),
              videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
            );
    _videoController = controller;

    try {
      await controller.initialize();
    } catch (e) {
      debugPrint("⚠️ Video init failed for ${widget.url}: $e");
      await controller.dispose();
      if (_videoController == controller) _videoController = null;
      _initializing = false;
      if (mounted) {
        setState(() => _initFailed = true);
      }
      return;
    }

    if (!mounted) {
      await controller.dispose();
      if (_videoController == controller) _videoController = null;
      _initializing = false;
      return;
    }

    // Re-apply the mute state to the NEW controller.
    //
    // Scrolling a video out of view calls _disposeController() to free the
    // hardware decoder, but this State (and so `_muted`) survives. Scrolling
    // back builds a fresh VideoPlayerController, which starts at full volume —
    // so the button kept showing "muted" from `_muted` while the new decoder
    // happily played sound. The flag is the source of truth; every controller
    // has to be told about it.
    await controller.setVolume(_muted ? 0.0 : 1.0);

    controller.addListener(_onVideoControllerUpdate);

    // Feed posts use a plain VideoPlayer (more reliable on Android GPUs).
    // Chewie is only created when controls are needed (create post, etc.).
    final bool showControls = widget.showController ?? true;
    if (showControls) {
      _chewieController = ChewieController(
        videoPlayerController: controller,
        autoPlay: false,
        showControls: true,
        looping: false,
        allowMuting: true,
        allowPlaybackSpeedChanging: true,
        aspectRatio:
            controller.value.aspectRatio > 0
                ? controller.value.aspectRatio
                : 16 / 9,
      );
    }

    _initializing = false;
    _initFailed = false;
    if (mounted) {
      setState(() {});
      // Let the manager re-decide now that this player can actually play,
      // using the real current visibility.
      _PlaybackManager.instance.updateVisibility(this, _lastVisibleFraction);
    }
  }

  /// Free the hardware decoder when the video scrolls fully out of view so we
  /// don't exhaust the device's concurrent-codec limit.
  void _disposeController() {
    if (_videoController == null) return;
    _videoController?.removeListener(_onVideoControllerUpdate);
    _chewieController?.dispose();
    _chewieController = null;
    _videoController?.dispose();
    _videoController = null;
    _initializing = false;
    if (mounted) setState(() {});
  }

  void _onVideoControllerUpdate() {
    if (mounted) setState(() {});
  }

  /// Called by [_PlaybackManager] — actually starts playback on this player.
  void playInternal() {
    if (!_isVideo) return;
    final vc = _videoController;
    if (vc == null || !vc.value.isInitialized) return;
    if (vc.value.isPlaying) return;
    vc.play();
    _showControlsOverlay(autoHide: true);
    if (mounted) setState(() {});
  }

  /// Called by [_PlaybackManager] — pauses playback on this player.
  void pauseInternal() {
    if (!_isVideo) return;
    final vc = _videoController;
    if (vc == null || !vc.value.isInitialized) return;
    if (!vc.value.isPlaying) return;
    vc.pause();
    if (mounted) setState(() {});
  }

  void _onVisibilityChanged(double visibleFraction) {
    _lastVisibleFraction = visibleFraction;
    if (_isVideo) {
      if (visibleFraction >= _initVisibility) {
        _ensureVideoInitialized();
      } else if (visibleFraction <= 0.0) {
        // Fully off-screen: release the decoder. It re-initializes when the
        // post scrolls back into view.
        _disposeController();
      }
    }
    _PlaybackManager.instance.updateVisibility(this, visibleFraction);
  }

  Widget _buildFeedVideoPlayer() {
    final vc = _videoController!;
    final size = vc.value.size;
    final double aspectRatio =
        vc.value.aspectRatio > 0 ? vc.value.aspectRatio : 16 / 9;

    // Plain VideoPlayer + FittedBox is more reliable than Chewie on some
    // Android devices where the texture renders black but audio still plays.
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(
          color: Colors.black,
          child: Center(
            child: size.width > 0 && size.height > 0
                ? FittedBox(
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  child: SizedBox(
                    width: size.width,
                    height: size.height,
                    child: VideoPlayer(vc),
                  ),
                )
                : AspectRatio(
                  aspectRatio: aspectRatio,
                  child: VideoPlayer(vc),
                ),
          ),
        ),
        _buildFeedControls(vc),
      ],
    );
  }

  /// Lightweight feed playback controls: center play/pause + bottom scrub bar,
  /// time and mute. Auto-hides while playing; tap the video to toggle.
  Widget _buildFeedControls(VideoPlayerController vc) {
    final bool isPlaying = vc.value.isPlaying;
    return AnimatedOpacity(
      opacity: _controlsVisible ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 200),
      child: IgnorePointer(
        ignoring: !_controlsVisible,
        child: Stack(
          children: [
            // Center play / pause.
            Center(
              child: GestureDetector(
                onTap: _togglePlayPause,
                child: Container(
                  padding: EdgeInsets.all(8.widthMultiplier),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black.withValues(alpha: 0.45),
                  ),
                  child: Icon(
                    isPlaying ? Icons.pause : Icons.play_arrow,
                    color: Colors.white,
                    size: 32.imageSizeMultiplier,
                  ),
                ),
              ),
            ),
            // Bottom bar: scrubber + time + mute.
            Positioned(
              left: 8.widthMultiplier,
              right: 8.widthMultiplier,
              bottom: 8.heightMultiplier,
              child: Row(
                children: [
                  Text(
                    _formatDuration(vc.value.position),
                    style: CustomTextStyle.body4R(color: Colors.white).copyWith(
                      fontSize: 10.textMultiplier,
                    ),
                  ),
                  8.toHorizontalSizedBox,
                  Expanded(
                    child: VideoProgressIndicator(
                      vc,
                      allowScrubbing: true,
                      padding: EdgeInsets.symmetric(vertical: 6.heightMultiplier),
                      colors: VideoProgressColors(
                        playedColor: AppColors.primary01,
                        bufferedColor: Colors.white54,
                        backgroundColor: Colors.white24,
                      ),
                    ),
                  ),
                  8.toHorizontalSizedBox,
                  Text(
                    _formatDuration(vc.value.duration),
                    style: CustomTextStyle.body4R(color: Colors.white).copyWith(
                      fontSize: 10.textMultiplier,
                    ),
                  ),
                  8.toHorizontalSizedBox,
                  GestureDetector(
                    onTap: _toggleMute,
                    child: Icon(
                      _muted ? Icons.volume_off : Icons.volume_up,
                      color: Colors.white,
                      size: 18.imageSizeMultiplier,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _togglePlayPause() {
    final vc = _videoController;
    if (vc == null || !vc.value.isInitialized) return;
    if (vc.value.isPlaying) {
      vc.pause();
      _showControlsOverlay(autoHide: false);
    } else {
      vc.play();
      _showControlsOverlay(autoHide: true);
    }
    if (mounted) setState(() {});
  }

  void _toggleMute() {
    final vc = _videoController;
    if (vc == null) return;
    _muted = !_muted;
    vc.setVolume(_muted ? 0.0 : 1.0);
    _showControlsOverlay(autoHide: true);
    if (mounted) setState(() {});
  }

  /// Show the controls overlay; optionally auto-hide after a few seconds.
  void _showControlsOverlay({required bool autoHide}) {
    _controlsHideTimer?.cancel();
    if (mounted) setState(() => _controlsVisible = true);
    if (autoHide) {
      _controlsHideTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() => _controlsVisible = false);
      });
    }
  }

  @override
  void dispose() {
    _controlsHideTimer?.cancel();
    _PlaybackManager.instance.unregister(this);
    _videoController?.removeListener(_onVideoControllerUpdate);
    _chewieController?.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  /// Placeholder shown while the decoder is (re)initializing or after it failed.
  Widget _buildVideoPlaceholder() {
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child:
            _initFailed
                ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.play_circle_outline,
                      color: AppColors.neutral09,
                      size: 48.imageSizeMultiplier,
                    ),
                    8.toVerticalSizedBox,
                    Text(
                      'Tap to play',
                      style: CustomTextStyle.body3R(color: AppColors.neutral09),
                    ),
                  ],
                )
                : const CircularProgressIndicator(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    if (!_typeResolved) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_isVideo) {
      final bool showControls = widget.showController ?? true;
      final bool isReady =
          _videoController != null && _videoController!.value.isInitialized;

      final Widget videoSurface =
          isReady
              ? (showControls && _chewieController != null
                  ? Chewie(controller: _chewieController!)
                  : _buildFeedVideoPlayer())
              : _buildVideoPlaceholder();

      return VisibilityDetector(
        key: Key('mp_video_${widget.url}_${identityHashCode(this)}'),
        onVisibilityChanged: (info) {
          _onVisibilityChanged(info.visibleFraction);
        },
        child: GestureDetector(
          onTap: () {
            // Retry a failed decoder on tap, otherwise open full-screen player.
            if (_initFailed) {
              setState(() {
                _initFailed = false;
                _initAttempts = 0;
              });
              _ensureVideoInitialized();
              return;
            }
            if (widget.navigateToVideoPlayer ?? false) {
              AppRoutes.appRouter.push(Routes.videoPlayer, extra: widget.url);
              return;
            }
            // Feed video (no Chewie): toggle the lightweight controls overlay.
            if (isReady && !showControls) {
              if (_controlsVisible) {
                _controlsHideTimer?.cancel();
                setState(() => _controlsVisible = false);
              } else {
                _showControlsOverlay(
                  autoHide: _videoController?.value.isPlaying ?? false,
                );
              }
            }
          },
          child: SizedBox(
            width: widget.width ?? double.infinity,
            height: widget.height ?? 400.heightMultiplier,
            child: Stack(
              fit: StackFit.expand,
              children: [
                videoSurface,
              // Was `widget.isLocal`, with a hardcoded removeImage(0) inside.
              // Only the create-post video preview ever passed isLocal: true,
              // so gating on the callback shows the button in exactly the same
              // place — but deleting the right item, and without this shared
              // widget having to know about CreatePostCubit at all.
              if (widget.onDelete != null)
                Positioned(
                  right: 12.widthMultiplier,
                  top: 10.widthMultiplier,
                  child: GestureDetector(
                    onTap: widget.onDelete,
                    child: Container(
                      padding: EdgeInsets.all(2.widthMultiplier),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.neutral01,
                      ),
                      child: Icon(Icons.delete, color: AppColors.neutral09),
                    ),
                  ),
                ),
              if (widget.topRightBadgeLabel != null &&
                  widget.topRightBadgeLabel!.isNotEmpty)
                Positioned(
                  top: 10.widthMultiplier,
                  right: 10.widthMultiplier,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.widthMultiplier,
                      vertical: 4.heightMultiplier,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.neutral01,
                      borderRadius: BorderRadius.circular(8.radiusMultiplier),
                    ),
                    child: Text(
                      widget.topRightBadgeLabel!,
                      style: CustomTextStyle.body2M(
                        color: AppColors.neutral09,
                      ).copyWith(fontSize: 12.textMultiplier),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // ✅ Image fallback — Instagram-style fit.
    //
    // Show the WHOLE image (BoxFit.contain) so nothing is cropped, and fill the
    // letterbox area behind it with a blurred, zoomed copy of the same image so
    // portrait/landscape photos never leave empty bars.
    final double imgWidth = widget.width ?? double.infinity;
    final double imgHeight = widget.height ?? 450.heightMultiplier;
    final ImageProvider imageProvider =
        widget.isLocal ? FileImage(File(widget.url)) : NetworkImage(widget.url);

    final Widget imageWidget = SizedBox(
      width: imgWidth,
      height: imgHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Blurred fill background.
          ImageFiltered(
            imageFilter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Image(
              image: imageProvider,
              fit: BoxFit.cover,
              gaplessPlayback: true,
            ),
          ),
          // Slight dark scrim so the foreground image stands out.
          Container(color: Colors.black.withValues(alpha: 0.18)),
          // The full image, never cropped.
          Image(
            image: imageProvider,
            fit: BoxFit.contain,
            gaplessPlayback: true,
          ),
        ],
      ),
    );

    if (widget.topRightBadgeLabel != null &&
        widget.topRightBadgeLabel!.isNotEmpty) {
      return Stack(
        alignment: Alignment.topRight,
        children: [
          imageWidget,
          Positioned(
            top: 10.widthMultiplier,
            right: 10.widthMultiplier,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 8.widthMultiplier,
                vertical: 4.heightMultiplier,
              ),
              decoration: BoxDecoration(
                color: AppColors.primary01,
                borderRadius: BorderRadius.circular(8.radiusMultiplier),
              ),
              child: Text(
                widget.topRightBadgeLabel!,
                style: CustomTextStyle.body2M(
                  color: AppColors.neutral09,
                ).copyWith(fontSize: 12.textMultiplier),
              ),
            ),
          ),
        ],
      );
    }
    return imageWidget;
  }
}
