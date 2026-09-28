// part of 'lib/shared/widgets/buttons/app_clickable.dart';

part of '../shared/widgets/buttons/app_clickable.dart';

class AppHapticService {
  AppHapticService._();

  void hapticLight() {
    HapticFeedback.lightImpact();
  }

  void hapticMedium() {
    HapticFeedback.mediumImpact();
  }

  void hapticHeavy() {
    HapticFeedback.heavyImpact();
  }

  void hapticVibrate() {
    HapticFeedback.vibrate();
  }

  void selectionClick() {
    HapticFeedback.selectionClick();
  }
}
