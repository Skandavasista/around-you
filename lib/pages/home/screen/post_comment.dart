import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/home/domain/home_state.dart';
import 'package:around_you/pages/home/model/comment_model.dart';
import 'package:around_you/pages/home/screen/report.dart';
import 'package:around_you/pages/profile/screen/profile.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/appbar/custom_app_bar.dart';
import 'package:around_you/shared/extensions/date_extensions.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/shared/widgets/loader/gradient_loader.dart';
import 'package:around_you/constants/image_path.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PostCommentScreen extends StatefulWidget {
  final CommonPostWidgetDetails postCommentParms;
  final ScrollController? sheetScrollController;
  final bool isPostById;
  const PostCommentScreen({super.key, required this.postCommentParms, this.sheetScrollController, this.isPostById = false});

  @override
  State<PostCommentScreen> createState() => _PostCommentScreenState();
}

class _PostCommentScreenState extends State<PostCommentScreen> {
  final Set<String> _expandedReplies = <String>{};

  /// Opens the Community Guidelines from the notice above the composer.
  ///
  /// Held as a field and disposed below: a recognizer created inside build
  /// would leak one per rebuild.
  late final TapGestureRecognizer _guidelinesRecognizer =
      TapGestureRecognizer()
        ..onTap =
            () => AppRoutes.appRouter.push(Routes.communityGuidelines);

  /// Follow state for the post being viewed, once the user changes it here.
  ///
  /// This screen renders [PostCommentScreen.postCommentParms] — a route
  /// argument, not cubit state — so the emit inside HomeCubit.followUser
  /// updates the feed list and postById but can never reach this widget. Null
  /// means untouched, so the value that arrived with the post is used.
  bool? _isFollowedOverride;

  void _setFollowed(bool isFollow) {
    setState(() => _isFollowedOverride = isFollow);
    // fromPostByIdScreen: false so the cubit also updates every copy of this
    // author's posts in the feed by userId, keeping the two views in step.
    context.read<HomeCubit>().followUser(
      bloggerId: widget.postCommentParms.userId ?? '',
      isFollow: isFollow,
      index: 0,
      fromPostByIdScreen: false,
    );
  }

  late final HomeCubit homeCubit;

  /// Owned by the screen so it survives rebuilds.
  ///
  /// The composer had no focus node of its own, and its controller is swapped
  /// for a fresh TextEditingController on every comment reload — so a rebuild
  /// could leave the focus manager with nowhere to put primary focus and it
  /// landed on the only editable field on screen, opening the keyboard after a
  /// tap on something else entirely. A stable node pins focus across rebuilds.
  final FocusNode _composerFocusNode = FocusNode();

  @override
  void dispose() {
    _guidelinesRecognizer.dispose();
    _composerFocusNode.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    homeCubit = context.read<HomeCubit>();
    homeCubit.resetTheComment();
    homeCubit.loadCommentsForPost(widget.postCommentParms);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTravelMode = context.read<HomeCubit>().state.isTraveledMode;
    final inSheet = widget.sheetScrollController != null;
    return Scaffold(
      resizeToAvoidBottomInset: !inSheet,
      appBar: inSheet ? null : CustomAppBar(
        showIcon: false,
        backgroundColor: isTravelMode ? Color(0XFF005610) : null,
        isTraveledMode: isTravelMode,
      ),
      backgroundColor: isDark ? const Color(0xFF151515) : Colors.white,
      // Tapping outside the composer dismisses the keyboard instead of
      // leaving it up. Translucent so taps still reach the post and comments.
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: BlocBuilder<HomeCubit, HomeState>(
            buildWhen: (a, b) => a.getCommentsApiStatus != b.getCommentsApiStatus || a.postComment != b.postComment ||
                a.userType != b.userType || a.userProfileModel != b.userProfileModel ||
                a.organizationProfileModel != b.organizationProfileModel ||
                a.commentId != b.commentId || a.commentHint != b.commentHint ||
                a.showSendButton != b.showSendButton ||
                a.postCommentApiStatus != b.postCommentApiStatus ||
                a.commentController != b.commentController ||
                a.hasMoreComments != b.hasMoreComments ||
                a.isLoadingMoreComments != b.isLoadingMoreComments ||
                a.replyHasMore != b.replyHasMore ||
                a.loadingReplyIds != b.loadingReplyIds ||
                (!inSheet && a.userPostModel != b.userPostModel),
            builder: (context, state) {
              return Column(
                children: [
                  if (inSheet) ...[
                    const SizedBox(height: 9),
                    Container(width: 36, height: 4, decoration: BoxDecoration(color: Colors.grey, borderRadius: BorderRadius.circular(8))),
                    Padding(padding: const EdgeInsets.symmetric(vertical: 12), child: Text.rich(TextSpan(style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: isDark ? Colors.white : Colors.black87), children: [const TextSpan(text: 'Comments '), TextSpan(text: state.postComment.isNotEmpty ? '${state.postComment.length}' : '', style: const TextStyle(color: Color(0xFF888888)))]))),
                    const Divider(height: 1),
                  ],
                  Expanded(
                    child: CustomScrollView(
                      controller: widget.sheetScrollController,
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(child: Column(
                        children: [
                          if (!inSheet) CommonPostWidget(
                            commonPostWidgetDetails:
                                _isFollowedOverride == null
                                    ? widget.postCommentParms
                                    : widget.postCommentParms.copyWith(
                                      isFollowed: _isFollowedOverride,
                                    ),
                            hideOption: true,
                            // Both were missing. CommonPostWidget still drew the
                            // button and called them with `?.call()`, so tapping
                            // Follow here did nothing at all.
                            onFollow: () => _setFollowed(true),
                            onUnFollow: () => _setFollowed(false),
                            onUpvote: () {
                              homeCubit.onPostUpvoted(
                                (widget.postCommentParms.upVoteCount ?? 0) + 1,
                                true,
                              );
                              if (widget.postCommentParms.isOrganizationPost ??
                                  false) {
                                homeCubit.upVotedOrgsPost(
                                  widget.postCommentParms.postId ?? '',
                                  false,
                                );
                              }
                              if (widget.postCommentParms.isUserPost ?? false) {
                                homeCubit.onLiked(
                                  state.userPostModel?.indexWhere(
                                        (post) =>
                                            post.postId ==
                                            widget.postCommentParms.postId,
                                      ) ??
                                      0,
                                  widget.postCommentParms.postId ?? '',
                                  widget.postCommentParms.isUserUpVoted ?? false,
                                );
                                homeCubit.upVotedUserPost(
                                  widget.postCommentParms.postId ?? '',
                                  !(widget.postCommentParms.isUserPost ?? false),
                                );
                              }
                              if (widget.postCommentParms.isBloggerPost ??
                                  false) {
                                homeCubit.upVotedBlogsPost(
                                  widget.postCommentParms.postId ?? '',
                                  false,
                                );
                                homeCubit.onLiked(
                                  state.userPostModel?.indexWhere(
                                        (post) =>
                                            post.postId ==
                                            widget.postCommentParms.postId,
                                      ) ??
                                      0,
                                  widget.postCommentParms.postId ?? '',
                                  widget.postCommentParms.isUserUpVoted ?? false,
                                );
                              }
                            },
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                            child: Text.rich(TextSpan(
                              text: 'Remember to keep comments respectful and to follow our ',
                              style: TextStyle(fontSize: 13, height: 1.45, fontWeight: FontWeight.w400, color: isDark ? const Color(0xFFB8B8B8) : Colors.black54),
                              children: [TextSpan(text: 'Community Guidelines', recognizer: _guidelinesRecognizer, style: const TextStyle(color: Color(0xFF559BFF), fontWeight: FontWeight.w600))],
                            )),
                          ),
                          Divider(height: 1, color: isDark ? const Color(0xFF222222) : const Color(0xFFEEEEEE)),
                        ],
                      )),
                      if (state.postComment.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: state.getCommentsApiStatus == ApiStatus.loading
                                  ? const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF32B526)))
                                  : state.getCommentsApiStatus == ApiStatus.success
                                      ? Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text('No comments yet', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: isDark ? Colors.white : Colors.black87)),
                                            const SizedBox(height: 8),
                                            Text('Start the conversation.', style: TextStyle(fontSize: 14, color: isDark ? Colors.white54 : Colors.black54)),
                                          ],
                                        )
                                      : Column(mainAxisSize: MainAxisSize.min, children: [
                                          const Text('Unable to load comments.'),
                                          TextButton(onPressed: () => homeCubit.loadCommentsForPost(widget.postCommentParms), child: const Text('Retry', style: TextStyle(color: Color(0xFF32B526)))),
                                        ]),
                            ),
                          ),
                        )
                      else
                        SliverToBoxAdapter(child: Column(children: [
                          const SizedBox(height: 15),
                          ...state.postComment.map(
                            (comment) => commentWidget(
                              isUserPost: comment.entityType == 'user',
                              isOrganizationPost:
                                  comment.entityType == 'organization',
                              isBloggerPost: comment.entityType == 'blogger',
                              orgIsVerified: comment.orgIsVerified,
                              blogIsVerified: comment.blogIsVerified,
                              isDark: isDark,
                              name:
                                  (widget.postCommentParms.isOrganizationPost ??
                                          false)
                                      ? (comment.entityName ?? '')
                                      : comment.entityFullname ?? '',
                              comment: comment.commentText ?? '',
                              commentId: comment.commentId ?? '',
                              dateTime:
                                  comment.datetime?.toLocal().timeAgo() ?? '',
                              replies: comment.replies,
                               replyCount: comment.totalReplyCount,
                              imagePath: comment.profilePic ?? '',
                              userId: comment.userId ?? comment.entityId ?? '',
                              commentUserId:
                                  comment.userId ?? comment.entityId ?? '',
                              postId: widget.postCommentParms.postId ?? '',
                              entityType: comment.entityType ?? '',
                            ),
                          ),
                        ],
                      )),
                      if (state.hasMoreComments || state.isLoadingMoreComments)
                        SliverToBoxAdapter(child: Center(child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: state.isLoadingMoreComments
                            ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                            : TextButton(onPressed: homeCubit.loadMoreComments, child: const Text('Load more comments', style: TextStyle(color: Color(0xFF32B526)))),
                        ))),
                      ],
                    ),
                  ),
                  Divider(height: 1, color: isDark ? const Color(0xFF292929) : const Color(0xFFEEEEEE)),
                  if (state.commentId.isNotEmpty)
                    Container(
                      color: isDark ? const Color(0xFF222222) : const Color(0xFFF2F2F2),
                      padding: const EdgeInsets.only(left: 20, right: 8),
                      child: Row(children: [
                        Expanded(child: Text(
                          state.commentHint.replaceFirst('Reply to ', 'Replying to '),
                          style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : Colors.black54),
                        )),
                        IconButton(tooltip: 'Cancel reply', onPressed: state.postCommentApiStatus == ApiStatus.loading ? null : homeCubit.cancelReply,
                          icon: const Icon(Icons.close, size: 18)),
                      ]),
                    ),
                  Padding(padding: const EdgeInsets.fromLTRB(20, 12, 18, 8), child: Row(children: [
                    CircleAvatar(radius: 18, child: ClipOval(child: ImageLoader.profileAvatar(state.userType == UserType.organization ? state.organizationProfileModel?.profile?.firstOrNull?.profilePic : state.userType == UserType.blogger ? state.bloggersProfileModel?.profile.firstOrNull?.profilePic : state.userProfileModel?.profile?.firstOrNull?.profilePic, width: 36, height: 36))),
                    const SizedBox(width: 10),
                    Expanded(child: Container(
                    margin: EdgeInsets.zero,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1C1C1C) : const Color(0xFFF2F2F2),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: state.commentController,
                            focusNode: _composerFocusNode,
                             minLines: 1,
                             maxLines: 4,
                             readOnly: state.postCommentApiStatus == ApiStatus.loading,
                            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: isDark ? Colors.white : Colors.black87),
                            onChanged: (value) {
                              homeCubit.showSendButton();
                            },
                            decoration: InputDecoration(
                              hintText: state.commentId.isNotEmpty ? 'Write a reply...' : 'Add a comment...',

                              hintStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w400, color: Color(0xFF888888)),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(vertical: 13),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        if (state.showSendButton || state.postCommentApiStatus == ApiStatus.loading)
                          IconButton(
                            // Disabled while a send is in flight so a double tap
                            // can't post the comment twice. The cubit guards this
                            // too; this is what makes the button look inert.
                            onPressed:
                                state.postCommentApiStatus == ApiStatus.loading
                                    ? null
                                    : () {
                                      homeCubit.submitCommentForPost(widget.postCommentParms, isPostById: widget.isPostById);
                                    },
                            icon:
                                state.postCommentApiStatus == ApiStatus.loading
                                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                                    : Icon(
                                      Icons.send,
                                      color: const Color(0xFF32B526),
                                    ),
                          ),
                      ],
                    ),
                  ),
                  ), ])),
                  if (!inSheet) 30.toVerticalSizedBox,
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget commentWidget({
    required String name,
    required String comment,
    required String dateTime,
    required String commentId,
    required String postId,
    List<CommentModel>? replies,
    int? replyCount,
    required String imagePath,
    double indent = 20.0,
    int depth = 0,
    required String userId,
    required String commentUserId,
    required bool isDark,
    final bool isUserPost = false,
    final bool isOrganizationPost = false,
    final bool isBloggerPost = false,
    final bool? orgIsVerified,
    final bool? blogIsVerified,
    final String entityType = '',
  }) {
    return BlocBuilder<HomeCubit, HomeState>(
      buildWhen: (a, b) => a.userType != b.userType ||
          a.replyHasMore != b.replyHasMore || a.loadingReplyIds != b.loadingReplyIds,
      builder: (context, state) {
        final loaded = replies ?? <CommentModel>[];
        final total = replyCount ?? loaded.length;
        final canLoad = depth == 0 && commentId.isNotEmpty &&
            (state.replyHasMore[commentId] ?? (total > loaded.length));
        final loading = state.loadingReplyIds.contains(commentId);
        Future<void> openOptions(BuildContext anchor) async {
          if (commentId.isEmpty) return;
          _composerFocusNode.unfocus();
          final cubit = context.read<HomeCubit>();
          final isMine = cubit.isMe(userId);
          final dark = Theme.of(context).brightness == Brightness.dark;
          final surface = dark ? const Color(0xFF242424) : Colors.white;
          final foreground = dark ? Colors.white : Colors.black87;
          final danger = dark ? const Color(0xFFFF7777) : const Color(0xFFB91C1C);
          final box = anchor.findRenderObject();
          final overlay = Navigator.of(context).overlay?.context.findRenderObject();
          if (box is! RenderBox || overlay is! RenderBox || !box.hasSize) return;
          final position = RelativeRect.fromRect(
            box.localToGlobal(Offset.zero, ancestor: overlay) & box.size,
            Offset.zero & overlay.size,
          );
          PopupMenuItem<String> option(String value, IconData icon, String label) =>
              PopupMenuItem<String>(value: value, child: Row(children: [
                Icon(icon, color: danger, size: 20),
                const SizedBox(width: 12),
                Text(label, style: TextStyle(color: foreground, fontSize: 14)),
              ]));
          final value = await showMenu<String>(
            context: context, position: position, color: surface,
            surfaceTintColor: Colors.transparent, elevation: 6,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            items: [
              if (isMine) option('delete', Icons.delete_outline, 'Delete comment'),
              if (!isMine) option('report', Icons.flag_outlined, 'Report comment'),
              if (!isMine) option('block', Icons.block, 'Block account'),
            ],
          );
          if (!context.mounted || value == null) return;
          if (value == 'report') {
            await showModalBottomSheet<void>(
              context: context, isScrollControlled: true, useSafeArea: true,
              backgroundColor: surface, clipBehavior: Clip.antiAlias,
              shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
              builder: (_) => BlocProvider.value(value: cubit, child: ReportOptions(entityId: commentId, entityType: ReportEntityType.comment)),
            );
            return;
          }
          final deleting = value == 'delete';
          final confirmed = await showDialog<bool>(
            context: context,
            builder: (dialogContext) => AlertDialog(
              backgroundColor: surface, surfaceTintColor: Colors.transparent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              icon: Icon(deleting ? Icons.delete_outline : Icons.block, color: danger),
              title: Text(deleting ? 'Delete comment?' : 'Block account?', style: TextStyle(color: foreground)),
              content: Text(deleting ? 'Are you sure you want to delete this comment? This action cannot be undone.' : 'Are you sure you want to block this account?', style: TextStyle(color: foreground)),
              actions: [
                TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: Text('Cancel', style: TextStyle(color: foreground))),
                TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(deleting ? 'Delete' : 'Block', style: TextStyle(color: danger, fontWeight: FontWeight.w700))),
              ],
            ),
          );
          if (!context.mounted || confirmed != true) return;
          if (deleting) {
            cubit.deleteComment(commentId, post: widget.postCommentParms, isPostById: widget.isPostById);
          } else {
            cubit.onBlockUser(
              bloggerId: widget.postCommentParms.userId ?? '',
              commentId: commentId, index: -1,
              commentUserId: commentUserId, postId: postId,
            );
          }
        }
          return GestureDetector(onLongPress: () => openOptions(context), child: Padding(
            padding: EdgeInsets.fromLTRB(indent, 0, depth == 0 ? 20 : 0, depth == 0 ? 24 : 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [GestureDetector(
                    onTap: () {
                      if (state.userType == UserType.user) {
                        // AppRoutes.appRouter.push(
                        //   Routes.profile,
                        //   extra:
                        //       isUserPost
                        //           ? ProfileParms(userId: userId)
                        //           : isOrganizationPost
                        //           ? ProfileParms(organizationId: userId)
                        //           : ProfileParms(bloggerId: userId),
                        // );
                        AppRoutes.appRouter.push(
                          Routes.profile,
                          extra: ProfileParms(
                            userId: isUserPost ? userId : '',
                            bloggerId: isBloggerPost ? userId : '',
                            organizationId: isOrganizationPost ? userId : '',
                          ),
                        );
                      } else if (state.userType == UserType.blogger) {
                        if (entityType == 'user') {
                          AppRoutes.appRouter.push(
                            Routes.bloggerUserProfile,
                            extra: userId,
                          );
                        }
                      } else if (state.userType == UserType.organization) {
                        if (entityType == 'user') {
                          AppRoutes.appRouter.push(
                            Routes.organizationUserProfile,
                            extra: userId,
                          );
                        }
                      }
                    },
                    child: CircleAvatar(radius: depth == 0 ? 18 : 15, child: ClipOval(child: ImageLoader.profileAvatar(imagePath, width: depth == 0 ? 36 : 30, height: depth == 0 ? 36 : 30))),
                  ),
                  const SizedBox(width: 11),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(
                    children: [
                      Flexible(child: GestureDetector(
                        onTap: () {
                          if (state.userType == UserType.user) {
                            AppRoutes.appRouter.push(
                              Routes.profile,
                              extra:
                                  isUserPost
                                      ? ProfileParms(userId: userId)
                                      : isOrganizationPost
                                      ? ProfileParms(organizationId: userId)
                                      : ProfileParms(bloggerId: userId),
                            );
                          } else if (state.userType == UserType.blogger) {
                            if (entityType == 'user') {
                              AppRoutes.appRouter.push(
                                Routes.bloggerUserProfile,
                                extra: userId,
                              );
                            }
                          } else if (state.userType == UserType.organization) {
                            if (entityType == 'user') {
                              AppRoutes.appRouter.push(
                                Routes.organizationUserProfile,
                                extra: userId,
                              );
                            }
                          }
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(child: Text(name, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: isDark ? Colors.white : Colors.black87))),
                            if ((isOrganizationPost && orgIsVerified == true) ||
                                (isBloggerPost && blogIsVerified == true)) ...[
                              4.toHorizontalSizedBox,
                              ImageLoader.asset(
                                ImagePath.approved,
                                width: 14.widthMultiplier,
                                height: 14.heightMultiplier,
                              ),
                            ],
                          ],
                        ),
                      )),
                      const SizedBox(width: 5),
                      Text(
                        dateTime,
                        style: const TextStyle(fontSize: 12, color: Color(0xFF888888)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(comment, style: TextStyle(fontSize: 14, height: 1.4, fontWeight: FontWeight.w400, color: isDark ? Colors.white : Colors.black87)),
                  const SizedBox(height: 8),
                  Row(children: [
                    if (depth < 2 && commentId.isNotEmpty) GestureDetector(onTap: () { if (homeCubit.state.postCommentApiStatus == ApiStatus.loading) return; homeCubit.onReply(commentId, name); _composerFocusNode.requestFocus(); }, child: const Text('Reply', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF888888)))),
                    const SizedBox(width: 16),
                    Builder(builder: (anchor) => GestureDetector(onTap: () => openOptions(anchor), child: const Icon(Icons.more_horiz, size: 17, color: Color(0xFF888888)))),
                  ]),
                  ])),
                ]),

                if (loaded.isNotEmpty || canLoad || loading) ...[
                  Padding(
                    padding: EdgeInsets.only(left: depth == 0 ? 47 : 0, top: 12),
                    child: InkWell(
                      onTap: () {
                        final opening = !_expandedReplies.contains(commentId);
                        setState(() {
                          if (opening) { _expandedReplies.add(commentId); }
                          else { _expandedReplies.remove(commentId); }
                        });
                        if (opening && loaded.isEmpty && canLoad && !loading) {
                          homeCubit.loadCommentReplies(commentId);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(children: [
                          Container(width: 24, height: 1, color: const Color(0xFF888888)),
                          const SizedBox(width: 8),
                          Flexible(child: Text(
                            _expandedReplies.contains(commentId)
                                ? 'Hide replies'
                                : total == 1
                                    ? 'View 1 reply'
                                    : 'View all ${total} replies',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF888888)),
                          )),
                        ]),
                      ),
                    ),
                  ),
                  if (_expandedReplies.contains(commentId)) ...[
                  const SizedBox(height: 16),
                  ...loaded.map(
                    (reply) => commentWidget(
                      isDark: isDark,
                      isUserPost: reply.entityType == 'user',
                      isOrganizationPost: reply.entityType == 'organization',
                      isBloggerPost: reply.entityType == 'blogger',
                      orgIsVerified: reply.orgIsVerified,
                      blogIsVerified: reply.blogIsVerified,
                      name:
                          (widget.postCommentParms.isOrganizationPost ?? false)
                              ? (reply.entityName ?? '')
                              : reply.entityFullname ?? '',
                      comment: reply.commentText ?? '',
                      commentId: reply.commentId ?? '',
                      dateTime: reply.datetime?.timeAgo() ?? '',
                      replies: reply.replies,
                       replyCount: reply.totalReplyCount,
                      indent: depth == 0 ? 47 : 0,
                      depth: depth + 1,
                      imagePath: reply.profilePic ?? '',
                      userId: reply.userId ?? reply.entityId ?? '',
                      commentUserId: reply.userId ?? reply.entityId ?? '',
                      postId: widget.postCommentParms.postId ?? '',
                      entityType: reply.entityType ?? '',
                    ),
                  ),
                  if (loading)
                    const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)))
                  else if (canLoad)
                    Padding(padding: const EdgeInsets.only(left: 47), child: TextButton(
                      onPressed: () => homeCubit.loadCommentReplies(commentId),
                      child: Text(loaded.isEmpty ? 'Load replies' : 'Load more replies', style: const TextStyle(color: Color(0xFF32B526))),
                    )),
                  ],
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
