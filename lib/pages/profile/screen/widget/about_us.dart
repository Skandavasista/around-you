import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';

class AboutUs extends StatelessWidget {
  const AboutUs({super.key});

  static const List<String> _features = [
    'Discover restaurants, food offers and food blogs.',
    'Explore local events.',
    'Upload and discover rental properties.',
    'Discover businesses and local services.',
    'Share regular posts, memories, emergency updates and Lost & Found posts.',
    'Use AI-powered local search.',
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text("About Us", style: CustomTextStyle.body1B()),
        backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
      ),
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: 16.widthMultiplier,
            vertical: 16.heightMultiplier,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Around You is an AI-powered hyperlocal discovery platform that "
                "helps people discover what's happening around them in real time.",
                style: CustomTextStyle.body2R(),
              ),
              16.toVerticalSizedBox,
              ..._features.map((feature) => _FeatureItem(text: feature)),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureItem extends StatelessWidget {
  const _FeatureItem({required this.text});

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
