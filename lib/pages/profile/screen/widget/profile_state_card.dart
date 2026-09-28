import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';

class ProfileStatsCard extends StatelessWidget {
  const ProfileStatsCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 44.widthMultiplier),
      padding: EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.semantic08, // Dark background
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildStatItem("54.21k", "Followers"),
          _buildVerticalDivider(),
          _buildStatItem("2.11k", "Posts"),
          _buildVerticalDivider(),
          _buildStatItem("36.40k", "Followers"),
        ],
      ),
    );
  }

  Widget _buildStatItem(String count, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(count, style: CustomTextStyle.body2B(color: AppColors.neutral09)),
        SizedBox(height: 4),
        Text(label, style: CustomTextStyle.body4R(color: AppColors.neutral06)),
      ],
    );
  }

  Widget _buildVerticalDivider() {
    return Container(
      height: 30,
      width: 1,
      color: AppColors.semantic09,
      margin: EdgeInsets.symmetric(horizontal: 8),
    );
  }
}
