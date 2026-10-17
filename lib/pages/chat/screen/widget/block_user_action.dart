import 'package:around_you/pages/chat/domain/chat_cubit.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/snack_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Blocking a chat peer, shared by the two places that offer it: the detail
/// screen's overflow menu and a long press on an inbox row.
///
/// Kept in one file so the confirmation wording and the failure handling
/// cannot drift apart. Blocking is a safety action — if the two entry points
/// disagreed about whether it had worked, one of them would be lying.
abstract final class BlockUserAction {
  /// Asks for confirmation, blocks, and reports the outcome.
  ///
  /// Returns true only when the block actually went through, so a caller can
  /// decide what to do next (the detail screen leaves the thread; the inbox
  /// stays put and lets the guard refresh re-render the row).
  ///
  /// Returns false when the user cancelled as well as when the call failed —
  /// callers should treat it as "nothing changed", not as an error.
  static Future<bool> confirmAndBlock(
    BuildContext context, {
    required String otherUserId,
    required String otherUserName,
  }) async {
    if (otherUserId.isEmpty) return false;
    final isDark = context.isDarkMode;
    final name = otherUserName.trim().isEmpty ? 'this account' : otherUserName;

    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.radiusMultiplier),
            ),
            title: Text('Block $name?', style: CustomTextStyle.body1B()),
            content: Text(
              'You will not be able to message each other, and they will not '
              'see your posts. You can unblock them later from Settings.',
              style: CustomTextStyle.body3R(
                color: isDark ? AppColors.neutral07 : AppColors.neutral04,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(
                  'Cancel',
                  style: CustomTextStyle.body3M(
                    color: isDark ? AppColors.neutral05 : AppColors.neutral03,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(
                  'Block',
                  style: CustomTextStyle.body3M(color: AppColors.semantic01),
                ),
              ),
            ],
          ),
    );

    if (confirmed != true || !context.mounted) return false;

    final ok = await context.read<ChatCubit>().blockUser(otherUserId);
    if (!context.mounted) return ok;

    // Never report a block that did not happen: the point of the feature is
    // that someone believes they are protected afterwards.
    AppSnackBar.show(
      text:
          ok ? '$name has been blocked' : 'Could not block. Please try again.',
    );
    return ok;
  }

  /// The long-press sheet on an inbox row.
  ///
  /// A sheet rather than a popup menu because a long press has no anchor the
  /// user aimed at, so there is nowhere sensible to hang a menu from.
  static Future<bool> showInboxMenu(
    BuildContext context, {
    required String otherUserId,
    required String otherUserName,
  }) async {
    if (otherUserId.isEmpty) return false;
    final isDark = context.isDarkMode;
    var blocked = false;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(16.radiusMultiplier),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              12.toVerticalSizedBox,
              Container(
                width: 36.widthMultiplier,
                height: 4.heightMultiplier,
                decoration: BoxDecoration(
                  color: AppColors.neutral07,
                  borderRadius: BorderRadius.circular(2.radiusMultiplier),
                ),
              ),
              8.toVerticalSizedBox,
              ListTile(
                leading: Icon(Icons.block, color: AppColors.semantic01),
                title: Text(
                  'Block',
                  style: CustomTextStyle.body2M(color: AppColors.semantic01),
                ),
                onTap: () async {
                  // Close the sheet first: the confirmation dialog belongs to
                  // the page, not to a sheet that is about to go away.
                  Navigator.of(sheetContext).pop();
                  if (!context.mounted) return;
                  blocked = await confirmAndBlock(
                    context,
                    otherUserId: otherUserId,
                    otherUserName: otherUserName,
                  );
                },
              ),
              8.toVerticalSizedBox,
            ],
          ),
        );
      },
    );

    return blocked;
  }
}
