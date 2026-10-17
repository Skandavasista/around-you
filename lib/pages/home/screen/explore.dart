import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/bottom_navigation/domain/botton_navigation_cubit.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/home/domain/home_state.dart';
import 'package:around_you/pages/profile/screen/profile.dart' show ProfileParms;
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/widgets/loader/gradient_loader.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ExplorePage {
  final String? userProfile;
  final String? userName;
  final String? fullName;
  final String? userType;
  final String? id;
  ExplorePage({
    this.fullName,
    this.userName,
    this.userProfile,
    this.userType,
    this.id,
  });
}

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    // Start every visit with a clean search field + results. Otherwise the
    // previous query and its results persist in the cubit across navigation.
    context.read<HomeCubit>().clearExploreSearch();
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
      context.read<HomeCubit>().onSearch(isLoadMore: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Scaffold(
      backgroundColor: isDark ? Colors.black : AppColors.neutral09,
      appBar: AppBar(
        centerTitle: false,
        backgroundColor: isDark ? Colors.black : AppColors.neutral09,
        scrolledUnderElevation: 0,
        elevation: 0,
        title: Text("Explore", style: CustomTextStyle.heading3M()),
      ),
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: BlocBuilder<HomeCubit, HomeState>(
          builder: (context, state) {
            return Column(
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 16.widthMultiplier,
                    vertical: 12.heightMultiplier,
                  ),
                  child: Container(
                    decoration: BoxDecoration(
                      color:
                          isDark
                              ? const Color(0xFF1A1A1A)
                              : AppColors.neutral08,
                      borderRadius: BorderRadius.circular(30.radiusMultiplier),
                      border: Border.all(
                        color:
                            isDark
                                ? AppColors.primary01.withValues(alpha: 0.5)
                                : AppColors.neutral07,
                        width: 1.2,
                      ),
                    ),
                    child: TextField(
                      controller: state.searchController,
                      style: CustomTextStyle.body2R(
                        color:
                            isDark ? AppColors.neutral09 : AppColors.neutral01,
                      ),
                      decoration: InputDecoration(
                        hintText: "Search users, organizations or bloggers",
                        hintStyle: CustomTextStyle.body2R(
                          color: AppColors.neutral05,
                        ),
                        prefixIcon: Padding(
                          padding: EdgeInsets.all(14.widthMultiplier),
                          child: Icon(
                            Icons.search_rounded,
                            color:
                                isDark
                                    ? AppColors.neutral05
                                    : AppColors.neutral04,
                            size: 22,
                          ),
                        ),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          vertical: 14.heightMultiplier,
                        ),
                      ),
                      onChanged: (value) {
                        context.read<HomeCubit>().onSearchChanged();
                      },
                    ),
                  ),
                ),
                _AskAroundYouAiCard(isDark: isDark),
                Expanded(
                  child:
                      state.getPostApiStatus.isLoading
                          ? Center(child: GradientCircularProgressIndicator())
                          : state.exploreResult.isEmpty
                          ? _emptyState(
                            isDark,
                            hasQuery:
                                state.searchController.text.trim().isNotEmpty,
                          )
                          : ListView.separated(
                            controller: _scrollController,
                            padding: EdgeInsets.symmetric(
                              horizontal: 16.widthMultiplier,
                              vertical: 8.heightMultiplier,
                            ),
                            itemCount:
                                state.exploreResult.length +
                                (state.searchLoadingMore ? 1 : 0),
                            separatorBuilder: (_, index) =>
                                index >= state.exploreResult.length - 1
                                    ? const SizedBox.shrink()
                                    : Divider(
                                      color:
                                          isDark
                                              ? AppColors.neutral02.withValues(
                                                alpha: 0.3,
                                              )
                                              : AppColors.neutral07,
                                      height: 1,
                                    ),
                            itemBuilder: (context, index) {
                              // Footer loader while the next page is fetched.
                              if (index >= state.exploreResult.length) {
                                return Padding(
                                  padding: EdgeInsets.symmetric(
                                    vertical: 16.heightMultiplier,
                                  ),
                                  child: const Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                );
                              }
                              final item = state.exploreResult[index];
                              return _userTile(
                                context: context,
                                isDark: isDark,
                                profileImage: item.userProfile ?? '',
                                name: item.fullName ?? '',
                                userName: item.userName ?? '',
                                userType: item.userType ?? '',
                                onTap: () {
                                  if (item.userType == 'User') {
                                    AppRoutes.appRouter.push(
                                      Routes.profile,
                                      extra: ProfileParms(
                                        userId: item.id ?? '',
                                        myProfile: false,
                                      ),
                                    );
                                  } else if (item.userType == 'Organization') {
                                    AppRoutes.appRouter.push(
                                      Routes.organizationProfile,
                                      extra: item.id ?? '',
                                    );
                                  } else if (item.userType == 'Blogger') {
                                    AppRoutes.appRouter.push(
                                      Routes.bloggerProfile,
                                      extra: item.id ?? '',
                                    );
                                  }
                                },
                              );
                            },
                          ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _emptyState(bool isDark, {bool hasQuery = false}) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 120.widthMultiplier,
            height: 120.widthMultiplier,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color:
                    isDark
                        ? AppColors.neutral05.withValues(alpha: 0.4)
                        : AppColors.neutral06,
                width: 1.5,
              ),
            ),
            child: Icon(
              hasQuery
                  ? Icons.person_search_outlined
                  : Icons.account_circle_outlined,
              size: 60.widthMultiplier,
              color: AppColors.primary01,
            ),
          ),
          Container(
            width: 80.widthMultiplier,
            height: 6.heightMultiplier,
            margin: EdgeInsets.only(top: 4.heightMultiplier),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary01.withValues(alpha: 0.5),
                  blurRadius: 20,
                  spreadRadius: 6,
                ),
              ],
            ),
          ),
          32.toVerticalSizedBox,
          Text(
            hasQuery
                ? "No results found"
                : "Search users, organizations\nor bloggers",
            textAlign: TextAlign.center,
            style: CustomTextStyle.heading3M(
              color: isDark ? AppColors.neutral09 : AppColors.neutral01,
            ),
          ),
          12.toVerticalSizedBox,
          Text(
            hasQuery
                ? "We couldn't find any people, organizations\nor bloggers matching your search."
                : "Find people, organizations and bloggers near you.",
            textAlign: TextAlign.center,
            style: CustomTextStyle.body3R(color: AppColors.neutral05),
          ),
        ],
      ),
    );
  }

  Widget _userTile({
    required BuildContext context,
    required bool isDark,
    required String profileImage,
    required String name,
    required String userName,
    required String userType,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8.radiusMultiplier),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 10.heightMultiplier),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(50.radiusMultiplier),
              child: ImageLoader.cachedNetworkImage(
                profileImage,
                width: 48.widthMultiplier,
                height: 48.widthMultiplier,
                fit: BoxFit.cover,
              ),
            ),
            12.toHorizontalSizedBox,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: CustomTextStyle.body2M(
                      color:
                          isDark ? AppColors.neutral09 : AppColors.neutral01,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  2.toVerticalSizedBox,
                  Text(
                    '@$userName',
                    style: CustomTextStyle.body3R(
                      color: AppColors.neutral05,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: 10.widthMultiplier,
                vertical: 4.heightMultiplier,
              ),
              decoration: BoxDecoration(
                color: AppColors.primary01.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20.radiusMultiplier),
              ),
              child: Text(
                userType,
                style: CustomTextStyle.body4R(
                  color: AppColors.primary01,
                ).copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


/// Shortcut from Explore into Around You AI.
///
/// Explore is pushed on top of the bottom navigation, so this switches the
/// navigation's page underneath and then pops — rather than pushing a second
/// AroundYouChatWebViewScreen, which would build a second WebView and lose
/// whatever conversation the first one was holding.
class _AskAroundYouAiCard extends StatelessWidget {
  const _AskAroundYouAiCard({required this.isDark});

  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16.widthMultiplier,
        0,
        16.widthMultiplier,
        12.heightMultiplier,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16.radiusMultiplier),
        onTap: () {
          context.read<BottomNavigationCubit>().goToAroundYouAi();
          AppRoutes.appRouter.pop();
        },
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: 14.widthMultiplier,
            vertical: 12.heightMultiplier,
          ),
          decoration: BoxDecoration(
            color:
                isDark
                    ? AppColors.primary01.withValues(alpha: 0.12)
                    : AppColors.primary01.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16.radiusMultiplier),
            border: Border.all(
              color: AppColors.primary01.withValues(alpha: 0.5),
              width: 1.2,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.auto_awesome,
                color: AppColors.primary01,
                size: 22.widthMultiplier,
              ),
              12.toHorizontalSizedBox,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RichText(
                      text: TextSpan(
                        text: 'Ask Around You ',
                        style: CustomTextStyle.body2SemiBold(
                          color:
                              isDark
                                  ? AppColors.neutral09
                                  : AppColors.neutral01,
                        ),
                        children: [
                          TextSpan(
                            text: 'AI',
                            style: CustomTextStyle.body2SemiBold(
                              color: AppColors.primary01,
                            ),
                          ),
                        ],
                      ),
                    ),
                    2.toVerticalSizedBox,
                    Text(
                      "Find offers, events, food and what's happening near you.",
                      style: CustomTextStyle.body4R(
                        color: AppColors.neutral05,
                      ),
                    ),
                  ],
                ),
              ),
              8.toHorizontalSizedBox,
              Icon(
                Icons.chevron_right,
                color: AppColors.neutral05,
                size: 20.widthMultiplier,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
