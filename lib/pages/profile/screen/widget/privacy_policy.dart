import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';

class PrivacyPolicy extends StatelessWidget {
  const PrivacyPolicy({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text("Privacy Policy", style: CustomTextStyle.body1B()),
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
            Text(
              "Around You processes personal data in accordance with applicable "
              "Indian laws, including the Digital Personal Data Protection Act, "
              "2023 (DPDP Act).",
              style: CustomTextStyle.body2R(),
            ),
            const _SectionHeading("Information We Collect"),
            const _Bullet(
              "Account information (name, email, phone number if provided, "
              "profile photo).",
            ),
            const _Bullet("Location information to provide nearby content."),
            const _Bullet(
              "User-generated content including posts, rentals, food blogs, "
              "business listings, offers, events, memories, comments, photos "
              "and videos.",
            ),
            const _Bullet(
              "Device, diagnostic and analytics information.",
            ),
            const _SectionHeading("Visibility of Regular Posts"),
            const _Paragraph(
              "Local: Local posts are primarily discoverable by users within a "
              "10 km radius of the post location. Once published, local posts "
              "may also be accessible beyond this radius if shared through "
              "supported sharing features by other users.",
            ),
            const _Paragraph(
              "Public: Public posts are visible to all Around You users.",
            ),
            const _SectionHeading("Platform Services"),
            const _Bullet(
              "Rental listings may be displayed based on location and search "
              "preferences.",
            ),
            const _Bullet(
              "Business listings and food blogs may be recommended using "
              "location, relevance and user preferences.",
            ),
            const _Bullet(
              "AI features use the minimum information required to generate "
              "responses.",
            ),
            const _Bullet(
              "Emergency and Lost & Found posts may receive broader visibility "
              "where necessary for community benefit.",
            ),
            const _SectionHeading("Data Sharing, Retention & Rights"),
            const _Paragraph(
              "We do not sell personal information. We may share limited "
              "information with trusted service providers (such as AWS, "
              "Firebase, Google Maps Platform, analytics providers and AI "
              "providers) solely to operate the platform.",
            ),
            const _Paragraph(
              "Deleted accounts and content are initially soft deleted and may "
              "be retained for recovery, fraud prevention, legal compliance "
              "and security before permanent deletion.",
            ),
            const _Paragraph(
              "Users may access, correct or delete their personal information "
              "and withdraw consent where permitted by law.",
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
