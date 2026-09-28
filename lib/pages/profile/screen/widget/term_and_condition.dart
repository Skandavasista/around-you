import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';

class TermAndCondition extends StatelessWidget {
  const TermAndCondition({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text("Term and Condition", style: CustomTextStyle.body1B()),
        backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: 16.widthMultiplier,
          vertical: 16.heightMultiplier,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionHeading("Acceptable Use"),
            const _Bullet(
              "Do not post illegal, abusive, fraudulent or misleading content.",
            ),
            const _Bullet(
              "Do not impersonate any individual or organisation.",
            ),
            const _Bullet("Do not infringe intellectual property rights."),
            const _Bullet(
              "Do not misuse the platform or spam other users.",
            ),
            const _SectionHeading("Content & Community"),
            const _Bullet(
              "Users are responsible for the accuracy of rental listings, "
              "business listings, food blogs and other user-generated content.",
            ),
            const _Bullet(
              "Food blogs should reflect genuine experiences and should not "
              "intentionally mislead users.",
            ),
            const _Bullet(
              "Businesses are responsible for the accuracy of their listings, "
              "offers and contact information.",
            ),
            const _Bullet(
              "Around You may remove content that violates these Terms or "
              "Community Guidelines.",
            ),
            const _SectionHeading("AI Disclaimer"),
            const _Paragraph(
              "AI-generated responses are provided for informational purposes "
              "only and should not be considered professional, legal, medical "
              "or financial advice.",
            ),
            const _SectionHeading("Copyright & Intellectual Property"),
            const _Paragraph(
              "Users retain ownership of their content but grant Around You a "
              "non-exclusive licence to host, process and display it to operate "
              "the platform. Users must not upload content that infringes the "
              "rights of others.",
            ),
            const _SectionHeading("Safety"),
            const _Paragraph(
              "Emergency features must not be misused. False emergency reports "
              "or harmful content may result in account suspension or removal.",
            ),
            const _SectionHeading("Subscriptions & Refunds"),
            const _Paragraph(
              "If premium subscriptions are introduced, billing, cancellation "
              "and refunds will be governed by applicable law and the payment "
              "provider's policies.",
            ),
            const _SectionHeading("Grievances"),
            const _Paragraph(
              "For complaints, privacy requests or grievances, contact: "
              "support@aroundyou.co.in.",
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        top: 20.heightMultiplier,
        bottom: 8.heightMultiplier,
      ),
      child: Text(text, style: CustomTextStyle.body1B()),
    );
  }
}

class _Paragraph extends StatelessWidget {
  const _Paragraph(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.heightMultiplier),
      child: Text(text, style: CustomTextStyle.body2R()),
    );
  }
}

class _Bullet extends StatelessWidget {
  const _Bullet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.heightMultiplier),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 6.heightMultiplier),
            child: Container(
              width: 6.widthMultiplier,
              height: 6.widthMultiplier,
              decoration: BoxDecoration(
                color: AppColors.primary01,
                shape: BoxShape.circle,
              ),
            ),
          ),
          12.toHorizontalSizedBox,
          Expanded(child: Text(text, style: CustomTextStyle.body2R())),
        ],
      ),
    );
  }
}
