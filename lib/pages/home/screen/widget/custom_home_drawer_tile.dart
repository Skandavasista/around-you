import 'package:adaptive_theme/adaptive_theme.dart';
import 'package:around_you/app/domain/app_cubit.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/widgets/buttons/app_clickable.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CustomHomeDrawerTile extends StatelessWidget {
  final String imageIconPath;
  final String? backImageIconPath;
  final String title;
  final VoidCallback onTap;
  final IconData? iconData;
  const CustomHomeDrawerTile({
    super.key,
    required this.imageIconPath,
    required this.title,
    required this.onTap,
    this.backImageIconPath,
    this.iconData,
  });

  @override
  Widget build(BuildContext context) {
    final isDartMode = context.isDarkMode;
    return AppClickable(
      padding: EdgeInsets.only(
        bottom: 8.heightMultiplier,
        left: 16.widthMultiplier,
        right: 16.widthMultiplier,
      ),
      onPressed: () {
        AppRoutes.appRouter.pop();
        onTap.call();
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: 8.widthMultiplier,
          vertical: 4.heightMultiplier,
        ),
        child: Row(
          children: [
            iconData != null
                ? Icon(
                  iconData,
                  size: 18.heightMultiplier,
                  color: AppColors.neutral04,
                )
                : imageIconPath.contains('.png')
                ? ImageLoader.asset(
                  imageIconPath,
                  height: 18.heightMultiplier,
                  width: 18.widthMultiplier,
                )
                : ImageLoader.assetSvg(
                  imageIconPath,
                  height: 18.heightMultiplier,
                  width: 18.widthMultiplier,
                ),
            16.toHorizontalSizedBox,
            Text(
              title,
              style: CustomTextStyle.body2R(
                color: isDartMode ? AppColors.neutral05 : AppColors.neutral12,
              ),
            ),
            Spacer(),
            if (backImageIconPath?.isNotEmpty == true)
              ImageLoader.assetSvg(
                backImageIconPath ?? '',
                height: 18.heightMultiplier,
                width: 18.widthMultiplier,
              ),
            if (iconData != null)
              Transform.scale(
                scale: 0.8,
                child: Switch(
                  value: isDartMode,
                  onChanged: (value) {
                    if (AdaptiveTheme.of(context).mode ==
                        AdaptiveThemeMode.light) {
                      context.read<AppCubit>().setTheme(AdaptiveThemeMode.dark);
                    } else {
                      context.read<AppCubit>().setTheme(
                        AdaptiveThemeMode.light,
                      );
                    }
                  },
                  inactiveThumbColor: AppColors.neutral09,
                  inactiveTrackColor: AppColors.neutral11,
                  activeColor: AppColors.primary01,
                  activeTrackColor: AppColors.primary01,
                  thumbColor: WidgetStateProperty.resolveWith<Color>((states) {
                    if (states.contains(WidgetState.selected)) {
                      return AppColors.neutral09;
                    }
                    return Colors.grey;
                  }),
                  trackOutlineColor: WidgetStateProperty.resolveWith<Color?>((
                    Set<WidgetState> states,
                  ) {
                    if (states.contains(WidgetState.selected)) {
                      return Colors.transparent;
                    }
                    return Colors.transparent;
                  }),
                ),
              ),
            // Switch(
            //   value: AdaptiveTheme.of(context).mode == AdaptiveThemeMode.dark,
            //   onChanged: (value) {

            //   },
            // ),
          ],
        ),
      ),
    );
  }
}
