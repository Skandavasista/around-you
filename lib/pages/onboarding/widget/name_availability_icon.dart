import 'package:around_you/pages/onboarding/domain/onboarding_state.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:flutter/material.dart';

/// Trailing icon for a username/handle field reflecting its availability:
/// a spinner while checking, a green check when available, a red cancel when
/// taken or the check failed, and nothing while idle.
class NameAvailabilityIcon extends StatelessWidget {
  final NameAvailability status;
  const NameAvailabilityIcon(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case NameAvailability.checking:
        return Padding(
          padding: EdgeInsets.only(right: 16.widthMultiplier),
          child: SizedBox(
            width: 20.widthMultiplier,
            height: 20.widthMultiplier,
            child: const CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      case NameAvailability.available:
        return Padding(
          padding: EdgeInsets.only(right: 16.widthMultiplier),
          child: Icon(
            Icons.check_circle_outline,
            size: 32.imageSizeMultiplier,
            color: AppColors.semantic02,
          ),
        );
      case NameAvailability.taken:
      case NameAvailability.error:
        return Padding(
          padding: EdgeInsets.only(right: 16.widthMultiplier),
          child: Icon(
            Icons.cancel_outlined,
            size: 32.imageSizeMultiplier,
            color: AppColors.primary01,
          ),
        );
      case NameAvailability.idle:
        return const SizedBox.shrink();
    }
  }
}
