import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/widgets/app_bottom_sheet.dart';

import 'package:around_you/style/constants/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MeidaSelectionBottomSheet extends StatelessWidget {
  final VoidCallback onCameraTap;
  final VoidCallback onGalleryTap;
  const MeidaSelectionBottomSheet({
    super.key,
    required this.onCameraTap,
    required this.onGalleryTap,
  });
  static void show({
    required VoidCallback onCameraTap,
    required VoidCallback onGalleryTap,
    required bool isDark,
  }) {
    AppBottomSheet.show(
      backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
      isScrollControlled: true,
      padding: EdgeInsets.symmetric(horizontal: 20.widthMultiplier),
      child: MeidaSelectionBottomSheet(
        onCameraTap: onCameraTap,
        onGalleryTap: onGalleryTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildOption(
                    context,
                    icon: Icons.camera_alt,
                    label: "Camera",
                    onTap: onCameraTap,
                  ),
                  _buildOption(
                    context,
                    icon: Icons.photo,
                    label: "Gallery",
                    onTap: onGalleryTap,
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOption(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.pop(context);
        onTap();
      },
      child: Column(
        children: [
          CircleAvatar(
            backgroundColor: AppColors.primary01,
            radius: 30,
            child: Icon(icon, size: 30, color: AppColors.neutral09),
          ),
          const SizedBox(height: 8),
          Text(label),
        ],
      ),
    );
  }
}
