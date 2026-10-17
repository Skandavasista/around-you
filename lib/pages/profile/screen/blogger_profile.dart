import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/pages/profile/screen/widget/blogger_upper_card.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/widgets/category_tags_row.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/shared/widgets/empty_data_widget.dart';
import 'package:around_you/shared/widgets/loader/gradient_loader.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// 👇 REQUIRED FOR AUTOPLAY (same as HomeScreen)
import 'package:visibility_detector/visibility_detector.dart';
import 'package:around_you/shared/video_s.dart';

class BloggerProfileProfile extends StatefulWidget {
  final String id;
  const BloggerProfileProfile({super.key, required this.id});

  @override
  State<BloggerProfileProfile> createState() => _BloggerProfileProfileState();
}

class _BloggerProfileProfileState extends State<BloggerProfileProfile> {
  final ScrollController _scrollController = ScrollController();

  /// 👇 SAME LOGIC AS HOMESCREEN
  MediaPreviewController? videoController;

  @override
  void initState() {
    super.initState();
    context.read<ProfileCubit>().getBloggerProfile(bloggerId: widget.id);
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final cubit = context.read<ProfileCubit>();
    final state = cubit.state;

    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        state.hasMore &&
        state.apiStatus != ApiStatus.loading) {
      cubit.getBloggerProfile(bloggerId: widget.id, isLoadMore: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkModeOn;

    return Scaffold(
      backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
      appBar: AppBar(
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Icon(
            Icons.arrow_back,
            color: isDark ? AppColors.neutral09 : AppColors.neutral01,
          ),
        ),
        backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
      ),
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, state) {
            if (state.apiStatus.isLoading) {
              return const Center(child: GradientCircularProgressIndicator());
            }

            return SingleChildScrollView(
              controller: _scrollController,
              child: Column(
                children: [
                  BloggerProfileUpperCard(),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("Activity", style: CustomTextStyle.body2B()),
                      ImageLoader.assetSvg(ImagePath.grid),
                      4.toHorizontalSizedBox,
                    ],
                  ),

                  12.toVerticalSizedBox,

                  Container(
                    height: 98.heightMultiplier,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.black26 : AppColors.neutral09,
                      border: Border(
                        top: BorderSide(
                          color:
                              isDark
                                  ? AppColors.neutral02.withValues(alpha: 0.5)
                                  : AppColors.neutral07,
                          width: 1.widthMultiplier,
                        ),
                        bottom: BorderSide(
                          color:
                              isDark
                                  ? AppColors.neutral02.withValues(alpha: 0.5)
                                  : AppColors.neutral07,
                          width: 1.widthMultiplier,
                        ),
                      ),
                    ),
                    child: CategoryTagsRow(
                      isTraveledMode: false,
                      tags: CategoryTagsRow.bloggerLabels,
                      tagImageAssets: CategoryTagsRow.bloggerCategoryImages,
                      isDark: isDark,
                      selectedIndex: state.selectedIndex,
                      onPressed: (int index) {
                        context.read<ProfileCubit>().onSelectedCategory(
                          selectedIndex: index,
                          userId: widget.id,
                          isBlogger: true,
                        );
                      },
                    ),
                  ),

                  if (state.categoryApiStatus.isLoading)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: 200.heightMultiplier,
                      ),
                      child: const Center(
                        child: GradientCircularProgressIndicator(),
                      ),
                    )
                  else if (state.userPostModel.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: 200.heightMultiplier,
                      ),
                      child: const EmptyDataWidget(title: "No Post Found!"),
                    )
                  else ...[
                    ...List.generate(state.userPostModel.length, (index) {
                      final post = state.userPostModel[index];

                      return VisibilityDetector(
                        key: Key(
                            'blogger_post_${post.postId ?? index}'),

                        /// 👇 SAME AUTOPLAY LOGIC AS HOMESCREEN
                        onVisibilityChanged: (info) {
                          final visible = info.visibleFraction * 100;

                          if (visible > 80) {
                            videoController?.play();
                          } else {
                            videoController?.pause();
                          }
                        },

                        child: CommonPostWidget(
                          enableRouting: true,
                          commonPostWidgetDetails: post,

                          /// 👇 SAME CONTROLLER SETTER AS HOMESCREEN
                          videoControllerSetter: (ctrl) {
                            videoController = ctrl;
                          },

                          onBlock: () {
                            context.read<ProfileCubit>().onBlockUser(
                              bloggerId: post.userId ?? '',
                              index: index,
                              popFromTheScreen: true,
                            );
                            setState(() {});
                          },

                          onUpvote: () {
                            final isUpvote = !(post.isUserUpVoted ?? false);

                            context.read<ProfileCubit>().onLiked(
                              index,
                              post.postId ?? '',
                              isUpvote,
                            );

                            context.read<ProfileCubit>().upVotedUserBlogsPost(
                              post.postId ?? '',
                              isUpvote,
                            );

                            setState(() {});
                          },

                          onSave: () {
                            context.read<ProfileCubit>().onSaveUserPost(
                              postId: post.postId ?? '',
                              postType: 'blogger',
                              index: index,
                            );
                            setState(() {});
                          },

                          onUnsave: () {
                            context.read<ProfileCubit>().onUnsaveUserPost(
                              postId: post.postId ?? '',
                              index: index,
                            );
                            setState(() {});
                          },

                          onFollow: () {
                            context.read<ProfileCubit>().followUser(
                              bloggerId:
                                  state
                                      .bloggerProfileModel
                                      ?.profile
                                      ?.firstOrNull
                                      ?.bloggerId ??
                                  '',
                              isFollow: true,
                            );
                            setState(() {});
                          },

                          onUnFollow: () {
                            context.read<ProfileCubit>().followUser(
                              bloggerId:
                                  state
                                      .bloggerProfileModel
                                      ?.profile
                                      ?.firstOrNull
                                      ?.bloggerId ??
                                  '',
                              isFollow: false,
                            );
                            setState(() {});
                          },
                        ),
                      );
                    }),
                  ],

                  if (state.isLoadingMore)
                    const Center(child: GradientCircularProgressIndicator()),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
