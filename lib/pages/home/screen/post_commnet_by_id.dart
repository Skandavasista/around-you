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
import 'package:around_you/shared/widgets/empty_data_widget.dart';
import 'package:around_you/shared/widgets/loader/gradient_loader.dart';
import 'package:around_you/constants/image_path.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PostCommentByIdScreen extends StatefulWidget {
  final String id;
  const PostCommentByIdScreen({super.key, required this.id});

  @override
  State<PostCommentByIdScreen> createState() => _PostCommentByIdScreenState();
}

class _PostCommentByIdScreenState extends State<PostCommentByIdScreen> {
  /// Opens the Community Guidelines from the notice above the composer.
  ///
  /// Held as a field and disposed below: a recognizer created inside build
  /// would leak one per rebuild.
  late final TapGestureRecognizer _guidelinesRecognizer =
      TapGestureRecognizer()
        ..onTap =
            () => AppRoutes.appRouter.push(Routes.communityGuidelines);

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
    homeCubit.postDetailsById(widget.id);
    // if (widget.postCommentParms.isUserPost ?? false) {
    //   homeCubit.getComment(
    //     postId: widget.postCommentParms.postId ?? '',
    //     isBlogger: widget.postCommentParms.userType == 'blogger',
    //     isOrg: widget.postCommentParms.userType == 'organization',
    //     isUser: widget.postCommentParms.userType == 'user',
    //   );
    // } else if (widget.postCommentParms.isOrganizationPost ?? false) {
    //   homeCubit.getOrgPostComment(widget.postCommentParms.postId ?? '');
    // } else if (widget.postCommentParms.isBloggerPost ?? false) {
    //   homeCubit.getBloggerPostComment(widget.postCommentParms.postId ?? '');
    // }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkModeOn;
    final isTravelMode = context.read<HomeCubit>().state.isTraveledMode;
    return Scaffold(
      appBar: CustomAppBar(
        showIcon: false,
        backgroundColor: isTravelMode ? Color(0XFF005610) : null,
        isTraveledMode: isTravelMode,
        isNotification: true,
      ),
      backgroundColor: isDark ? AppColors.neutral10 : AppColors.neutral09,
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
            builder: (context, state) {
              if (state.postByIdApiStatus.isLoading) {
                return GradientCircularProgressIndicator();
              }
              if (state.postById == null) {
                return Center(
                  child: EmptyDataWidget(title: "Something went wrong!"),
                );
              }
              return Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          CommonPostWidget(
                            commonPostWidgetDetails: state.postById,
                            isFromPostByIdScreen: true,
                            hideOption: false,
                            onUpvote: () {
                              homeCubit.onPostUpvoted(
                                (state.postById?.upVoteCount ?? 0) + 1,
                                true,
                              );

                              if ((state.postById?.isUserPost ?? false) &&
                                  state.userType == UserType.user) {
                                if (state.secondaryUserType == UserType.user &&
                                    state.userType == UserType.user) {
                                  homeCubit.upVotedUserPost(
                                    state.postById?.postId ?? '',
                                    !(state.postById?.isUserUpVoted ?? false),
                                    isUserById: true,
                                  );
                                } else if (state.secondaryUserType ==
                                        UserType.organization &&
                                    state.userType == UserType.user) {
                                  homeCubit.upVotedUserOrgsPostId(
                                    state.postById?.postId ?? '',
                                    !(state.postById?.isUserUpVoted ?? false),
                                    isUserById: true,
                                  );
                                } else if (state.secondaryUserType ==
                                        UserType.blogger &&
                                    state.userType == UserType.user) {
                                  homeCubit.upVotedUserBlogsPostPostId(
                                    state.postById?.postId ?? '',
                                    !(state.postById?.isUserUpVoted ?? false),
                                    isUserById: true,
                                  );
                                }
                              } else if ((state.postById?.isBloggerPost ??
                                      false) &&
                                  state.userType == UserType.blogger) {
                                homeCubit.upVotedBlogsPost(
                                  state.postById?.postId ?? '',
                                  !(state.postById?.isUserUpVoted ?? false),
                                  isUserById: true,
                                );
                              } else if ((state.postById?.isOrganizationPost ??
                                      false) &&
                                  state.userType == UserType.organization) {
                                homeCubit.upVotedOrgsPost(
                                  state.postById?.postId ?? '',
                                  !(state.postById?.isUserUpVoted ?? false),
                                  isUserById: true,
                                );
                              }
                            },
                            onSave: () {
                              context.read<HomeCubit>().onSaveUserPost(
                                postId: state.postById?.postId ?? '',
                                postType: '${state.postById?.postType ?? 0}',
                                index: 0,
                                isPostById: true,
                              );
                            },
                            onFollow: () {
                              context.read<HomeCubit>().followUser(
                                bloggerId: state.postById?.userId ?? '',
                                isFollow: true,
                                index: 0,
                                fromPostByIdScreen: true,
                              );
                              setState(() {});
                            },
                            onUnFollow: () {
                              context.read<HomeCubit>().followUser(
                                bloggerId: state.postById?.userId ?? '',
                                isFollow: false,
                                index: 0,
                                fromPostByIdScreen: true,
                              );
                              setState(() {});
                            },
                            onUnsave: () {
                              context.read<HomeCubit>().onUnsaveUserPost(
                                postId: state.postById?.postId ?? '',

                                index: 0,
                                isPostById: true,
                              );
                              setState(() {});
                            },
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 16.widthMultiplier,
                            ),
                            child: RichText(
                              text: TextSpan(
                                text:
                                    "Remember to keep comments respectful and to follow our ",
                                style: CustomTextStyle.body2B(
                                  color:
                                      isDark
                                          ? AppColors.neutral09
                                          : AppColors.neutral10,
                                ),
                                children: [
                                  TextSpan(
                                    text: "Community Guidelines",
                                    // Was styled as a link but had no
                                    // recognizer, so tapping it did nothing.
                                    recognizer: _guidelinesRecognizer,
                                    style: CustomTextStyle.body2B(
                                      color: AppColors.lightBg,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          8.toVerticalSizedBox,
                          // Padding(
                          //   padding: EdgeInsets.symmetric(
                          //     horizontal: 16.widthMultiplier,
                          //     vertical: 8.widthMultiplier,
                          //   ),
                          //   child: Row(
                          //     mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          //     children: [
                          //       Text(
                          //         "Enable Anonymous Comment",
                          //         style: CustomTextStyle.body2B(
                          //           color: AppColors.primary01,
                          //         ),
                          //       ),
                          //       Transform.scale(
                          //         scale: 1,
                          //         child: Switch(
                          //           value: state.isVisible,
                          //           onChanged: (value) {
                          //             homeCubit.onVisibilityChanged(value);
                          //           },
                          //           activeColor: AppColors.neutral09,
                          //           activeTrackColor: AppColors.primary01,
                          //         ),
                          //       ),
                          //     ],
                          //   ),
                          // ),
                          ...state.postComment.map(
                            (comment) => commentWidget(
                              isUserPost: comment.entityType == 'user',
                              isOrganizationPost:
                                  comment.entityType == 'organization',

                              isBloggerPost: comment.entityType == 'blogger',
                              orgIsVerified: comment.orgIsVerified,
                              blogIsVerified: comment.blogIsVerified,
                              isDark: isDark || isTravelMode,
                              name:
                                  (state.postById?.isOrganizationPost ?? false)
                                      ? (comment.entityName ?? '')
                                      : comment.entityFullname ?? '',
                              comment: comment.commentText ?? '',
                              commentId: comment.commentId ?? '',
                              dateTime:
                                  comment.datetime?.toLocal().timeAgo() ?? '',
                              replies: comment.replies,
                              imagePath: comment.profilePic ?? '',
                              userId: comment.userId ?? comment.entityId ?? '',
                              commentUserId: comment.userId ?? '',
                              entityType: comment.entityType ?? '',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    margin: EdgeInsets.symmetric(vertical: 12.heightMultiplier),
                    padding: EdgeInsets.symmetric(horizontal: 12.widthMultiplier),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.neutral01 : AppColors.neutral09,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.neutral06),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: state.commentController,
                            focusNode: _composerFocusNode,
                            onChanged: (value) {
                              homeCubit.showSendButton();
                            },
                            decoration: InputDecoration(
                              hintText: state.commentHint,

                              hintStyle: CustomTextStyle.body1B(
                                color:
                                    isDark
                                        ? AppColors.neutral09
                                        : AppColors.neutral01,
                              ),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        // Visible only while replying: the only way back
                        // to a normal comment without sending this one.
                        if (state.commentId.isNotEmpty)
                          IconButton(
                            tooltip: 'Cancel reply',
                            onPressed: homeCubit.cancelReply,
                            icon: Icon(
                              Icons.close,
                              size: 20,
                              color: AppColors.neutral05,
                            ),
                          ),
                        if (state.showSendButton)
                          IconButton(
                            // Disabled while a send is in flight so a double tap
                            // can't post the comment twice. The cubit guards this
                            // too; this is what makes the button look inert.
                            onPressed:
                                state.postCommentApiStatus == ApiStatus.loading
                                    ? null
                                    : () {
                                      // Was a three-branch if/else with no else,
                                      // keyed on flags that mixed "who I am" with
                                      // "what the post is" — so from a
                                      // notification some combinations matched
                                      // nothing and the button did nothing at all.
                                      homeCubit.submitCommentForPost(
                                        state.postById,
                                        isPostById: true,
                                      );
                                    },
                            icon:
                                state.postCommentApiStatus == ApiStatus.loading
                                    ? const GradientCircularProgressIndicator()
                                    : Icon(
                                      Icons.send,
                                      color: Colors.grey.shade700,
                                    ),
                          ),
                      ],
                    ),
                  ),
                  30.toVerticalSizedBox,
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
    List<CommentModel>? replies,
    required String imagePath,
    double indent = 16.0,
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
      builder: (context, state) {
        return GestureDetector(
          onLongPress: () {
            // Ownership comes from the signed-in account, not from whichever
            // profile model happens to be cached — see HomeCubit.myEntityIds.
            // userProfileModel is only ever populated for a logged-in user, so
            // reading it alone meant a blogger or organization could never
            // delete their own comment here.
            final isMine = context.read<HomeCubit>().isMe(userId);

            // Only show options if the comment is not from current user

            showMenu(
              shadowColor: AppColors.neutral09,
              context: context,
              color: isDark ? AppColors.neutral01 : AppColors.neutral09,
              position: RelativeRect.fromLTRB(
                100, // x position of the popup
                650, // y position of the popup
                100,
                200,
              ),
              items: [
                if (!isMine)
                  PopupMenuItem(
                    value: 'report',
                    child: Row(
                      children: const [
                        Icon(Icons.report, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Report'),
                      ],
                    ),
                  ),
                if (isMine)
                  PopupMenuItem(
                    value: 'Delete',
                    child: Row(
                      children: const [
                        Icon(Icons.delete, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Delete'),
                      ],
                    ),
                  ),
                if (!isMine)
                  PopupMenuItem(
                    value: 'block',
                    child: Row(
                      children: const [
                        Icon(Icons.block, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Block Account'),
                      ],
                    ),
                  ),
              ],
            ).then((value) {
              if (value == 'report') {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  builder: (context) {
                    // The comment being long-pressed, not the post it sits
                    // under.
                    return ReportOptions(
                      entityId: commentId,
                      entityType: ReportEntityType.comment,
                    );
                  },
                );
              } else if (value == 'block') {
                if (state.userType == UserType.user) {
                  context.read<HomeCubit>().onBlockUser(
                    bloggerId: state.postById?.userId ?? '',
                    commentId: commentId,
                    index: -1,
                    commentUserId: commentUserId,
                  );
                }
              } else if (value == 'Delete') {
                // The POST decides which endpoint family owns the comment —
                // not the commenter (comment.entityType), which is a
                // different thing entirely.
                context.read<HomeCubit>().deleteComment(
                  commentId,
                  post: state.postById,
                  isPostById: true,
                );
              }
            });
          },

          child: Padding(
            padding: EdgeInsets.only(left: indent),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: GestureDetector(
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
                    child: Container(
                      // padding: EdgeInsets.all(
                      //   imagePath.isNotEmpty
                      //       ? 0.widthMultiplier
                      //       : 8.widthMultiplier,
                      // ),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        // color:
                        //     imagePath.isNotEmpty
                        //         ? Colors.transparent
                        //         : AppColors.neutral06,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          50.radiusMultiplier,
                        ),
                        child:
                        // imagePath.isNotEmpty
                        //     ?
                        ImageLoader.cachedNetworkImage(
                          imagePath,
                          width: 50.widthMultiplier,
                          height: 50.heightMultiplier,
                          fit: BoxFit.cover,
                        ),
                        // : ImageLoader.assetSvg(
                        //   ImagePath.profileIcon,
                        //   width: 24.widthMultiplier,
                        // ),
                      ),
                    ),
                  ),
                  title: Row(
                    children: [
                      GestureDetector(
                        onTap: () {
                          if (state.userType == UserType.user) {
                            // AppRoutes.appRouter.push(
                            //   Routes.profile,
                            //   extra: ProfileParms(userId: userId),
                            // );
                            AppRoutes.appRouter.push(
                              Routes.profile,
                              extra: ProfileParms(
                                userId: isUserPost ? userId : '',
                                bloggerId: isBloggerPost ? userId : '',
                                organizationId:
                                    isOrganizationPost ? userId : '',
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
                            //    AppRoutes.appRouter.push(
                            //   Routes.bloggerUserProfile,
                            //   extra: userId,
                            // );
                          }
                        },
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(name, style: CustomTextStyle.body3SemiBold()),
                            if ((isOrganizationPost && orgIsVerified == true) ||
                                (isBloggerPost && blogIsVerified == true)) ...[
                              4.toHorizontalSizedBox,
                              ImageLoader.assetSvg(
                                ImagePath.approved,
                                width: 14.widthMultiplier,
                                height: 14.heightMultiplier,
                              ),
                            ],
                          ],
                        ),
                      ),
                      4.toHorizontalSizedBox,
                      Text(
                        dateTime,
                        style: CustomTextStyle.body3SemiBold(
                          color: AppColors.neutral05,
                        ),
                      ),
                    ],
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(comment, style: CustomTextStyle.body3SemiBold()),

                      if (depth < 2)
                        GestureDetector(
                          onTap: () {
                            context.read<HomeCubit>().onReply(commentId, name);
                          },
                          child: Text(
                            "Reply",
                            style: CustomTextStyle.body3SemiBold(
                              color: AppColors.primary01,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                if (replies != null && replies.isNotEmpty)
                  ...replies.map(
                    (reply) => commentWidget(
                      isDark: isDark,
                      isUserPost: reply.entityType == 'user',
                      isOrganizationPost: reply.entityType == 'organization',
                      isBloggerPost: reply.entityType == 'blogger',
                      orgIsVerified: reply.orgIsVerified,
                      blogIsVerified: reply.blogIsVerified,
                      name:
                          (state.postById?.isOrganizationPost ?? false)
                              ? (reply.entityName ?? '')
                              : reply.entityFullname ?? '',
                      comment: reply.commentText ?? '',
                      commentId: reply.commentId ?? '',
                      dateTime: reply.datetime?.timeAgo() ?? '',
                      replies: reply.replies,
                      indent: indent + 20.widthMultiplier,
                      depth: depth + 1,
                      imagePath: reply.profilePic ?? '',
                      userId: reply.userId ?? reply.entityId ?? '',
                      commentUserId: reply.userId ?? reply.entityId ?? '',
                      entityType: reply.entityType ?? '',
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
