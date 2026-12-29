import 'dart:io';
import 'package:around_you/constants/image_path.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lottie/lottie.dart';

///This is just an abstraction class of the [SvgPicture] library
///So that this library can be easily changed if needed
class ImageLoader {
  ImageLoader._();

  static Widget asset(
    String assetName, {
    double? height,
    double? width,
    Color? color,
    BoxFit? fit,
  }) {
    return Image.asset(
      assetName,
      height: height,
      width: width,
      color: color,
      fit: fit ?? BoxFit.contain,
    );
  }

  static Widget file(
    String imagePath, {
    double? height,
    double? width,
    Color? color,
    BoxFit? fit,
  }) {
    return Image.file(
      File(imagePath),
      height: height,
      width: width,
      color: color,
      fit: fit ?? BoxFit.contain,
    );
  }

  static Widget assetSvg(
    String assetName, {
    double? height,
    double? width,
    Color? color,
    BoxFit? fit,
  }) {
    return SvgPicture.asset(
      assetName,
      height: height,
      width: width,
      colorFilter:
          color != null ? ColorFilter.mode(color, BlendMode.srcIn) : null,
      fit: fit ?? BoxFit.contain,
    );
  }

  /// Pixel cap for decoding an image into a slot [logicalSize] wide or tall.
  ///
  /// Returns null when the size is unknown or unbounded — `double.infinity` is
  /// what a full-width image passes — so those decode exactly as before. This
  /// only ever narrows the decode where the caller already told us how big the
  /// slot is; it never changes which image is shown or how it is laid out.
  @visibleForTesting
  static int? decodeCapForTest(double? logicalSize) => _decodeCap(logicalSize);

  static int? _decodeCap(double? logicalSize) {
    if (logicalSize == null || !logicalSize.isFinite || logicalSize <= 0) {
      return null;
    }
    final views = WidgetsBinding.instance.platformDispatcher.views;
    final ratio = views.isEmpty ? 3.0 : views.first.devicePixelRatio;
    // Round up so a 1.5x or 2.75x screen never gets a softer image than it
    // would have had.
    return (logicalSize * ratio).ceil();
  }

  static Widget cachedNetworkImage(
    String assetName, {
    double? height,
    double? width,
    Color? color,
    BoxFit? fit,
    Widget? errorWidget,
    Widget? placeholderWidget,
    bool? isCoverImage,
    double? errorlogoHeight,
  }) {
    // Cap the DECODED size to the slot the image occupies. Without this a
    // 2000x1500 photo is decoded at full resolution into a 44px avatar —
    // roughly 12 MB of RAM and a long decode on the raster thread, which is
    // what a feed full of them feels like.
    //
    // Only one axis is capped: passing both makes ResizeImage fit the bitmap
    // to exactly those dimensions, which can distort it. Capping one axis
    // bounds the memory just as well and leaves the aspect ratio alone.
    final decodeWidth = _decodeCap(width);
    final decodeHeight = decodeWidth == null ? _decodeCap(height) : null;

    return CachedNetworkImage(
      imageUrl: assetName,
      fadeInDuration: Duration.zero,
      fadeOutDuration: Duration.zero,
      placeholderFadeInDuration: Duration.zero,
      height: height,
      width: width,
      color: color,
      fit: fit,
      memCacheWidth: decodeWidth,
      memCacheHeight: decodeHeight,
      placeholder: (context, value) => placeholderWidget ?? const SizedBox(),
      errorWidget: (BuildContext? context, _, __) {
        if (errorWidget != null) {
          return errorWidget;
        }

        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: ImageLoader.asset(ImagePath.logo, fit: BoxFit.fill),
            ),
          ],
        );
      },
    );
  }

  /// Shared avatar rendering; never use initials for a missing photo.
  static Widget profileAvatar(String? url, {double? width, double? height, BoxFit? fit}) {
    final value = url?.trim() ?? '';
    final uri = Uri.tryParse(value);
    final logo = asset(ImagePath.logo, width: width, height: height, fit: BoxFit.contain);
    if (uri == null || !['http', 'https'].contains(uri.scheme) || uri.host.isEmpty) return logo;
    return cachedNetworkImage(value, width: width, height: height,
      fit: fit ?? BoxFit.cover, placeholderWidget: logo, errorWidget: logo);
  }

  static Widget networkSvg(String assetName, {double? height, double? width}) {
    return SvgPicture.network(
      assetName,
      height: height,
      width: width,
      fit: BoxFit.cover,
    );
  }

  static Widget network(
    String url, {
    double? height,
    double? width,
    Color? color,
    BoxFit? fit,
    bool? isCoverImage,
    Widget Function(BuildContext, Object, StackTrace?)? errorBuilder,
  }) {
    return Image.network(
      url,
      height: height,
      width: width,
      color: color,
      fit: fit ?? BoxFit.contain,
    );
  }

  static Widget lottie(
    String path, {
    double? height,
    double? width,
    Color? color,
    BoxFit? fit,
  }) {
    return Lottie.asset(path, height: height, width: width, fit: fit);
  }
}
