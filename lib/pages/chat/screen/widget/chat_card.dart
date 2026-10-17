import 'package:around_you/pages/chat/model/chat_guard_model.dart';
import 'package:around_you/pages/chat/screen/chat_detail_screen.dart';
import 'package:around_you/pages/chat/screen/widget/block_user_action.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:around_you/utils/snack_bar.dart';
import 'package:flutter/material.dart';

class ChatCard extends StatefulWidget {
  final String? lastMessage;
  final String? lastTime;
  final String? lastDate;
  final String? userName;
  final String? image;
  final int? unReadCount;
  final String? chatId;
  final String? userId;

  /// check_chat_allowed verdict for this thread's peer. Null while unchecked,
  /// which reads as allowed so the list never blocks on the network.
  final ChatGuardResult? guard;

  const ChatCard({
    super.key,
    this.lastMessage,
    this.lastTime,
    this.lastDate,
    this.image,
    this.userName,
    this.unReadCount,
    this.chatId,
    this.userId,
    this.guard,
  });

  @override
  State<ChatCard> createState() => _ChatCardState();
}

class _ChatCardState extends State<ChatCard> {
  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final hasUnread = (widget.unReadCount ?? 0) > 0;
    final guard = widget.guard;
    final barred = guard != null && !guard.allowed;
    return GestureDetector(
      onTap: () {
        // Blocked or deleted peers keep their thread visible but can't be
        // opened — say why instead of routing into a dead conversation.
        if (barred) {
          AppSnackBar.show(text: guard.denialMessage);
          return;
        }
        AppRoutes.appRouter.push(
          Routes.chatDetailsScreen,
          extra: ChatDetailsScreenParms(
            chatId: widget.chatId ?? '',
            otherUserId: widget.userId ?? '',
            otherUserName: widget.userName ?? '',
            otherUserPhoto: widget.image ?? '',
          ),
        );
      },
      // Long press offers Block without having to open the thread — which
      // matters most for a thread you would rather not open at all.
      //
      // Offered even when [barred] is true: the guard is bidirectional, so a
      // barred row may be one where the OTHER side blocked you, and blocking
      // back is still meaningful. A deleted peer has no id, and the empty-id
      // check inside showInboxMenu covers that.
      onLongPress: () {
        BlockUserAction.showInboxMenu(
          context,
          otherUserId: widget.userId ?? '',
          otherUserName: widget.userName ?? '',
        );
      },
      child: Container(
        margin: EdgeInsets.symmetric(
          horizontal: 16.widthMultiplier,
          vertical: 2.heightMultiplier,
        ),
        padding: EdgeInsets.symmetric(
          vertical: 8.widthMultiplier,
          horizontal: 12.widthMultiplier,
        ),
        decoration: BoxDecoration(
          // color:
          //     isDark
          //         ? AppColors.neutral02.withValues(alpha: 0.35)
          //         : AppColors.neutral08,
          borderRadius: BorderRadius.circular(14.radiusMultiplier),
          border: Border.all(
            color:
                isDark
                    ? AppColors.neutral05.withValues(alpha: 0.2)
                    : AppColors.neutral07,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(50.radiusMultiplier),
                  child: ImageLoader.cachedNetworkImage(
                    widget.image ?? '',
                    width: 46.widthMultiplier,
                    height: 46.widthMultiplier,
                    fit: BoxFit.cover,
                  ),
                ),
                if (!barred)
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      width: 12.widthMultiplier,
                      height: 12.widthMultiplier,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFF00C853),
                        border: Border.all(
                          color: isDark ? Colors.black : AppColors.neutral09,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            12.toHorizontalSizedBox,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.userName?.capitalize ?? '',
                    style: CustomTextStyle.body2B(
                      color: isDark ? AppColors.neutral09 : AppColors.neutral01,
                    ).copyWith(fontSize: 12.textMultiplier),
                    overflow: TextOverflow.ellipsis,
                  ),
                  3.toVerticalSizedBox,
                  if (barred)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          guard.reason == ChatGuardReason.deleted
                              ? Icons.person_off_outlined
                              : Icons.block,
                          size: 11.widthMultiplier,
                          color: AppColors.neutral05,
                        ),
                        4.toHorizontalSizedBox,
                        Flexible(
                          child: Text(
                            guard.reason == ChatGuardReason.deleted
                                ? 'Account no longer available'
                                : 'You can\'t message this account',
                            style: CustomTextStyle.body4R(
                              color: AppColors.neutral05,
                            ).copyWith(
                              fontSize: 10.textMultiplier,
                              fontStyle: FontStyle.italic,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      ],
                    )
                  else
                    Builder(
                      builder: (context) {
                        // A thread exists before anyone has written in it —
                        // opening someone's chat creates it. Say that plainly
                        // rather than leaving a blank line where the preview
                        // goes.
                        final preview = widget.lastMessage?.trim() ?? '';
                        final isEmpty = preview.isEmpty;
                        return Text(
                          isEmpty ? 'No messages yet' : preview,
                          style: CustomTextStyle.body4R(
                            color: AppColors.neutral05,
                          ).copyWith(
                            fontSize: 10.textMultiplier,
                            fontStyle:
                                isEmpty ? FontStyle.italic : FontStyle.normal,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        );
                      },
                    ),
                ],
              ),
            ),
            8.toHorizontalSizedBox,
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  widget.lastTime ?? '',
                  style: CustomTextStyle.body3R(
                    color: isDark ? AppColors.neutral09 : AppColors.neutral01,
                  ).copyWith(fontSize: 12.textMultiplier),
                ),
                3.toVerticalSizedBox,
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.lastDate ?? '',
                      style: CustomTextStyle.body4R(
                        color: AppColors.neutral05,
                      ).copyWith(fontSize: 11.textMultiplier),
                    ),
                    if (hasUnread) ...[
                      8.toHorizontalSizedBox,
                      Container(
                        constraints: BoxConstraints(
                          minWidth: 20.widthMultiplier,
                          minHeight: 20.widthMultiplier,
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: 6.widthMultiplier,
                        ),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: const Color(0xFF00C853),
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${widget.unReadCount}',
                          style: CustomTextStyle.body4M(
                            color: Colors.white,
                          ).copyWith(
                            fontSize: 10.textMultiplier,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
