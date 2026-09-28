import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:carousel_slider/carousel_slider.dart'
    as carousel_slider_controller;

import 'package:flutter/material.dart' hide CarouselController;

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
  State<AppCrouselWithIndicator> createState() =>
      _AppCrouselWithIndicatorState();
}

class _AppCrouselWithIndicatorState extends State<AppCrouselWithIndicator> {
  int _current = 0;
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Padding(
          padding:
              widget.padding ??
              EdgeInsets.symmetric(horizontal: 16.widthMultiplier),
          child: carousel_slider_controller.CarouselSlider(
            carouselController: widget.carouselController,
            options: carousel_slider_controller.CarouselOptions(
              viewportFraction: 1,
              height: widget.height,
              autoPlay: widget.autoPlay,
              enableInfiniteScroll: false,
              onPageChanged: (index, reason) {
                setState(() {
                  _current = index;
                });
              },
            ),
            items: widget.itemList,
          ),
        ),
        if (widget.hide ?? false)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children:
                  widget.itemList.asMap().entries.map((entry) {
                    return GestureDetector(
                      onTap:
                          () => widget.carouselController.animateToPage(
                            entry.key,
                          ),
                      child: Container(
                        width:
                            _current == entry.key
                                ? 32.widthMultiplier
                                : 6.heightMultiplier,
                        height: 6.heightMultiplier,
                        margin: EdgeInsets.only(
                          top: 12.0.heightMultiplier,
                          left: 2.widthMultiplier,
                          right: 2.widthMultiplier,
                        ),
                        decoration: ShapeDecoration(
                          shape:
                              _current == entry.key
                                  ? const RoundedRectangleBorder(
                                    borderRadius: BorderRadius.all(
                                      Radius.circular(10),
                                    ),
                                  )
                                  : const CircleBorder(),
                          color:
                              _current == entry.key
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
