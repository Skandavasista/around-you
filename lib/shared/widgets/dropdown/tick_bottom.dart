import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:flutter/material.dart';

class TickButton extends StatelessWidget {
  final Color? backgroundColor;
  final double? buttonHeight;
  final double? buttomWidth;
  final bool isSelected;
  const TickButton({
    this.backgroundColor,
    this.buttonHeight,
    this.buttomWidth,
    this.isSelected = false,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: buttonHeight ?? 24.heightMultiplier,
      width: buttomWidth ?? 24.heightMultiplier,
      decoration: BoxDecoration(
        color: isSelected ? backgroundColor ?? AppColors.semantic02 : null,
        shape: BoxShape.circle,
        border:
            isSelected
                ? null
                : Border.all(color: AppColors.neutral06, width: 2),
      ),
      child: Center(
        child: Icon(
          Icons.check,
          color: AppColors.neutral09,
          size: 18.heightMultiplier,
        ),
      ),
    );
  }
}
