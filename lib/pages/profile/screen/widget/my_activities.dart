import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/pages/profile/screen/widget/my_activities/post_commnet.dart';
import 'package:around_you/pages/profile/screen/widget/my_activities/saved_post.dart';
import 'package:around_you/pages/profile/screen/widget/my_activities/voted_post.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class MyActivities extends StatefulWidget {
  const MyActivities({super.key});

  @override
  State<MyActivities> createState() => _MyActivitiesState();
}

class _MyActivitiesState extends State<MyActivities>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<String> tabList = [];
  bool isTraveledMode = false;
  late final ProfileCubit profileCubit;
  @override
  void initState() {
    super.initState();
    tabList = [
      "Sales and Offers",
      LocaleKeys.user.tr(),
      LocaleKeys.blogger.tr(),
    ];
    _tabController = TabController(
      length: tabList.length,
      vsync: this,
      initialIndex: 1,
    );
    profileCubit = context.read<ProfileCubit>();
    profileCubit.clearData();
    // profileCubit.updatePost();
    profileCubit.getUserSavePost();
    // context.read<BottomNavigationCubit>().setAppNavigationBarIndex(0);
    // context.read<HomeCubit>().onChangeSecondaryUserType(
    //   userType: UserType.user,
    //   isUserProfileNeedToCall: false,
    // );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return PopScope(
      onPopInvokedWithResult: (didPop, result) {
        context.read<HomeCubit>().roleBasedAccess(
          isUserProfileNeedToCall: false,
        );
      },
      child: Scaffold(
        backgroundColor: isDark ? Colors.black : AppColors.neutral09,
        appBar: AppBar(
          backgroundColor: isDark ? Colors.black : AppColors.neutral09,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Text(
            "My Activities",
            style: CustomTextStyle.heading3M().copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        body: SafeArea(
          // Bottom inset only: keeps anything pinned to the bottom - a Continue
          // button, an input bar, a sign-in link - clear of the system navigation
          // bar. top is false because the top inset is already handled.
          top: false,
          child: BlocBuilder<ProfileCubit, ProfileState>(
            builder: (context, state) {
              return Column(
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16.widthMultiplier,
                      vertical: 16.heightMultiplier,
                    ),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            profileCubit.onPostTypeChange(0);
                          },
                          child: postType(
                            type: "Saved Post",
                            isSelected: state.postType == 0,
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            profileCubit.onPostTypeChange(1);
                          },
                          child: postType(
                            type: "Liked Post",
                            isSelected: state.postType == 1,
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            profileCubit.onPostTypeChange(2);
                          },
                          child: postType(
                            type: "Comments",
                            isSelected: state.postType == 2,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TabBar(
                    padding: EdgeInsets.zero,
                    isScrollable: false,
                    onTap: (value) {
                      profileCubit.onUserTypeChanged(value);
                    },
                    controller: _tabController,
                    tabs: List.generate(tabList.length, (index) {
                      return Tab(child: Text(tabList[index]));
                    }),
                    splashFactory: InkSplash.splashFactory,
                    unselectedLabelColor:
                        isTraveledMode
                            ? AppColors.neutral09
                            : AppColors.neutral04,
                    unselectedLabelStyle: CustomTextStyle.body3M().copyWith(
                      fontSize: 11.widthMultiplier,
                    ),
                    labelStyle: CustomTextStyle.body3M().copyWith(
                      fontSize: 11.widthMultiplier,
                    ),
                    labelColor:
                        isTraveledMode
                            ? Color(0XFF05B125)
                            : AppColors.supporting17,
                    indicatorColor:
                        isTraveledMode
                            ? AppColors.supporting17
                            : AppColors.primary01,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicatorWeight: 3.widthMultiplier,
                    dividerColor:
                        isTraveledMode
                            ? AppColors.neutral01
                            : AppColors.neutral05,
                  ),
                  10.toVerticalSizedBox,
                  Expanded(
                    child: TabBarView(
                      physics: const NeverScrollableScrollPhysics(),
                      controller: _tabController,
                      children: [
                        state.postType == 0
                            ? SavedPost()
                            : state.postType == 1
                            ? VotedPost()
                            : PostComment(),
                        state.postType == 0
                            ? SavedPost()
                            : state.postType == 1
                            ? VotedPost()
                            : PostComment(),
                        state.postType == 0
                            ? SavedPost()
                            : state.postType == 1
                            ? VotedPost()
                            : PostComment(),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget postType({required String type, required bool isSelected}) {
    return Container(
      margin: EdgeInsets.only(right: 12.widthMultiplier),
      padding: EdgeInsets.symmetric(
        horizontal: 8.widthMultiplier,
        vertical: 4.heightMultiplier,
      ),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.supporting17 : AppColors.neutral09,
        borderRadius: BorderRadius.circular(40.radiusMultiplier),
        border: Border.all(color: AppColors.primary01),
      ),
      child: Text(
        type,
        style: CustomTextStyle.body3R(
          color: isSelected ? AppColors.neutral09 : AppColors.neutral01,
        ).copyWith(fontSize: 12.textMultiplier),
      ),
    );
  }
}
