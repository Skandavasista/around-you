import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/user_notifier/user_cubit.dart';
import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';

import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  @override
  void initState() {
    super.initState();
    saveRoute();
  }

  void saveRoute() async {
    context.read<UserCubit>().saveUserLastScreenRoutes(Routes.onboarding);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SafeArea(
      child: Scaffold(
        backgroundColor:
            Theme.of(context).brightness == Brightness.dark
                ? AppColors.neutral10
                : AppColors.neutral09,
        body: Stack(
          children: [
            ImageLoader.asset(ImagePath.ob7, width: 140.widthMultiplier),
            Positioned(
              top: 50.heightMultiplier,
              left: 0,
              right: 0,
              child: Align(
                alignment: Alignment.topCenter,
                child: RichText(
                  text: TextSpan(
                    text: LocaleKeys.around.tr(),
                    style: CustomTextStyle.heading2B(
                      color: isDark ? AppColors.neutral09 : AppColors.neutral10,
                    ),
                    children: [
                      TextSpan(
                        text: ' ${LocaleKeys.you.tr()}',
                        style: CustomTextStyle.heading2B(
                          color: AppColors.primary01,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.topRight,

              child: ImageLoader.asset(
                ImagePath.ob11,
                width: 140.widthMultiplier,
              ),
            ),
            Positioned(
              bottom: 140.heightMultiplier,
              child: Align(
                alignment: Alignment.topLeft,
                child: ImageLoader.asset(
                  ImagePath.ob15,
                  width: 70.widthMultiplier,
                ),
              ),
            ),
            Positioned(
              bottom: 120.heightMultiplier,
              left: 0,
              right: 0,
              child: Align(
                alignment: Alignment.bottomRight,
                child: ImageLoader.asset(ImagePath.ob12),
              ),
            ),

            Positioned(
              top: 90.widthMultiplier,
              left: 0,
              right: 40,
              child: Align(
                alignment: Alignment.centerRight,
                child: ImageLoader.asset(
                  ImagePath.ob4,
                  width: 45.widthMultiplier,
                ),
              ),
            ),

            Positioned(
              top: 100.heightMultiplier,
              left: -10.widthMultiplier,
              child: ImageLoader.asset(
                ImagePath.ob6,
                width: 65.widthMultiplier,
                height: 65.heightMultiplier,
              ),
            ),
            Positioned(
              top: 130.heightMultiplier,
              left: 0,
              right: 0,
              child: Align(
                alignment: Alignment.topCenter,
                child: ImageLoader.asset(
                  ImagePath.ob13,
                  width: 250.widthMultiplier,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            Positioned(
              top: 160.widthMultiplier,
              left: 0,
              right: 0,
              child: Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 4.widthMultiplier,
                    vertical: 8.heightMultiplier,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.neutral09,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(12.radiusMultiplier),
                      topRight: Radius.circular(12.radiusMultiplier),
                      bottomRight: Radius.circular(12.radiusMultiplier),
                    ),
                  ),
                  child: Text(
                    LocaleKeys.something_crazy.tr(),
                    style: CustomTextStyle.body3SemiBold(
                      color: AppColors.neutral10,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 300.widthMultiplier,
              left: 0,
              right: 0,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 2.widthMultiplier,
                    vertical: 12.heightMultiplier,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.neutral09,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(8.radiusMultiplier),
                      bottomLeft: Radius.circular(8.radiusMultiplier),
                      bottomRight: Radius.circular(8.radiusMultiplier),
                    ),
                  ),
                  child: Text(
                    LocaleKeys.know_whats_going_near_you.tr(),
                    style: CustomTextStyle.body4SemiBold(
                      color: AppColors.neutral10,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 410..heightMultiplier,
              left: 20.widthMultiplier,
              child: ImageLoader.asset(
                ImagePath.ob1,
                width: 60.widthMultiplier,
                height: 60.heightMultiplier,
              ),
            ),
            Positioned(
              top: 310.widthMultiplier,
              left: 0,
              right: 0,
              child: Align(
                alignment: Alignment.centerRight,
                child: ImageLoader.asset(
                  ImagePath.ob10,
                  width: 60.widthMultiplier,
                  height: 60.heightMultiplier,
                ),
              ),
            ),
            Positioned(
              top: 290.widthMultiplier,
              left: 0,
              right: 55.widthMultiplier,
              child: Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: EdgeInsets.all(6.widthMultiplier),
                  decoration: BoxDecoration(
                    color: AppColors.neutral09,
                    borderRadius: BorderRadius.only(
                      topRight: Radius.circular(12.radiusMultiplier),
                      bottomLeft: Radius.circular(12.radiusMultiplier),
                      bottomRight: Radius.circular(12.radiusMultiplier),
                    ),
                  ),
                  child: ImageLoader.asset(
                    ImagePath.ob3,
                    width: 40.widthMultiplier,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 200,
              child: Align(
                alignment: Alignment.center,
                child: SizedBox(
                  width: 250.widthMultiplier,
                  child: Text(
                    "From local moments to trending vibes — discover shows, offers, hotspots,"
                    "emergencies, lost and found, rentals, and memories. Explore within 10 km as a"
                    "user and reach up to 20 km as an organization or blogger",
                    style: CustomTextStyle.body2R(
                      color: isDark ? AppColors.neutral09 : AppColors.neutral10,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 110,
              child: Align(
                alignment: Alignment.center,
                child: GestureDetector(
                  onTap: () {
                    AppRoutes.appRouter.push(Routes.signWithPhoneNumber);
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 70.widthMultiplier,
                      vertical: 12.heightMultiplier,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.neutral09 : AppColors.neutral10,
                      borderRadius: BorderRadius.circular(12.widthMultiplier),
                    ),
                    child: Text(
                      LocaleKeys.sign_up.tr(),
                      style: CustomTextStyle.heading3M(
                        color:
                            isDark ? AppColors.neutral10 : AppColors.neutral09,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 40,
              child: Align(
                alignment: Alignment.center,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 80.widthMultiplier,
                    vertical: 12.heightMultiplier,
                  ),
                  child: Text(
                    LocaleKeys.log_in.tr(),
                    style: CustomTextStyle.heading3M(
                      color: isDark ? AppColors.neutral09 : AppColors.neutral10,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 375.widthMultiplier,
              left: 0,
              right: 0,
              child: Align(
                alignment: Alignment.center,
                child: SizedBox(
                  width: 250.widthMultiplier,
                  child: Text(
                    LocaleKeys.see_what_buzzing_around_you.tr(),
                    style: CustomTextStyle.heading2M(
                      color: isDark ? AppColors.neutral09 : AppColors.neutral10,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 30.heightMultiplier,
              child: Align(
                alignment: Alignment.centerRight,
                child: ImageLoader.asset(
                  ImagePath.ob5,
                  width: 75.widthMultiplier,
                  height: 75.heightMultiplier,
                ),
              ),
            ),

            Positioned(
              left: 0,
              right: 20.widthMultiplier,
              bottom: 0,
              child: Align(
                alignment: Alignment.centerRight,
                child: ImageLoader.asset(ImagePath.ob8),
              ),
            ),
            Positioned(
              left: 0,

              bottom: 0,
              child: Align(
                alignment: Alignment.centerRight,
                child: ImageLoader.asset(
                  ImagePath.ob9,
                  width: 150.widthMultiplier,
                ),
              ),
            ),
            Positioned(
              left: 100.widthMultiplier,

              bottom: 0,
              child: Align(
                alignment: Alignment.center,
                child: ImageLoader.asset(
                  ImagePath.ob2,
                  width: 40.widthMultiplier,
                ),
              ),
            ),

            Positioned(
              top: 145.heightMultiplier,
              left: 45.widthMultiplier,
              right: 0,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 4.widthMultiplier,
                    vertical: 2.heightMultiplier,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.neutral09,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(8.widthMultiplier),
                      topRight: Radius.circular(8.widthMultiplier),
                      bottomLeft: Radius.circular(8.widthMultiplier),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.neutral07,

                        blurRadius: 2,

                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: ImageLoader.assetSvg(ImagePath.ob14),
                ),
              ),
            ),
            // Positioned(
            //   bottom: 245.heightMultiplier,
            //   left: 0,
            //   right: 0,
            //   child: Row(
            //     mainAxisAlignment: MainAxisAlignment.center,
            //     children: [
            //       silder(isSelected: true),
            //       silder(isSelected: false),
            //       silder(isSelected: false),
            //     ],
            //   ),
            // ),

            // ImageLoader.asset(
            //   ImagePath.ob12,
            //   width: 75.widthMultiplier,
            //   height: 75.heightMultiplier,
            // ),
          ],
        ),
      ),
    );
  }

  Widget silder({required bool isSelected}) {
    return Container(
      width: isSelected ? 20.widthMultiplier : 10.widthMultiplier,
      height: isSelected ? 6.heightMultiplier : 10.heightMultiplier,
      margin: EdgeInsets.symmetric(horizontal: 4.widthMultiplier),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.primary01 : AppColors.neutral07,
        borderRadius: BorderRadius.circular(8.radiusMultiplier),
      ),
    );
  }
}
