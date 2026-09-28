import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';

/// “Get Verified” card (home feed + edit org profile) when the account is not verified.
class OrganizationGetVerifiedBanner extends StatelessWidget {
  const OrganizationGetVerifiedBanner({
    super.key,
    required this.isDark,
    required this.onVerifyNow,
  });

  final bool isDark;
  final VoidCallback onVerifyNow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: 12.widthMultiplier,
        vertical: 12.heightMultiplier,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1A1A1A) : AppColors.neutral09,
        borderRadius: BorderRadius.circular(12.radiusMultiplier),
        border: Border.all(
          color: AppColors.neutral08.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          Icon(
            Icons.star_rounded,
            color: const Color(0xFFFFC107),
            size: 36.widthMultiplier,
          ),
          SizedBox(width: 12.widthMultiplier),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Get Verified',
                  style: CustomTextStyle.body2B(
                    color: isDark ? AppColors.neutral09 : AppColors.neutral01,
                  ),
                ),
                4.toVerticalSizedBox,
                Text(
                  'Boost your visibility in Around You AI',
                  style: CustomTextStyle.body3R(color: AppColors.neutral05),
                ),
              ],
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: const Color(0xFF32A61A),
              foregroundColor: AppColors.neutral09,
              padding: EdgeInsets.symmetric(
                horizontal: 12.widthMultiplier,
                vertical: 8.heightMultiplier,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8.radiusMultiplier),
              ),
            ),
            onPressed: onVerifyNow,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Verify Now',
                  style: CustomTextStyle.body3M(color: AppColors.neutral09),
                ),
                SizedBox(width: 4.widthMultiplier),
                Icon(
                  Icons.arrow_forward,
                  size: 16,
                  color: AppColors.neutral09,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
