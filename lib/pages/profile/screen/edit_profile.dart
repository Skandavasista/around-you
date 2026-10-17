import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/enums/button_size_enum.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/models/custom_button_props_model.dart';
import 'package:around_you/shared/widgets/buttons/app_clickable.dart';
import 'package:around_you/shared/widgets/buttons/custom_button_widget.dart';
import 'package:around_you/shared/widgets/dialog/app_dialog.dart';
import 'package:around_you/shared/widgets/dropdown/app_dropdown.dart';
import 'package:around_you/shared/widgets/textfield/custom_text_field_with_label.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class EditProfile extends StatelessWidget {
  const EditProfile({super.key});

  @override
  Widget build(BuildContext context) {
    final ProfileCubit profileCubit = context.read<ProfileCubit>();
    final isDark = context.isDarkMode;
    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        context.read<ProfileCubit>().getLocation();
        context.read<HomeCubit>().roleBasedAccess(
          isUserProfileNeedToCall: false,
        );
      },
      child: Scaffold(
        backgroundColor: isDark ? Colors.black : AppColors.neutral09,
        appBar: AppBar(
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Text("Edit Profile", style: CustomTextStyle.body1B()),
          backgroundColor: isDark ? Colors.black : AppColors.neutral09,
        ),
        body: SafeArea(
          // Bottom inset only: keeps anything pinned to the bottom - a Continue
          // button, an input bar, a sign-in link - clear of the system navigation
          // bar. top is false because the top inset is already handled.
          top: false,
          child: BlocBuilder<ProfileCubit, ProfileState>(
            builder: (context, state) {
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.widthMultiplier),
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          children: [
                            16.toVerticalSizedBox,
                            GestureDetector(
                              onTap: () {
                                profileCubit.pickImage(isUserPost: true);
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
                                      padding: EdgeInsets.all(
                                        12.widthMultiplier,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary01,
                                        shape: BoxShape.circle,
                                      ),
                                      child: ImageLoader.assetSvg(
                                        ImagePath.edit,
                                      ),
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
                                  onTap: () => profileCubit.removeProfilePic(),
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
                              contentPadding: EdgeInsets.all(
                                16.heightMultiplier,
                              ),
                              disableBorder: isDark,

                              hint: LocaleKeys.names.tr(),
                              fillcolor:
                                  isDark
                                      ? AppColors.neutral01
                                      : AppColors.neutral09,
                              hintTextStyle: CustomTextStyle.body2B(
                                color:
                                    isDark
                                        ? AppColors.neutral07
                                        : AppColors.neutral05,
                              ),
                              onChanged: (value) {
                                profileCubit.onNameChanged();
                              },

                              inputType: TextInputType.name,
                              textCapitalization: TextCapitalization.words,
                              errorText: state.nameController.error,
                              controllerTextStyle: CustomTextStyle.body2M(
                                color:
                                    isDark
                                        ? AppColors.neutral08
                                        : AppColors.neutral05,
                              ),
                              title: "Your Name",
                              titleTextStyle: CustomTextStyle.body2M(
                                color:
                                    isDark
                                        ? AppColors.neutral07
                                        : AppColors.neutral05,
                              ),
                              floatingLabelBehavior:
                                  FloatingLabelBehavior.never,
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
                                          ? AppColors.neutral07
                                          : AppColors.neutral05,
                                ),
                                iconColor:
                                    isDark
                                        ? AppColors.neutral09
                                        : AppColors.neutral05,
                                selectedValue:
                                    state.genderController.value.text.isEmpty
                                        ? null
                                        : state.genderController.value.text,
                                fillColor: Colors.transparent,
                                errorText: state.genderController.error,
                                hintText: LocaleKeys.genders.tr(),
                                hintTextStyle: CustomTextStyle.body2B(
                                  color:
                                      isDark
                                          ? AppColors.neutral08
                                          : AppColors.neutral05,
                                ),
                                borderColor: AppColors.neutral09,
                                list: [
                                  LocaleKeys.males.tr(),
                                  LocaleKeys.females.tr(),
                                  LocaleKeys.others.tr(),
                                ],
                                callback: (value) {
                                  profileCubit.onGenderChanged(value ?? '');
                                },
                              ),
                            ),
                            AppClickable(
                              onPressed: profileCubit.onDobTapped,
                              child: AbsorbPointer(
                                child: CustomTextFieldWithLabel(
                                  errorText: state.dobController.error,
                                  controller: state.dobController.value,
                                  disableBorder: isDark,
                                  hint: LocaleKeys.birthday.tr(),
                                  contentPadding: EdgeInsets.all(
                                    16.heightMultiplier,
                                  ),
                                  controllerTextStyle: CustomTextStyle.body2M(
                                    color:
                                        isDark
                                            ? AppColors.neutral08
                                            : AppColors.neutral05,
                                  ),
                                  hintTextStyle: CustomTextStyle.body2B(
                                    color:
                                        isDark
                                            ? AppColors.neutral08
                                            : AppColors.neutral05,
                                  ),
                                  suffix: Padding(
                                    padding: EdgeInsets.only(
                                      right: 16.widthMultiplier,
                                    ),
                                    child: Icon(
                                      Icons.keyboard_arrow_down_outlined,
                                    ),
                                  ),
                                  title: "Birthday",
                                  fillcolor:
                                      isDark
                                          ? AppColors.neutral01
                                          : AppColors.neutral09,
                                  titleTextStyle: CustomTextStyle.body2M(
                                    color:
                                        isDark
                                            ? AppColors.neutral07
                                            : AppColors.neutral05,
                                  ),
                                  floatingLabelBehavior:
                                      FloatingLabelBehavior.never,
                                ),
                              ),
                            ),
                            12.toVerticalSizedBox,

                            CustomTextFieldWithLabel(
                              isEnabled: false,
                              disableFillColor:
                                  isDark
                                      ? AppColors.neutral01
                                      : AppColors.neutral09,
                              errorText: state.usernameController.error,
                              controller: state.usernameController.value,
                              floatingLabelBehavior:
                                  FloatingLabelBehavior.never,
                              disableBorder: false,
                              fillcolor:
                                  isDark
                                      ? AppColors.neutral01
                                      : AppColors.neutral09,
                              title: LocaleKeys.username.tr(),
                              onChanged: (value) {
                                // onboardingCubit.onUserName();
                              },
                              controllerTextStyle: CustomTextStyle.body2M(
                                color:
                                    isDark
                                        ? AppColors.neutral06
                                        : AppColors.neutral05,
                              ),
                              titleTextStyle: CustomTextStyle.body2M(
                                color:
                                    isDark
                                        ? AppColors.neutral07
                                        : AppColors.neutral05,
                              ),

                              hintTextStyle: CustomTextStyle.body4R(
                                color:
                                    isDark
                                        ? AppColors.neutral07
                                        : AppColors.neutral05,
                              ),
                            ),
                            12.toVerticalSizedBox,
                            AppClickable(
                              onPressed: () {
                                if (state.location) {
                                  AppRoutes.appRouter.push(
                                    Routes.searchPlace,
                                    extra: true,
                                  );
                                } else {
                                  showDialog(
                                    context: context,
                                    builder:
                                        (context) => AppDialog(
                                          backgroundColor:
                                              isDark
                                                  ? AppColors.neutral01
                                                  : AppColors.neutral09,
                                          width: 300.widthMultiplier,
                                          dialogTitle: 'Location Update Rule',
                                          child: Padding(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 20.widthMultiplier,
                                            ),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  "You can update your location only 3 times in a year, with at least 5 days between updates.",
                                                  style:
                                                      CustomTextStyle.body2R(),
                                                ),
                                                16.toVerticalSizedBox,
                                                Text(
                                                  state.locationReason,
                                                  style:
                                                      CustomTextStyle.body2R(),
                                                ),
                                                16.toVerticalSizedBox,
                                                Row(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.end,
                                                  children: [
                                                    ElevatedButton(
                                                      onPressed: () {
                                                        Navigator.of(
                                                          context,
                                                        ).pop();
                                                      },
                                                      child: Text("OK"),
                                                    ),
                                                  ],
                                                ),
                                                16.toVerticalSizedBox,
                                              ],
                                            ),
                                          ),
                                        ),
                                  );
                                }
                              },
                              child: AbsorbPointer(
                                child: CustomTextFieldWithLabel(
                                  controller: state.locationController.value,
                                  contentPadding: EdgeInsets.all(
                                    16.heightMultiplier,
                                  ),
                                  disableBorder: isDark,
                                  isEnabled: state.location,
                                  controllerTextStyle: CustomTextStyle.body2M(
                                    color: AppColors.neutral05,
                                  ),
                                  disableFillColor:
                                      isDark
                                          ? AppColors.neutral01
                                          : AppColors.neutral09,
                                  hint: "Location",
                                  fillcolor: Colors.transparent,
                                  hintTextStyle: CustomTextStyle.body2B(
                                    color: AppColors.neutral05,
                                  ),
                                  onChanged: (value) {},

                                  inputType: TextInputType.name,
                                  textCapitalization: TextCapitalization.words,
                                  errorText: state.nameController.error,
                                  title: "Location",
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
                            24.toVerticalSizedBox,
                            userChoose(
                              title: [
                                "Fashion and Style",
                                "Food and Drink",
                                "Tech",
                                "Fitness and Recreation",
                                "Sports",
                                "Education",

                                "Home and Living",
                                "Going Out",
                                "StayingIn",
                                "Traveling",

                                "Nature and Outdoors",
                                "Pets",
                                "Yoga and Meditation",
                                "Movies and TV",
                                "Music",
                                "Gaming",
                                "Entertainment",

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
                    CustomButtonWidget(
                      props: CustomButtonPropsModel(
                        text: LocaleKeys.continues.tr(),
                        onPressed: () {
                          profileCubit.updateProfile();
                          profileCubit.getLocation();
                        },
                        buttonType: ButtonType.primary,
                        isDisabled:
                            state.containAdultContent ||
                            state.profilePhotoScanPending ||
                            state.selectedInterest.length < 3,
                        buttonSize: ButtonSize.large,
                        isLoading: state.unblockedApiStatus.isLoading,
                        color: AppColors.secondary02,
                        radius: 100.radiusMultiplier,
                        textStyle: CustomTextStyle.body2SemiBold(
                          color: AppColors.neutral09,
                        ),
                      ),
                    ),
                    32.toVerticalSizedBox,
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget userChoose({required List<String> title, required bool isDark}) {
    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        return Wrap(
          children: [
            ...List.generate(title.length, (index) {
              return GestureDetector(
                onTap: () {
                  context.read<ProfileCubit>().onSelectedInterest(title[index]);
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
                        state.selectedInterest.contains(title[index])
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
                              : state.selectedInterest.contains(title[index])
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
