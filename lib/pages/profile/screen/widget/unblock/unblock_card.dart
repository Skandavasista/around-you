import 'package:around_you/pages/profile/screen/widget/unblock/unblock_bottom_sheet.dart';
import 'package:around_you/shared/extensions/date_extensions.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';

class UnblockCard extends StatelessWidget {
  final String profilePhoto;
  final String fullName;
  final String userName;
  final String id;
  final String userType;

  const UnblockCard({
    super.key,
    required this.fullName,
    required this.id,
    required this.profilePhoto,
    required this.userName,
    required this.userType,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkModeOn;
    final foreground = isDark ? Colors.white : const Color(0xFF151A17);
    final muted = isDark ? const Color(0xFFB5B5B5) : const Color(0xFF626B65);
    final accent = isDark ? const Color(0xFF82DCA3) : AppColors.primary01;
    final name = fullName.trim().isNotEmpty ? fullName : userName;
    final handle = userName.trim().isEmpty
        ? ''
        : userName.startsWith('@')
            ? userName
            : '@$userName';

    void openConfirmation() {
      UnblockBottomSheet.show(
        isDark: isDark,
        profilePhoto: profilePhoto,
        id: id,
        userName: userName,
        fullName: fullName,
        userType: userType,
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: openConfirmation,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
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
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      name.isEmpty ? 'Unknown account' : name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: CustomTextStyle.body2M(color: foreground)
                          .copyWith(fontWeight: FontWeight.w600),
                    ),
                    if (handle.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        handle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: CustomTextStyle.body3R(color: muted),
                      ),
                    ],
                    if (userType.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        userType.capitalize,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: CustomTextStyle.body4R(color: muted),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              TextButton(
                onPressed: openConfirmation,
                style: TextButton.styleFrom(
                  foregroundColor: accent,
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                child: Text(
                  'Unblock',
                  style: CustomTextStyle.body2B(color: accent)
                      .copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
