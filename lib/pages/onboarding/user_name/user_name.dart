import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/enums/button_size_enum.dart';
import 'package:around_you/shared/models/custom_button_props_model.dart';
import 'package:around_you/shared/widgets/buttons/custom_button_widget.dart';
import 'package:around_you/shared/widgets/textfield/custom_text_field_with_label.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class CreateUserName extends StatelessWidget {
  const CreateUserName({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AppColors.neutral10 : AppColors.neutral09,
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: Padding(
          padding: EdgeInsets.all(20.widthMultiplier),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              48.toVerticalSizedBox,
              Center(
                child: Text(
                  LocaleKeys.create_your_username.tr(),
                  style: CustomTextStyle.heading2M(
                    color: isDark ? AppColors.neutral09 : AppColors.neutral10,
                  ),
                ),
              ),
              8.toVerticalSizedBox,
              Text(
                LocaleKeys
                    .pick_a_username_to_use_on_around_you_choose_carefully_you_wont_change_it_later
                    .tr(),
                style: CustomTextStyle.body3R(
                  color: isDark ? AppColors.neutral09 : AppColors.neutral04,
                ),
              ),
              32.toVerticalSizedBox,
              CustomTextFieldWithLabel(
                controller: TextEditingController(),
                disableBorder: true,
                title: LocaleKeys.username.tr(),
                titleTextStyle: CustomTextStyle.body2M(
                  color: isDark ? AppColors.neutral09 : AppColors.neutral10,
                ),
                helperText:
                    LocaleKeys.perfect_name_its_not_taken_so_its_all_yours.tr(),
                hintTextStyle: CustomTextStyle.body4R(
                  color: AppColors.supporting13,
                ),
              ),
              24.toVerticalSizedBox,
              Text(
                LocaleKeys.suggested_names_check_out_these_usernames.tr(),
                style: CustomTextStyle.body4R(
                  color: isDark ? AppColors.neutral09 : AppColors.neutral10,
                ),
              ),
              Spacer(),
              CustomButtonWidget(
                props: CustomButtonPropsModel(
                  text: LocaleKeys.continues.tr(),
                  onPressed: () {
                    AppRoutes.appRouter.push(Routes.whatBringAroundYou);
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
              20.toVerticalSizedBox,
            ],
          ),
        ),
      ),
    );
  }
}
