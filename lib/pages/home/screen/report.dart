import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ReportOptions extends StatelessWidget {
  /// What is being reported. An enum so a comment report cannot be filed as a
  /// post, which is what happened while this was a free-text string.
  final ReportEntityType entityType;

  /// The id of that post or comment — not the id of whatever contains it.
  final String entityId;

  const ReportOptions({
    super.key,
    required this.entityType,
    required this.entityId,
  });

  final List<String> reportReasons = const [
    "I just don't like it",
    "Bullying or unwanted contact",
    "Suicide, self-injury or eating disorders",
    "Violence, hate or exploitation",
    "Selling or promoting restricted items",
    "Nudity or sexual activity",
    "Scam, fraud or spam",
    "False information",
    "Intellectual property",
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Scaffold(
      backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
      body: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            20.toVerticalSizedBox,
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Text(
                    "Report",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Subtext
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                entityType == ReportEntityType.comment
                    ? "Why are you reporting this comment?"
                    : "Why are you reporting this post?",
                style: CustomTextStyle.body2B(color: AppColors.neutral01),
              ),
            ),
            12.toVerticalSizedBox,
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                "Your report is anonymous. "
                "If someone is in immediate danger, call the local emergency services - don't wait.",
                style: CustomTextStyle.body2R(color: AppColors.neutral04),
              ),
            ),
            const SizedBox(height: 12),

            // Report Reasons
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: reportReasons.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  return ListTile(
                    title: Text(
                      reportReasons[index],
                      style: CustomTextStyle.body2R(
                        color:
                            isDark ? AppColors.neutral09 : AppColors.neutral01,
                      ),
                    ),
                    onTap: () {
                      // Handle option tap here
                      // Who is reporting is derived in the cubit from the
                      // signed-in account; the sheet only says what.
                      context.read<HomeCubit>().reportUser(
                        entityType: entityType,
                        entityId: entityId,
                        reportingReason: reportReasons[index],
                      );
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("Reported: ${reportReasons[index]}"),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
