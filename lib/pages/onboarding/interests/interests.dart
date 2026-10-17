import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/core/user_notifier/user_cubit.dart';
import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/pages/onboarding/domain/onboarding_cubit.dart';
import 'package:around_you/pages/onboarding/domain/onboarding_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/enums/button_size_enum.dart';
import 'package:around_you/shared/models/custom_button_props_model.dart';
import 'package:around_you/shared/widgets/buttons/custom_button_widget.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class Interests extends StatefulWidget {
  const Interests({super.key});

  @override
  State<Interests> createState() => _InterestsState();
}

class _InterestsState extends State<Interests> {
  @override
  void initState() {
    super.initState();
    saveRoute();
  }

  void saveRoute() async {
    context.read<UserCubit>().saveUserLastScreenRoutes(Routes.interest);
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
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      48.toVerticalSizedBox,
                      LinearProgressIndicator(
                        value: 0.8,
                        backgroundColor: AppColors.neutral06,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.primary01,
                        ),
                        minHeight: 5,
                        borderRadius: BorderRadius.circular(
                          5,
                        ), // Rounded corners
                      ),
                      48.toVerticalSizedBox,
                      Center(
                        child: Text(
                          LocaleKeys
                              .tell_us_about_your_interests_that_you_are_really_into
                              .tr(),
                          style: CustomTextStyle.heading2M(
                            color:
                                isDark
                                    ? AppColors.neutral09
                                    : AppColors.neutral10,
                          ),
                        ),
                      ),
                      8.toVerticalSizedBox,
                      Text(
                        'Proud Foodie or Big Bouldering ? Add interests to your profile so we can send you tailored notifications.',
                        style: CustomTextStyle.body3R(
                          color:
                              isDark
                                  ? AppColors.neutral09
                                  : AppColors.neutral04,
                        ),
                      ),
                      8.toVerticalSizedBox,
                      // The Continue button is already disabled below three
                      // selections; without this it just sits greyed out with
                      // nothing explaining why. Counts up as they choose, so it
                      // reads as progress rather than a static warning.
                      BlocBuilder<OnboardingCubit, OnboardingState>(
                        builder: (context, state) {
                          final chosen = state.selectedInterse.length;
                          final enough = chosen >= 3;
                          return Text(
                            enough
                                ? '$chosen selected'
                                : 'Select at least 3 to continue ($chosen of 3)',
                            style: CustomTextStyle.body3R(
                              color:
                                  enough
                                      ? AppColors.neutral05
                                      : AppColors.primary01,
                            ),
                          );
                        },
                      ),
                      32.toVerticalSizedBox,
                      // Row(
                      //   children: [
                      //     ImageLoader.assetSvg(ImagePath.popular),
                      //     4.toHorizontalSizedBox,2
                      //     Text(
                      //       LocaleKeys.popular.tr(),
                      //       style: CustomTextStyle.body2B(
                      //         color: isDark ? AppColors.neutral09 : AppColors.neutral10,
                      //       ),
                      //     ),
                      //   ],
                      // ),
                      // 12.toVerticalSizedBox,
                      userChoose(
                        title: [
                          "Fashion and Style",
                          "Food and Drink",
                          "Fitness and Recreation",
                          "Education",
                          "Tech",
                          "Home and Living",
                          "Going Out",
                          "StayingIn",
                          "Traveling",
                          "Sports",
                          "Nature and Outdoors",
                          "Yoga and Meditation",
                          "Movies and TV",
                          "Music",
                          "Gaming",
                          "Entertainment",
                          "Pets",
                          "Volunteering",
                          "Values and Traits",
                          "Fitness and Wellness",
                        ],
                        isDark: isDark,
                      ),
                    ],
                  ),
                ),
              ),
              BlocBuilder<OnboardingCubit, OnboardingState>(
                builder: (context, state) {
                  return CustomButtonWidget(
                    props: CustomButtonPropsModel(
                      text: LocaleKeys.continues.tr(),
                      onPressed: () {
                        context.read<OnboardingCubit>().updateUserProfile(
                          intrest: state.selectedInterse,
                        );
                      },
                      isDisabled: state.selectedInterse.length < 3,
                      buttonType: ButtonType.primary,
                      buttonSize: ButtonSize.large,
                      isLoading: state.updateUserApiStatus.isLoading,
                      color: AppColors.secondary02,
                      radius: 100.radiusMultiplier,
                      textStyle: CustomTextStyle.body2SemiBold(
                        color:
                            state.selectedInterse.length < 3
                                ? AppColors.neutral01
                                : AppColors.neutral09,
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

  Widget userChoose({required List<String> title, required bool isDark}) {
    return BlocBuilder<OnboardingCubit, OnboardingState>(
      builder: (context, state) {
        return Wrap(
          children: [
            ...List.generate(title.length, (index) {
              return GestureDetector(
                onTap: () {
                  context.read<OnboardingCubit>().onSelectedIntrest(
                    title[index],
                  );
                },
                child: Container(
                  margin: EdgeInsets.only(
                    right: 8.widthMultiplier,
                    bottom: 8.heightMultiplier,
                  ),
                  padding: EdgeInsets.symmetric(
                    horizontal: 8.widthMultiplier,
                    vertical: 4.heightMultiplier,
                  ),
                  decoration: BoxDecoration(
                    color:
                        state.selectedInterse.contains(title[index])
                            ? AppColors.primary01
                            : Colors.transparent,
                    border: Border.all(
                      color: isDark ? AppColors.neutral09 : AppColors.neutral04,
                      width: 1.widthMultiplier,
                    ),
                    borderRadius: BorderRadius.circular(100.radiusMultiplier),
                  ),
                  child: Text(
                    title[index],
                    style: CustomTextStyle.body3R(
                      color:
                          isDark
                              ? AppColors.neutral09
                              : state.selectedInterse.contains(title[index])
                              ? AppColors.neutral09
                              : AppColors.neutral01,
                    ),
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
