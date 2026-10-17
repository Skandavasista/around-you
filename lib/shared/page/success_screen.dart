import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/enums/button_size_enum.dart';
import 'package:around_you/shared/models/custom_button_props_model.dart';
import 'package:around_you/shared/widgets/buttons/custom_button_widget.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';

class SuccessScreenParam {
  final String? title;
  final String? subTitle;
  final bool? isSubscriptionDuePayment;

  SuccessScreenParam({
    this.title,
    this.subTitle,
    this.isSubscriptionDuePayment,
  });
}

class SuccessScreen extends StatelessWidget {
  final SuccessScreenParam? param;
  const SuccessScreen({super.key, this.param});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              //----------ANIMATION
              ImageLoader.lottie(
                '',
                height: 125.heightMultiplier,
                width: 125.widthMultiplier,
              ),

              //------------TITLE
              Text(param?.title ?? '', style: CustomTextStyle.heading2R()),
              20.toVerticalSizedBox,

              //-------------SUBTITLE
              Text(
                param?.subTitle ?? '',
                style: CustomTextStyle.heading4R(color: AppColors.neutral04),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 24.widthMultiplier,
          vertical: 16.heightMultiplier,
        ),
        child: CustomButtonWidget(
          props: CustomButtonPropsModel(
            onPressed: () {
              if (param?.isSubscriptionDuePayment ?? false) {
                // AppRoutes.appRouter.go(Routes.dashboard);
              } else {
                // AppRoutes.appRouter.go(Routes.uploadDocument, extra: false);
              }
            },
            text: '',
            textStyle: CustomTextStyle.body1M(color: AppColors.neutral01),
            buttonSize: ButtonSize.large,
            buttonType: ButtonType.primary,
          ),
        ),
      ),
    );
  }
}
