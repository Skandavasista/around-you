import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/core/user_notifier/user_cubit.dart';
import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/pages/onboarding/domain/onboarding_cubit.dart';
import 'package:around_you/pages/onboarding/domain/onboarding_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/routes.dart';

import 'package:around_you/shared/enums/button_size_enum.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/models/custom_button_props_model.dart';
import 'package:around_you/shared/widgets/buttons/app_clickable.dart';
import 'package:around_you/shared/widgets/buttons/custom_button_widget.dart';
import 'package:around_you/shared/widgets/dropdown/app_dropdown.dart';
import 'package:around_you/shared/widgets/textfield/custom_text_field_with_label.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shimmer/shimmer.dart';

class BasicDetailScreen extends StatefulWidget {
  const BasicDetailScreen({super.key});

  @override
  State<BasicDetailScreen> createState() => _BasicDetailScreenState();
}

class _BasicDetailScreenState extends State<BasicDetailScreen> {
  @override
  void initState() {
    super.initState();
    saveRoute();
  }

  void saveRoute() async {
    context.read<UserCubit>().saveUserLastScreenRoutes(Routes.basicDetail);
  }

  /// Trailing icon reflecting username availability while typing.
  Widget? _availabilitySuffix(NameAvailability status) {
    switch (status) {
      case NameAvailability.checking:
        return Padding(
          padding: EdgeInsets.only(right: 16.widthMultiplier),
          child: SizedBox(
            width: 20.widthMultiplier,
            height: 20.widthMultiplier,
            child: const CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      case NameAvailability.available:
        return Padding(
          padding: EdgeInsets.only(right: 16.widthMultiplier),
          child: Icon(
            Icons.check_circle_outline,
            size: 32.imageSizeMultiplier,
            color: AppColors.semantic02,
          ),
        );
      case NameAvailability.taken:
      case NameAvailability.error:
        return Padding(
          padding: EdgeInsets.only(right: 16.widthMultiplier),
          child: Icon(
            Icons.cancel_outlined,
            size: 32.imageSizeMultiplier,
            color: AppColors.primary01,
          ),
        );
      case NameAvailability.idle:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final OnboardingCubit onboardingCubit = context.read<OnboardingCubit>();
    final isDark = context.isDarkMode;
    return Scaffold(
      backgroundColor: isDark ? AppColors.neutral10 : AppColors.neutral09,
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: BlocBuilder<OnboardingCubit, OnboardingState>(
          builder: (context, state) {
            return Padding(
              padding: EdgeInsets.all(20.widthMultiplier),
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          40.toVerticalSizedBox,
                          LinearProgressIndicator(
                            value: 0.4,
                            backgroundColor: AppColors.neutral06,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColors.primary01,
                            ),
                            minHeight: 5,
                            borderRadius: BorderRadius.circular(
                              5,
                            ), // Rounded corners
                          ),
                          24.toVerticalSizedBox,

                          Center(
                            child: Text(
                              LocaleKeys.add_your_profile_picture.tr(),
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
                                onboardingCubit.pickImage(isUserPost: true);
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
                          20.toVerticalSizedBox,
                          CustomTextFieldWithLabel(
                            controller: state.nameController.value,
                            contentPadding: EdgeInsets.all(16.heightMultiplier),
                            disableBorder: false,
                            hint: LocaleKeys.names.tr(),
                            fillcolor: Colors.transparent,
                            hintTextStyle: CustomTextStyle.body2B(
                              color: AppColors.neutral05,
                            ),
                            onChanged: (value) {
                              onboardingCubit.onNameChanged();
                            },

                            inputType: TextInputType.name,
                            textCapitalization: TextCapitalization.words,
                            errorText: state.nameController.error,
                            controllerTextStyle: CustomTextStyle.body2R(
                              color:
                                  isDark
                                      ? AppColors.neutral09
                                      : AppColors.neutral01,
                            ),
                            title: "Your Name",
                            titleTextStyle: CustomTextStyle.body2M(
                              color:
                                  isDark
                                      ? AppColors.neutral09
                                      : AppColors.neutral01,
                            ),
                            floatingLabelBehavior: FloatingLabelBehavior.never,
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              vertical: 12.heightMultiplier,
                            ),
                            child: AppDropdown(
                              title: "Your Gender",
                              titleTextStyle: CustomTextStyle.body2M(
                                color:
                                    isDark
                                        ? AppColors.neutral09
                                        : AppColors.neutral01,
                              ),
                              selectedValue:
                                  state.genderController.value.text.isNotEmpty
                                      ? state.genderController.value.text
                                      : null,

                              fillColor: Colors.transparent,
                              errorText: state.genderController.error,
                              hintText: LocaleKeys.genders.tr(),
                              hintTextStyle: CustomTextStyle.body2B(
                                color:
                                    isDark
                                        ? AppColors.neutral09
                                        : AppColors.neutral01,
                              ),

                              list: [
                                LocaleKeys.males.tr(),
                                LocaleKeys.females.tr(),
                                LocaleKeys.others.tr(),
                              ],
                              callback: (value) {
                                onboardingCubit.onGenderChanged(value ?? '');
                              },
                            ),
                          ),
                          AppClickable(
                            onPressed: onboardingCubit.onDobTapped,
                            child: AbsorbPointer(
                              child: CustomTextFieldWithLabel(
                                errorText: state.dobController.error,
                                controller: state.dobController.value,
                                disableBorder: false,
                                hint: LocaleKeys.birthday.tr(),
                                contentPadding: EdgeInsets.all(
                                  16.heightMultiplier,
                                ),

                                hintTextStyle: CustomTextStyle.body2B(
                                  color:
                                      isDark
                                          ? AppColors.neutral09
                                          : AppColors.neutral05,
                                ),
                                controllerTextStyle: CustomTextStyle.body2R(
                                  color:
                                      isDark
                                          ? AppColors.neutral09
                                          : AppColors.neutral01,
                                ),
                                suffix: Padding(
                                  padding: EdgeInsets.only(
                                    right: 16.widthMultiplier,
                                  ),
                                  child: Icon(Icons.keyboard_arrow_down_outlined),
                                ),
                                title: "Birthday",
                                fillcolor: Colors.transparent,
                                titleTextStyle: CustomTextStyle.body2M(
                                  color:
                                      isDark
                                          ? AppColors.neutral09
                                          : AppColors.neutral01,
                                ),
                                floatingLabelBehavior:
                                    FloatingLabelBehavior.never,
                              ),
                            ),
                          ),
                          12.toVerticalSizedBox,
                          CustomTextFieldWithLabel(
                            errorText: state.usernameController.error,
                            controller: state.usernameController.value,
                            floatingLabelBehavior: FloatingLabelBehavior.never,
                            disableBorder: false,
                            title: LocaleKeys.username.tr(),
                            onChanged: (value) {
                              onboardingCubit.onUserName();
                            },
                            titleTextStyle: CustomTextStyle.body2M(
                              color:
                                  isDark
                                      ? AppColors.neutral09
                                      : AppColors.neutral10,
                            ),
                            controllerTextStyle: CustomTextStyle.body2R(
                              color:
                                  isDark
                                      ? AppColors.neutral09
                                      : AppColors.neutral01,
                            ),
                            helperText:
                                state.nameAvailability ==
                                        NameAvailability.available
                                    ? LocaleKeys
                                        .perfect_name_its_not_taken_so_its_all_yours
                                        .tr()
                                    : null,
                            hintTextStyle: CustomTextStyle.body4R(
                              color: AppColors.supporting13,
                            ),
                            suffix: _availabilitySuffix(state.nameAvailability),
                            fillcolor: Colors.transparent,
                          ),
                          24.toVerticalSizedBox,
                          Text(
                            LocaleKeys.suggested_names_check_out_these_usernames
                                .tr(),
                            style: CustomTextStyle.body4R(
                              color:
                                  isDark
                                      ? AppColors.neutral09
                                      : AppColors.neutral10,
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
                                    onboardingCubit.onSuggestUserNameTapped(
                                      state
                                              .suggestUserNameModel
                                              ?.suggestions?[index] ??
                                          "",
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
                        ],
                      ),
                    ),
                  ),
                  Builder(
                    builder: (context) {
                      final bool disabled =
                          state.containAdultContent ||
                          state.profilePhotoScanPending ||
                          state.nameAvailability != NameAvailability.available;
                      return CustomButtonWidget(
                        props: CustomButtonPropsModel(
                          text: LocaleKeys.continues.tr(),
                          isLoading: state.basicDetailApiStatus.isLoading,
                          // Enable only when the username is confirmed available.
                          isDisabled: disabled,
                          onPressed: () {
                            onboardingCubit.createProfile();
                          },
                          buttonType: ButtonType.primary,
                          buttonSize: ButtonSize.large,
                          radius: 100.radiusMultiplier,
                          color: AppColors.secondary02,
                          textStyle: CustomTextStyle.body2SemiBold(
                            color:
                                disabled
                                    ? AppColors.neutral01
                                    : AppColors.neutral09,
                          ),
                        ),
                      );
                    },
                  ),
                  12.toVerticalSizedBox,
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
