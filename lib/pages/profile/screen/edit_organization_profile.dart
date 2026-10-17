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
import 'package:around_you/shared/widgets/buttons/custom_button_widget.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/shared/widgets/organization/organization_get_verified_banner.dart';
import 'package:around_you/shared/widgets/organization/organization_verification_dialogs.dart';
import 'package:around_you/shared/widgets/textfield/custom_text_field_with_label.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:around_you/utils/snack_bar.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

/// Support inbox for location-change requests (same domain as aroundyou.co.in).
const String _kOrganizationLocationSupportEmail = 'support@aroundyou.co.in';

class EditOrganizationBasicDetail extends StatefulWidget {
  const EditOrganizationBasicDetail({super.key});

  @override
  State<EditOrganizationBasicDetail> createState() =>
      _EditOrganizationBasicDetailState();
}

class _EditOrganizationBasicDetailState
    extends State<EditOrganizationBasicDetail> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<HomeCubit>().fetchOrgVerifiedStatus();
    });
  }

  Future<void> _openLocationUpdateMail(BuildContext context) async {
    final profileState = context.read<ProfileCubit>().state;
    final orgName = profileState.companyName.value.text.trim();
    final handle = profileState.companyHandle.value.text.trim();
    final email = profileState.companyEmail.value.text.trim();

    final body =
        'Hello Around You team,\n\n'
        'I would like to request an update to my organization’s registered map location.\n\n'
        'Please find my account details below:\n'
        '- Organization name: ${orgName.isEmpty ? '(not filled)' : orgName}\n'
        '- Organization handle: ${handle.isEmpty ? '(not filled)' : handle}\n'
        '- Account email: ${email.isEmpty ? '(not filled)' : email}\n\n'
        'Describe the correct address or location you need on the map:\n\n\n'
        'Thank you.';

    const subject = 'Request: update organization location';
    // Use encodeComponent (%20 for spaces). queryParameters uses + for spaces,
    // which many mail apps show literally in the body.
    final uri = Uri(
      scheme: 'mailto',
      path: _kOrganizationLocationSupportEmail,
      query:
          'subject=${Uri.encodeComponent(subject)}&body=${Uri.encodeComponent(body)}',
    );

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && context.mounted) {
        AppSnackBar.show(text: 'Could not open your email app.');
      }
    } catch (_) {
      if (context.mounted) {
        AppSnackBar.show(text: 'Could not open your email app.');
      }
    }
  }

  Future<void> _showUpdateLocationConfirmation(BuildContext context) async {
    final isDark = context.isDarkModeOn;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.radiusMultiplier),
          ),
          title: Text(
            'Update organization location?',
            style: CustomTextStyle.body1B(
              color: isDark ? AppColors.neutral09 : AppColors.neutral01,
            ),
          ),
          content: Text(
            'Changing your registered address updates how your organization appears on the map and in local discovery. '
            'Customers rely on this pin to find your premises, so it should match your real-world location. '
            'Are you sure you want to continue and update your location?',
            style: CustomTextStyle.body3R(
              color: isDark ? AppColors.neutral07 : AppColors.neutral05,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(
                'Cancel',
                style: CustomTextStyle.body3M(color: AppColors.neutral05),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                'Continue',
                style: CustomTextStyle.body3M(color: AppColors.primary01),
              ),
            ),
          ],
        );
      },
    );
    if (!context.mounted || confirmed != true) {
      return;
    }
    await _openLocationUpdateMail(context);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkModeOn;
    final ProfileCubit onboardingCubit = context.read<ProfileCubit>();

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
                                    p.orgIsVerified != c.orgIsVerified ||
                                    p.orgVerifiedApiStatus !=
                                        c.orgVerifiedApiStatus,
                            builder: (context, homeState) {
                              if (homeState.orgVerifiedApiStatus !=
                                      ApiStatus.success ||
                                  homeState.orgIsVerified != false) {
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
                                        OrganizationVerificationDialogs.showVerifiedBadgeRequestDialog(
                                          context,
                                          orgName:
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
                          Align(
                            alignment: Alignment.centerRight,
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap:
                                    () => _showUpdateLocationConfirmation(
                                      context,
                                    ),
                                borderRadius: BorderRadius.circular(
                                  8.radiusMultiplier,
                                ),
                                child: Padding(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 8.widthMultiplier,
                                    vertical: 6.heightMultiplier,
                                  ),
                                  child: Text(
                                    'Edit Location',
                                    style: CustomTextStyle.body3M(
                                      color: AppColors.primary01,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              onboardingCubit.pickImage(isOrgsPost: true);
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
                            controller: state.companyName.value,
                            contentPadding: EdgeInsets.all(16.heightMultiplier),
                            disableBorder: true,
                            hint: 'Organization Name',
                            textCapitalization: TextCapitalization.words,

                            onChanged: (value) {},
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
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: 24.heightMultiplier,
                            ),
                            child: CustomTextFieldWithLabel(
                              controller: state.companyPhoneNumber.value,
                              errorText: state.companyPhoneNumber.error,
                              contentPadding: EdgeInsets.all(
                                16.heightMultiplier,
                              ),
                              disableBorder: true,
                              hint: 'Phone Number',
                              inputType: TextInputType.phone,

                              inputFormatters: [
                                LengthLimitingTextInputFormatter(10),
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                              onChanged: (value) {},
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
                            ),
                          ),
                          CustomTextFieldWithLabel(
                            controller: state.companyEmail.value,
                            contentPadding: EdgeInsets.all(16.heightMultiplier),
                            disableBorder: true,
                            isEnabled: false,
                            hint: 'Email',
                            disableFillColor:
                                isDark
                                    ? AppColors.neutral01
                                    : AppColors.neutral07,

                            onChanged: (value) {},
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
                          ),
                          24.toVerticalSizedBox,
                          CustomTextFieldWithLabel(
                            controller: state.companyHandle.value,
                            contentPadding: EdgeInsets.all(16.heightMultiplier),
                            disableBorder: true,
                            hint: 'Organization Handle',
                            disableFillColor:
                                isDark
                                    ? AppColors.neutral01
                                    : AppColors.neutral07,
                            isEnabled: false,
                            errorText: state.companyHandle.error,

                            onChanged: (value) {},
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
                          ),

                          Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: 24.heightMultiplier,
                            ),
                            child: CustomTextFieldWithLabel(
                              controller: TextEditingController(
                                text: state.companyType.value,
                              ),
                              contentPadding: EdgeInsets.all(
                                16.heightMultiplier,
                              ),
                              disableBorder: true,
                              hint: 'Company type',
                              disableFillColor:
                                  isDark
                                      ? AppColors.neutral01
                                      : AppColors.neutral07,
                              isEnabled: false,
                              errorText: state.companyHandle.error,

                              onChanged: (value) {},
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
                            ),

                            //  AppDropdown(
                            //   hintText: 'Company type',
                            //   borderColor:
                            //       isDark
                            //           ? AppColors.neutral09
                            //           : Colors.transparent,

                            //   list: companyListIndex,
                            //   selectedValue:
                            //       state.companyType.value.isEmpty
                            //           ? null
                            //           : state.companyType.value,
                            //   callback: (dynamic value) {
                            //     onboardingCubit.onCompanyTypeChanged(
                            //       value,
                            //       companyListIndex.indexOf(value),
                            //     );
                            //   },

                            //   fillColor:
                            //       isDark
                            //           ? AppColors.neutral01
                            //           : AppColors.neutral07,
                            //   hintTextStyle: CustomTextStyle.body2B(
                            //     color:
                            //         isDark
                            //             ? AppColors.neutral07
                            //             : AppColors.neutral05,
                            //   ),
                            // ),
                          ),
                          CustomTextFieldWithLabel(
                            controller: state.companyBio.value,
                            contentPadding: EdgeInsets.all(16.heightMultiplier),
                            disableBorder: true,
                            hint: 'Bio...',
                            maxLines: 6,

                            onChanged: (value) {},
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
                          ),
                          24.toVerticalSizedBox,
                          // CustomTextFieldWithLabel(
                          //   controller: state.companyWebsiteUrl.value,
                          //   contentPadding: EdgeInsets.all(16.heightMultiplier),
                          //   disableBorder: true,
                          //   hint: 'Organization Website Url',
                          //   errorText: state.companyWebsiteUrl.error,
                          //   hintTextStyle: CustomTextStyle.body2B(
                          //     color: AppColors.neutral05,
                          //   ),
                          //   onChanged: (value) {
                          //     onboardingCubit.onCompanyWebSiteChanged();
                          //   },
                          // ),
                          // 24.toVerticalSizedBox,
                          // CustomTextFieldWithLabel(
                          //   controller: state.companyContactPersonName.value,
                          //   contentPadding: EdgeInsets.all(16.heightMultiplier),
                          //   disableBorder: true,
                          //   hint: 'Name',
                          //   textCapitalization: TextCapitalization.words,

                          //   hintTextStyle: CustomTextStyle.body2B(
                          //     color: AppColors.neutral05,
                          //   ),
                          //   onChanged: (value) {},
                          // ),

                          // Padding(
                          //   padding: EdgeInsets.symmetric(
                          //     vertical: 24.heightMultiplier,
                          //   ),
                          //   child: AppDropdown(
                          //     borderColor: Colors.transparent,
                          //     hintText: 'Designation Type',
                          //     hintTextStyle: CustomTextStyle.body2B(
                          //       color: AppColors.neutral05,
                          //     ),
                          //     list: desType,
                          //     selectedValue:
                          //         state.designationType.value.isEmpty
                          //             ? null
                          //             : state.designationType.value,
                          //     callback: (dynamic value) {
                          //       onboardingCubit.designationTypeChnaged(value);
                          //     },
                          //   ),
                          // ),
                        ],
                      ),
                    ),
                  ),
                  CustomButtonWidget(
                    props: CustomButtonPropsModel(
                      text: LocaleKeys.continues.tr(),
                      isLoading: state.companyProfileApiStatus.isLoading,
                      isDisabled:
                          state.containAdultContent ||
                          state.profilePhotoScanPending,
                      onPressed: () {
                        onboardingCubit.updateOrganizationProfile();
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
