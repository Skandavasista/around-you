import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';

class TextWithIconAction extends StatelessWidget {
  final String title;
  final String? suffix;
  final String? prefix;
  final TextStyle? style;
  const TextWithIconAction({
    super.key,
    required this.title,
    this.suffix,
    this.prefix,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (prefix != null) ...{
          ImageLoader.assetSvg(
            prefix!,
            height: 16.heightMultiplier,
            width: 16.widthMultiplier,
          ),
          4.toHorizontalSizedBox,
        },
        Text(
          title,
          style: style ?? CustomTextStyle.body2R(color: AppColors.neutral04),
        ),
        if (suffix != null) ...{
          4.toHorizontalSizedBox,
          ImageLoader.assetSvg(
            suffix!,
            height: 16.heightMultiplier,
            width: 16.widthMultiplier,
          ),
        },
      ],
    );
  }
}
