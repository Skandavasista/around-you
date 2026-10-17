import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';

class HelpCenter extends StatelessWidget {
  const HelpCenter({super.key});

  static const List<_Faq> _faqs = [
    _Faq(
      question: "What can I discover?",
      answer:
          "Restaurants, food offers, food blogs, rentals, businesses, local "
          "events, memories, Lost & Found, emergency posts and AI-powered "
          "recommendations.",
    ),
    _Faq(
      question: "How do Regular Post privacy settings work?",
      answer:
          "Local: Primarily discoverable within 10 km, but may be accessible "
          "beyond that if shared by other users.\n"
          "Public: Visible to all Around You users.",
    ),
    _Faq(
      question: "How do I upload a rental?",
      answer:
          "Open the Rentals category, add details, upload photos and publish.",
    ),
    _Faq(
      question: "How do I report content?",
      answer: "Open the content, tap the menu and select Report.",
    ),
    _Faq(
      question: "How do I delete my account?",
      answer: "Go to Settings → Delete Account.",
    ),
    _Faq(question: "Need help?", answer: "Email support@aroundyou.co.in"),
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text("Help Center", style: CustomTextStyle.body1B()),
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
            children: [for (final faq in _faqs) _FaqItem(faq: faq)],
          ),
        ),
      ),
    );
  }
}

class _Faq {
  const _Faq({required this.question, required this.answer});

  final String question;
  final String answer;
}

class _FaqItem extends StatelessWidget {
  const _FaqItem({required this.faq});

  final _Faq faq;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 20.heightMultiplier),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            faq.question,
            style: CustomTextStyle.body2M(color: AppColors.neutral12),
          ),
          6.toVerticalSizedBox,
          Text(faq.answer, style: CustomTextStyle.body2R()),
        ],
      ),
    );
  }
}
