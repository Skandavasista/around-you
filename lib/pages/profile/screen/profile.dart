import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/pages/profile/screen/widget/profile_upper_card.dart';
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
import 'package:visibility_detector/visibility_detector.dart';
import 'package:around_you/shared/video_s.dart';

class ProfileParms {
  final String? userId;
  final String? bloggerId;
  final String? organizationId;
  final bool? myProfile;

  ProfileParms({
    this.bloggerId,
    this.organizationId,
    this.userId,
    this.myProfile,
  });
}

class MyProfile extends StatefulWidget {
  final ProfileParms profileParms;
  const MyProfile({super.key, required this.profileParms});

  @override
  State<MyProfile> createState() => _MyProfileState();
}

class _MyProfileState extends State<MyProfile> {
  final ScrollController _scrollController = ScrollController();

  /// The id being viewed, picking the first NON-EMPTY of user/blogger/org.
  /// The unused ids arrive as empty strings (not null), so a `??` chain would
  /// wrongly stop at the first empty value instead of falling through.
  String get _effectiveProfileId {
    final p = widget.profileParms;
    if (p.userId?.isNotEmpty == true) return p.userId!;
    if (p.bloggerId?.isNotEmpty == true) return p.bloggerId!;
    if (p.organizationId?.isNotEmpty == true) return p.organizationId!;
    return '';
  }

  /// 👇 SAME AS HOMESCREEN LOGIC
  MediaPreviewController? videoController;

  @override
  void initState() {
    super.initState();

    if (widget.profileParms.userId?.isNotEmpty == true) {
      context.read<ProfileCubit>().onSelectedCategory(
        selectedIndex: 0,
        userId: widget.profileParms.userId ?? '',
        isUser: true,
      );
    } else if (widget.profileParms.bloggerId?.isNotEmpty == true) {
      context.read<ProfileCubit>().onSelectedCategory(
        selectedIndex: 0,
        userId: widget.profileParms.bloggerId ?? '',
        isBlogger: true,
      );
    } else {
      context.read<ProfileCubit>().onSelectedCategory(
        selectedIndex: 0,
        userId: '',
      );
    }

    if (widget.profileParms.userId?.isNotEmpty == true) {
      context.read<ProfileCubit>().getUserProfileById(
        userId: widget.profileParms.userId ?? '',
      );
    } else if (widget.profileParms.bloggerId?.isNotEmpty == true) {
      context.read<ProfileCubit>().getBloggerProfile(
        bloggerId: widget.profileParms.bloggerId ?? '',
      );
    } else if (widget.profileParms.organizationId?.isNotEmpty == true) {
      context.read<ProfileCubit>().getOrganizationProfile(
        widget.profileParms.organizationId ?? '',
      );
    } else {
      context.read<ProfileCubit>().getUserProfile();
    }

    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final cubit = context.read<ProfileCubit>();
    final state = cubit.state;

    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        state.hasMore &&
        state.apiStatus != ApiStatus.loading) {
      if (widget.profileParms.userId?.isNotEmpty == true) {
        cubit.getUserProfileById(
          userId: widget.profileParms.userId ?? '',
          isLoadMore: true,
        );
      } else if (widget.profileParms.bloggerId?.isNotEmpty == true) {
        cubit.getBloggerProfile(
          bloggerId: widget.profileParms.bloggerId ?? '',
          isLoadMore: true,
        );
      } else if (widget.profileParms.organizationId?.isNotEmpty == true) {
        cubit.getOrganizationProfile(
          widget.profileParms.organizationId ?? '',
          isLoadMore: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkModeOn;
    return Scaffold(
      backgroundColor: isDark ? Colors.black26 : AppColors.neutral09,
      appBar: AppBar(
        leading: GestureDetector(
          onTap: () {
            Navigator.pop(context);
          },
          child: Icon(
            Icons.arrow_back,
            color: isDark ? AppColors.neutral09 : AppColors.neutral01,
          ),
        ),
        backgroundColor: isDark ? Colors.black : AppColors.neutral09,
      ),
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, state) {
            if (state.apiStatus.isLoading) {
              return Center(child: GradientCircularProgressIndicator());
            }

            return SingleChildScrollView(
              controller: _scrollController,
              child: Column(
                children: [
                  ProfileUpperCard(
                    myProfile: widget.profileParms.myProfile ?? false,
                    isUserPost: widget.profileParms.userId?.isNotEmpty == true,
                    isBloggerProfile:
                        widget.profileParms.bloggerId?.isNotEmpty == true,
                    isOrganizationProfile:
                        widget.profileParms.organizationId?.isNotEmpty == true,
                  ),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("Activity", style: CustomTextStyle.body2B()),
                      ImageLoader.assetSvg(ImagePath.grid),
                      4.toHorizontalSizedBox,
                    ],
                  ),

                  12.toVerticalSizedBox,

                  /// CATEGORY TAGS — user & blogger only (hidden on organization profile).
                  if (widget.profileParms.userId?.isNotEmpty == true ||
                      widget.profileParms.bloggerId?.isNotEmpty == true)
                    // Organization profile: no category chips (use organization_profile.dart).
                    // || widget.profileParms.organizationId?.isNotEmpty == true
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
                        tags: _profileCategoryLabels(),
                        tagImageAssets: _profileCategoryImages(),
                        isDark: isDark,
                        selectedIndex: state.selectedIndex,
                        onPressed: (int index) {
                          context.read<ProfileCubit>().onSelectedCategory(
                            selectedIndex: index,
                            userId: _effectiveProfileId,
                            isBlogger:
                                widget.profileParms.bloggerId?.isNotEmpty ==
                                true,
                            isOrganization:
                                widget
                                    .profileParms
                                    .organizationId
                                    ?.isNotEmpty ==
                                true,
                            isBloggerUser:
                                widget.profileParms.bloggerId?.isNotEmpty ==
                                true,
                            isOrganizationUser:
                                widget
                                    .profileParms
                                    .organizationId
                                    ?.isNotEmpty ==
                                true,
                            isUser:
                                widget.profileParms.userId?.isNotEmpty == true,
                          );
                        },
                      ),
                    ),

                  if (state.categoryApiStatus.isLoading)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: 200.heightMultiplier,
                      ),
                      child: Center(child: GradientCircularProgressIndicator()),
                    )
                  else if (state.userPostModel.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: 200.heightMultiplier,
                      ),
                      child: const Center(
                        child: EmptyDataWidget(title: "No Post Found!"),
                      ),
                    )
                  else ...[
                    ...List.generate(state.userPostModel.length, (index) {
                      final post = state.userPostModel[index];

                      return VisibilityDetector(
                        key: Key('profile_post_${post.postId ?? index}'),

                        /// 👇 EXACT SAME AUTOPLAY LOGIC FROM HOME SCREEN
                        onVisibilityChanged: (info) {
                          final visible = info.visibleFraction * 100;

                          if (visible > 80) {
                            videoController?.play();
                          } else {
                            videoController?.pause();
                          }
                        },

                        child: CommonPostWidget(
                          // Keyed by post id, as the home feed is: removing
                          // an item otherwise leaves the next one reusing the
                          // removed row's State, including its video controller.
                          key: ValueKey(post.postId),
                          enableRouting: true,
                          commonPostWidgetDetails: post,

                          /// 👇 SAME LOGIC AS HOMESCREEN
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

                            context.read<ProfileCubit>().upVotedUserPost(
                              post.postId ?? '',
                              isUpvote,
                            );

                            setState(() {});
                          },

                          onSave: () {
                            context.read<ProfileCubit>().onSaveUserPost(
                              postId: post.postId ?? '',
                              postType: 'users',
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

                          deletePost: () {
                            context.read<ProfileCubit>().deletePost(
                              index: index,
                              postId: post.postId ?? '',
                            );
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

  List<String> _profileCategoryLabels() {
    if (widget.profileParms.bloggerId?.isNotEmpty == true) {
      return CategoryTagsRow.bloggerLabels;
    }
    // if (widget.profileParms.organizationId?.isNotEmpty == true) {
    //   return CategoryTagsRow.organizationLabels;
    // }
    return CategoryTagsRow.userLabels;
  }

  List<String> _profileCategoryImages() {
    if (widget.profileParms.bloggerId?.isNotEmpty == true) {
      return CategoryTagsRow.bloggerCategoryImages;
    }
    // if (widget.profileParms.organizationId?.isNotEmpty == true) {
    //   return CategoryTagsRow.organizationCategoryImages;
    // }
    return CategoryTagsRow.userCategoryImages;
  }
}
