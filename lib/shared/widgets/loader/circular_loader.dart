import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:flutter/material.dart';

class AppCircularLoader extends StatelessWidget {
  final bool isPrimary;
  final Color? color;
  final double? strokeWidth;
  const AppCircularLoader({
    super.key,
    this.isPrimary = true,
    this.color,
    this.strokeWidth,
  });

  @override
  Widget build(BuildContext context) {
    return CircularProgressIndicator(
      strokeCap: StrokeCap.round,
      color: color ?? (isPrimary ? AppColors.primary01 : AppColors.primary01),
      strokeWidth: strokeWidth ?? 4.heightMultiplier,
    );
  }
}
