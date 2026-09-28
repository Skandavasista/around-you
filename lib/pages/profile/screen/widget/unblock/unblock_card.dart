import 'package:around_you/pages/profile/screen/widget/unblock/unblock_bottom_sheet.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/date_extensions.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';

class UnblockCard extends StatelessWidget {
  final String profilePhoto;
  final String fullName;
  final String userName;
  final String id;
  final String userType;
  const UnblockCard({
    super.key,
    required this.fullName,
    required this.id,
    required this.profilePhoto,
    required this.userName,
    required this.userType,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkModeOn;
    return GestureDetector(
      onTap: () {
        UnblockBottomSheet.show(
          isDark: isDark,
          profilePhoto: profilePhoto,
          id: id,
          userName: userName,
          fullName: fullName,
          userType: userType,
        );
      },
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: AppColors.neutral07,
              width: 1.0, // border thickness
            ),
          ),
        ),
        child: ListTile(
          leading: ClipRRect(
            borderRadius: BorderRadiusGeometry.circular(200.radiusMultiplier),
            child: ImageLoader.cachedNetworkImage(
              profilePhoto,
              width: 44.widthMultiplier,
              height: 44.heightMultiplier,
              fit: BoxFit.fill,
            ),
          ),
          title: Text(
            fullName,
            style: CustomTextStyle.body3M().copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: Row(
            children: [
              Text(
                userName,
                style: CustomTextStyle.body4R(color: AppColors.neutral04),
              ),
              4.toHorizontalSizedBox,
              Text(
                userType.capitalize,
                style: CustomTextStyle.body4M(color: AppColors.neutral01),
              ),
            ],
          ),
          trailing: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 12.widthMultiplier,
              vertical: 4.heightMultiplier,
            ),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.semantic13),
              borderRadius: BorderRadius.circular(12.radiusMultiplier),
            ),
            child: Text(
              "Unblock",
              style: CustomTextStyle.body2B(
                color: AppColors.semantic13,
              ).copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ),
    );
  }
}
