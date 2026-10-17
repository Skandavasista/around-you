import 'package:around_you/constants/constants.dart';
import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/user_notifier/user_cubit.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/home/domain/home_state.dart';
import 'package:around_you/pages/home/screen/widget/custom_home_drawer_tile.dart';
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

class CustomDrawer extends StatelessWidget {
  const CustomDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final isDartMode = context.isDarkMode;
    return Drawer(
      width: 280.widthMultiplier,
      backgroundColor: isDartMode ? AppColors.neutral01 : AppColors.neutral09,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: BlocBuilder<HomeCubit, HomeState>(
        builder: (context, state) {
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 262.heightMultiplier,
                width: double.infinity,
                decoration: BoxDecoration(gradient: AppGradients.blueGradient),
                child: Center(
                  child: ImageLoader.asset(
                    ImagePath.logo,
                    height: 152.heightMultiplier,
                    width: 145.widthMultiplier,
                  ),
                ),
              ),
              16.toVerticalSizedBox,
              if (context.read<HomeCubit>().state.userType ==
                  UserType.user) ...[
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24.widthMultiplier),
                  child: Text(
                    "Activity",
                    style: CustomTextStyle.body2M(color: AppColors.neutral12),
                  ),
                ),

                CustomHomeDrawerTile(
                  imageIconPath: ImagePath.user,
                  title: "My Activity",
                  onTap: () {
                    AppRoutes.appRouter.push(Routes.myActivities);
                  },
                ),
                // Gives the Settings heading below the same breathing room the
                // Activity heading gets from the spacer under the logo —
                // without it Settings butts straight against this tile, which
                // only carries 8px of bottom padding.
                //
                // Inside this block on purpose: organization and blogger
                // accounts skip the whole Activity section, and Settings then
                // follows the logo spacer directly, which is already correct.
                16.toVerticalSizedBox,
              ],

              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.widthMultiplier),
                child: Text(
                  "Settings",
                  style: CustomTextStyle.body2M(color: AppColors.neutral12),
                ),
              ),

              CustomHomeDrawerTile(
                imageIconPath: ImagePath.setting,
                title: "Your Settings",
                onTap: () {
                  AppRoutes.appRouter.push(Routes.settings);
                },
              ),
              // Padding(
              //   padding: EdgeInsets.symmetric(horizontal: 24.widthMultiplier),
              //   child: Text(
              //     "Support",
              //     style: CustomTextStyle.body2M(color: AppColors.neutral12),
              //   ),
              // ),

              // CustomHomeDrawerTile(
              //   imageIconPath: ImagePath.link,
              //   title: "Help Center",
              //   onTap: () {},
              // ),
              // Padding(
              //   padding: EdgeInsets.symmetric(horizontal: 24.widthMultiplier),
              //   child: Text(
              //     "About",
              //     style: CustomTextStyle.body2M(color: AppColors.neutral12),
              //   ),
              // ),

              // CustomHomeDrawerTile(
              //   imageIconPath: ImagePath.vector,
              //   title: "About us",
              //   onTap: () {
              //     AppRoutes.appRouter.push(Routes.unBlockUser);
              //   },
              // ),
              // CustomHomeDrawerTile(
              //   imageIconPath: ImagePath.undo,
              //   title: "Privacy policy",
              //   onTap: () {},
              //   backImageIconPath: ImagePath.tlink,
              // ),
              // CustomHomeDrawerTile(
              //   imageIconPath: ImagePath.undo,
              //   title: "Terms and Condition",
              //   onTap: () {},
              //   backImageIconPath: ImagePath.tlink,
              // ),
              // CustomHomeDrawerTile(
              //   imageIconPath: ImagePath.support,
              //   title: "Contact us",
              //   onTap: () {},
              // ),
              if (context.read<HomeCubit>().state.userType == UserType.user)
                CustomHomeDrawerTile(
                  imageIconPath: ImagePath.podium,
                  title: "Public LeaderBoard",
                  onTap: () {
                    AppRoutes.appRouter.push(Routes.leaderBoard);
                  },
                ),

              CustomHomeDrawerTile(
                imageIconPath: ImagePath.podium,
                iconData: Icons.dark_mode_outlined,
                title: "Dark Mode",
                onTap: () {
                  // AppRoutes.appRouter.push(Routes.leaderBoard);
                },
              ),

              const Spacer(),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.widthMultiplier),
                child: CustomButtonWidget(
                  props: CustomButtonPropsModel(
                    text: "",
                    onPressed: () {
                      context.read<UserCubit>().logOut();
                    },
                    buttonSize: ButtonSize.medium,
                    buttonType: ButtonType.primary,
                    radius: 100.radiusMultiplier,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Log out ",
                          style: CustomTextStyle.body2B(
                            color: AppColors.neutral09,
                          ),
                        ),
                        ImageLoader.assetSvg(
                          ImagePath.logout,
                          color: AppColors.neutral09,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              32.toVerticalSizedBox,
            ],
          );
        },
      ),
    );
  }
}
