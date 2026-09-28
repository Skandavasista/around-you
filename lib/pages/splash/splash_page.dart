import 'package:around_you/constants/constants.dart';
import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/core/user_notifier/user_cubit.dart';
import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/pages/bottom_navigation/domain/botton_navigation_cubit.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:around_you/utils/storage_utils.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  bool travelMode = false;
  late AnimationController _controller;
  @override
  void initState() {
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();

    isTraveledModeOn();
    final UserCubit user = context.read<UserCubit>();
    Future.delayed(Duration(seconds: 2), () {
      user.checkIfUserLoggedIn();
    });

    super.initState();
  }

  void isTraveledModeOn() async {
    context.read<HomeCubit>().userTypeStatus(ApiStatus.loading);
    final data = await SecureStorage.instance.readBool(AppStrings.travelMode);
    final userType = await SecureStorage.instance.read(AppStrings.userType);
    context.read<BottomNavigationCubit>().isUser(userType == 'user');
    context.read<BottomNavigationCubit>().selectedIndex();

    context.read<HomeCubit>().userTypeStatus(ApiStatus.success);
    setState(() {
      travelMode = data;
      context.read<HomeCubit>().onUserType(userType ?? '');
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AppColors.neutral10 : AppColors.neutral09,
      body: Container(
        decoration: BoxDecoration(
          gradient:
              travelMode
                  ? AppGradients.blueGradient
                  : LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors:
                        isDark
                            ? [
                              AppColors.secondary01,
                              AppColors.secondary01,

                              AppColors.neutral10,
                            ]
                            : [Colors.transparent, Colors.transparent],
                  ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Center(
              child: RotationTransition(
                turns: _controller,
                child: ImageLoader.asset(
                  ImagePath.logo,
                  width: 120.heightMultiplier,
                ),
              ),
            ),
            12.toVerticalSizedBox,
            RichText(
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
          ],
        ),
      ),
    );
  }
}
