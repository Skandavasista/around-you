import 'package:around_you/constants/constants.dart';
import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/core/user_notifier/user_cubit.dart';
import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/pages/chat/domain/chat_cubit.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/home/domain/home_state.dart';
import 'package:around_you/pages/home/screen/custom_drawer.dart';
import 'package:around_you/pages/home/screen/widget/range_widget.dart';
import 'package:around_you/pages/home/screen/widget/animated_travel_button.dart';
import 'package:around_you/pages/home/screen/widget/travel_map.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/appbar/custom_app_bar.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/widgets/blogger/blogger_verification_dialogs.dart';
import 'package:around_you/shared/widgets/category_tags_row.dart';
import 'package:around_you/shared/widgets/home_category_selector.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/shared/widgets/dropdown/app_dropdown.dart';
import 'package:around_you/shared/widgets/empty_data_widget.dart';
import 'package:around_you/shared/widgets/organization/organization_get_verified_banner.dart';
import 'package:around_you/shared/widgets/organization/organization_verification_dialogs.dart';
import 'package:around_you/shared/widgets/loader/gradient_loader.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';

class HomeScreen extends StatefulWidget {
  final bool callApi;
  const HomeScreen({super.key, required this.callApi});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final ScrollController _scrollController = ScrollController();
  late TabController _tabController;
  List<String> tabList = [];
  late final HomeCubit homeCubit;
  late TutorialCoachMark tutorialCoachMark;

  GlobalKey fabKey = GlobalKey();
  @override
  void initState() {
    tabList = [
      LocaleKeys.popular.tr(),
      LocaleKeys.latest.tr(),
      LocaleKeys.trending.tr(),
    ];
    _tabController = TabController(
      length: tabList.length,
      vsync: this,
      initialIndex: 1,
    );

    homeCubit = context.read<HomeCubit>();
    homeCubit.loadNotifications();
    homeCubit.roleBasedAccess(isUserProfileNeedToCall: true);
    WidgetsBinding.instance.addObserver(this);

    context.read<ChatCubit>().currentUserId('');
    saveRoute();

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 200 &&
          homeCubit.state.hasMore &&
          homeCubit.state.getPostApiStatus != ApiStatus.loading) {
        homeCubit.roleBasedAccess(
          lodeMore: true,
          isUserProfileNeedToCall: false,
        );
      }
    });
    // WidgetsBinding.instance.addPostFrameCallback((_) => showTutorial());
    super.initState();
    if (widget.callApi) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final hc = context.read<HomeCubit>();
        if (hc.state.userType == UserType.organization) {
          hc.fetchOrgVerifiedStatus();
        }
      });
    }
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        homeCubit.onTabIndex(_tabController.index);
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    // App returning to foreground: refetch notifications so the bell/badge
    // is up to date without forcing the user to fully kill and reopen.
    if (state == AppLifecycleState.resumed) {
      if (!mounted) return;
      homeCubit.loadNotifications();
      if (homeCubit.state.isTraveledMode) {
        homeCubit.getTravelNotification();
      }
    }
  }

  void locationPermission() async {
    await Geolocator.requestPermission();
  }

  void saveRoute() async {
    context.read<UserCubit>().saveUserLastScreenRoutes(Routes.bottonNavigation);
  }

  void showTutorial() {
    tutorialCoachMark = TutorialCoachMark(
      targets: _createTargets(),
      colorShadow: Colors.black.withOpacity(0.8),
      textSkip: "SKIP",
      paddingFocus: 10,
      opacityShadow: 0.8,
    )..show(context: context);
  }

  List<TargetFocus> _createTargets() {
    return [
      TargetFocus(
        identify: "fab",
        keyTarget: fabKey,
        alignSkip: Alignment.topRight,
        contents: [
          TargetContent(
            align: ContentAlign.top,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Tap again switch to normal mode",
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    ];
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final type = ["Popular", "Latest", "Trending"];
    final isdark = context.isDarkMode;
    final screenBackgroundColor =
        isdark ? AppColors.neutral10 : AppColors.neutral08;
    return BlocListener<HomeCubit, HomeState>(
      listenWhen: (previous, current) => previous.tabIndex != current.tabIndex,
      listener: (context, state) {
        if (_tabController.index != state.tabIndex) {
          _tabController.animateTo(state.tabIndex);
        }
      },
      child: BlocBuilder<HomeCubit, HomeState>(
        buildWhen: (previous, current) => true,
        builder: (context, state) {
          if (state.getUserType.isLoading) {
            return Scaffold(
              backgroundColor: screenBackgroundColor,
              body: SafeArea(
                // Bottom inset only: keeps anything pinned to the bottom - a Continue
                // button, an input bar, a sign-in link - clear of the system navigation
                // bar. top is false because the top inset is already handled.
                top: false,
                child: const Center(child: GradientCircularProgressIndicator()),
              ),
            );
          }
          return Scaffold(
            backgroundColor: screenBackgroundColor,
            appBar: CustomAppBar(
              fromHome: true,
              showToolTip: true,
              showIcon: true,
              backgroundColor: state.isTraveledMode ? Color(0XFF005610) : null,
              isTraveledMode: state.isTraveledMode,
              userType: state.userType,
              unreadNotificationCount:
                  state.isTraveledMode
                      ? state.travelNotification.length
                      : state.unreadNotificationCount,
              // Always render the bell so users can open the notification
              // screen (which triggers a refetch). Previously hidden when the
              // travel list was empty, which made stale state appear "missing".
              traveModeHasNotification: true,
            ),
            drawer: CustomDrawer(),

            floatingActionButton:
                state.userType == UserType.user
                    ? Transform.translate(
                      // Nudge the travel-mode button slightly down and right.
                      offset: Offset(0.widthMultiplier, 24.heightMultiplier),
                      child: SizedBox(
                        key: fabKey,
                        child: AnimatedTravelModeButton(
                          isActive: state.isTraveledMode,
                          onPressed: () async {
                            locationPermission();
                            if (!state.isTraveledMode) {
                              TravelMapPopUp.show(
                                context: context,
                                latlang: LatLng(
                                  double.parse('12.9629'),
                                  double.parse('77.5775'),
                                ),
                                searchMessage: "Search Place",
                              );
                              // Only on the first switch-on of this
                              // login session; it used to reappear
                              // every time travel mode was turned on.
                              if (homeCubit.shouldShowTravelHint()) {
                                showTutorial();
                              }
                            }
                            homeCubit.onTraveledModeOn();
                          },
                        ),
                      ),
                    )
                    : SizedBox(),
            body: SafeArea(
              // Bottom inset only: keeps anything pinned to the bottom - a Continue
              // button, an input bar, a sign-in link - clear of the system navigation
              // bar. top is false because the top inset is already handled.
              top: false,
              child:
                  state.turnedOnTravelMode
                      ? Container(
                        decoration: BoxDecoration(
                          gradient:
                              state.turnedOnTravelMode
                                  ? AppGradients.blueGradient
                                  : LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      AppColors.secondary01,
                                      AppColors.secondary01,

                                      AppColors.neutral10,
                                    ],
                                  ),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              // Was Image.asset(ImagePath.travel) — a 231 KB
                              // GIF. The Lottie is 14 KB, animates smoothly and
                              // stays sharp at any size. Sized explicitly
                              // because the artboard is 512x512 and would
                              // otherwise take the full width of the splash.
                              ImageLoader.lottie(
                                ImagePath.travelLottie,
                                height: 220.heightMultiplier,
                                width: 220.widthMultiplier,
                                fit: BoxFit.contain,
                              ),
                              12.toVerticalSizedBox,
                              RichText(
                                text: TextSpan(
                                  text: LocaleKeys.around.tr(),
                                  style: CustomTextStyle.heading2B(
                                    color:
                                        isdark
                                            ? AppColors.neutral09
                                            : AppColors.neutral10,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: ' ${LocaleKeys.you.tr()}',
                                      style: CustomTextStyle.heading2B(
                                        color: AppColors.primary01,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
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
                          Container(
                            decoration: BoxDecoration(
                              gradient:
                                  state.isTraveledMode
                                      ? LinearGradient(
                                        colors: [
                                          const Color(
                                            0XFF005610,
                                          ), // first color
                                          const Color(
                                            0XFF0C0000,
                                          ), // second color
                                        ],
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                      )
                                      : isdark
                                      ? LinearGradient(
                                        colors: [
                                          screenBackgroundColor,
                                          screenBackgroundColor,
                                        ],
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                      )
                                      : null,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (state.userType != UserType.user) ...[
                                  Row(
                                    children: [
                                      Container(
                                        margin: EdgeInsets.only(
                                          left: 8.widthMultiplier,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Color(0xFF32A61A),
                                          borderRadius: BorderRadius.circular(
                                            16.radiusMultiplier,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            16.toHorizontalSizedBox,
                                            Text(
                                              "Sort By -",
                                              style: CustomTextStyle.body2B(
                                                color: AppColors.neutral01,
                                              ),
                                            ),
                                            8.toHorizontalSizedBox,
                                            SizedBox(
                                              width: 160.widthMultiplier,
                                              child: AppDropdown(
                                                icon: ImagePath.dropDown,
                                                titleTextStyle:
                                                    CustomTextStyle.body3M(
                                                      color:
                                                          AppColors.neutral02,
                                                    ),
                                                borderColor: Colors.transparent,
                                                fillColor: Colors.transparent,
                                                list: type,
                                                callback: (dynamic value) {
                                                  homeCubit.onTabIndex(
                                                    type.indexOf(value),
                                                  );
                                                },
                                                selectedValue:
                                                    type[state.tabIndex],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      8.toHorizontalSizedBox,
                                      Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 10.widthMultiplier,
                                          vertical: 8.heightMultiplier,
                                        ),
                                        // Both the fill and the label were
                                        // hardcoded to neutral09 (pure white).
                                        // In light mode that put white text on
                                        // a 15%-white chip over a light
                                        // background — invisible. Dark mode was
                                        // fine, so the colour has to follow the
                                        // theme. This row is org/blogger only,
                                        // and travel mode is user-only, so
                                        // there is no green header to contend
                                        // with here.
                                        decoration: BoxDecoration(
                                          color: (isdark
                                                  ? AppColors.neutral09
                                                  : AppColors.neutral01)
                                              .withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(
                                            12.radiusMultiplier,
                                          ),
                                        ),
                                        child: Text(
                                          state.totalPostsCountApiStatus ==
                                                  ApiStatus.loading
                                              ? 'Posts: ...'
                                              : 'Posts: ${state.totalPostsCount ?? 0}',
                                          style: CustomTextStyle.body3M(
                                            color:
                                                isdark
                                                    ? AppColors.neutral09
                                                    : AppColors.neutral01,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ] else ...[
                                  ColoredBox(
                                    color:
                                        state.isTraveledMode
                                            ? Colors.transparent
                                            : isdark
                                            ? Colors.black26
                                            : AppColors.neutral09,
                                    child: SizedBox(
                                      height: 38.heightMultiplier,
                                      child: TabBar(
                                        padding: EdgeInsets.zero,
                                        isScrollable: false,
                                        onTap: (value) {
                                          homeCubit.onTabIndex(value);
                                        },
                                        controller: _tabController,
                                        tabs: List.generate(tabList.length, (
                                          index,
                                        ) {
                                          return Tab(
                                            child: Text(tabList[index]),
                                          );
                                        }),
                                        splashFactory: InkSplash.splashFactory,
                                        unselectedLabelColor:
                                            state.isTraveledMode
                                                ? AppColors.neutral09
                                                : (isdark
                                                    ? AppColors.neutral06
                                                    : AppColors.neutral05),
                                        unselectedLabelStyle:
                                            CustomTextStyle.phuduBold()
                                                .copyWith(
                                                  fontWeight: FontWeight.w600,
                                                  fontSize: 11.textMultiplier,
                                                ),
                                        labelStyle: CustomTextStyle.phuduBold()
                                            .copyWith(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 12.textMultiplier,
                                            ),
                                        labelColor:
                                            state.isTraveledMode
                                                ? Color(0XFF05B125)
                                                : Color(0XFF32b526),
                                        indicatorColor:
                                            state.isTraveledMode
                                                ? AppColors.neutral09
                                                : Color(0XFF32b526),
                                        indicatorSize: TabBarIndicatorSize.tab,
                                        indicatorWeight: 1.5.widthMultiplier,
                                        dividerColor:
                                            state.isTraveledMode
                                                ? AppColors.neutral01
                                                : (isdark
                                                    ? AppColors.neutral02
                                                        .withValues(alpha: 0.7)
                                                    : AppColors.neutral06),
                                      ),
                                    ),
                                  ),
                                ],
                                2.toVerticalSizedBox,
                                if (widget.callApi &&
                                    state.userType == UserType.organization &&
                                    state.orgVerifiedApiStatus ==
                                        ApiStatus.success &&
                                    state.orgIsVerified == false) ...[
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 8.widthMultiplier,
                                    ),
                                    child: OrganizationGetVerifiedBanner(
                                      isDark: isdark,
                                      onVerifyNow: () {
                                        final profiles =
                                            state
                                                .organizationProfileModel
                                                ?.profile;
                                        final p =
                                            (profiles != null &&
                                                    profiles.isNotEmpty)
                                                ? profiles.first
                                                : null;
                                        OrganizationVerificationDialogs.showVerifiedBadgeRequestDialog(
                                          context,
                                          orgName: p?.organizationName ?? '',
                                          handle: p?.organizationHandle ?? '',
                                          email: p?.emailAddress ?? '',
                                        );
                                      },
                                    ),
                                  ),
                                  10.toVerticalSizedBox,
                                ],
                                // Blogger equivalent of the organization banner
                                // above, gated the same way: only once the status
                                // call has succeeded and come back false, so it
                                // cannot flash before the answer is known.
                                if (widget.callApi &&
                                    state.userType == UserType.blogger &&
                                    state.blogVerifiedApiStatus ==
                                        ApiStatus.success &&
                                    state.blogIsVerified == false) ...[
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 8.widthMultiplier,
                                    ),
                                    // Same card as organizations use; its copy
                                    // ("Get Verified" / "Boost your visibility in
                                    // Around You AI") applies unchanged.
                                    child: OrganizationGetVerifiedBanner(
                                      isDark: isdark,
                                      onVerifyNow: () {
                                        final b =
                                            state
                                                .bloggersProfileModel
                                                ?.profile
                                                .firstOrNull;
                                        BloggerVerificationDialogs.showVerifiedBadgeRequestDialog(
                                          context,
                                          bloggerName: b?.bloggerName ?? '',
                                          handle: b?.bloggerHandle ?? '',
                                          email: b?.bloggerMail ?? '',
                                        );
                                      },
                                    ),
                                  ),
                                  10.toVerticalSizedBox,
                                ],
                                if (state.userType !=
                                    UserType.organization) ...[
                                  Container(
                                    height: 112.heightMultiplier,
                                    decoration: BoxDecoration(
                                      color:
                                          state.isTraveledMode
                                              ? Colors.transparent
                                              : isdark
                                              ? Colors.black26
                                              : AppColors.neutral09,
                                      border: Border(
                                        bottom: BorderSide(
                                          color:
                                              isdark
                                                  ? AppColors.neutral02
                                                      .withValues(alpha: 0.5)
                                                  : AppColors.neutral07,
                                          width: 1.widthMultiplier,
                                        ),
                                        top: BorderSide(
                                          color:
                                              isdark
                                                  ? AppColors.neutral02
                                                      .withValues(alpha: 0.5)
                                                  : AppColors.neutral07,
                                          width: 1.widthMultiplier,
                                        ),
                                      ),
                                    ),
                                    child: HomeCategorySelector(
                                      isTraveledMode: state.isTraveledMode,
                                      tags: [
                                        if (state.secondaryUserType ==
                                                UserType.organization ||
                                            state.userType ==
                                                UserType.organization) ...[
                                          "All",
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
                                        ] else if (state.secondaryUserType ==
                                                UserType.blogger ||
                                            state.userType ==
                                                UserType.blogger) ...[
                                          "All",
                                          'Restaurant and Hotel',
                                          'Fast Food and Street Food',
                                          'Travel',
                                          'Fashion and Apparel',
                                          'Cafe and Parlours',
                                          'Resorts ',
                                          'Pub',
                                        ] else if (state.secondaryUserType ==
                                            UserType.user) ...[
                                          "All",
                                          'Regular',
                                          'Emergency',
                                          'Lost and Found',
                                          'Rental',
                                          'Drop A Memory',
                                          "Local Events",
                                        ],
                                      ],
                                      // ⚠️ Keep this priority order IDENTICAL to
                                      // the `tags` (labels) selection above
                                      // (organization → blogger → user).
                                      // If they diverge, the labels and images
                                      // lists have different lengths and the
                                      // extra chips fall back to icons (e.g. an
                                      // org account showed a car icon for
                                      // "Automotive").
                                      tagImageAssets:
                                          (state.secondaryUserType ==
                                                      UserType.organization ||
                                                  state.userType ==
                                                      UserType.organization)
                                              ? _organizationCategoryTagImages
                                              : (state.secondaryUserType ==
                                                      UserType.blogger ||
                                                  state.userType ==
                                                      UserType.blogger)
                                              ? _bloggerCategoryTagImages
                                              : state.secondaryUserType ==
                                                  UserType.user
                                              ? _userCategoryTagImages
                                              : null,
                                      isDark:
                                          state.isTraveledMode ? true : isdark,
                                      selectedIndex: state.categoryIndex,
                                      onPressed: (int index) {
                                        homeCubit.onCategoryChanged(index);
                                      },
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),

                          Expanded(
                            child: Container(
                              decoration: BoxDecoration(
                                color:
                                    isdark
                                        ? screenBackgroundColor
                                        : AppColors.neutral07.withOpacity(0.7),
                              ),
                              child: SingleChildScrollView(
                                controller: _scrollController,
                                child: Column(
                                  children: [
                                    if (state.secondaryUserType !=
                                            UserType.user &&
                                        state.userType == UserType.user) ...[
                                      2.toVerticalSizedBox,
                                      CustomRangeSliders(
                                        isTraveledMode: state.isTraveledMode,
                                      ),
                                      2.toVerticalSizedBox,
                                    ],
                                    if (state.getPostApiStatus.isLoading ||
                                        state.getPostApiStatus ==
                                            ApiStatus.int) ...[
                                      Padding(
                                        padding: EdgeInsets.symmetric(
                                          vertical:
                                              state.secondaryUserType !=
                                                      UserType.user
                                                  ? 10
                                                  : 200.heightMultiplier,
                                        ),
                                        child: Center(
                                          child:
                                              GradientCircularProgressIndicator(),
                                        ),
                                      ),
                                    ] else if (state
                                            .suggestionPostsModel
                                            ?.isNotEmpty ==
                                        true) ...[
                                      GestureDetector(
                                        onTap: () {
                                          homeCubit.onTraveledModeOn();
                                        },
                                        child: Container(
                                          margin: EdgeInsets.symmetric(
                                            vertical: 10.heightMultiplier,

                                            horizontal: 20.widthMultiplier,
                                          ),
                                          padding: EdgeInsets.symmetric(
                                            vertical: 10.heightMultiplier,
                                            horizontal: 20.widthMultiplier,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.neutral01,
                                            borderRadius: BorderRadius.circular(
                                              8.radiusMultiplier,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: AppColors.neutral01
                                                    .withOpacity(0.1),
                                                blurRadius: 10.radiusMultiplier,
                                                offset: Offset(
                                                  0,
                                                  2.heightMultiplier,
                                                ),
                                              ),
                                            ],
                                          ),
                                          child: Column(
                                            children: [
                                              Text(
                                                state
                                                        .suggestionPostsModel
                                                        ?.firstOrNull
                                                        ?.placeName ??
                                                    '-',
                                                style: CustomTextStyle.body2B(
                                                  color: AppColors.neutral09,
                                                ),
                                              ),
                                              12.toVerticalSizedBox,
                                              Row(
                                                children: [
                                                  ImageLoader.assetSvg(
                                                    ImagePath.location,
                                                  ),
                                                  8.toHorizontalSizedBox,
                                                  Text(
                                                    "No Post Found at the current location",
                                                    style:
                                                        CustomTextStyle.body3R(
                                                          color:
                                                              AppColors
                                                                  .neutral09,
                                                        ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ] else if ((state.userPostModel?.isEmpty ==
                                            true ||
                                        state.userPostModel == null)) ...[
                                      Padding(
                                        padding: EdgeInsets.symmetric(
                                          vertical:
                                              state.secondaryUserType !=
                                                      UserType.user
                                                  ? 50
                                                  : 100.heightMultiplier,
                                        ),
                                        child: EmptyDataWidget(
                                          title:
                                              (state.userType ==
                                                          UserType
                                                              .organization ||
                                                      state.userType ==
                                                          UserType.blogger)
                                                  ? "Be the first to post and get discovered by users around you. Your audience is waiting!"
                                                  : state.secondaryUserType ==
                                                      UserType.user
                                                  ? '''Sorry, no posts found here yet. Please be the first to share something!Location suggestions are coming soon. Meanwhile, explore posts from different areas in Bengaluru, Mysuru, and other cities using Travel Mode.'''
                                                  : '''Sorry, no posts found here yet. Location suggestions are coming soon. Meanwhile, explore posts from different areas in Bengaluru, Mysuru, and other cities using Travel Mode.''',
                                        ),
                                      ),
                                    ] else ...[
                                      ListView.builder(
                                        shrinkWrap: true,
                                        physics: NeverScrollableScrollPhysics(),

                                        itemCount:
                                            (state.userPostModel?.length ?? 0) +
                                            (state.hasMore ? 1 : 0),

                                        itemBuilder: (context, index) {
                                          if (index <
                                              (state.userPostModel?.length ??
                                                  0)) {
                                            return CommonPostWidget(
                                              // Keyed by post id so Flutter
                                              // matches rows by identity rather
                                              // than position. Without this,
                                              // deleting a post left the row
                                              // below it reusing the deleted
                                              // row's State — its carousel and
                                              // video controllers — so the video
                                              // underneath appeared to vanish
                                              // until a refresh rebuilt it.
                                              key: ValueKey(
                                                state
                                                    .userPostModel?[index]
                                                    .postId,
                                              ),
                                              commonPostWidgetDetails:
                                                  state.userPostModel?[index],
                                              enableRouting: true,
                                              isTraveledMode:
                                                  state.isTraveledMode,
                                              isUpvoted: state.isPostUpvoted,
                                              upVotedCount:
                                                  state.postTotalUpvoted,
                                              onUpvote: () {
                                                homeCubit.onLiked(
                                                  index,
                                                  state
                                                          .userPostModel?[index]
                                                          .postId ??
                                                      '',
                                                  !(state
                                                          .userPostModel?[index]
                                                          .isUserUpVoted ??
                                                      false),
                                                );
                                                setState(() {});
                                                if (state.secondaryUserType ==
                                                        UserType.user &&
                                                    state.userType ==
                                                        UserType.user) {
                                                  homeCubit.upVotedUserPost(
                                                    state
                                                            .userPostModel?[index]
                                                            .postId ??
                                                        '',
                                                    !(state
                                                            .userPostModel?[index]
                                                            .isUserUpVoted ??
                                                        false),
                                                  );
                                                }
                                                if (state.secondaryUserType ==
                                                        UserType.organization &&
                                                    state.userType ==
                                                        UserType.user) {
                                                  homeCubit.upVotedUserOrgsPost(
                                                    state
                                                            .userPostModel?[index]
                                                            .postId ??
                                                        '',
                                                    !(state
                                                            .userPostModel?[index]
                                                            .isUserUpVoted ??
                                                        false),
                                                  );
                                                }
                                                if (state.secondaryUserType ==
                                                        UserType.blogger &&
                                                    state.userType ==
                                                        UserType.user) {
                                                  homeCubit.upVotedUserBlogsPost(
                                                    state
                                                            .userPostModel?[index]
                                                            .postId ??
                                                        '',
                                                    !(state
                                                            .userPostModel?[index]
                                                            .isUserUpVoted ??
                                                        false),
                                                  );
                                                }
                                                if (state.userType ==
                                                    UserType.organization) {
                                                  homeCubit.upVotedOrgsPost(
                                                    state
                                                            .userPostModel?[index]
                                                            .postId ??
                                                        '',
                                                    !(state
                                                            .userPostModel?[index]
                                                            .isUserUpVoted ??
                                                        false),
                                                  );
                                                }
                                                if (state.userType ==
                                                    UserType.blogger) {
                                                  homeCubit.upVotedBlogsPost(
                                                    state
                                                            .userPostModel?[index]
                                                            .postId ??
                                                        '',
                                                    !(state
                                                            .userPostModel?[index]
                                                            .isUserUpVoted ??
                                                        false),
                                                  );
                                                }
                                              },
                                              onFollow: () {
                                                context
                                                    .read<HomeCubit>()
                                                    .followUser(
                                                      bloggerId:
                                                          state
                                                              .userPostModel?[index]
                                                              .userId ??
                                                          '',
                                                      isFollow: true,
                                                      index: index,
                                                      fromPostByIdScreen: false,
                                                    );
                                                setState(() {});
                                              },
                                              onUnFollow: () {
                                                context
                                                    .read<HomeCubit>()
                                                    .followUser(
                                                      bloggerId:
                                                          state
                                                              .userPostModel?[index]
                                                              .userId ??
                                                          '',
                                                      isFollow: false,
                                                      index: index,
                                                      fromPostByIdScreen: false,
                                                    );
                                                setState(() {});
                                              },
                                              onBlock: () {
                                                context
                                                    .read<HomeCubit>()
                                                    .onBlockUser(
                                                      bloggerId:
                                                          state
                                                              .userPostModel?[index]
                                                              .userId ??
                                                          '',

                                                      index: index,
                                                    );
                                                setState(() {});
                                              },
                                              onSave: () {
                                                context
                                                    .read<HomeCubit>()
                                                    .onSaveUserPost(
                                                      postId:
                                                          state
                                                              .userPostModel?[index]
                                                              .postId ??
                                                          '',
                                                      postType:
                                                          '${state.userPostModel?[index].postType ?? 0}',
                                                      index: index,
                                                    );
                                                setState(() {});
                                              },
                                              onUnsave: () {
                                                context
                                                    .read<HomeCubit>()
                                                    .onUnsaveUserPost(
                                                      postId:
                                                          state
                                                              .userPostModel?[index]
                                                              .postId ??
                                                          '',

                                                      index: index,
                                                    );
                                                setState(() {});
                                              },
                                              deletePost: () {
                                                context
                                                    .read<HomeCubit>()
                                                    .deletePost(
                                                      postId:
                                                          state
                                                              .userPostModel?[index]
                                                              .postId ??
                                                          '',
                                                    );
                                                setState(() {});
                                              },
                                            );
                                          } else {
                                            return const Padding(
                                              padding: EdgeInsets.all(16),
                                              child: Center(
                                                child:
                                                    GradientCircularProgressIndicator(),
                                              ),
                                            );
                                          }
                                        },
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
            ),
          );
        },
      ),
    );
  }

  /// Same order as user category labels: All → … Local Events.
  /// "All" uses [ImagePath.nearBy]; [ImagePath.shopingEvents] is used for Regular.
  static const List<String> _userCategoryTagImages = [
    ImagePath.nearBy,
    ImagePath.regular,
    ImagePath.emergency,
    ImagePath.lostAndFound,
    ImagePath.rentals,
    ImagePath.dropAMemory,
    ImagePath.localEvent,
  ];

  /// Same order as blogger category labels: All → … Pub.
  static const List<String> _bloggerCategoryTagImages = [
    ImagePath.nearBy,
    ImagePath.restaurantAndHotel,
    ImagePath.fastFoodAndStreetFood,
    ImagePath.bloggerTravel,
    ImagePath.fashionAndApparel,
    ImagePath.cafeAndParlours,
    ImagePath.resorts,
    ImagePath.pub,
  ];

  /// Same order as organization category labels: All → … Others.
  static const List<String> _organizationCategoryTagImages = [
    ImagePath.nearBy,
    ImagePath.orgShoppingAndLifestyle,
    ImagePath.orgFoodAndBeverage,
    ImagePath.orgHealthAndBeauty,
    ImagePath.orgHomeAndLiving,
    ImagePath.orgEducationAndTraining,
    ImagePath.orgRealEstateAndPg,
    ImagePath.orgAutomotive,
    ImagePath.orgTechnologyAndIt,
    ImagePath.orgTravelAndTourism,
    ImagePath.orgSportsAndOutdoor,
    ImagePath.orgArtsAndEntertainment,
    ImagePath.orgPetCareAndAnimalCare,
    ImagePath.orgNonProfitAndCommunity,
    ImagePath.orgEventsAndExhibitions,
    ImagePath.orgFitnessAndRecreation,
    ImagePath.orgOthers,
  ];

  Widget tags({
    required List<String> tags,
    required bool isDark,
    required int selectedIndex,
    required Function(int) onPressed,
    required bool isTraveledMode,
    List<String>? tagImageAssets,
  }) {
    return CategoryTagsRow(
      tags: tags,
      isDark: isDark,
      selectedIndex: selectedIndex,
      onPressed: onPressed,
      isTraveledMode: isTraveledMode,
      tagImageAssets: tagImageAssets,
    );
  }
}
