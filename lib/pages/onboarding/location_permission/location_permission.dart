import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/user_notifier/user_cubit.dart';
import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/pages/onboarding/domain/onboarding_cubit.dart';
import 'package:around_you/pages/onboarding/domain/onboarding_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/enums/button_size_enum.dart';
import 'package:around_you/shared/models/custom_button_props_model.dart';
import 'package:around_you/shared/widgets/buttons/custom_button_widget.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';

class LocationPermissionSreen extends StatefulWidget {
  const LocationPermissionSreen({super.key});

  @override
  State<LocationPermissionSreen> createState() => _LocationPermissionState();
}

class _LocationPermissionState extends State<LocationPermissionSreen> {
  @override
  void initState() {
    super.initState();
    // Deliberately does NOT request the permission here.
    //
    // This used to call locationPermission() on entry, so the system dialog
    // appeared the instant the screen opened — before the user had read what
    // location is used for, and with no in-app way to decline. Google Play's
    // Prominent Disclosure rule requires the explanation to come first and the
    // request to follow an affirmative action, which is now the button below.
    saveRoute();
  }

  /// Requested only after the user taps the button on this screen, which
  /// follows the disclosure shown right after login.
  Future<LocationPermission> _requestLocationPermission() async {
    final existing = await Geolocator.checkPermission();
    if (existing == LocationPermission.whileInUse ||
        existing == LocationPermission.always) {
      return existing;
    }
    return Geolocator.requestPermission();
  }

  void saveRoute() async {
    context.read<UserCubit>().saveUserLastScreenRoutes(Routes.onboarding);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: Padding(
          padding: EdgeInsets.all(25.widthMultiplier),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(
                  top: 145.heightMultiplier,
                  bottom: 45.heightMultiplier,
                ),
                child: ImageLoader.assetSvg(ImagePath.locationPermission),
              ),
              Text(
                LocaleKeys
                    .we_need_it_so_we_can_show_all_the_great_posts_nearby_you
                    .tr(),
                style: CustomTextStyle.body3R(
                  color: isDark ? AppColors.neutral09 : AppColors.neutral10,
                ),
              ),
              Spacer(),
              BlocBuilder<OnboardingCubit, OnboardingState>(
                builder: (context, state) {
                  return CustomButtonWidget(
                    props: CustomButtonPropsModel(
                      text: LocaleKeys.set_location_Services.tr(),
                      onPressed: () async {
                        // The affirmative action: ask now, having explained why.
                        final permission = await _requestLocationPermission();
                        if (!context.mounted) return;
                        if (permission == LocationPermission.whileInUse ||
                            permission == LocationPermission.always) {
                          context.read<OnboardingCubit>().updateUserProfile(
                            lat: double.parse('12.9629'),
                            long: double.parse('77.5775'),
                          );
                        }
                        // Declining must not trap the user on this screen:
                        // onboarding continues either way, and location is asked
                        // for again at the point it is actually needed.
                        AppRoutes.appRouter.go(Routes.interest);
                      },
                      buttonType: ButtonType.primary,
                      buttonSize: ButtonSize.large,
                      radius: 24.radiusMultiplier,
                      color: AppColors.secondary02,
                      textStyle: CustomTextStyle.body2SemiBold(
                        color: AppColors.neutral09,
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
}
