import 'package:around_you/constants/constants.dart';
import 'package:around_you/core/user_notifier/user_cubit.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/service/camera_service/camera_permission.dart';
import 'package:around_you/service/location_service/location_permission.dart';
import 'package:around_you/service/notification_service/notification_permission.dart';
import 'package:around_you/shared/enums/button_size_enum.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/models/custom_button_props_model.dart';
import 'package:around_you/shared/widgets/buttons/custom_button_widget.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/storage_utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// One permission, described the way Google Play's Prominent Disclosure
/// requirement asks for: what is accessed, what it is used for, and when.
class _PermissionCopy {
  const _PermissionCopy({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;
}

/// Prominent disclosure, shown once after login and before the app requests any
/// runtime permission.
///
/// Google Play requires that an in-app disclosure precede the system permission
/// dialog for sensitive data, stating what is accessed and why, and offering a
/// genuine choice. The onboarding location screen used to call
/// `Geolocator.requestPermission()` straight from `initState`, so the system
/// dialog appeared with no explanation and no way to decline in-app — which is
/// exactly what the policy prohibits.
///
/// "Not now" is a real choice: it continues into the app without requesting
/// anything. Each feature still asks for its own permission at the point of
/// use, so declining here costs the user nothing up front.
class PermissionDisclosureScreen extends StatelessWidget {
  const PermissionDisclosureScreen({super.key});

  /// Only the permissions this app actually requests at runtime:
  /// location (geolocator / Permission.locationWhenInUse), camera
  /// (Permission.camera) and notifications (FirebaseMessaging).
  static const List<_PermissionCopy> _permissions = [
    _PermissionCopy(
      icon: Icons.location_on_outlined,
      title: 'Location',
      body:
          'Around You uses your device location to show posts, places and '
          'people near you, and to tag posts you create with where they '
          'happened. Your location is only used while you are using the app — '
          'it is never collected in the background.',
    ),
    _PermissionCopy(
      icon: Icons.photo_camera_outlined,
      title: 'Camera and photos',
      body:
          'Around You needs your camera and photo library so you can add '
          'pictures and videos to the posts you create. Media is only accessed '
          'when you choose to add it to a post.',
    ),
    _PermissionCopy(
      icon: Icons.notifications_none,
      title: 'Notifications',
      body:
          'Around You sends notifications about replies to your posts, new '
          'messages, and activity near you. You can turn these off at any time.',
    ),
  ];

  /// Records that the disclosure was answered, then hands control back to the
  /// normal post-login routing.
  ///
  /// [accepted] is the difference between the two buttons: only an affirmative
  /// answer goes on to request anything.
  ///
  /// Both prompts used to fire before sign-in — notifications from
  /// `App.initState` at launch, location from the sign-up screen's initState —
  /// so the user met two system dialogs having been told nothing. They are
  /// asked for here instead, after the explanation above and only on Continue.
  ///
  /// All three listed above are requested, in the order they are listed, so
  /// what the user just read matches what they are then asked.
  ///
  /// Awaited one after the other: the OS queues a second dialog raised while
  /// the first is still up, and the user sees them stacked or the second
  /// silently dropped. Each helper also returns early when the permission has
  /// already been answered, so nothing shows a dialog twice.
  Future<void> _finish(BuildContext context, {required bool accepted}) async {
    await SecureStorage.instance.saveBool(
      AppStrings.permissionDisclosureShown,
      true,
    );
    if (accepted) {
      // Same order as the list above: location, camera, notifications.
      await requestLocationPermission();
      await requestCameraPermission();
      await requestNotificationPermission();
    }
    if (!context.mounted) return;
    context.read<UserCubit>().checkIfUserLoggedIn();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final bodyColor = isDark ? AppColors.neutral07 : AppColors.neutral03;

    return Scaffold(
      backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.widthMultiplier),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              32.toVerticalSizedBox,
              Text('Before you start', style: CustomTextStyle.heading4M()),
              12.toVerticalSizedBox,
              Text(
                'Around You asks for a few permissions so the app can work. '
                'Here is exactly what each one is used for. You can decline '
                'any of them and still use the app.',
                style: CustomTextStyle.body2R(color: bodyColor),
              ),
              24.toVerticalSizedBox,
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final permission in _permissions) ...[
                        _PermissionTile(
                          permission: permission,
                          isDark: isDark,
                          bodyColor: bodyColor,
                        ),
                        20.toVerticalSizedBox,
                      ],
                      Text(
                        'We never sell your data. You can change any of these '
                        'permissions later in your device settings.',
                        style: CustomTextStyle.body3R(color: bodyColor),
                      ),
                      24.toVerticalSizedBox,
                    ],
                  ),
                ),
              ),
              CustomButtonWidget(
                props: CustomButtonPropsModel(
                  text: 'Continue',
                  onPressed: () => _finish(context, accepted: true),
                  buttonType: ButtonType.primary,
                  buttonSize: ButtonSize.large,
                  radius: 24.radiusMultiplier,
                  color: AppColors.secondary02,
                  textStyle: CustomTextStyle.body2SemiBold(
                    color: AppColors.neutral09,
                  ),
                ),
              ),
              8.toVerticalSizedBox,
              // A genuine decline: nothing is requested and the app still opens.
              // Centered: the Column is crossAxisAlignment.start, so without
              // this the link sits hard against the left edge while the
              // primary button above it spans the full width.
              Align(
                alignment: Alignment.center,
                child: TextButton(
                  onPressed: () => _finish(context, accepted: false),
                  child: Text(
                    'Not now',
                    style: CustomTextStyle.body2M(color: bodyColor),
                  ),
                ),
              ),
              8.toVerticalSizedBox,
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({
    required this.permission,
    required this.isDark,
    required this.bodyColor,
  });

  final _PermissionCopy permission;
  final bool isDark;
  final Color bodyColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: EdgeInsets.all(8.widthMultiplier),
          decoration: BoxDecoration(
            color: AppColors.primary01.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10.radiusMultiplier),
          ),
          child: Icon(
            permission.icon,
            size: 18.widthMultiplier,
            color: AppColors.primary01,
          ),
        ),
        12.toHorizontalSizedBox,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(permission.title, style: CustomTextStyle.body2SemiBold()),
              4.toVerticalSizedBox,
              Text(
                permission.body,
                style: CustomTextStyle.body3R(color: bodyColor),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
