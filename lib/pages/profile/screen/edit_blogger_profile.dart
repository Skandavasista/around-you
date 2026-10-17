import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/home/domain/home_state.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/enums/button_size_enum.dart';
import 'package:around_you/shared/models/custom_button_props_model.dart';
import 'package:around_you/shared/widgets/blogger/blogger_verification_dialogs.dart';
import 'package:around_you/shared/widgets/buttons/custom_button_widget.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/shared/widgets/organization/organization_get_verified_banner.dart';
import 'package:around_you/shared/widgets/textfield/custom_text_field_with_label.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class EditBloggerBasicDetails extends StatefulWidget {
  const EditBloggerBasicDetails({super.key});

  @override
  State<EditBloggerBasicDetails> createState() =>
      _EditBloggerBasicDetailsState();
}

class _EditBloggerBasicDetailsState extends State<EditBloggerBasicDetails> {
  @override
  void initState() {
    super.initState();
    context.read<ProfileCubit>().initBloggerDetails();
    // Mirrors EditOrganizationBasicDetail: refresh the verified flag on entry
    // so the banner reflects a badge granted since the feed last loaded.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<HomeCubit>().fetchBlogVerifiedStatus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final ProfileCubit onboardingCubit = context.read<ProfileCubit>();
    final isDark = context.isDarkModeOn;

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text("Edit Profile", style: CustomTextStyle.body1B()),
        backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
      ),
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: Padding(
          padding: EdgeInsets.all(20.widthMultiplier),
          child: BlocBuilder<ProfileCubit, ProfileState>(
            builder: (context, state) {
              return Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          BlocBuilder<HomeCubit, HomeState>(
                            buildWhen:
                                (p, c) =>
                                    p.blogIsVerified != c.blogIsVerified ||
                                    p.blogVerifiedApiStatus !=
                                        c.blogVerifiedApiStatus,
                            builder: (context, homeState) {
                              if (homeState.blogVerifiedApiStatus !=
                                      ApiStatus.success ||
                                  homeState.blogIsVerified != false) {
                                return const SizedBox.shrink();
                              }
                              return Column(
                                children: [
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 8.widthMultiplier,
                                    ),
                                    child: OrganizationGetVerifiedBanner(
                                      isDark: isDark,
                                      onVerifyNow: () {
                                        BloggerVerificationDialogs.showVerifiedBadgeRequestDialog(
                                          context,
                                          bloggerName:
                                              state.companyName.value.text
                                                  .trim(),
                                          handle:
                                              state.companyHandle.value.text
                                                  .trim(),
                                          email:
                                              state.companyEmail.value.text
                                                  .trim(),
                                        );
                                      },
                                    ),
                                  ),
                                  10.toVerticalSizedBox,
                                ],
                              );
                            },
                          ),
                          GestureDetector(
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
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    100.radiusMultiplier,
                                                  ),
                                              child:
                                                  state.selectedProfilePicPath
                                                          .contains('http')
                                                      ? ImageLoader.cachedNetworkImage(
                                                        state
                                                            .selectedProfilePicPath,
                                                        fit: BoxFit.cover,
                                                      )
                                                      : ImageLoader.file(
                                                        state
                                                            .selectedProfilePicPath,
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
                          if (state.selectedProfilePicPath.isNotEmpty) ...[
                            8.toVerticalSizedBox,
                            // Centred under the avatar. The Row is mainAxisSize.min inside a
                            // crossAxisAlignment.start Column, so without this it sits hard
                            // against the left edge. Align wraps the GestureDetector rather
                            // than widening the Row, which would make the whole row width a
                            // tap target that removes the photo with no confirmation.
                            Align(
                              alignment: Alignment.center,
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
                            controller: state.companyName.value,
                            contentPadding: EdgeInsets.all(16.heightMultiplier),
                            disableBorder: true,
                            hint: 'Name',
                            textCapitalization: TextCapitalization.words,

                            onChanged: (value) {},
                            title: "Name",
                            titleTextStyle: CustomTextStyle.body2M(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),
                          ),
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
                            controller: state.companyEmail.value,
                            disableFillColor:
                                isDark
                                    ? AppColors.neutral01
                                    : AppColors.neutral05,
                            contentPadding: EdgeInsets.all(16.heightMultiplier),
                            disableBorder: true,
                            isEnabled: false,
                            hint: 'Email',
                            textCapitalization: TextCapitalization.words,

                            onChanged: (value) {},
                            title: "Email",
                            titleTextStyle: CustomTextStyle.body2M(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),
                          ),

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
                            disableFillColor:
                                isDark
                                    ? AppColors.neutral01
                                    : AppColors.neutral05,
                            controller: state.companyHandle.value,
                            contentPadding: EdgeInsets.all(16.heightMultiplier),
                            disableBorder: true,
                            isEnabled: false,
                            errorText: state.companyHandle.error,

                            onChanged: (value) {},
                            title: "Username",
                            titleTextStyle: CustomTextStyle.body2M(
                              color:
                                  isDark
                                      ? AppColors.neutral07
                                      : AppColors.neutral05,
                            ),
                          ),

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

                            onChanged: (value) {},
                          ),
                          24.toVerticalSizedBox,
                        ],
                      ),
                    ),
                  ),
                  CustomButtonWidget(
                    props: CustomButtonPropsModel(
                      isLoading: state.companyProfileApiStatus.isLoading,
                      isDisabled:
                          state.containAdultContent ||
                          state.profilePhotoScanPending,
                      text: LocaleKeys.continues.tr(),
                      onPressed: () {
                        onboardingCubit.updateBloggerProfile();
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
