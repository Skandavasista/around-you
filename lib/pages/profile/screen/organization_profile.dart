import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/pages/profile/screen/widget/organization_uperCard.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/shared/widgets/empty_data_widget.dart';
import 'package:around_you/shared/widgets/loader/gradient_loader.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// 👇 IMPORTANT FOR AUTOPLAY (same as HomeScreen)
import 'package:visibility_detector/visibility_detector.dart';
import 'package:around_you/shared/video_s.dart';

class OrganizationProfileProfile extends StatefulWidget {
  final String id;
  const OrganizationProfileProfile({super.key, required this.id});

  @override
  State<OrganizationProfileProfile> createState() =>
      _OrganizationProfileProfileState();
}

class _OrganizationProfileProfileState
    extends State<OrganizationProfileProfile> {
  final ScrollController _scrollController = ScrollController();

  /// 👇 EXACT SAME LOGIC AS HOMESCREEN
  MediaPreviewController? videoController;

  @override
  void initState() {
    super.initState();

    context.read<ProfileCubit>().onSelectedCategory(
      selectedIndex: 0,
      userId: widget.id,
    );

    context.read<ProfileCubit>().getOrganizationProfile(widget.id);
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final cubit = context.read<ProfileCubit>();
    final state = cubit.state;

    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        state.hasMore &&
        state.apiStatus != ApiStatus.loading) {
      cubit.getOrganizationProfile(widget.id, isLoadMore: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
      appBar: AppBar(
        title: const Text('Organization Profile'),
        centerTitle: true,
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
                  OrganizationProfileUpperCard(),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("Activity", style: CustomTextStyle.body2B()),
                      ImageLoader.assetSvg(ImagePath.grid),
                      4.toHorizontalSizedBox,
                    ],
                  ),

                  if (state.categoryApiStatus.isLoading)
                    const Center(child: GradientCircularProgressIndicator())
                  else if (state.userPostModel.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: 120.heightMultiplier,
                      ),
                      child: const Center(
                        child: EmptyDataWidget(title: "No Post Found!"),
                      ),
                    )
                  else ...[
                    ...List.generate(state.userPostModel.length, (index) {
                      final post = state.userPostModel[index];

                      return VisibilityDetector(
                        key: Key('org_post_${post.postId ?? index}'),

                        /// 👇 SAME AUTOPLAY LOGIC FROM HOMESCREEN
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

                          /// 👇 SAME videoControllerSetter FROM HOMESCREEN
                          videoControllerSetter: (ctrl) {
                            videoController = ctrl;
                          },

                          onBlock: () {
                            context.read<ProfileCubit>().onBlockUser(
                              bloggerId: post.userId ?? '',
                              index: index,
                              popFromTheScreen: true,
                            );
                          },

                          onUpvote: () {
                            final isUpvote = !(post.isUserUpVoted ?? false);

                            context.read<ProfileCubit>().onLiked(
                              index,
                              post.postId ?? '',
                              isUpvote,
                            );

                            context.read<ProfileCubit>().upVotedUserOrgsPost(
                              post.postId ?? '',
                              isUpvote,
                            );

                            setState(() {});
                          },

                          onSave: () {
                            context.read<ProfileCubit>().onSaveUserPost(
                              postId: post.postId ?? '',
                              postType: 'organization',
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

  Widget tags({
    required List<String> tags,
    required bool isDark,
    required int selectedIndex,
    required Function(int) onPressed,
    required bool isTraveledMode,
  }) {
    return ListView.builder(
      itemCount: tags.length,
      scrollDirection: Axis.horizontal,
      itemBuilder: (context, index) {
        return GestureDetector(
          onTap: () => onPressed(index),
          child: Container(
            margin: EdgeInsets.only(
              left: 8.widthMultiplier,
              bottom: 8.heightMultiplier,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: 12.widthMultiplier,
              vertical: 2.heightMultiplier,
            ),
            decoration: BoxDecoration(
              color:
                  selectedIndex == index
                      ? AppColors.primary01
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(4.radiusMultiplier),
              border: Border.all(
                color: isDark ? AppColors.neutral09 : AppColors.neutral05,
              ),
            ),
            child: Center(
              child: Text(
                tags[index],
                style: CustomTextStyle.body3R(
                  color:
                      (isTraveledMode || selectedIndex == index)
                          ? AppColors.neutral09
                          : AppColors.neutral04,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        );
      },
    );
  }
}
