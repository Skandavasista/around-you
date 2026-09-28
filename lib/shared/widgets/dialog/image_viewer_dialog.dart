import 'package:around_you/constants/image_path.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/widgets/app_crousal_with_indicator.dart';
import 'package:around_you/shared/widgets/buttons/app_clickable.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:carousel_slider/carousel_controller.dart'
    as carousel_slider_controller;

import 'package:flutter/material.dart' hide CarouselController;

class ImageViewerDialog extends StatefulWidget {
  final String title;
  final List<String> images;
  final int? selectedIndex;
  const ImageViewerDialog({
    required this.title,
    required this.images,
    required this.selectedIndex,
    super.key,
  });

  static Future<void> showDialogBox({
    required BuildContext context,
    required List<String> images,
    required String title,
  }) async {
    await showDialog(
      context: context,
      builder:
          (context) =>
              ImageViewerDialog(title: title, images: images, selectedIndex: 0),
    );
  }

  @override
  State<ImageViewerDialog> createState() => _ImageViewerDialogState();
}

class _ImageViewerDialogState extends State<ImageViewerDialog> {
  int selectedIndex = 0;
  @override
  void initState() {
    selectedIndex = widget.selectedIndex ?? 0;
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(8)),
      ),
      contentPadding: EdgeInsets.zero,
      titlePadding: EdgeInsets.zero,
      title: Container(
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(8),
            topRight: Radius.circular(8),
          ),
          color: AppColors.neutral09,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: 47.widthMultiplier,
          vertical: 24.heightMultiplier,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              widget.title,
              style: CustomTextStyle.heading5M(color: AppColors.neutral01),
            ),
            AppClickable(
              onPressed: () {
                Navigator.pop(context);
              },
              child: ImageLoader.assetSvg(ImagePath.crossIcon),
            ),
          ],
        ),
      ),
      content: Container(
        padding: EdgeInsets.all(10.widthMultiplier),
        width: 600.widthMultiplier,
        height: 291.heightMultiplier,
        child: AppCrouselWithIndicator(
          carouselController:
              carousel_slider_controller.CarouselSliderController(),
          padding: EdgeInsets.zero,
          height: 291.heightMultiplier,
          autoPlay: false,
          itemList: List.generate(
            widget.images.length,
            (index) => ImageLoader.cachedNetworkImage(
              widget.images[index],
              width: double.infinity,
              height: 291.heightMultiplier,
              fit: BoxFit.fill,
            ),
          ),
        ),
      ),
      // Container(
      //   height: widget.images.length == 1
      //       ? 237.heightMultiplier
      //       : 285.heightMultiplier,
      //   color: AppColors.background,
      //   padding: EdgeInsets.symmetric(
      //       vertical: 10.heightMultiplier, horizontal: 16.widthMultiplier),
      //   child: Expanded(
      //     child: AppCrouselWithIndicator(
      //       carouselController: carouselController,
      //       padding: EdgeInsets.zero,
      //       height: 291.heightMultiplier,
      //       autoPlay: false,
      //       itemList: List.generate(
      //         widget.images.length,
      //         (index) => ImageLoader.cachedNetworkImage(
      //           widget.images[index],
      //           width: double.infinity,
      //           height: 291.heightMultiplier,
      //           fit: BoxFit.fill,
      //         ),
      //       ),
      //     ),
      //   ),
      // child: Column(
      //   mainAxisSize: MainAxisSize.min,
      //   children: [
      //     Stack(
      //       children: [
      //         ClipRRect(
      //           borderRadius: const BorderRadius.all(Radius.circular(8)),
      //           child: ImageLoader.cachedNetworkImage(
      //             widget.images[selectedIndex],
      //             height: 200.heightMultiplier,
      //             width: 500.widthMultiplier,
      //           ),
      //         ),

      //         // //---------Previous-Image-Button
      //         // if (widget.images.length > 1)
      //         //   Positioned(
      //         //     left: 48.widthMultiplier,
      //         //     top: 204.heightMultiplier,
      //         //     child: AppClickable(
      //         //       onPressed: () {
      //         //         if (selectedIndex > 0) {
      //         //           setState(() {
      //         //             selectedIndex = selectedIndex - 1;
      //         //           });
      //         //         }
      //         //       },
      //         //       child: CircleAvatar(
      //         //         backgroundColor: AppColors.neutral06,
      //         //         radius: 24.radiusMultiplier,
      //         //         child: ImageLoader.assetSvg(
      //         //           ImagePath.leftArrowIcon,
      //         //           color: AppColors.neutral01,
      //         //         ),
      //         //       ),
      //         //     ),
      //         //   ),

      //         // //---------Next-Image-Button
      //         // if (widget.images.length > 1)
      //         //   Positioned(
      //         //     right: 48.widthMultiplier,
      //         //     // top: 323.heightMultiplier,
      //         //     child: AppClickable(
      //         //       onPressed: () {
      //         //         if (selectedIndex < (widget.images.length - 1)) {
      //         //           setState(() {
      //         //             selectedIndex = selectedIndex + 1;
      //         //           });
      //         //         }
      //         //       },
      //         //       child: CircleAvatar(
      //         //         backgroundColor: AppColors.neutral06,
      //         //         radius: 24.radiusMultiplier,
      //         //         child: ImageLoader.assetSvg(
      //         //           ImagePath.rightArrowIcon,
      //         //           color: AppColors.neutral01,
      //         //         ),
      //         //       ),
      //         //     ),
      //         //   ),
      //       ],
      //     ),
      //     16.toVerticalSizedBox,
      //     Row(
      //       mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      //       children: [
      //         if (widget.images.length > 1)
      //           AppClickable(
      //             onPressed: () {
      //               if (selectedIndex > 0) {
      //                 setState(() {
      //                   selectedIndex = selectedIndex - 1;
      //                 });
      //               }
      //             },
      //             child: CircleAvatar(
      //               backgroundColor: AppColors.neutral06,
      //               radius: 24.radiusMultiplier,
      //               child: ImageLoader.assetSvg(
      //                 ImagePath.leftArrowIcon,
      //                 color: AppColors.neutral01,
      //               ),
      //             ),
      //           ),
      //         if (widget.images.length > 1)
      //           AppClickable(
      //             onPressed: () {
      //               if (selectedIndex < (widget.images.length - 1)) {
      //                 setState(() {
      //                   selectedIndex = selectedIndex + 1;
      //                 });
      //               }
      //             },
      //             child: CircleAvatar(
      //               backgroundColor: AppColors.neutral06,
      //               radius: 24.radiusMultiplier,
      //               child: ImageLoader.assetSvg(
      //                 ImagePath.rightArrowIcon,
      //                 color: AppColors.neutral01,
      //               ),
      //             ),
      //           ),
      //       ],
      //     )
      //     // Positioned(
      //     //   left: 48.widthMultiplier,
      //     //   top: 204.heightMultiplier,
      //     //   child: AppClickable(
      //     //     onPressed: () {
      //     //       if (selectedIndex > 0) {
      //     //         setState(() {
      //     //           selectedIndex = selectedIndex - 1;
      //     //         });
      //     //       }
      //     //     },
      //     //     child: CircleAvatar(
      //     //       backgroundColor: AppColors.neutral06,
      //     //       radius: 24.radiusMultiplier,
      //     //       child: ImageLoader.assetSvg(
      //     //         ImagePath.leftArrowIcon,
      //     //         color: AppColors.neutral01,
      //     //       ),
      //     //     ),
      //     //   ),
      //     // ),

      //     //---------Next-Image-Button
      //     // Positioned(
      //     //   right: 48.widthMultiplier,
      //     //   // top: 323.heightMultiplier,
      //     //   child: AppClickable(
      //     //     onPressed: () {
      //     //       if (selectedIndex < (widget.images.length - 1)) {
      //     //         setState(() {
      //     //           selectedIndex = selectedIndex + 1;
      //     //         });
      //     //       }
      //     //     },
      //     //     child: CircleAvatar(
      //     //       backgroundColor: AppColors.neutral06,
      //     //       radius: 24.radiusMultiplier,
      //     //       child: ImageLoader.assetSvg(
      //     //         ImagePath.rightArrowIcon,
      //     //         color: AppColors.neutral01,
      //     //       ),
      //     //     ),
      //     //   ),
      //     // ),
      //   ],
      // ),
      // ),
    );
  }
}
