import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/shared/widgets/dialog/app_dialog.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class DeletePopUp extends StatelessWidget {
  const DeletePopUp({super.key});
  static Future<void> show({required BuildContext context}) async {
    await showDialog(context: context, builder: (context) => DeletePopUp());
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
          vertical: 12.heightMultiplier,
        ),
        dialogTitle: "Delete Account",
        titleStyle: CustomTextStyle.heading5M(),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.widthMultiplier),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("We’re sad to see you go.", style: CustomTextStyle.body2R()),
              Text(
                "Do you really want to permanently delete your account?",
                style: CustomTextStyle.body2R(),
              ),
              16.toVerticalSizedBox,
              BlocBuilder<ProfileCubit, ProfileState>(
                buildWhen:
                    (previous, current) =>
                        previous.deleteApiStatus != current.deleteApiStatus,
                builder: (context, state) {
                  final bool isDeleting = state.deleteApiStatus.isLoading;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      GestureDetector(
                        onTap:
                            isDeleting
                                ? null
                                : () {
                                  context
                                      .read<ProfileCubit>()
                                      .deleteUserProfile();
                                },
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 16.widthMultiplier,
                            vertical: 6.heightMultiplier,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary01,
                            borderRadius: BorderRadius.circular(
                              8.widthMultiplier,
                            ),
                          ),
                          child:
                              isDeleting
                                  ? SizedBox(
                                    width: 18.widthMultiplier,
                                    height: 18.widthMultiplier,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.neutral09,
                                    ),
                                  )
                                  : Text(
                                    "OK",
                                    style: CustomTextStyle.body2M(
                                      color: AppColors.neutral09,
                                    ),
                                  ),
                        ),
                      ),
                    ],
                  );
                },
              ),
              16.toVerticalSizedBox,
            ],
          ),
        ),
      ),
    );
  }
}
