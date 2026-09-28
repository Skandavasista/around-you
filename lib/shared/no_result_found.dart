import 'package:around_you/responsive/app_screen_util.dart';
import 'package:flutter/material.dart';

import '../style/constants/app_colors.dart';
import '../style/constants/custom_text_style.dart';
import '../utils/image_loader.dart';

class NoResultFound extends StatelessWidget {
  final bool? hideTitle;
  const NoResultFound({this.hideTitle, super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        ImageLoader.assetSvg(
          '',
          height: 160.heightMultiplier,
          width: 160.widthMultiplier,
        ),
        12.toVerticalSizedBox,
        Text('', style: CustomTextStyle.heading3M()),
        4.toVerticalSizedBox,
        if (!(hideTitle ?? false))
          SizedBox(
            width: 200.widthMultiplier,
            child: Text(
              '',
              textAlign: TextAlign.center,
              style: CustomTextStyle.body2R(color: AppColors.neutral02),
            ),
          ),
      ],
    );
  }
}
