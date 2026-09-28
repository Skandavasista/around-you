import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';

class NotificationCard extends StatelessWidget {
  final String iconPath;
  final String title;
  final String subTittle;
  final bool selected;
  final String time;
  final bool isTravel;
  const NotificationCard({
    super.key,
    required this.iconPath,
    required this.selected,
    required this.subTittle,
    required this.time,
    required this.title,
    required this.isTravel,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: 24.widthMultiplier),
      leading: Padding(
        padding: EdgeInsets.only(top: 12.heightMultiplier),
        child: ImageLoader.assetSvg(
          iconPath,
          color: isTravel ? AppColors.primary01 : null,
        ),
      ),
      title: Text(
        title,
        style: CustomTextStyle.body2B(
          color: isDark ? AppColors.neutral09 : AppColors.neutral10,
        ),
      ),
      subtitle: Text(
        subTittle,
        style: CustomTextStyle.body3R(
          color: isDark ? AppColors.neutral09 : AppColors.neutral04,
        ),
      ),
      trailing: Text(
        time,
        style: CustomTextStyle.body3R(
          color: isDark ? AppColors.neutral09 : AppColors.neutral10,
        ),
      ),
      titleAlignment: ListTileTitleAlignment.top,
      selectedTileColor: AppColors.primary01.withOpacity(0.1),
      selected: selected,
    );
  }
}
