import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/shared/extensions/date_extensions.dart';
import 'package:around_you/shared/widgets/app_bottom_sheet.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class UnblockBottomSheet extends StatelessWidget {
  final String profilePhoto;
  final String fullName;
  final String userName;
  final String id;
  final String userType;

  const UnblockBottomSheet({
    super.key,
    required this.fullName,
    required this.id,
    required this.profilePhoto,
    required this.userName,
    required this.userType,
  });

  static void show({
    required String profilePhoto,
    required String fullName,
    required String userName,
    required String id,
    required String userType,
    required bool isDark,
  }) {
    AppBottomSheet.show(
      backgroundColor: isDark ? const Color(0xFF111111) : Colors.white,
      isScrollControlled: true,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: UnblockBottomSheet(
        fullName: fullName,
        profilePhoto: profilePhoto,
        id: id,
        userName: userName,
        userType: userType,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkModeOn;
    final foreground = isDark ? Colors.white : const Color(0xFF151A17);
    final muted = isDark ? const Color(0xFFB5B5B5) : const Color(0xFF626B65);
    final accent = isDark ? const Color(0xFF82DCA3) : AppColors.primary01;
    final surface = isDark ? const Color(0xFF1D1D1D) : const Color(0xFFF2F5F3);
    final name = fullName.trim().isNotEmpty ? fullName : userName;
    final handle = userName.trim().isEmpty
        ? ''
        : userName.startsWith('@')
            ? userName
            : '@$userName';

    return BlocBuilder<ProfileCubit, ProfileState>(
      builder: (context, state) {
        final loading = state.unblockedApiStatus.isLoading;
        return SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: 12, bottom: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isDark
                        ? const Color(0xFF14291C)
                        : const Color(0xFFE8F4EC),
                  ),
                  child: Icon(Icons.lock_open_outlined, color: accent, size: 26),
                ),
                const SizedBox(height: 12),
                Text(
                  'Unblock this account?',
                  textAlign: TextAlign.center,
                  style: CustomTextStyle.body1B(color: foreground),
                ),
                const SizedBox(height: 8),
                Text(
                  'This account will be able to view your profile and interact with you again.',
                  textAlign: TextAlign.center,
                  style: CustomTextStyle.body3R(color: muted)
                      .copyWith(height: 1.4),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      ClipOval(
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: ImageLoader.profileAvatar(
                            profilePhoto,
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name.isEmpty ? 'Unknown account' : name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: CustomTextStyle.body2M(color: foreground)
                                  .copyWith(fontWeight: FontWeight.w600),
                            ),
                            if (handle.isNotEmpty)
                              Text(
                                handle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: CustomTextStyle.body3R(color: muted),
                              ),
                            if (userType.trim().isNotEmpty)
                              Text(
                                userType.capitalize,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: CustomTextStyle.body4R(color: muted),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: loading
                            ? null
                            : () {
                                AppRoutes.appRouter.pop();
                              },
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          foregroundColor: foreground,
                          side: BorderSide(
                            color: isDark
                                ? const Color(0xFF545454)
                                : const Color(0xFFCDD5D0),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FilledButton(
                        onPressed: loading
                            ? null
                            : () async {
                                context.read<ProfileCubit>().unBlockUser(id);
                              },
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary01,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: surface,
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: loading
                            ? SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: accent,
                                  strokeWidth: 2.5,
                                ),
                              )
                            : const Text(
                                'Confirm Unblock',
                                textAlign: TextAlign.center,
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
