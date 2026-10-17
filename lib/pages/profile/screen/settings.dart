import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/pages/profile/screen/widget/delete_pop.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/enums/button_size_enum.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/models/custom_button_props_model.dart';
import 'package:around_you/shared/widgets/buttons/custom_button_widget.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class Settings extends StatefulWidget {
  const Settings({super.key});

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  late final ProfileCubit profileCubit;
  UserType? userType;
  @override
  initState() {
    super.initState();
    profileCubit = context.read<ProfileCubit>();

    setState(() {
      userType = context.read<HomeCubit>().state.userType;
    });
    if (userType == UserType.user) {
      profileCubit.getLocation();
      profileCubit.getProfile();
    } else if (userType == UserType.blogger) {
      profileCubit.getEditBloggerProfile();
    } else if (userType == UserType.organization) {
      profileCubit.getEditOrganizationProfile();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Scaffold(
      backgroundColor: isDark ? Colors.black : AppColors.neutral09,
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: isDark ? Colors.black : AppColors.neutral09,
        title: Text("Settings", style: CustomTextStyle.body1B()),
      ),
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: Column(
          children: [
            12.toVerticalSizedBox,
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    settingCard(
                      icon: ImagePath.user,
                      title: 'Edit Profile',
                      onPressed: () {
                        if (userType == UserType.user) {
                          AppRoutes.appRouter.push(Routes.editProfile);
                        } else if (userType == UserType.blogger) {
                          AppRoutes.appRouter.push(Routes.editBloggerProfile);
                        } else if (userType == UserType.organization) {
                          AppRoutes.appRouter.push(
                            Routes.editOrganizationProfile,
                          );
                        }
                      },
                      isDart: isDark,
                    ),
                    if (userType == UserType.blogger)
                      settingCard(
                        icon: ImagePath.user,
                        title: 'Followers',
                        onPressed: () {
                          AppRoutes.appRouter.push(
                            Routes.bloggerFollowedByUser,
                          );
                        },
                        isDart: isDark,
                      ),
                    settingCard(
                      icon: ImagePath.blockUser,
                      title: 'Blocked Account',
                      onPressed: () {
                        AppRoutes.appRouter.push(Routes.unBlockUser);
                      },
                      isDart: isDark,
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.widthMultiplier,
                      ),
                      child: Text(
                        "About",
                        style: CustomTextStyle.body2M(
                          color: AppColors.neutral12,
                        ),
                      ),
                    ),
                    settingCard(
                      icon: ImagePath.vector,
                      title: 'About Us',
                      onPressed: () {
                        AppRoutes.appRouter.push(Routes.aboutUs);
                      },
                      isDart: isDark,
                    ),
                    settingCard(
                      icon: ImagePath.undo,
                      title: 'Privacy Policy',
                      onPressed: () {
                        AppRoutes.appRouter.push(Routes.privacyPolicy);
                      },
                      isDart: isDark,
                    ),
                    settingCard(
                      icon: ImagePath.undo,
                      title: 'Term and Condition',
                      isDart: isDark,
                      onPressed: () {
                        AppRoutes.appRouter.push(Routes.termAndCondition);
                      },
                    ),
                    settingCard(
                      icon: ImagePath.support,
                      title: 'Contact us',
                      onPressed: () {
                        AppRoutes.appRouter.push(Routes.contactUs);
                      },
                      isDart: isDark,
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 16.widthMultiplier,
                      ),
                      child: Text(
                        "Support",
                        style: CustomTextStyle.body2M(
                          color: AppColors.neutral12,
                        ),
                      ),
                    ),

                    settingCard(
                      icon: ImagePath.link,
                      title: "Help Center",
                      onPressed: () {
                        AppRoutes.appRouter.push(Routes.helpCenter);
                      },
                      isDart: isDark,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 20.heightMultiplier,
                vertical: 20.heightMultiplier,
              ),
              child: BlocBuilder<ProfileCubit, ProfileState>(
                buildWhen:
                    (previous, current) =>
                        previous.deleteApiStatus != current.deleteApiStatus,
                builder: (context, state) {
                  final bool isDeleting = state.deleteApiStatus.isLoading;
                  return CustomButtonWidget(
                    props: CustomButtonPropsModel(
                      text: "Delete Account",
                      buttonSize: ButtonSize.large,
                      buttonType: ButtonType.primary,
                      isLoading: isDeleting,
                      isDisabled: isDeleting,
                      color: AppColors.primary01,
                      textStyle: CustomTextStyle.body2B(
                        color: AppColors.neutral09,
                      ),
                      onPressed: () {
                        DeletePopUp.show(context: context);
                      },
                    ),
                  );
                },
              ),
            ),
            12.toVerticalSizedBox,
          ],
        ),
      ),
    );
  }

  Widget settingCard({
    required String icon,
    required String title,
    required Function onPressed,
    required bool isDart,
  }) {
    return GestureDetector(
      onTap: () {
        onPressed();
      },
      child: ListTile(
        leading: ImageLoader.assetSvg(
          icon,
          color: isDart ? AppColors.neutral08 : AppColors.neutral05,
        ),
        title: Text(title, style: CustomTextStyle.body2R()),
        trailing: Icon(
          Icons.arrow_forward_ios,
          size: 16.widthMultiplier,
          color: isDart ? AppColors.neutral08 : AppColors.neutral05,
        ),
      ),
    );
  }
}
