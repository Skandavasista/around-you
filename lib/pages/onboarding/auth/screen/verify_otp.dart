import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/enums/button_size_enum.dart';
import 'package:around_you/shared/models/custom_button_props_model.dart';
import 'package:around_you/shared/widgets/buttons/custom_button_widget.dart';
import 'package:around_you/shared/widgets/textfield/custom_pin_input_with_label.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class VerifyOtp extends StatelessWidget {
  const VerifyOtp({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AppColors.neutral10 : AppColors.neutral09,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.neutral10 : AppColors.neutral09,
      ),
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 20.widthMultiplier,
            vertical: 16.heightMultiplier,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                LocaleKeys.verify_phone_number.tr(),
                style: CustomTextStyle.heading2B().copyWith(
                  fontSize: 20.textMultiplier,
                ),
              ),
              12.toVerticalSizedBox,
              RichText(
                text: TextSpan(
                  text: LocaleKeys.please_enter_the_4_digit_code_sent_to.tr(),
                  style: CustomTextStyle.body3R(color: AppColors.neutral04),
                  children: [
                    TextSpan(
                      text: '\n +917 50 123 4567 ',
                      style: CustomTextStyle.body3M(color: AppColors.neutral10),
                    ),
                    TextSpan(
                      text: LocaleKeys.through_SMS.tr(),
                      style: CustomTextStyle.body3R(color: AppColors.neutral04),
                    ),
                  ],
                ),
              ),
              60.toVerticalSizedBox,
              CustomPinInputWithLabel(
                isPinInputCenter: true,
                pinController: TextEditingController(text: "1234"),
              ),
              32.toVerticalSizedBox,
              RichText(
                text: TextSpan(
                  text: LocaleKeys.didn_recieve_a_code.tr(),
                  style: CustomTextStyle.body3R(color: AppColors.neutral04),
                  children: [
                    TextSpan(
                      text: LocaleKeys.resend_SMS.tr(),
                      style: CustomTextStyle.body2M(color: AppColors.primary01),
                    ),
                  ],
                ),
              ),
              Text(
                LocaleKeys.wrong_number.tr(),
                style: CustomTextStyle.body2M(),
              ),
              20.toVerticalSizedBox,
              CustomButtonWidget(
                props: CustomButtonPropsModel(
                  text: LocaleKeys.verify_number.tr(),
                  onPressed: () {},
                  buttonSize: ButtonSize.large,
                  buttonType: ButtonType.primary,
                  radius: 24.radiusMultiplier,
                  color: AppColors.neutral02,
                  textStyle: CustomTextStyle.body2B(color: AppColors.neutral09),
                ),
              ),
              20.toVerticalSizedBox,
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 20.widthMultiplier),
                child: RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    text:
                        '${LocaleKeys.by_continuing_youre_indicating_that_you_accept_our.tr()} ',
                    style: CustomTextStyle.body3R(color: AppColors.neutral04),
                    children: [
                      TextSpan(
                        text: LocaleKeys.terms_of_Use.tr(),
                        style: CustomTextStyle.body3R().copyWith(
                          decoration: TextDecoration.underline,
                        ),
                      ),
                      TextSpan(
                        text: ' ${LocaleKeys.and_our.tr()} ',
                        style: CustomTextStyle.body3R(),
                      ),
                      TextSpan(
                        text: LocaleKeys.privacy_Policy.tr(),
                        style: CustomTextStyle.body3R().copyWith(
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
