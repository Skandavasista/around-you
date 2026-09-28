import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/widgets/buttons/app_clickable.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';

class DialogHeader extends StatelessWidget {
  final String? title;
  final Widget? titleSuffix;
  final bool? hideCloseIcon;
  final Widget? titlePrefix;
  final TextStyle? titleStyle;
  final EdgeInsets? titlePadding;
  final VoidCallback? onClose;
  final Widget? markAsSeen;
  const DialogHeader({
    super.key,
    this.title,
    this.titleSuffix,
    this.hideCloseIcon,
    this.titlePrefix,
    this.titleStyle,
    this.titlePadding,
    this.onClose,
    this.markAsSeen,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Padding(
      padding:
          titlePadding ??
          EdgeInsets.only(
            top: 12.heightMultiplier,
            right: 16.widthMultiplier,
            left: 16.widthMultiplier,
          ),
      child: Row(
        // mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (titlePrefix != null) ...[titlePrefix!, 16.toHorizontalSizedBox],
          Text(title ?? '', style: titleStyle ?? CustomTextStyle.heading4M()),
          if (titleSuffix != null) ...[8.toHorizontalSizedBox, titleSuffix!],
          if (markAsSeen != null) ...[const Spacer(), markAsSeen!],
          if (hideCloseIcon != true) ...[
            const Spacer(),
            AppClickable(
              onPressed: () {
                Navigator.pop(context);
                onClose?.call();
              },
              child: Icon(
                Icons.close,
                color: isDark ? AppColors.neutral09 : AppColors.neutral01,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
