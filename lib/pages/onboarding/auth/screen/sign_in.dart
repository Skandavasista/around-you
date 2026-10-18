import 'dart:io';
import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/pages/onboarding/domain/onboarding_cubit.dart';
import 'package:around_you/pages/onboarding/domain/onboarding_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/enums/button_size_enum.dart';
import 'package:around_you/shared/models/custom_button_props_model.dart';
import 'package:around_you/shared/widgets/buttons/app_clickable.dart';
import 'package:around_you/shared/widgets/buttons/custom_button_widget.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class SignInWithPhone extends StatefulWidget {
  const SignInWithPhone({super.key});

  @override
  State<SignInWithPhone> createState() => _SignInWithPhoneState();
}

class _SignInWithPhoneState extends State<SignInWithPhone> {
  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;

  @override
  void initState() {
    super.initState();
    _termsRecognizer =
        TapGestureRecognizer()
          ..onTap = () => AppRoutes.appRouter.push(Routes.termAndCondition);
    _privacyRecognizer =
        TapGestureRecognizer()
          ..onTap = () => AppRoutes.appRouter.push(Routes.privacyPolicy);
  }

  @override
  void dispose() {
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final OnboardingCubit onboardingCubit = context.read<OnboardingCubit>();
    return Scaffold(
      backgroundColor: isDark ? AppColors.neutral10 : AppColors.neutral09,
      body: SafeArea(
        // Bottom inset only: keeps the "Don’t have an account? Create One"
        // link at the end of the column clear of the Android system
        // navigation bar. top is false because the top inset is handled.
        top: false,
        // Android only. This screen already ends with 32pt of its own bottom
        // spacing (16pt of body padding plus a 16pt spacer), which on iOS
        // clears the home indicator by itself - adding the 34pt inset on top of
        // that just left a band of empty space under the link.
        bottom: Platform.isAndroid,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 20.widthMultiplier,
            vertical: 16.heightMultiplier,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              40.toVerticalSizedBox,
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
              12.toVerticalSizedBox,
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.widthMultiplier),
                child: RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    text: "By logging in, you agree to our ",
                    style: CustomTextStyle.body2B(color: AppColors.neutral04),
                    children: [
                      TextSpan(
                        text: "Terms of Service",
                        style: CustomTextStyle.body2B(color: AppColors.primary01),
                        recognizer: _termsRecognizer,
                      ),
                      TextSpan(
                        text: " and ",
                        style: CustomTextStyle.body2B(color: AppColors.neutral04),
                      ),
                      TextSpan(
                        text: "Privacy Policy",
                        style: CustomTextStyle.body2B(color: AppColors.primary01),
                        recognizer: _privacyRecognizer,
                      ),
                    ],
                  ),
                ),
              ),
              16.toVerticalSizedBox,
              ImageLoader.asset(
                ImagePath.signUpWithPhone,
                width: 290.widthMultiplier,
              ),
              Text(
                LocaleKeys.sign_in_to_Around_You.tr(),
                style: CustomTextStyle.heading2B().copyWith(
                  fontSize: 28.textMultiplier,
                ),
              ),
              16.toVerticalSizedBox,
              Text(
                "Login, discover, and share what’s happening around you — from shows, offers, "
                "hotspots, emergencies, lost & found, rentals, and even dropping memories all "
                "within 10–20 km, posted by users, organizations, and bloggers.",
                style: CustomTextStyle.body2R(color: AppColors.neutral04),
                textAlign: TextAlign.center,
              ),
              16.toVerticalSizedBox,
              BlocBuilder<OnboardingCubit, OnboardingState>(
                builder: (context, state) {
                  return CustomButtonWidget(
                    props: CustomButtonPropsModel(
                      isLoading: state.googleLoginApiStatus.isLoading,
                      text: "",
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16.widthMultiplier,
                        ),
                        child: Row(
                          children: [
                            ImageLoader.assetSvg(
                              ImagePath.google,
                              width: 48.imageSizeMultiplier,
                              height: 48.imageSizeMultiplier,
                            ),
                            40.toHorizontalSizedBox,
                            Text(
                              "Login with Google",
                              style: CustomTextStyle.body2B(
                                color: AppColors.neutral09,
                              ),
                            ),
                          ],
                        ),
                      ),
                      onPressed: () {
                        onboardingCubit.signInWithGoogleAndGetFirebaseToken();
                      },
                      buttonSize: ButtonSize.large,
                      buttonType: ButtonType.primary,
                      color: AppColors.semantic12,
                      radius: 100.radiusMultiplier,
                      textStyle: CustomTextStyle.body2B(
                        color: AppColors.neutral09,
                      ),
                    ),
                  );
                },
              ),

              // Apple sign-in, iOS only.
              //
              // This button already existed with the Apple logo and wording,
              // but its onPressed called signInWithGoogleAndGetFirebaseToken —
              // tapping "Login with Apple" started a Google sign-in. It is now
              // wired to Apple, shows its own loading state, and is hidden on
              // Android where Apple sign-in is neither required nor native.
              if (Platform.isIOS) ...[
                // Gap between the Google and Apple buttons. It lives inside the
                // Platform.isIOS guard so Android, where the Apple button is
                // not built, does not get a dangling space after Google.
                16.toVerticalSizedBox,
                BlocBuilder<OnboardingCubit, OnboardingState>(
                  builder: (context, state) {
                    return CustomButtonWidget(
                props: CustomButtonPropsModel(
                  text: "",
                  isLoading: state.appleLoginApiStatus.isLoading,

                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 28.widthMultiplier),
                    child: Row(
                      children: [
                        ImageLoader.assetSvg(
                          ImagePath.apple,
                          width: 28.imageSizeMultiplier,
                          height: 28.imageSizeMultiplier,
                        ),
                        44.toHorizontalSizedBox,
                        Text(
                          "Login with Apple",
                          style: CustomTextStyle.body2B(
                            color: AppColors.neutral09,
                          ),
                        ),
                      ],
                    ),
                  ),
                  onPressed: () {
                    onboardingCubit.signInWithAppleAndGetFirebaseToken();
                  },
                  buttonSize: ButtonSize.large,
                  buttonType: ButtonType.primary,
                  color: AppColors.neutral01,
                  radius: 100.radiusMultiplier,
                  textStyle: CustomTextStyle.body2B(color: AppColors.neutral09),
                ),
                    );
                  },
                ),
              ],
              // 32.toVerticalSizedBox,
              // Text(
              //   LocaleKeys.or_sign_up_using.tr(),
              //   style: CustomTextStyle.body3R(color: AppColors.neutral04),
              //   textAlign: TextAlign.center,
              // ),
              // 32.toVerticalSizedBox,
              // Row(
              //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
              //   children: [
              //     otherSignUpOption(
              //       iconPath: ImagePath.google,
              //       color: Color(0xFFC5331E),
              //       onPressed: () {
              //         onboardingCubit.signInWithGoogleAndGetFirebaseToken();
              //       },
              //     ),
              //     otherSignUpOption(
              //       iconPath: ImagePath.twitter,
              //       color: Color(0xFF55ACE3),
              //       onPressed: () {},
              //     ),
              //     otherSignUpOption(
              //       iconPath: ImagePath.facebook,
              //       color: Color(0xFF4E6297),
              //       onPressed: () {},
              //     ),
              //   ],
              // ),
              Spacer(),
              AppClickable(
                onPressed: () {
                  AppRoutes.appRouter.push(Routes.signWithPhoneNumber);
                },
                child: RichText(
                  text: TextSpan(
                    text: "Don’t have an account? ",
                    style: CustomTextStyle.body4M(color: AppColors.neutral04),
                    children: [
                      TextSpan(
                        text: "Create One",
                        style: CustomTextStyle.body4M(
                          color: AppColors.secondary03,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              16.toVerticalSizedBox,
            ],
          ),
        ),
      ),
    );
  }

  Widget otherSignUpOption({
    required String iconPath,
    required Color color,
    required Function onPressed,
  }) {
    return GestureDetector(
      onTap: () {
        onPressed();
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: 32.widthMultiplier,
          vertical: 8.heightMultiplier,
        ),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(24.radiusMultiplier),
        ),
        child: ImageLoader.assetSvg(iconPath),
      ),
    );
  }
}
