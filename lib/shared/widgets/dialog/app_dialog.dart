import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/widgets/dialog/dialog_header.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:flutter/material.dart';

class AppDialog extends StatelessWidget {
  final String? dialogTitle;
  final Widget? titleSuffix;
  final Widget? child;
  final double? width;
  final double? height;
  final bool? hideCloseIcon;
  final Widget? titlePrefix;
  final TextStyle? titleStyle;
  final EdgeInsets? titlePadding;
  final VoidCallback? onClose;
  final bool? showDivider;
  final Widget? markAsSeen;
  final Color? backgroundColor;
  final bool? hideHider;
  final double? borderRadius;
  final bool? barrierDismissible;

  const AppDialog({
    super.key,
    this.dialogTitle,
    this.titleSuffix,
    this.child,
    this.width,
    this.height,
    this.hideCloseIcon,
    this.titlePrefix,
    this.titleStyle,
    this.titlePadding,
    this.onClose,
    this.showDivider,
    this.markAsSeen,
    this.backgroundColor,
    this.hideHider,
    this.borderRadius,
    this.barrierDismissible,
  });

  @override
  Widget build(BuildContext context) {
    return SimpleDialog(
      insetPadding: EdgeInsets.zero,
      titlePadding: EdgeInsets.zero,
      contentPadding: EdgeInsets.zero,
      backgroundColor: backgroundColor ?? AppColors.background,

      children: [
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: backgroundColor ?? AppColors.background,
            borderRadius: BorderRadius.circular(
              borderRadius ?? 8.radiusMultiplier,
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!(hideHider ?? false))
                  DialogHeader(
                    markAsSeen: markAsSeen,
                    title: dialogTitle,
                    titleSuffix: titleSuffix,
                    hideCloseIcon: hideCloseIcon,
                    titlePrefix: titlePrefix,
                    titleStyle: titleStyle,
                    titlePadding: titlePadding,
                    onClose: onClose,
                  ),
                if (showDivider ?? true)
                  Divider(
                    thickness: 1.widthMultiplier,
                    color: AppColors.neutral07,
                  ),
                if (child != null) child!,
              ],
            ),
          ),
        ),
      ],
    );
  }
}
