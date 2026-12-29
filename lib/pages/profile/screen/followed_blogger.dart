import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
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

class FollowedBlogger extends StatefulWidget {
  const FollowedBlogger({super.key});

  @override
  State<FollowedBlogger> createState() => _FollowedBloggerState();
}

class _FollowedBloggerState extends State<FollowedBlogger> {
  final ScrollController _scrollController = ScrollController();

  @override
  initState() {
    super.initState();
    context.read<ProfileCubit>().getFollowedBlogger();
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
      context.read<ProfileCubit>().getFollowedBlogger(isLoadMore: true);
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
        title: Text("Followed Bloggers", style: CustomTextStyle.body1B()),
      ),
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, state) {
            if (state.followedBloggerApiStatus.isLoading) {
              return Center(child: GradientCircularProgressIndicator());
            }
            if (state.listOfFollowedBlogger.isEmpty) {
              return Padding(
                padding: EdgeInsets.symmetric(vertical: 250.heightMultiplier),
                child: Center(
                  child: EmptyDataWidget(title: "No Followed Blogger Found"),
                ),
              );
            }
            final following = state.listOfFollowedBlogger;
            return ListView.separated(
              controller: _scrollController,
              padding: EdgeInsets.symmetric(
                horizontal: 16.widthMultiplier,
                vertical: 12.heightMultiplier,
              ),
              itemBuilder: (context, index) {
                // Footer loader while the next page is being fetched.
                if (index >= following.length) {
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
                      Routes.bloggerProfile,
                      extra: following[index].id ?? '',
                    );
                  },
                  child: userCard(
                    profileImage: following[index].userProfile ?? '',
                    userName: following[index].userName ?? '',
                    name: following[index].fullName ?? '',
                    userType: "Followed",
                  ),
                );
              },
              separatorBuilder:
                  (context, index) =>
                      index >= following.length - 1
                          ? const SizedBox.shrink()
                          : Divider(color: AppColors.neutral07, thickness: 1),
              itemCount:
                  following.length + (state.followingLoadingMore ? 1 : 0),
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
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: ClipRRect(
        borderRadius: BorderRadiusGeometry.circular(100.widthMultiplier),
        child: ImageLoader.profileAvatar(
          profileImage,
          width: 50.widthMultiplier,
          height: 100.heightMultiplier,
          fit: BoxFit.fill,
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
