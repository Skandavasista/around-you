import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/core/user_notifier/user_cubit.dart' show UserCubit;
import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/pages/onboarding/domain/onboarding_cubit.dart';
import 'package:around_you/pages/onboarding/domain/onboarding_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/enums/button_size_enum.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/models/custom_button_props_model.dart';
import 'package:around_you/shared/widgets/buttons/custom_button_widget.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class WhatBringAroundYou extends StatefulWidget {
  const WhatBringAroundYou({super.key});

  @override
  State<WhatBringAroundYou> createState() => _WhatBringAroundYouState();
}

class _WhatBringAroundYouState extends State<WhatBringAroundYou> {
  @override
  void initState() {
    super.initState();
    saveRoute();
  }

  void saveRoute() async {
    context.read<UserCubit>().saveUserLastScreenRoutes(
      Routes.whatBringAroundYou,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AppColors.neutral10 : AppColors.neutral09,
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: Padding(
          padding: EdgeInsets.all(20.widthMultiplier),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              48.toVerticalSizedBox,
              LinearProgressIndicator(
                value: 0.2,
                backgroundColor: AppColors.neutral06,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary01),
                minHeight: 5,
                borderRadius: BorderRadius.circular(5), // Rounded corners
              ),
              36.toVerticalSizedBox,
              Center(
                child: Text(
                  LocaleKeys.what_brings_you_to_the_around_you.tr(),
                  style: CustomTextStyle.heading2B(
                    color: isDark ? AppColors.neutral09 : AppColors.neutral10,
                  ),
                ),
              ),
              8.toVerticalSizedBox,
              Text(
                LocaleKeys
                    .you_can_choose_only_one_from_these_options_and_cant_change_it_again_for_this_account
                    .tr(),
                style: CustomTextStyle.body2R(
                  color: isDark ? AppColors.neutral09 : AppColors.neutral04,
                ),
              ),
              56.toVerticalSizedBox,
              userChoose(
                title: LocaleKeys.user.tr(),
                index: 0,
                context: context,
              ),
              // Padding(
              //   padding: EdgeInsets.symmetric(vertical: 38.heightMultiplier),
              //   child: userChoose(
              //     title: LocaleKeys.blogger.tr(),
              //     index: 1,
              //     context: context,
              //   ),
              // ),

// BLOGGER OPTION TEMPORARILY HIDDEN
// Uncomment this block to enable Blogger in the future.

/*
Padding(
  padding: EdgeInsets.symmetric(vertical: 38.heightMultiplier),
  child: userChoose(
    title: LocaleKeys.blogger.tr(),
    index: 1,
    context: context,
  ),
),
*/
              
              // userChoose(
              //   title: LocaleKeys.organization.tr(),
              //   index: 2,
              //   context: context,
              // ),

              // Added top spacing because Blogger is hidden.
// Original Organization index (2) is preserved.


// new added
Padding(
  padding: EdgeInsets.only(top: 38.heightMultiplier),
  child: userChoose(
    title: LocaleKeys.organization.tr(),
    index: 2,
    context: context,
  ),
),
              Spacer(),
              BlocBuilder<OnboardingCubit, OnboardingState>(
                builder: (context, state) {
                  return CustomButtonWidget(
                    props: CustomButtonPropsModel(
                      text: LocaleKeys.continues.tr(),
                      isLoading: state.assignRoleApiStatus.isLoading,
                      onPressed: () {
                        if (state.whatBringIndex == 0) {
                          context.read<OnboardingCubit>().assignRole();
                        }
                        if (state.whatBringIndex == 2) {
                          context
                              .read<OnboardingCubit>()
                              .assignOrganizationRole();
                        }
                        // if (state.whatBringIndex == 1) {
                        //   context.read<OnboardingCubit>().assignBloggerRole();
                        // }
                      },
                      buttonType: ButtonType.primary,
                      buttonSize: ButtonSize.large,
                      color: AppColors.secondary02,
                      radius: 100.radiusMultiplier,
                      textStyle: CustomTextStyle.body2SemiBold(
                        color: AppColors.neutral09,
                      ),
                    ),
                  );
                },
              ),
              20.toVerticalSizedBox,
            ],
          ),
        ),
      ),
    );
  }

  Widget userChoose({
    required String title,
    required BuildContext context,
    required int index,
  }) {
    final OnboardingCubit onboardingCubit = context.read<OnboardingCubit>();
    return BlocBuilder<OnboardingCubit, OnboardingState>(
      builder: (context, state) {
        final isDark = context.isDarkMode;
        return GestureDetector(
          onTap: () {
            onboardingCubit.onWhatBringChnaged(index);
          },
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: 20.widthMultiplier,
              vertical: 16.heightMultiplier,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8.radiusMultiplier),
              border: Border.all(
                color: isDark ? AppColors.neutral09 : AppColors.neutral01,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: CustomTextStyle.body1M(
                    color: isDark ? AppColors.neutral09 : AppColors.neutral01,
                  ),
                ),

                Container(
                  padding: EdgeInsets.all(8.widthMultiplier),
                  decoration: BoxDecoration(
                    color:
                        index == state.whatBringIndex
                            ? AppColors.primary01
                            : Colors.transparent,
                    border: Border.all(
                      color:
                          index == state.whatBringIndex
                              ? AppColors.primary01
                              : AppColors.neutral06,
                      width: 1.widthMultiplier,
                    ),
                    borderRadius: BorderRadius.circular(4.radiusMultiplier),
                  ),
                ),
                // Checkbox(
                //   value: index == state.whatBringIndex,
                //   onChanged: (value) {
                //     onboardingCubit.onWhatBringChnaged(index);
                //   },
                //   activeColor: AppColors.primary01,
                //   checkColor: AppColors.primary01,
                // ),
              ],
            ),
          ),
        );
      },
    );
  }
}
