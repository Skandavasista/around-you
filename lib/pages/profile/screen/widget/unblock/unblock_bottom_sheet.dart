import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/shared/enums/button_size_enum.dart';
import 'package:around_you/shared/extensions/date_extensions.dart';

import 'package:around_you/shared/models/custom_button_props_model.dart';
import 'package:around_you/shared/widgets/app_bottom_sheet.dart';
import 'package:around_you/shared/widgets/buttons/custom_button_widget.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class UnblockBottomSheet extends StatelessWidget {
  final String profilePhoto;
  final String fullName;
  final String userName;
  final String id;
  final String userType;
  const UnblockBottomSheet({
    super.key,
    required this.fullName,
    required this.id,
    required this.profilePhoto,
    required this.userName,
    required this.userType,
  });
  static void show({
    required String profilePhoto,
    required String fullName,
    required String userName,
    required String id,
    required String userType,
    required bool isDark,
  }) {
    AppBottomSheet.show(
      backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
      isScrollControlled: true,
      padding: EdgeInsets.symmetric(horizontal: 20.widthMultiplier),
      child: UnblockBottomSheet(
        fullName: fullName,
        profilePhoto: profilePhoto,
        id: id,
        userName: userName,
        userType: userType,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkModeOn;
    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            16.toVerticalSizedBox,
            Text("Unblock the account?", style: CustomTextStyle.body1B()),
            16.toVerticalSizedBox,
            Text(
              "This will be able to view your profile and interact with you again.",
              style: CustomTextStyle.body2B(color: AppColors.neutral05),
              textAlign: TextAlign.center,
            ),
            Container(
              margin: EdgeInsets.symmetric(vertical: 16.widthMultiplier),
              decoration: BoxDecoration(
                color: AppColors.primary01.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12.radiusMultiplier),
              ),
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadiusGeometry.circular(
                    200.radiusMultiplier,
                  ),
                  child: ImageLoader.cachedNetworkImage(
                    profilePhoto,
                    width: 44.widthMultiplier,
                    height: 44.heightMultiplier,
                    fit: BoxFit.fill,
                  ),
                ),
                title: Text(
                  fullName,
                  style: CustomTextStyle.body2M().copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Row(
                  children: [
                    Text(
                      userName,
                      style: CustomTextStyle.body3R(color: AppColors.neutral04),
                    ),
                    4.toHorizontalSizedBox,
                    Text(
                      userType.capitalize,
                      style: CustomTextStyle.body3M(color: AppColors.neutral01),
                    ),
                  ],
                ),
                trailing: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.widthMultiplier,
                    vertical: 8.heightMultiplier,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.semantic01),
                    borderRadius: BorderRadius.circular(12.radiusMultiplier),
                  ),
                  child: Text(
                    "Block",
                    style: CustomTextStyle.body1B(
                      color: AppColors.semantic01,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),

            Row(
              children: [
                Expanded(
                  child: CustomButtonWidget(
                    props: CustomButtonPropsModel(
                      height: 40.heightMultiplier,
                      text: "Cancel",
                      onPressed: () async {
                        AppRoutes.appRouter.pop();
                      },
                      buttonSize: ButtonSize.medium,
                      buttonType: ButtonType.secondary,
                      textStyle: CustomTextStyle.body1M(
                        color: AppColors.neutral01,
                      ),
                    ),
                  ),
                ),
                16.toHorizontalSizedBox,
                Expanded(
                  child: CustomButtonWidget(
                    props: CustomButtonPropsModel(
                      height: 40.heightMultiplier,
                      text: "Confirm Unblock",
                      isLoading: state.unblockedApiStatus.isLoading,
                      onPressed: () async {
                        context.read<ProfileCubit>().unBlockUser(id);
                      },
                      buttonSize: ButtonSize.medium,
                      buttonType: ButtonType.primary,
                      color: AppColors.primary01,
                      textStyle: CustomTextStyle.body1M(
                        color: AppColors.neutral09,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            40.toVerticalSizedBox,
          ],
        );
      },
    );
  }
}
