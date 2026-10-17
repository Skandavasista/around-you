import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/core/user_notifier/user_cubit.dart';
import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/pages/chat/domain/chat_cubit.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/home/domain/home_state.dart';
import 'package:around_you/pages/home/screen/custom_drawer.dart';
import 'package:around_you/pages/home/screen/widget/range_widget.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/appbar/custom_app_bar.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/shared/widgets/empty_data_widget.dart';
import 'package:around_you/shared/widgets/loader/gradient_loader.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class OrganizationScreen extends StatefulWidget {
  const OrganizationScreen({super.key});

  @override
  State<OrganizationScreen> createState() => _OrganizationScreenState();
}

class _OrganizationScreenState extends State<OrganizationScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<String> tabList = [];
  late final HomeCubit homeCubit;
  @override
  void initState() {
    tabList = [
      LocaleKeys.popular.tr(),
      LocaleKeys.trending.tr(),
      LocaleKeys.latest.tr(),
    ];
    _tabController = TabController(
      length: tabList.length,
      vsync: this,
      initialIndex: 1,
    );
    homeCubit = context.read<HomeCubit>();
    homeCubit.roleBasedAccess(isUserProfileNeedToCall: false);
    context.read<ChatCubit>().currentUserId('');
    saveRoute();
    super.initState();
  }

  void saveRoute() async {
    context.read<UserCubit>().saveUserLastScreenRoutes(Routes.bottonNavigation);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: CustomAppBar(showIcon: false),
      drawer: CustomDrawer(),
      floatingActionButton: SizedBox(
        width: 60.widthMultiplier,
        height: 60.heightMultiplier,
        child: FloatingActionButton(
          backgroundColor: AppColors.primary01,
          onPressed: () {
            AppRoutes.appRouter.push(Routes.googleMaps);
          },
          child: SizedBox(
            height: 78.heightMultiplier,
            width: 50.heightMultiplier,
            child: Column(
              children: [
                ImageLoader.asset(
                  ImagePath.compass,
                  width: 24.widthMultiplier,
                  height: 24.heightMultiplier,
                ),
                Text(
                  "Travel \n mode",
                  style: CustomTextStyle.body3M(color: AppColors.neutral09),
                ),
              ],
            ),
          ),
        ),
      ),
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: BlocBuilder<HomeCubit, HomeState>(
          buildWhen: (previous, current) => true,
          builder: (context, state) {
            return Column(
              children: [
                // if (state.userType != UserType.user ||
                //     state.secondaryUserType != UserType.user)
                //   Row(
                //     children: [
                //       16.toHorizontalSizedBox,
                //       Text(
                //         "Sort By",
                //         style: CustomTextStyle.body2B(
                //           color:
                //               isDark ? AppColors.neutral09 : AppColors.neutral05,
                //         ),
                //       ),
                //       8.toHorizontalSizedBox,
                //       SizedBox(
                //         width: 160.widthMultiplier,
                //         child: AppDropdown(
                //           fillColor: Colors.transparent,
                //           list: type,
                //           callback: (dynamic value) {
                //             homeCubit.onTabIndex(type.indexOf(value));
                //           },
                //           selectedValue: type[state.tabIndex],
                //         ),
                //       ),
                //     ],
                //   ),
                // if (state.userType == UserType.user &&
                //     state.secondaryUserType == UserType.user)
                TabBar(
                  padding: EdgeInsets.zero,
                  isScrollable: false,
                  onTap: (value) {
                    homeCubit.onTabIndex(value);
                  },
                  controller: _tabController,
                  tabs: List.generate(tabList.length, (index) {
                    return Tab(child: Text(tabList[index]));
                  }),
                  splashFactory: InkSplash.splashFactory,
                  unselectedLabelColor: AppColors.neutral04,
                  unselectedLabelStyle: CustomTextStyle.body2B(),
                  labelStyle: CustomTextStyle.body2B(),
                  labelColor: AppColors.primary01,
                  indicatorColor: AppColors.primary01,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicatorWeight: 3.widthMultiplier,
                  dividerColor:
                      isDark ? AppColors.neutral09 : AppColors.neutral05,
                ),
                // if (state.userType == UserType.user &&
                //     state.secondaryUserType == UserType.user) ...[
                20.toVerticalSizedBox,
                SizedBox(
                  height: 38.heightMultiplier,
                  child: tags(
                    tags: [
                      if (state.secondaryUserType == UserType.user) ...[
                        'Regular',
                        'Emergency',
                        'Lost and Found',
                        'Rental',
                        'Drop A Memory',
                      ],
                      if (state.secondaryUserType == UserType.organization) ...[
                        'Shopping and Lifestyle',
                        'Food and Beverage',
                        'Health and Beauty',
                        'Home and Livings',
                        'Education and Training',
                        'Real Estate and PG',
                        'Automotive',
                        'Technology and IT',
                        'Travel and Tourism',
                        'Sports and Outdoor',
                        'Arts and Entertainment',
                        'Pet Care and Animal Care',
                        'Non - Profit and Community',
                        'Events and Exhibitions',
                        'Fitness and Recreation',
                        'Others',
                      ],
                      if (state.secondaryUserType == UserType.blogger) ...[
                        'Restaurant and Hotel',
                        'Fast Food and Street Food',
                        'Travel',
                        'Fashion and Apparel',
                        'Cafe and Parlours',
                        'Resorts ',
                        'Pub',
                      ],
                    ],
                    isDark: isDark,
                    selectedIndex: state.categoryIndex,
                    onPressed: (int index) {
                      homeCubit.onCategoryChanged(index);
                    },
                  ),
                ),

                // ],
                Expanded(
                  child: Container(
                    color: AppColors.neutral07.withOpacity(0.7),
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          if (state.secondaryUserType != UserType.user) ...[
                            4.toVerticalSizedBox,
                            CustomRangeSliders(
                              isTraveledMode: state.isTraveledMode,
                            ),
                          ],
                          if (state.getPostApiStatus.isLoading) ...[
                            Padding(
                              padding: EdgeInsets.symmetric(
                                vertical:
                                    state.secondaryUserType != UserType.user
                                        ? 10
                                        : 200.heightMultiplier,
                              ),
                              child: Center(
                                child: GradientCircularProgressIndicator(),
                              ),
                            ),
                          ] else if ((state.userPostModel?.isEmpty ==
                              true)) ...[
                            Padding(
                              padding: EdgeInsets.symmetric(
                                vertical:
                                    state.secondaryUserType != UserType.user
                                        ? 50
                                        : 200.heightMultiplier,
                                horizontal: 100.widthMultiplier,
                              ),
                              child: EmptyDataWidget(
                                title:
                                    "Be the first to post and get discovered by users around you. Your audience is waiting!",
                              ),
                            ),
                          ] else ...[
                            ...List.generate(
                              (state.userPostModel?.length ?? 0),
                              (index) => CommonPostWidget(
                                commonPostWidgetDetails:
                                    state.userPostModel?[index],
                                enableRouting: true,
                                isUpvoted: state.isPostUpvoted,
                                upVotedCount: state.postTotalUpvoted,
                                onUpvote: () {
                                  homeCubit.onLiked(
                                    index,
                                    state.userPostModel?[index].postId ?? '',
                                    !(state
                                            .userPostModel?[index]
                                            .isUserUpVoted ??
                                        false),
                                  );
                                  setState(() {});
                                  homeCubit.upVotedUserPost(
                                    state.userPostModel?[index].postId ?? '',
                                    !(state
                                            .userPostModel?[index]
                                            .isUserUpVoted ??
                                        false),
                                  );
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ],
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
  }) {
    return ListView.builder(
      itemBuilder: (context, index) {
        return GestureDetector(
          onTap: () {
            onPressed(index);
          },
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
                      ? (isDark ? AppColors.primary01 : AppColors.primary01)
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(8.radiusMultiplier),
              border: Border.all(
                color: isDark ? AppColors.neutral09 : AppColors.neutral05,
              ),
            ),
            child: Center(
              child: Text(
                tags[index],
                style: CustomTextStyle.body3R(
                  color:
                      selectedIndex == index
                          ? AppColors.neutral09
                          : AppColors.neutral04,
                ),
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        );
      },
      itemCount: tags.length,
      scrollDirection: Axis.horizontal,
    );
  }
}
