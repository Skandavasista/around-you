import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/shared/widgets/dialog/app_dialog.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';

class AdultContentPop extends StatelessWidget {
  final bool isComment;
  final bool isCaption;
  AdultContentPop({
    super.key,
    required this.isCaption,
    required this.isComment,
  });
  static Future<void> show({
    required BuildContext context,
    required bool isComment,
    required bool isCaption,
  }) async {
    await showDialog(
      context: context,
      builder:
          (context) =>
              AdultContentPop(isCaption: isCaption, isComment: isComment),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkModeOn;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16.widthMultiplier),
      child: AppDialog(
        hideCloseIcon: true,
        backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
        titlePadding: EdgeInsets.symmetric(
          horizontal: 20.widthMultiplier,
          vertical: 24.heightMultiplier,
        ),
        dialogTitle: "🚫 Inappropriate Content Detected",
        titleStyle: CustomTextStyle.heading5M(),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.widthMultiplier),
          child: Column(
            children: [
              Text(
                "We do not allow adult, explicit, or inappropriate ${contentType(isComment, isCaption)} on our platform. Please upload respectful and safe content. Violations may lead to account restrictions.",
                style: CustomTextStyle.body2R(),
              ),
              16.toVerticalSizedBox,
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                    child: Text("OK"),
                  ),
                ],
              ),
              16.toVerticalSizedBox,
            ],
          ),
        ),
      ),
    );
  }

  String contentType(bool isComment, bool isCaption) {
    if (isComment) {
      return 'comment';
    }
    if (isCaption) {
      return 'caption';
    }
    return 'images';
  }
}
