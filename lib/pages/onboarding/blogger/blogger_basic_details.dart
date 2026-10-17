import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/core/user_notifier/user_cubit.dart';
import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/pages/onboarding/domain/onboarding_cubit.dart';
import 'package:around_you/pages/onboarding/domain/onboarding_state.dart';
import 'package:around_you/pages/onboarding/widget/name_availability_icon.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/enums/button_size_enum.dart';
import 'package:around_you/shared/models/custom_button_props_model.dart';
import 'package:around_you/shared/widgets/blogger/blogger_verification_dialogs.dart';
import 'package:around_you/shared/widgets/buttons/app_clickable.dart';
import 'package:around_you/shared/widgets/buttons/custom_button_widget.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/shared/widgets/textfield/custom_text_field_with_label.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shimmer/shimmer.dart';

class BloggerBasicDetails extends StatefulWidget {
  const BloggerBasicDetails({super.key});

  @override
  State<BloggerBasicDetails> createState() => _BloggerBasicDetailsState();
}

class _BloggerBasicDetailsState extends State<BloggerBasicDetails> {
  @override
  void initState() {
    super.initState();
    context.read<OnboardingCubit>().saveEmail();
    saveRoute();
  }

  void saveRoute() async {
    context.read<UserCubit>().saveUserLastScreenRoutes(
      Routes.bloggerBasicDetails,
    );
  }

  @override
  Widget build(BuildContext context) {
    final OnboardingCubit onboardingCubit = context.read<OnboardingCubit>();
    final isDark = context.isDarkModeOn;
    return Scaffold(
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: Padding(
          padding: EdgeInsets.all(20.widthMultiplier),
          child: BlocBuilder<OnboardingCubit, OnboardingState>(
            builder: (context, state) {
              return Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          32.toVerticalSizedBox,
                          Center(
                            child: Text(
                              "Add Your Profile Logo",
                              style: CustomTextStyle.heading2B(),
                            ),
                          ),

                          16.toVerticalSizedBox,
                          // Centred under the avatar. The Row is mainAxisSize.min inside a
                          // crossAxisAlignment.start Column, so without this it sits hard
                          // against the left edge. Align wraps the GestureDetector rather
                          // than widening the Row, which would make the whole row width a
                          // tap target that removes the photo with no confirmation.
                          Align(
                            alignment: Alignment.center,
                            child: GestureDetector(
                              onTap: () {
                                onboardingCubit.pickImage(isblogger: true);
                              },
                              child: Stack(
                                children: [
                                  Center(
                                    child: Container(
                                      height: 120.widthMultiplier,
                                      width: 120.widthMultiplier,
                                      padding: EdgeInsets.only(
                                        top:
                                            state.selectedProfilePicPath.isEmpty
                                                ? 30.heightMultiplier
                                                : 0,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.neutral06,
                                        shape: BoxShape.circle,
                                      ),

                                      child:
                                          state.selectedProfilePicPath.isEmpty
                                              ? ImageLoader.assetSvg(
                                                ImagePath.profileIcon,
                                              )
                                              : ClipRRect(
                                                borderRadius: BorderRadius.circular(
                                                  100.radiusMultiplier,
                                                ),
                                                child: ImageLoader.file(
                                                  state.selectedProfilePicPath,
                                                  fit: BoxFit.cover,
                                                ),
                                              ),
                                    ),
                                  ),
                                  Positioned(
                                    top: 70.widthMultiplier,
                                    left: 80.widthMultiplier,
                                    right: 0,
                                    child: Container(
                                      padding: EdgeInsets.all(12.widthMultiplier),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary01,
                                        shape: BoxShape.circle,
                                      ),
                                      child: ImageLoader.assetSvg(ImagePath.edit),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (state.selectedProfilePicPath.isNotEmpty) ...[
                            8.toVerticalSizedBox,
                            Center(
                              child: GestureDetector(
                                onTap: () => onboardingCubit.removeProfilePic(),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.close,
                                      size: 16,
                                      color: AppColors.primary01,
                                    ),
                                    4.toHorizontalSizedBox,
                                    Text(
                                      "Remove photo",
                                      style: CustomTextStyle.body3R(
                                        color: AppColors.primary01,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          30.toVerticalSizedBox,
                          CustomTextFieldWithLabel(
                            fillcolor:
                                isDark
                                    ? AppColors.neutral01
                                    : AppColors.neutral07,
                            controller: state.companyName.value,
                            contentPadding: EdgeInsets.all(16.heightMultiplier),
                            disableBorder: true,
                            hint: 'Name',
                            controllerTextStyle: CustomTextStyle.body2B(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),
                            textCapitalization: TextCapitalization.words,
                            hintTextStyle: CustomTextStyle.body2B(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),
                            onChanged: (value) {
                              onboardingCubit.onCompanyNameChanged();
                            },
                          ),
                          24.toVerticalSizedBox,
                          CustomTextFieldWithLabel(
                            fillcolor:
                                isDark
                                    ? AppColors.neutral01
                                    : AppColors.neutral07,
                            hintTextStyle: CustomTextStyle.body2B(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),
                            controller: state.companyEmail.value,
                            controllerTextStyle: CustomTextStyle.body2B(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),
                            contentPadding: EdgeInsets.all(16.heightMultiplier),
                            disableBorder: true,
                            disableFillColor:
                                isDark
                                    ? AppColors.neutral01
                                    : AppColors.neutral07,
                            isEnabled: false,
                            hint: 'Email',
                            textCapitalization: TextCapitalization.words,

                            onChanged: (value) {
                              onboardingCubit.onCompanyEmailChanged();
                            },
                          ),

                          24.toVerticalSizedBox,
                          CustomTextFieldWithLabel(
                            fillcolor:
                                isDark
                                    ? AppColors.neutral01
                                    : AppColors.neutral07,
                            hintTextStyle: CustomTextStyle.body4R(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),
                            controller: state.companyHandle.value,
                            contentPadding: EdgeInsets.all(16.heightMultiplier),
                            disableBorder: true,

                            errorText: state.companyHandle.error,
                            controllerTextStyle: CustomTextStyle.body2B(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),
                            onChanged: (value) {
                              onboardingCubit.onBloggerhandleChanged();
                            },
                            title: "Username",
                            titleTextStyle: CustomTextStyle.body2M(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),
                            suffix: NameAvailabilityIcon(state.nameAvailability),
                            helperText:
                                state.nameAvailability ==
                                        NameAvailability.available
                                    ? LocaleKeys
                                        .perfect_name_its_not_taken_so_its_all_yours
                                        .tr()
                                    : null,
                          ),
                          24.toVerticalSizedBox,
                          Text(
                            LocaleKeys.suggested_names_check_out_these_usernames
                                .tr(),
                            style: CustomTextStyle.body4R(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),
                          ),

                          if (state.suggestUserNameApiStatus.isLoading) ...[
                            Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Shimmer.fromColors(
                                baseColor: AppColors.neutral11.withOpacity(0.5),
                                highlightColor: Colors.grey.shade100,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: List.generate(
                                    3,
                                    (index) => Container(
                                      margin: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      height: 36.heightMultiplier,
                                      width: 150.widthMultiplier,

                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                          if (state.suggestUserNameApiStatus.isSuccess) ...[
                            ...List.generate(
                              (state.suggestUserNameModel?.suggestions?.length ??
                                          0) >
                                      3
                                  ? 3
                                  : (state
                                          .suggestUserNameModel
                                          ?.suggestions
                                          ?.length ??
                                      0),
                              (index) => Padding(
                                padding: EdgeInsets.symmetric(
                                  vertical: 8.widthMultiplier,
                                ),
                                child: GestureDetector(
                                  onTap: () {
                                    onboardingCubit.onSuggestCompanyHandleTapped(
                                      state
                                              .suggestUserNameModel
                                              ?.suggestions?[index] ??
                                          "",
                                      isBlogger: true,
                                    );
                                  },
                                  child: Text(
                                    state
                                            .suggestUserNameModel
                                            ?.suggestions?[index] ??
                                        "",
                                    style: CustomTextStyle.body2M(),
                                  ),
                                ),
                              ),
                            ),
                          ],
                          24.toVerticalSizedBox,
                          CustomTextFieldWithLabel(
                            controllerTextStyle: CustomTextStyle.body2B(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),
                            fillcolor:
                                isDark
                                    ? AppColors.neutral01
                                    : AppColors.neutral07,
                            hintTextStyle: CustomTextStyle.body2B(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),
                            controller: state.companyBio.value,
                            contentPadding: EdgeInsets.all(16.heightMultiplier),
                            disableBorder: true,
                            hint: 'Bio...',
                            maxLines: 6,

                            onChanged: (value) {
                              onboardingCubit.onCompanyBioChanged();
                            },
                          ),
                          24.toVerticalSizedBox,
                        ],
                      ),
                    ),
                  ),
                  // Same slot as the organization signup's "To get a verified
                  // badge, tap here": below the form, above Continue.
                  Padding(
                    padding: EdgeInsets.only(
                      top: 12.heightMultiplier,
                      bottom: 12.heightMultiplier,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: AppClickable(
                        onPressed: () {
                          final s = context.read<OnboardingCubit>().state;
                          BloggerVerificationDialogs.showVerifiedBadgeRequestDialog(
                            context,
                            bloggerName: s.companyName.value.text.trim(),
                            handle: s.companyHandle.value.text.trim(),
                            email: s.companyEmail.value.text.trim(),
                          );
                        },
                        child: Text(
                          'Want to become a Verified Blogger? Tap here',
                          style: CustomTextStyle.body4R(
                            color: AppColors.primary01,
                          ),
                        ),
                      ),
                    ),
                  ),
                  CustomButtonWidget(
                    props: CustomButtonPropsModel(
                      isLoading: state.companyProfileApiStatus.isLoading,
                      text: LocaleKeys.continues.tr(),
                      // Enable only when the handle is confirmed available
                      // and the profile photo passed the adult-content check.
                      isDisabled:
                          state.containAdultContent ||
                          state.profilePhotoScanPending ||
                          state.nameAvailability != NameAvailability.available,
                      onPressed: () {
                        onboardingCubit.createBolgsProfile();
                      },
                      buttonType: ButtonType.primary,
                      buttonSize: ButtonSize.large,
                      radius: 24.radiusMultiplier,
                      color: AppColors.secondary02,
                      textStyle: CustomTextStyle.body2SemiBold(
                        color: AppColors.neutral09,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
