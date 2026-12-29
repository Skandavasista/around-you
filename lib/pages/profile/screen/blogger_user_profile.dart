import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/pages/profile/screen/widget/blogget_user_upper_card.dart';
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

class BloggerUserProfileProfile extends StatefulWidget {
  final String id;
  const BloggerUserProfileProfile({super.key, required this.id});

  @override
  State<BloggerUserProfileProfile> createState() =>
      _BloggerUserProfileProfileState();
}

class _BloggerUserProfileProfileState extends State<BloggerUserProfileProfile> {
  final ScrollController _scrollController = ScrollController();
  @override
  void initState() {
    super.initState();
    context.read<ProfileCubit>().onSelectedCategory(
      selectedIndex: 0,
      userId: widget.id,
    );
    context.read<ProfileCubit>().getBloggerUserProfile(bloggerId: widget.id);
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    final cubit = context.read<ProfileCubit>();
    final state = cubit.state;

    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        state.hasMore &&
        state.apiStatus != ApiStatus.loading) {
      cubit.getBloggerUserProfile(bloggerId: widget.id, isLoadMore: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkModeOn;
    return Scaffold(
      backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
      appBar: AppBar(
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
              return Center(child: GradientCircularProgressIndicator());
            }
            return SingleChildScrollView(
              controller: _scrollController,
              child: Column(
                children: [
                  BloggerUserProfileUpperCard(),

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
                      tags: CategoryTagsRow.userLabels,
                      tagImageAssets: CategoryTagsRow.userCategoryImages,
                      isDark: isDark,
                      selectedIndex: state.selectedIndex,
                      onPressed: (int index) {
                        context.read<ProfileCubit>().onSelectedCategory(
                          selectedIndex: index,
                          userId: widget.id,
                          isBloggerUser: true,
                        );
                      },
                    ),
                  ),
                  if (state.categoryApiStatus.isLoading) ...[
                    Center(child: GradientCircularProgressIndicator()),
                  ] else if (state.userPostModel.isEmpty) ...[
                    Padding(
                      padding: EdgeInsets.symmetric(
                        vertical: 120.heightMultiplier,
                      ),
                      child: const Center(
                        child: EmptyDataWidget(title: "No Post Found!"),
                      ),
                    ),
                  ] else ...[
                    ...List.generate((state.userPostModel.length ?? 0), (
                      index,
                    ) {
                      final post = state.userPostModel[index];
                      return CommonPostWidget(
                        onBlock: () {
                          context
                              .read<ProfileCubit>()
                              .onBlockBloggerProfileUser(
                                bloggerId: post.userId ?? '',
                                index: index,
                                popFromTheScreen: true,
                              );
                          setState(() {});
                        },
                        hideOptionBlogger: false,
                        commonPostWidgetDetails: post,
                      );
                    }),
                  ],
                  if (state.isLoadingMore)
                    const Center(child: GradientCircularProgressIndicator()),
                  // CommonPostWidget(),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
