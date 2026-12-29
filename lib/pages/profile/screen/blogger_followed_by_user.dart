import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/pages/profile/model/blogger_followed_by_user.dart'
    as follow_model;
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/widgets/empty_data_widget.dart';
import 'package:around_you/shared/widgets/loader/gradient_loader.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class BloggerFollowedByUser extends StatefulWidget {
  const BloggerFollowedByUser({super.key});

  @override
  State<BloggerFollowedByUser> createState() => _BloggerFollowedByUserState();
}

class _BloggerFollowedByUserState extends State<BloggerFollowedByUser> {
  final ScrollController _scrollController = ScrollController();

  @override
  initState() {
    super.initState();
    context.read<ProfileCubit>().getFollowedUser();
    context.read<ProfileCubit>().getBloggerFollowersCount();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 300) {
      context.read<ProfileCubit>().getFollowedUser(isLoadMore: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: BlocBuilder<ProfileCubit, ProfileState>(
          buildWhen:
              (previous, current) =>
                  previous.bloggerFollowersCount !=
                      current.bloggerFollowersCount ||
                  previous.bloggerFollowersCountApiStatus !=
                      current.bloggerFollowersCountApiStatus,
          builder: (context, state) {
            final countText =
                state.bloggerFollowersCountApiStatus == ApiStatus.loading
                    ? '...'
                    : state.bloggerFollowersCount.toString();
            return Text(
              "Followers ($countText)",
              style: CustomTextStyle.body1B(),
            );
          },
        ),
      ),
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, state) {
            if (state.getBloggerFollowedUser.isLoading) {
              return Center(child: GradientCircularProgressIndicator());
            }
            if (state.followedBloggerUser?.isEmpty == true ||
                state.followedBloggerUser == null) {
              return Padding(
                padding: EdgeInsets.symmetric(vertical: 250.heightMultiplier),
                child: Center(
                  child: EmptyDataWidget(title: "No Followed Blogger Found"),
                ),
              );
            }
            final followers =
                state.followedBloggerUser ??
                const <follow_model.BloggerFollowedByUser>[];
            return ListView.separated(
              controller: _scrollController,
              padding: EdgeInsets.symmetric(
                horizontal: 16.widthMultiplier,
                vertical: 12.heightMultiplier,
              ),
              itemBuilder: (context, index) {
                // Footer loader while the next page is being fetched.
                if (index >= followers.length) {
                  return Padding(
                    padding: EdgeInsets.symmetric(
                      vertical: 16.heightMultiplier,
                    ),
                    child: const Center(child: CircularProgressIndicator()),
                  );
                }
                return GestureDetector(
                  onTap: () {
                    AppRoutes.appRouter.push(
                      Routes.bloggerUserProfile,
                      extra: followers[index].userId,
                    );
                  },
                  child: userCard(
                    profileImage: followers[index].profilePic,
                    userName: followers[index].username,
                    name: followers[index].fullName,
                    userType: "Follower",
                  ),
                );
              },
              separatorBuilder: (context, index) => const SizedBox.shrink(),
              itemCount:
                  followers.length + (state.followersLoadingMore ? 1 : 0),
            );
          },
        ),
      ),
    );
  }

  Widget userCard({
    required String profileImage,
    required String userName,
    required String name,
    required String userType,
  }) {
    final avatarSize = 50.widthMultiplier;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: avatarSize,
        height: avatarSize,
        clipBehavior: Clip.antiAlias,
        decoration: const BoxDecoration(shape: BoxShape.circle),
        child:
            profileImage.trim().isEmpty
                ? ImageLoader.asset(
                  ImagePath.logo,
                  width: avatarSize,
                  height: avatarSize,
                  fit: BoxFit.cover,
                )
                : ImageLoader.profileAvatar(
                  profileImage,
                  width: avatarSize,
                  height: avatarSize,
                  fit: BoxFit.cover,
                ),
      ),

      trailing: Text(
        userType,
        style: CustomTextStyle.body3M(color: AppColors.primary01),
      ),
      title: Text(name, style: CustomTextStyle.body1M()),
      subtitle: Text(
        userName,
        style: CustomTextStyle.body3R(color: AppColors.neutral04),
      ),
    );
  }
}
