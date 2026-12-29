import 'dart:io';
import 'package:around_you/utils/image_loader.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/shared/video_s.dart';
import 'package:carousel_slider/carousel_slider.dart' as carousel_slider_controller;
import 'package:flutter/material.dart' hide CarouselController;
import 'package:flutter/foundation.dart' show listEquals;

/// Uses the original image ratio, and supports pinch-to-zoom on photos.
/// Videos retain their existing preview and controls.
class AppCrouselWithIndicator extends StatefulWidget {
  final List<Widget> itemList;
  final double? height;
  final EdgeInsets? padding;
  final bool autoPlay;
  final carousel_slider_controller.CarouselSliderController carouselController;
  final bool? hide;

  const AppCrouselWithIndicator({
    required this.itemList,
    this.height,
    required this.carouselController,
    this.padding,
    this.autoPlay = false,
    super.key,
    this.hide,
  });

  @override
  State<AppCrouselWithIndicator> createState() => _AppCrouselWithIndicatorState();
}

class _AppCrouselWithIndicatorState extends State<AppCrouselWithIndicator> {
  int _current = 0;
  bool _isZoomed = false;
  int _mediaRevision = 0;
  PageStorageBucket _pageStorage = PageStorageBucket();

  List<Object?> _mediaIdentity(List<Widget> items) => items.map<Object?>((item) {
    if (item is MediaPreview) return (item.url, item.isLocal);
    return (item.runtimeType, item.key);
  }).toList();

  @override
  void didUpdateWidget(covariant AppCrouselWithIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(_mediaIdentity(oldWidget.itemList),
        _mediaIdentity(widget.itemList)) ||
        oldWidget.carouselController != widget.carouselController ||
        _current >= widget.itemList.length) {
      _current = 0;
      _isZoomed = false;
      _mediaRevision++;
      _pageStorage = PageStorageBucket();
    }
  }

  bool _isVideo(String url) {
    final path = Uri.tryParse(url)?.path.toLowerCase() ?? url.toLowerCase();
    return path.endsWith('.mp4') ||
        path.endsWith('.mov') ||
        path.endsWith('.mkv') ||
        path.endsWith('.webm') ||
        path.endsWith('.m4v');
  }

  void _openGallery(BuildContext context) {
    final photos = <MediaPreview>[];
    for (var i = 0; i < widget.itemList.length; i++) {
      final item = widget.itemList[i];
      if (item is MediaPreview && !_isVideo(item.url)) {
        photos.add(item);
      }
    }
    if (photos.isEmpty) return;
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _FullscreenGallery(
        photos: photos,
        initialIndex: 0,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPadding = widget.padding ??
        EdgeInsets.symmetric(horizontal: 16.widthMultiplier);
    final availableWidth = MediaQuery.sizeOf(context).width -
        horizontalPadding.horizontal;
    // Reserve the final viewport before any network image is decoded.
    final mediaHeight = widget.height ?? availableWidth * 1.25;

    final mediaItems = widget.itemList.asMap().entries.map((entry) {
      final item = entry.value;
      if (item is MediaPreview && !_isVideo(item.url)) {
        return _ZoomableMedia(
          key: ValueKey('${entry.key}:${item.url}'),
          onOpen: () => _openGallery(context),
          onZoomChanged: (zoomed) {
            if (mounted && entry.key == _current && _isZoomed != zoomed) {
              setState(() => _isZoomed = zoomed);
            }
          },
          child: item,
        );
      }
      return item;
    }).toList();

    final revision = _mediaRevision;
    return Stack(
      children: [
        Padding(
          padding: horizontalPadding,
          child: PageStorage(
            bucket: _pageStorage,
            child: carousel_slider_controller.CarouselSlider(
            key: ValueKey(_mediaRevision),
            carouselController: widget.carouselController,
            options: carousel_slider_controller.CarouselOptions(
              initialPage: 0,
              viewportFraction: 1,
              height: mediaHeight,
              autoPlay: widget.autoPlay && !_isZoomed,
              enableInfiniteScroll: false,
              scrollPhysics: _isZoomed
                  ? const NeverScrollableScrollPhysics()
                  : const PageScrollPhysics(),
              onPageChanged: (index, reason) {
                if (!mounted || revision != _mediaRevision ||
                    index < 0 || index >= widget.itemList.length) return;
                setState(() {
                  _current = index;
                  _isZoomed = false;
                });
              },
            ),
            items: mediaItems,
            ),
          ),
        ),
        if (widget.hide ?? false)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: widget.itemList.asMap().entries.map((entry) {
                return GestureDetector(
                  onTap: () => widget.carouselController.animateToPage(entry.key),
                  child: Container(
                    width: _current == entry.key
                        ? 32.widthMultiplier
                        : 6.heightMultiplier,
                    height: 6.heightMultiplier,
                    margin: EdgeInsets.only(
                      top: 12.heightMultiplier,
                      left: 2.widthMultiplier,
                      right: 2.widthMultiplier,
                    ),
                    decoration: ShapeDecoration(
                      shape: _current == entry.key
                          ? const RoundedRectangleBorder(
                              borderRadius: BorderRadius.all(Radius.circular(10)),
                            )
                          : const CircleBorder(),
                      color: _current == entry.key
                          ? AppColors.primary01
                          : AppColors.neutral06,
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }
}

class _ZoomableMedia extends StatelessWidget {
  const _ZoomableMedia({
    super.key,
    required this.child,
    required this.onZoomChanged,
    required this.onOpen,
  });

  final Widget child;
  final ValueChanged<bool> onZoomChanged;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onOpen,
      child: child,
    );
  }
}

class _FullscreenGallery extends StatefulWidget {
  const _FullscreenGallery({required this.photos, required this.initialIndex});
  final List<MediaPreview> photos;
  final int initialIndex;

  @override
  State<_FullscreenGallery> createState() => _FullscreenGalleryState();
}

class _FullscreenGalleryState extends State<_FullscreenGallery> {
  late final PageController _controller;
  late int _index;
  bool _moving = false;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _controller = PageController(initialPage: _index, keepPage: false);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _goTo(int index) async {
    if (_moving || !_controller.hasClients || index < 0 ||
        index >= widget.photos.length || index == _index) return;
    _moving = true;
    try {
      await _controller.animateToPage(index,
        duration: const Duration(milliseconds: 230), curve: Curves.easeOut);
    } finally {
      _moving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        leading: IconButton(
          tooltip: 'Close', icon: const Icon(Icons.close),
          onPressed: () => Navigator.of(context).pop(),
        ),
        centerTitle: true,
        title: Text('${_index + 1}/${widget.photos.length}'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _controller,
                // The photo gesture recognizer handles horizontal navigation
                // as well as zoom, avoiding competing drag recognizers.
                physics: const NeverScrollableScrollPhysics(),
                itemCount: widget.photos.length,
                onPageChanged: (index) => setState(() => _index = index),
                itemBuilder: (_, index) => _FullscreenPhoto(
                  key: ValueKey(index),
                  photo: widget.photos[index],
                  onSwipe: (direction) => _goTo(index + direction),
                ),
              ),
            ),
            if (widget.photos.length > 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'Previous photo',
                    color: Colors.white,
                    disabledColor: Colors.white24,
                    onPressed: _index > 0 ? () => _goTo(_index - 1) : null,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Flexible(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      children: List.generate(widget.photos.length, (i) =>
                        InkWell(
                          onTap: () => _goTo(i),
                          child: Semantics(
                            label: 'Photo ${i + 1}',
                            selected: i == _index,
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Container(
                                width: i == _index ? 18 : 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: i == _index ? AppColors.primary01 : Colors.white38,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Next photo',
                    color: Colors.white,
                    disabledColor: Colors.white24,
                    onPressed: _index + 1 < widget.photos.length
                        ? () => _goTo(_index + 1) : null,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _FullscreenPhoto extends StatefulWidget {
  const _FullscreenPhoto({super.key, required this.photo, required this.onSwipe});
  final MediaPreview photo;
  final ValueChanged<int> onSwipe;

  @override
  State<_FullscreenPhoto> createState() => _FullscreenPhotoState();
}

class _FullscreenPhotoState extends State<_FullscreenPhoto> {
  double _scale = 1;
  double _startScale = 1;
  Offset _offset = Offset.zero;
  Offset _start = Offset.zero;
  Offset _travel = Offset.zero;
  bool _pinched = false;

  Offset _bounded(Offset offset, Size size, double scale) {
    final x = size.width * (scale - 1) / 2;
    final y = size.height * (scale - 1) / 2;
    return Offset(offset.dx.clamp(-x, x).toDouble(),
        offset.dy.clamp(-y, y).toDouble());
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, constraints) {
      final size = constraints.biggest;
      final photo = widget.photo;
      final error = const Center(child: Text('Unable to display photo',
        style: TextStyle(color: Colors.white70)));
      final image = photo.isLocal
          ? Image.file(File(photo.url), fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => error)
          : ImageLoader.cachedNetworkImage(photo.url,
              fit: BoxFit.contain, errorWidget: error);
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTap: () => setState(() {
          _scale = _scale > 1 ? 1 : 2.5;
          _offset = Offset.zero;
        }),
        onScaleStart: (details) {
          _startScale = _scale;
          _start = details.localFocalPoint;
          _travel = Offset.zero;
          _pinched = details.pointerCount > 1;
        },
        onScaleUpdate: (details) {
          _travel = details.localFocalPoint - _start;
          if (details.pointerCount > 1) _pinched = true;
          if (_pinched || _startScale > 1.01) {
            final next = (_startScale * details.scale).clamp(1.0, 5.0).toDouble();
            setState(() {
              _scale = next;
              _offset = _bounded(_offset + details.focalPointDelta, size, next);
            });
          }
        },
        onScaleEnd: (_) {
          if (!_pinched && _startScale <= 1.01 &&
              _travel.dx.abs() >= 45 && _travel.dx.abs() > _travel.dy.abs()) {
            widget.onSwipe(_travel.dx < 0 ? 1 : -1);
          }
          if (_scale <= 1.01) {
            setState(() { _scale = 1; _offset = Offset.zero; });
          }
        },
        child: ClipRect(
          child: Transform.translate(
            offset: _offset,
            child: Transform.scale(
              scale: _scale,
              child: SizedBox.expand(child: image),
            ),
          ),
        ),
      );
    });
  }
}
