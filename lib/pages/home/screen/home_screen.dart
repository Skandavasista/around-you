import 'package:firebase_auth/firebase_auth.dart';
import 'package:around_you/pages/home/screen/widget/organization_dashboard_header.dart';
import 'package:around_you/pages/home/screen/widget/nearby_creators_sheet.dart';
import 'package:around_you/constants/constants.dart';
import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/core/user_notifier/user_cubit.dart';
import 'package:around_you/gen/translation/locale_keys.g.dart';
import 'package:around_you/pages/chat/domain/chat_cubit.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/home/domain/home_state.dart';
import 'package:around_you/pages/home/screen/custom_drawer.dart';
import 'package:around_you/pages/home/screen/widget/animated_travel_button.dart';
import 'package:around_you/pages/home/screen/widget/travel_map.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/shared/appbar/custom_app_bar.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/widgets/blogger/blogger_verification_dialogs.dart';
import 'package:around_you/shared/widgets/category_tags_row.dart';
import 'package:around_you/shared/widgets/home_category_selector.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/shared/widgets/dropdown/app_dropdown.dart';
import 'package:around_you/shared/widgets/organization/organization_get_verified_banner.dart';
import 'package:around_you/shared/widgets/organization/organization_verification_dialogs.dart';
import 'package:around_you/shared/widgets/loader/gradient_loader.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:around_you/utils/storage_utils.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:tutorial_coach_mark/tutorial_coach_mark.dart';

class HomeScreen extends StatefulWidget {
  final bool callApi;
  const HomeScreen({super.key, required this.callApi});

  @override
  HomeScreenState createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  // User login: one category catalogue across user and organization feeds.
  // The UI index is separate from the backend category index.
  int _userCategoryIndex = 0;

  static const List<String> _allUserCategories = [
    'All',
    'Regular',
    'Shopping and Lifestyle',
    'Property and Rentals',
    'Events and Activities',
    'Emergency',
    'Lost and Found',
    'Memories',
    'Food and Beverage',
    'Health and Beauty',
    'Home and Living',
    'Education and Training',
    'Automotive',
    'Technology and IT',
    'Travel and Tourism',
    'Sports and Outdoors',
    'Arts and Entertainment',
    'Pet Care and Animal Care',
    'Non-Profit and Community',
    'Fitness and Recreation',
    'Others',
    'Jobs (Coming soon)',
  ];

  // Preserve the backend's original IDs. Organization categories are indexed
  // according to the existing organization list in HomeScreen.
  void _onUserCategoryPressed(int index) {
    if (index < 0 || index >= _allUserCategories.length) return;
    if (index == _allUserCategories.length - 1) return; // Jobs not live yet.

    final UserType targetRole;
    final int backendIndex;
    switch (index) {
      case 0: targetRole = UserType.user; backendIndex = 0; break;
      case 1: targetRole = UserType.user; backendIndex = 1; break;
      case 2: targetRole = UserType.organization; backendIndex = 1; break;
      case 3: targetRole = UserType.organization; backendIndex = 6; break;
      case 4: targetRole = UserType.organization; backendIndex = 14; break;
      case 5: targetRole = UserType.user; backendIndex = 2; break;
      case 6: targetRole = UserType.user; backendIndex = 3; break;
      case 7: targetRole = UserType.user; backendIndex = 5; break;
      case 8: targetRole = UserType.organization; backendIndex = 2; break;
      case 9: targetRole = UserType.organization; backendIndex = 3; break;
      case 10: targetRole = UserType.organization; backendIndex = 4; break;
      case 11: targetRole = UserType.organization; backendIndex = 5; break;
      case 12: targetRole = UserType.organization; backendIndex = 7; break;
      case 13: targetRole = UserType.organization; backendIndex = 8; break;
      case 14: targetRole = UserType.organization; backendIndex = 9; break;
      case 15: targetRole = UserType.organization; backendIndex = 10; break;
      case 16: targetRole = UserType.organization; backendIndex = 11; break;
      case 17: targetRole = UserType.organization; backendIndex = 12; break;
      case 18: targetRole = UserType.organization; backendIndex = 13; break;
      case 19: targetRole = UserType.organization; backendIndex = 15; break;
      case 20: targetRole = UserType.organization; backendIndex = 16; break;
      default: return;
    }
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    setState(() {
      _userCategoryIndex = index;
      _rangeApplied = false;
      _regularWithin10Km = false;
    });
    if (homeCubit.state.secondaryUserType != targetRole) {
      homeCubit.onChangeSecondaryUserType(
        userType: targetRole,
        isUserProfileNeedToCall: false,
        fetchFeed: false,
      );
    }
    homeCubit.onCategoryChanged(backendIndex);
  }

  String? _rankChip;
  int _rankChipRequest = 0;

  Future<void> _loadRankChip() async {
    final request = ++_rankChipRequest;
    if (homeCubit.state.userType != UserType.user) {
      if (mounted && _rankChip != null) setState(() => _rankChip = null);
      return;
    }
    try {
      final chip = await homeCubit.homeRespository.getRankChipV2();
      if (!mounted || request != _rankChipRequest ||
          homeCubit.state.userType != UserType.user) return;
      setState(() => _rankChip = chip);
    } catch (_) {
      if (mounted && request == _rankChipRequest) {
        setState(() => _rankChip = null);
      }
    }
  }

  Future<void> _openCreatorRankings() async {
    await AppRoutes.appRouter.push(Routes.leaderBoard);
    if (mounted) await _loadRankChip();
  }

  final ScrollController _scrollController = ScrollController();
  final ValueNotifier<bool> _showBackToTop = ValueNotifier(false);

  void scrollToTop() => _backToTop();

  /// Refresh organization verification and dashboard metrics on Home taps.
  Future<void> refreshOrganizationHomeStatus() async {
    if (!mounted || !widget.callApi ||
        homeCubit.state.userType != UserType.organization) return;
    await Future.wait<void>([
      homeCubit.fetchOrgVerifiedStatus(),
      if (_organizationDashboardKey.currentState != null)
        _organizationDashboardKey.currentState!.refresh(),
    ]);
  }

  void _backToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(0, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
  }
  late TabController _tabController;
  List<String> tabList = [];
  late final HomeCubit homeCubit;
  final _organizationDashboardKey = GlobalKey<OrganizationDashboardHeaderState>();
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
    _loadRankChip();
    homeCubit.roleBasedAccess(isUserProfileNeedToCall: true);
    WidgetsBinding.instance.addObserver(this);

    context.read<ChatCubit>().currentUserId('');
    saveRoute();

    _scrollController.addListener(() {
      if (!_scrollController.hasClients) return;
      final deep = _scrollController.offset > 800;
      if (_showBackToTop.value != deep) _showBackToTop.value = deep;
      if (_scrollController.position.pixels > 0 &&
          !_scrollController.position.outOfRange &&
          _scrollController.position.pixels >=
              _scrollController.position.maxScrollExtent - 200 &&
          homeCubit.state.hasMore &&
          !homeCubit.state.isLoadingMore &&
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
      if (homeCubit.state.userType == UserType.organization) {
        refreshOrganizationHomeStatus();
      }
      _loadRankChip();
      if (homeCubit.state.isTraveledMode) {
        homeCubit.getTravelNotification();
      }
    }
  }

  bool _travelDialogOpen = false;

  Future<void> _toggleTravelMode() async {
    if (_travelDialogOpen) return;
    _travelDialogOpen = true;
    try {
      if (homeCubit.state.isTraveledMode) {
        await homeCubit.onTraveledModeOn();
        return;
      }
      if (!mounted) return;
      final pin = await TravelMapPopUp.show(
        context: context,
        latlang: const LatLng(12.9629, 77.5775),
        searchMessage: 'Search Place',
      );
      if (!mounted || pin == null) return;
      await homeCubit.onTraveledModeOn(destination: pin);
      if (mounted && homeCubit.state.isTraveledMode &&
          homeCubit.shouldShowTravelHint()) {
        showTutorial();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to switch Travel Mode. Please try again.')),
        );
      }
    } finally {
      _travelDialogOpen = false;
    }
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
    _showBackToTop.dispose();
    _scrollController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _showNearbyCreatorsInfo() {
    final state = homeCubit.state;
    final pin = state.isTraveledMode ? state.travelModeLatLong : null;
    if (state.isTraveledMode && pin == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select a travel destination first.')),
      );
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => NearbyCreatorsSheet(
        repository: homeCubit.homeRespository,
        travelPin: pin,
      ),
    );
  }

  String _feedSectionTitle(HomeState state) {
    if (state.userType == UserType.user && _userCategoryIndex > 0 && _userCategoryIndex < _allUserCategories.length) {
      return '${_allUserCategories[_userCategoryIndex].toUpperCase()} NEAR YOU';
    }
    if (state.categoryIndex == 0) return 'RECOMMENDED AROUND YOU';
    final List<String> categories;
    if (state.secondaryUserType == UserType.organization) {
      categories = const [
        'All',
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
      ];
    } else if (state.secondaryUserType == UserType.blogger) {
      categories = const [
        'All',
        'Restaurant and Hotel',
        'Fast Food and Street Food',
        'Travel',
        'Fashion and Apparel',
        'Cafe and Parlours',
        'Resorts',
        'Pub',
      ];
    } else {
      categories = const [
        'All',
        'Regular',
        'Emergency',
        'Lost and Found',
        'Rental',
        'Drop A Memory',
        'Local Events',
      ];
    }
    final index = state.categoryIndex;
    if (index < 0 || index >= categories.length) return 'POSTS NEAR YOU';
    return '${categories[index].toUpperCase()} NEAR YOU';
  }

  bool _rangeApplied = false;

  void _clearAppliedFilters({bool secondaryOnly = false}) {
    final selected = _userCategoryIndex;
    final current = homeCubit.state;
    setState(() {
      if (!secondaryOnly) {
        _rangeApplied = false;
        _regularWithin10Km = false;
      }
    });
    if (!secondaryOnly && const [5, 6, 7].contains(selected)) {
      homeCubit.setV2NearbyFilter(false);
    }
    if (selected != 0 && !const [1, 5, 6, 7, 21].contains(selected)) {
      homeCubit.applyCategoryFilters(
        distance: secondaryOnly ? current.distanceRange : 20,
        date: '',
        propertyStatus: 0,
        rangeApplied: secondaryOnly,
        foodPlaceTypeIndex: secondaryOnly ? current.foodPlaceTypeIndex : 0,
      );
    }
  }

  Widget _appliedFilterChip(String label, VoidCallback remove, IconData icon) {
    final dark = context.isDarkMode;
    final green = dark ? const Color(0xFF32B526) : const Color(0xFF005610);
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF10290C) : const Color(0xFFE8F5E9),
        border: Border.all(color: green),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: green),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(color: green, fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(width: 10),
        InkWell(onTap: remove, child: Padding(padding: EdgeInsets.all(3), child: Icon(Icons.close, size: 14, color: green))),
      ]),
    );
  }

  Widget _appliedFilters(HomeState state) {
    final selected = _userCategoryIndex;
    final simple = const [5, 6, 7].contains(selected);
    final rental = selected == 3;
    final date = DateTime.tryParse(state.selectedDateRange ?? '');
    final status = state.propertyStatusIndex;
    final hasRange = simple ? _regularWithin10Km : _rangeApplied;
    if (!hasRange) return const SizedBox.shrink();
    final distance = simple ? 10 : state.distanceRange;
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [const SizedBox(width: 8), Row(mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _appliedFilterChip('Within $distance km', () => _clearAppliedFilters(), Icons.location_on_outlined),
        if (!simple && selected != 0 && !rental && date != null) ...[
          const SizedBox(width: 8),
          _appliedFilterChip('${date.day} ${months[date.month - 1]}', () => _clearAppliedFilters(secondaryOnly: true), Icons.calendar_today_outlined),
        ],
        if (selected == 8 && state.foodPlaceTypeIndex > 0 && state.foodPlaceTypeIndex <= 3) ...[
          const SizedBox(width: 8),
          _appliedFilterChip(const ['', 'Street Food', 'Cafés & Desserts', 'Restaurants & Pubs'][state.foodPlaceTypeIndex], () => homeCubit.applyCategoryFilters(distance: state.distanceRange, date: state.selectedDateRange ?? '', propertyStatus: 0, foodPlaceTypeIndex: 0, rangeApplied: true), Icons.restaurant_outlined),
        ],
        if (rental && status > 0 && status < 4) ...[
          const SizedBox(width: 8),
          _appliedFilterChip(const ['All', 'Available', 'Rented', 'Sold'][status], () => _clearAppliedFilters(secondaryOnly: true), Icons.check),
        ],
        SizedBox(
          height: 48,
          child: TextButton(
            onPressed: () => _clearAppliedFilters(),
            child: const Text('Clear', style: TextStyle(color: Color(0xFF32B526), fontSize: 11)),
          ),
        ),
      ],
    )],);
  }

  bool _regularWithin10Km = false;
  Future<void> _showCategoryFilters() async {
    final current = homeCubit.state;
    final selected = _userCategoryIndex;
    if (current.userType != UserType.user || selected == 0 || selected == 1 || selected == 21) return;
    final isSimpleFeed = const [5, 6, 7].contains(selected);
    final isRental = selected == 3;
    final isFood = selected == 8;
    final isEducation = selected == 11;
    final isOffers = selected != 0 && !isSimpleFeed && !isRental;
    bool draftWithin10Km = _regularWithin10Km;
    int draftDistance = isFood && !_rangeApplied
        ? 15 : current.distanceRange.clamp(1, 20).toInt();
    DateTime? draftDate = DateTime.tryParse(current.selectedDateRange ?? '');
    int draftPropertyStatus = current.propertyStatusIndex;
    // Opening the Food filter presents a valid draft distance immediately.
    // The feed remains unfiltered until Show posts is pressed.
    int draftFoodPlace = isFood && _rangeApplied ? current.foodPlaceTypeIndex : 0;
    const green = Color(0xFF32B526);
    final dark = context.isDarkMode;
    final panel = dark ? const Color(0xFF1D1D1D) : const Color(0xFFF5F5F5);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: dark ? const Color(0xFF121212) : Colors.white,
      barrierColor: Colors.black54,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder:
          (sheetContext) => StatefulBuilder(
            builder:
                (sheetContext, updateSheet) => SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 32,
                            height: 4,
                            decoration: BoxDecoration(
                              color: (dark ? Colors.white24 : Colors.black26),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Filters',
                                style: TextStyle(
                                  color: (dark ? Colors.white : Colors.black87),
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed:
                                  () => updateSheet(() {
                                    draftWithin10Km = false;
                                    draftDistance = 15;
                                    draftDate = null;
                                    draftPropertyStatus = 0;
                                    draftFoodPlace = 0;
                                  }),
                              child: Text(
                                'Reset',
                                style: TextStyle(color: green),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (isSimpleFeed) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: panel,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Show only within 10 km',
                                        style: TextStyle(
                                          color: (dark ? Colors.white : Colors.black87),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        'Hide posts from farther away',
                                        style: TextStyle(
                                          color: (dark ? Colors.white60 : Colors.black54),
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch.adaptive(
                                  value: draftWithin10Km,
                                  activeTrackColor: green,
                                  onChanged:
                                      (value) => updateSheet(
                                        () => draftWithin10Km = value,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Turn this on to see only posts within 10 km. Leave it off to see nearby posts first, then posts from farther away.',
                            style: TextStyle(
                              color: (dark ? Colors.white70 : Colors.black54),
                              fontSize: 10,
                              height: 1.35,
                            ),
                          ),
                        ] else ...[
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: panel,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Range',
                                            style: TextStyle(
                                              color: (dark ? Colors.white : Colors.black87),
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: (dark ? const Color(0xFF163A16) : const Color(0xFFE8F5E9)),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${draftDistance}km',
                                        style: TextStyle(
                                          color: green,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  'Only show posts within $draftDistance km',
                                  style: TextStyle(
                                    color: (dark ? Colors.white : Colors.black87),
                                    fontSize: 11,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Distance in kilometres',
                                  style: TextStyle(
                                    color: (dark ? Colors.white60 : Colors.black54),
                                    fontSize: 10,
                                  ),
                                ),
                                SliderTheme(
                                  data: SliderTheme.of(sheetContext).copyWith(
                                    activeTrackColor: green,
                                    inactiveTrackColor: (dark ? Colors.white30 : Colors.black26),
                                    thumbColor: green,
                                    overlayColor: green.withValues(alpha: 0.15),
                                    trackHeight: 4,
                                  ),
                                  child: Slider(
                                    min: 1,
                                    max: 20,
                                    divisions: 19,
                                    value: draftDistance.toDouble(),
                                    onChanged:
                                        (value) => updateSheet(
                                          () => draftDistance = value.round(),
                                        ),
                                  ),
                                ),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '1',
                                      style: TextStyle(
                                        color: (dark ? Colors.white70 : Colors.black54),
                                        fontSize: 10,
                                      ),
                                    ),
                                    Text(
                                      '5',
                                      style: TextStyle(
                                        color: (dark ? Colors.white70 : Colors.black54),
                                        fontSize: 10,
                                      ),
                                    ),
                                    Text(
                                      '10',
                                      style: TextStyle(
                                        color: (dark ? Colors.white70 : Colors.black54),
                                        fontSize: 10,
                                      ),
                                    ),
                                    Text(
                                      '15',
                                      style: TextStyle(
                                        color: (dark ? Colors.white70 : Colors.black54),
                                        fontSize: 10,
                                      ),
                                    ),
                                    Text(
                                      '20',
                                      style: TextStyle(
                                        color: (dark ? Colors.white70 : Colors.black54),
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (isFood) ...[
                            Text('Place Type', style: TextStyle(color: dark ? Colors.white : Colors.black87, fontSize: 14, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text('Choose one place type to filter the feed', style: TextStyle(color: dark ? Colors.white60 : Colors.black54, fontSize: 11)),
                            const SizedBox(height: 8),
                            ...List.generate(3, (i) {
                              const labels = ['Street Food & Quick Bites', 'Cafés & Dessert Parlours', 'Restaurants, Hotels & Pubs'];
                              const descriptions = ['Food carts, street food, fast food & takeaway', 'Cafés, coffee shops, bakeries, ice cream & desserts', 'Restaurants, hotels, pubs, breweries & bars'];
                              const icons = [Icons.local_shipping_outlined, Icons.local_cafe_outlined, Icons.restaurant_outlined];
                              final active = draftFoodPlace == i + 1;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Material(
                                  color: active ? (dark ? const Color(0xFF18331A) : const Color(0xFFE8F5E9)) : panel,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: BorderSide(color: active ? green : (dark ? Colors.white24 : Colors.black12))),
                                  child: ListTile(
                                    dense: true,
                                    leading: Icon(icons[i], color: active ? green : (dark ? Colors.white60 : Colors.black54)),
                                    title: Text(labels[i], style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: dark ? Colors.white : Colors.black87)),
                                    subtitle: Text(descriptions[i], style: TextStyle(fontSize: 10, color: dark ? Colors.white60 : Colors.black54)),
                                    trailing: Icon(active ? Icons.radio_button_checked : Icons.radio_button_unchecked, color: active ? green : Colors.grey, size: 18),
                                    onTap: () => updateSheet(() => draftFoodPlace = active ? 0 : i + 1),
                                  ),
                                ),
                              );
                            }),
                            const SizedBox(height: 8),
                          ],
                          if (isEducation) ...[
                            Opacity(
                              opacity: 0.55,
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Row(children: [
                                  Text('Class / Level', style: TextStyle(color: dark ? Colors.white : Colors.black87, fontSize: 14, fontWeight: FontWeight.w700)),
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(12)),
                                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                                      Icon(Icons.lock_outline, size: 11, color: dark ? Colors.white70 : Colors.black54),
                                      const SizedBox(width: 4),
                                      Text('Coming soon', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: dark ? Colors.white70 : Colors.black54)),
                                    ]),
                                  ),
                                ]),
                                const SizedBox(height: 4),
                                Text('Match papers, tuition and events to a class', style: TextStyle(fontSize: 11, color: dark ? Colors.white60 : Colors.black54)),
                                const SizedBox(height: 8),
                                const Wrap(spacing: 8, children: [
                                  OutlinedButton(onPressed: null, child: Text('10th (SSLC)')),
                                  OutlinedButton(onPressed: null, child: Text('2nd PUC')),
                                ]),
                              ]),
                            ),
                            const SizedBox(height: 8),
                          ],
                          if (isOffers) Material(
                            color: panel,
                            borderRadius: BorderRadius.circular(12),
                            child: ListTile(
                              dense: true,
                              leading: Icon(
                                Icons.calendar_month_outlined,
                                color: green,
                                size: 19,
                              ),
                              title: Text(
                                isFood ? 'Offers and Events' : 'Offers/events timeline',
                                style: TextStyle(
                                  color: (dark ? Colors.white : Colors.black87),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle:
                                  draftDate == null
                                      ? null
                                      : Text(
                                        '${draftDate!.day}/${draftDate!.month}/${draftDate!.year}',
                                        style: TextStyle(
                                          color: (dark ? Colors.white60 : Colors.black54),
                                          fontSize: 11,
                                        ),
                                      ),
                              trailing: Icon(
                                Icons.chevron_right,
                                color: (dark ? Colors.white60 : Colors.black54),
                              ),
                              onTap: () async {
                                final picked = await showDatePicker(
                                  context: sheetContext,
                                  initialDate: draftDate ?? DateTime.now(),
                                  firstDate: DateTime(2020),
                                  lastDate: DateTime(2100),
                                  helpText: 'Offers/events timeline',
                                  cancelText: 'Cancel',
                                  confirmText: 'Done',
                                  builder:
                                      (context, child) => Theme(
                                        data: Theme.of(context).copyWith(
                                          colorScheme: Theme.of(context).colorScheme.copyWith(
                                            primary: dark ? green : const Color(0xFF005610),
                                            onPrimary: dark ? Colors.black : Colors.white,
                                          ),
                                        ),
                                        child: child!,
                                      ),
                                );
                                if (picked != null)
                                  updateSheet(() => draftDate = picked);
                              },
                            ),
                          ),
                          if (isRental) ...[
                            const SizedBox(height: 8),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Property Status',
                                    style: TextStyle(
                                      color: (dark ? Colors.white : Colors.black87),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: List.generate(4, (status) {
                                      const labels = ['All', 'Available', 'Rented', 'Sold'];
                                      final selected = draftPropertyStatus == status;
                                      return InkWell(
                                        onTap: () => updateSheet(
                                          () => draftPropertyStatus = status,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: selected ? green : (dark ? const Color(0xFF202020) : Colors.white),
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(
                                              color: selected ? green : (dark ? const Color(0xFF454545) : const Color(0xFFD5D5D5)),
                                            ),
                                          ),
                                          child: Text(
                                            labels[status],
                                            style: TextStyle(
                                              color: selected ? Colors.black : (dark ? Colors.white : Colors.black87),
                                              fontSize: 11,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Text(
                            isFood
                                ? 'Distance always applies here. Pick a place type to narrow the feed, or tap it again to clear it.'
                                : 'Show posts limits the feed to this distance. Remove the distance to see nearby posts first, then posts from farther away.',
                            style: TextStyle(
                              color: (dark ? Colors.white70 : Colors.black54),
                              fontSize: 10,
                              height: 1.35,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: green,
                              foregroundColor: Colors.black,
                              minimumSize: const Size.fromHeight(36),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(9),
                              ),
                            ),
                            onPressed: () async {
                              if (isSimpleFeed) {
                                setState(() => _regularWithin10Km = draftWithin10Km);
                                homeCubit.setV2NearbyFilter(draftWithin10Km);
                              } else {
                                final formattedDate = !isOffers || draftDate == null
                                    ? ''
                                    : '${draftDate!.year.toString().padLeft(4, '0')}-${draftDate!.month.toString().padLeft(2, '0')}-${draftDate!.day.toString().padLeft(2, '0')}';
                                setState(() => _rangeApplied = true);
                                homeCubit.applyCategoryFilters(
                                  distance: draftDistance,
                                  date: formattedDate,
                                  propertyStatus: isRental ? draftPropertyStatus : 0,
                                  foodPlaceTypeIndex: isFood ? draftFoodPlace : 0,
                                  rangeApplied: true,
                                );
                              }
                              if (sheetContext.mounted) Navigator.of(sheetContext).pop();
                            },
                            child: Text(
                              'Show posts',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ),
                ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final type = ["Popular", "Latest", "Trending"];
    final isdark = context.isDarkMode;
    final screenBackgroundColor = isdark ? Colors.black : AppColors.neutral08;
    return BlocListener<HomeCubit, HomeState>(
      listenWhen: (previous, current) => previous.tabIndex != current.tabIndex || previous.userType != current.userType,
      listener: (context, state) {
        if (state.userType == UserType.user && _rankChip == null) _loadRankChip();
        if (state.userType != UserType.user && _rankChip != null) _loadRankChip();
        if (_tabController.index != state.tabIndex) {
          _tabController.animateTo(state.tabIndex);
        }
      },
      child: BlocBuilder<HomeCubit, HomeState>(
        buildWhen: (previous, current) =>
          previous.getUserType != current.getUserType ||
          previous.userType != current.userType ||
          previous.secondaryUserType != current.secondaryUserType ||
          previous.backUserType != current.backUserType ||
          previous.tabIndex != current.tabIndex ||
          previous.categoryIndex != current.categoryIndex ||
          previous.distanceRange != current.distanceRange ||
          previous.selectedDateRange != current.selectedDateRange ||
          previous.propertyStatusIndex != current.propertyStatusIndex ||
          previous.foodPlaceTypeIndex != current.foodPlaceTypeIndex ||
          previous.getPostApiStatus != current.getPostApiStatus ||
          previous.userPostModel != current.userPostModel ||
          previous.suggestionPostsModel != current.suggestionPostsModel ||
          previous.hasMore != current.hasMore ||
          previous.isLoadingMore != current.isLoadingMore ||
          previous.isTraveledMode != current.isTraveledMode ||
          previous.turnedOnTravelMode != current.turnedOnTravelMode ||
          previous.travelModeLatLong != current.travelModeLatLong ||
          previous.travelNotification != current.travelNotification ||
          previous.unreadNotificationCount != current.unreadNotificationCount ||
          previous.totalPostsCount != current.totalPostsCount ||
          previous.totalPostsCountApiStatus != current.totalPostsCountApiStatus ||
          previous.orgVerifiedApiStatus != current.orgVerifiedApiStatus ||
          previous.orgIsVerified != current.orgIsVerified ||
          previous.blogVerifiedApiStatus != current.blogVerifiedApiStatus ||
          previous.blogIsVerified != current.blogIsVerified ||
          previous.organizationProfileModel != current.organizationProfileModel ||
          previous.bloggersProfileModel != current.bloggersProfileModel ||
          previous.userProfileModel != current.userProfileModel ||
          previous.isPostUpvoted != current.isPostUpvoted ||
          previous.postTotalUpvoted != current.postTotalUpvoted ||
          previous.onlyFollowedBlogger != current.onlyFollowedBlogger ||
          previous.mostBloggedSpot != current.mostBloggedSpot ||
          previous.mostVloggedSpot != current.mostVloggedSpot ||
          previous.followedBloggers != current.followedBloggers ||
          previous.nearByBloggerApiStatus != current.nearByBloggerApiStatus ||
          previous.nearByBloggerPopUpModel != current.nearByBloggerPopUpModel,
        builder: (context, state) {
          final showSecondaryFilters = state.userType == UserType.user &&
              !const [0, 1, 21].contains(_userCategoryIndex);
          final categoryHeight = 82.heightMultiplier;
          final travelActive = state.userType == UserType.user && state.isTraveledMode;
          // Match the reference video: green toolbar, fading into the feed.
          final travelHeaderColor = const Color(0xFF07551F);
          final categoryBackground = isdark ? Colors.black : AppColors.neutral09;
          if (state.getUserType.isLoading && state.userType == null) {
            return Scaffold(
              backgroundColor: screenBackgroundColor,
              body: SafeArea(
              top: !state.turnedOnTravelMode,
              child: const Center(child: GradientCircularProgressIndicator()),
              ),
            );
          }
          return Scaffold(
            backgroundColor: screenBackgroundColor,
            // Use the same scrolling header in normal and Travel Mode.
            appBar: null,
            drawer: CustomDrawer(),

            // Individual users use the movable overlay below. Other roles
            // use the same circular back-to-top styling.
            floatingActionButton: state.userType == UserType.user
                ? null
                : ValueListenableBuilder<bool>(
                    valueListenable: _showBackToTop,
                    builder: (context, visible, child) =>
                        visible && !state.turnedOnTravelMode ? child! : const SizedBox.shrink(),
                    child: FloatingActionButton.small(
                      heroTag: 'home-back-to-top',
                      tooltip: 'Back to top',
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF258C25),
                      shape: const CircleBorder(
                        side: BorderSide(color: Color(0xFF32B526), width: 2),
                      ),
                      onPressed: _backToTop,
                      child: const Icon(Icons.arrow_upward_rounded, size: 24),
                    ),
                  ),
            body: Stack(
              children: [
                if (travelActive && !state.turnedOnTravelMode)
                  Positioned(
                    top: 0, left: 0, right: 0,
                    height: MediaQuery.paddingOf(context).top,
                    child: ColoredBox(color: travelHeaderColor),
                  ),
                SafeArea(
              // Bottom inset only: keeps anything pinned to the bottom - a Continue
              // button, an input bar, a sign-in link - clear of the system navigation
              // bar. top is false because the top inset is already handled.
              top: !state.turnedOnTravelMode,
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
                       : RefreshIndicator(
                         color: const Color(0xFF32B526),
                         backgroundColor: isdark ? const Color(0xFF202020) : Colors.white,
                         triggerMode: RefreshIndicatorTriggerMode.onEdge,
                         onRefresh: () async {
                           if (homeCubit.state.userType == UserType.organization) {
                             await Future.wait<void>([
                               homeCubit.refreshCurrentFeed(),
                               refreshOrganizationHomeStatus(),
                             ]);
                           } else {
                             await homeCubit.refreshCurrentFeed();
                           }
                         },
                         child: CustomScrollView(
                         physics: const AlwaysScrollableScrollPhysics(),
                         key: const PageStorageKey<String>('around-you-home-feed'),
                         controller: _scrollController,
                         slivers: [
                           SliverPersistentHeader(
                             floating: true,
                             delegate: _FeedHeaderDelegate(
                               extent: 56.0,
                               background: travelActive ? travelHeaderColor : screenBackgroundColor,
                               child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                             SizedBox(
                               height: 56,
                               child: MediaQuery.removePadding(
                                 context: context,
                                 removeTop: true,
                                 child: CustomAppBar(
              onOrganizationPostSaved: () async {
                await _organizationDashboardKey.currentState?.refresh();
              },
              fromHome: true,
              showToolTip: true,
              showIcon: true,
              backgroundColor: travelActive ? travelHeaderColor : null,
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
                               ),
                             ),
                               ]),
                             ),
                           ),
                           if (state.userType == UserType.organization)
                             SliverToBoxAdapter(
                               child: OrganizationDashboardHeader(
                                 key: _organizationDashboardKey,
                                 accountId: FirebaseAuth.instance.currentUser?.uid,
                                 isDark: isdark,
                                 showVerify: state.orgVerifiedApiStatus == ApiStatus.success && state.orgIsVerified == false,
                                 sortLabel: state.tabIndex == 1 ? 'Newest first' : state.tabIndex == 0 ? 'Popular first' : 'Trending',
                                 onVerify: () {
                                   final p = state.organizationProfileModel?.profile?.firstOrNull;
                                   OrganizationVerificationDialogs.showVerifiedBadgeRequestDialog(
                                     context, orgName: p?.organizationName ?? '',
                                     handle: p?.organizationHandle ?? '', email: p?.emailAddress ?? '',
                                   );
                                 },
                               ),
                             ),
                           if (state.userType == UserType.blogger)
                             SliverToBoxAdapter(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
                                ],
                                2.toVerticalSizedBox,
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
                             ])),
                           if (state.userType != UserType.organization)
                             SliverPersistentHeader(
                               pinned: true,
                               delegate: _FeedHeaderDelegate(
                                 extent: categoryHeight,
                                 background: categoryBackground,
                                 gradient: travelActive ? LinearGradient(
                                   begin: Alignment.topCenter,
                                   end: Alignment.bottomCenter,
                                   colors: [
                                     isdark ? travelHeaderColor : const Color(0xFFD8EEDC),
                                     categoryBackground,
                                   ],
                                 ) : null,
                                 child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                        SizedBox(
                                          height: categoryHeight,
                                          child: HomeCategorySelector(
                                            isTraveledMode:
                                                state.isTraveledMode,
                                            tags: state.userType == UserType.user
                                                ? _allUserCategories
                                                : state.userType == UserType.organization
                                                    ? const [
                                                        'All', 'Shopping and Lifestyle',
                                                        'Food and Beverage', 'Health and Beauty',
                                                        'Home and Livings', 'Education and Training',
                                                        'Real Estate and PG', 'Automotive',
                                                        'Technology and IT', 'Travel and Tourism',
                                                        'Sports and Outdoor', 'Arts and Entertainment',
                                                        'Pet Care and Animal Care',
                                                        'Non - Profit and Community',
                                                        'Events and Exhibitions',
                                                        'Fitness and Recreation', 'Others',
                                                      ]
                                                    : const [
                                                        'All', 'Restaurant and Hotel',
                                                        'Fast Food and Street Food', 'Travel',
                                                        'Fashion and Apparel', 'Cafe and Parlours',
                                                        'Resorts', 'Pub',
                                                      ],
                                            tagImageAssets: state.userType == UserType.user
                                                ? null // Labels use built-in category icons.
                                                : state.userType == UserType.organization
                                                    ? _organizationCategoryTagImages
                                                    : _bloggerCategoryTagImages,
                                            isDark: isdark,
                                            selectedIndex: state.userType == UserType.user
                                                ? _userCategoryIndex
                                                : state.categoryIndex,
                                            onPressed: (int index) {
                                              if (state.userType == UserType.user) {
                                                _onUserCategoryPressed(index);
                                              } else {
                                                homeCubit.onCategoryChanged(index);
                                              }
                                            },
                                          ),
                                        ),
                                 ]),
                               ),
                             ),
                           if (state.userType == UserType.user)
                             SliverPersistentHeader(
                               floating: true,
                               delegate: _FeedHeaderDelegate(
                                 // Allow a full Material touch target plus the vertical padding.
                                 extent: 34.0 + (showSecondaryFilters ? 58.0 : 0.0),
                                 background: isdark ? Colors.black : AppColors.neutral09,
                                 child: Column(
                                   crossAxisAlignment: CrossAxisAlignment.start,
                                   children: [
                                        if (state.userType == UserType.user)
                                          Padding(
                                            padding: const EdgeInsets.fromLTRB(
                                              10,
                                              0,
                                              10,
                                              0,
                                            ),
                                            child: SizedBox(
                                              height: 34,
                                              child: Row(
                                                children: [
                                                  Expanded(child: _CreatorShortcut(
                                                    label: 'Top creators',
                                                    icon:
                                                        Icons
                                                            .emoji_events_outlined,
                                                    highlighted: false,
                                                    onTap: _openCreatorRankings,
                                                  )),
                                                  const SizedBox(width: 5),
                                                  Expanded(child: _CreatorShortcut(
                                                    label: 'Nearby creators',
                                                    icon:
                                                        Icons
                                                            .location_on_outlined,
                                                    trailing:
                                                        Icons
                                                            .keyboard_arrow_down,
                                                    onTap:
                                                        () =>
                                                            _showNearbyCreatorsInfo(),
                                                  )),
                                                  const SizedBox(width: 5),
                                                  Expanded(child: Tooltip(message: _rankChip ?? 'Rank progress', child: _CreatorShortcut(
                                                    label: _rankChip ?? 'Rank progress',
                                                    highlighted: _rankChip != null,
                                                    icon: Icons.trending_up,
                                                    onTap: _openCreatorRankings,
                                                  ))),
                                                ],
                                              ),
                                            ),
                                          ),
                                        if (state.userType == UserType.user &&
                                            _userCategoryIndex != 0 &&
                                            _userCategoryIndex != 1 &&
                                            _userCategoryIndex != 21)
                                          Padding(
                                            padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
                                            child: SizedBox(
                                              height: 48,
                                              child: SingleChildScrollView(
                                              scrollDirection: Axis.horizontal,
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  _CreatorShortcut(
                                                    label: 'Filters',
                                                    icon: Icons.tune,
                                                    largeFilter: true,
                                                    trailing: Icons.keyboard_arrow_down,
                                                    onTap: _showCategoryFilters,
                                                  ),
                                                  _appliedFilters(state),
                                                ],
                                              ),
                                            ),
                                            ),
                                          ),
                                   ],
                                 ),
                               ),
                             ),
                           ...<Widget>[
                                    if (state.getPostApiStatus == ApiStatus.failed) ...[
                                      Padding(
                                        padding: const EdgeInsets.all(16),
                                        child: Column(
                                          children: [
                                            Text(state.userPostModel?.isNotEmpty == true
                                                ? 'Showing previously loaded posts. Connection is slow.'
                                                : 'Unable to load posts right now.',
                                              textAlign: TextAlign.center,
                                              style: TextStyle(color: isdark ? Colors.white70 : Colors.black54)),
                                            TextButton.icon(
                                              onPressed: () => homeCubit.roleBasedAccess(isUserProfileNeedToCall: false),
                                              icon: const Icon(Icons.refresh),
                                              label: const Text('Retry'),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ] else if ((state.getPostApiStatus.isLoading ||
                                        state.getPostApiStatus == ApiStatus.int) &&
                                        state.userPostModel?.isNotEmpty != true) ...[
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
                                        onTap: _toggleTravelMode,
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
                                    ] else if (state.getPostApiStatus == ApiStatus.success && (state.userPostModel?.isEmpty ==
                                            true ||
                                        state.userPostModel == null)) ...[
                                      if (state.userType == UserType.user) ...[
                                        Padding(
                                          padding: EdgeInsets.fromLTRB(14, showSecondaryFilters ? 4 : 12, 14, 0),
                                          child: Divider(height: 1, color: isdark ? const Color(0xFF242424) : const Color(0xFFE5E5E5)),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
                                          child: Text(_feedSectionTitle(state), style: TextStyle(color: isdark ? const Color(0xFFA6B5C3) : AppColors.neutral04, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1)),
                                        ),
                                      ],
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                        child: CustomPaint(
                                          painter: _EmptyFeedBorder(isdark ? const Color(0xFF333333) : const Color(0xFFCCCCCC)),
                                          child: SizedBox(
                                            width: double.infinity,
                                            height: 180,
                                            child: Column(
                                              mainAxisAlignment: MainAxisAlignment.center,
                                              children: [
                                                ImageLoader.asset(ImagePath.logo, height: 48, width: 48),
                                                const SizedBox(height: 10),
                                                Text(state.userType == UserType.organization ? 'No posts yet' : 'Nothing here yet', style: TextStyle(color: isdark ? Colors.white : Colors.black87, fontSize: 15, fontWeight: FontWeight.w600)),
                                                const SizedBox(height: 6),
                                                Padding(
                                                  padding: const EdgeInsets.symmetric(horizontal: 24),
                                                  child: Text(
                                                    state.userType == UserType.organization ? 'Tap + to create your first post.' : 'Try a wider range, or be the first to post in this category.',
                                                    textAlign: TextAlign.center,
                                                    style: TextStyle(
                                                      color: isdark ? const Color(0xFFA6B5C3) : Colors.black54,
                                                      fontSize: 13,
                                                      height: 1.4,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ] else ...[
                                      if (state.userType == UserType.user) ...[
                                        // Keep the separator visually distinct
                                        // from the category / creator controls.
                                        Padding(
                                          padding: EdgeInsets.only(
                                            left: 14,
                                            right: 14,
                                            top: showSecondaryFilters ? 4 : 12,
                                            bottom: 0,
                                          ),
                                          child: Container(
                                            height: 1,
                                            color: isdark
                                                ? const Color(0xFF242424)
                                                : const Color(0xFFE5E5E5),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                            14,
                                            10,
                                            14,
                                            6,
                                          ),
                                          child: Align(
                                            alignment: Alignment.centerLeft,
                                            child: Text(
                                              _feedSectionTitle(state),
                                              style: TextStyle(
                                                color: isdark ? const Color(0xFFA6B5C3) : AppColors.neutral04,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 1.0,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                           ].map((child) => SliverToBoxAdapter(child: child)),
                           if (state.getPostApiStatus != ApiStatus.int && state.suggestionPostsModel?.isNotEmpty != true && state.userPostModel?.isNotEmpty == true)
                             SliverList.builder(
                                        itemCount:
                                            (state.userPostModel?.length ?? 0) +
                                            (state.isLoadingMore ? 1 : 0),

                                        itemBuilder: (context, index) {
                                          if (index <
                                              (state.userPostModel?.length ??
                                                  0)) {
                                            return RepaintBoundary(
                                              key: ValueKey('${state.userPostModel?[index].userType}:${state.userPostModel?[index].postId ?? index}'),
                                              child: CommonPostWidget(
                                              trackEngagementView: state.userType == UserType.user,
                                              engagementIsAll: state.userType == UserType.user &&
                                                  _userCategoryIndex == 0 && state.categoryIndex == 0,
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
                                                if (state.userPostModel?[index].userType == 'user' && state.userType == UserType.user) {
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
                                                if (state.userPostModel?[index].userType == 'organization' && state.userType == UserType.user) {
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
                                                if (state.userPostModel?[index].userType == 'blogger' && state.userType == UserType.user) {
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
                                              },
                                              ),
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
                           // Guarantee actual scroll clearance even when one
                           // short post does not fill the viewport.
                           if (state.userType == UserType.user &&
                               (state.userPostModel?.isNotEmpty == true ||
                                state.suggestionPostsModel?.isNotEmpty == true))
                             SliverLayoutBuilder(
                               builder: (context, constraints) {
                                 final clearance = 62.widthMultiplier + 52.0;
                                 final unfilled = constraints.viewportMainAxisExtent -
                                     constraints.precedingScrollExtent;
                                 return SliverToBoxAdapter(
                                   child: SizedBox(height: clearance +
                                       (unfilled > 0 ? unfilled : 0.0)),
                                 );
                               },
                             ),
                         ],
                         ),
                       ),
                ),
                if (state.userType == UserType.user)
                  Positioned.fill(
                    child: SafeArea(
                      child: _MovableTravelControl(
                        topReserve: state.turnedOnTravelMode ? 0.0 :
                            56.0 + categoryHeight + 34.0 +
                            (showSecondaryFilters ? 58.0 : 0.0),
                        showBackToTop: _showBackToTop,
                        transitioning: state.turnedOnTravelMode,
                        onBackToTop: _backToTop,
                        child: SizedBox(
                          key: fabKey,
                          child: AnimatedTravelModeButton(
                            isActive: state.isTraveledMode,
                            onPressed: _toggleTravelMode,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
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

/// Compact horizontally scrollable creator shortcuts matching the reference.
class _CreatorShortcut extends StatelessWidget {
  const _CreatorShortcut({
    required this.label,
    required this.icon,
    required this.onTap,
    this.highlighted = false,
    this.trailing,
    this.largeFilter = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool highlighted;
  final IconData? trailing;
  final bool largeFilter;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDarkMode;
    final green = dark ? const Color(0xFF32B526) : const Color(0xFF005610);
    return Material(
      color: highlighted ? (dark ? const Color(0xFF0D260D) : const Color(0xFFE8F5E9)) : (dark ? const Color(0xFF191919) : const Color(0xFFF5F5F5)),
      borderRadius: BorderRadius.circular(largeFilter ? 11 : 22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(largeFilter ? 11 : 22),
        child: Container(
          height: largeFilter ? 36 : 28,
          padding: EdgeInsets.symmetric(horizontal: largeFilter ? 14 : 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(largeFilter ? 11 : 22),
            border: Border.all(
              color: highlighted ? green : (dark ? const Color(0xFF353535) : const Color(0xFFD5D5D5)),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: largeFilter ? 16 : 12, color: highlighted ? green : (dark ? Colors.white : Colors.black87)),
              SizedBox(width: largeFilter ? 7 : 4),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      color: highlighted ? green : (dark ? Colors.white : Colors.black87),
                      fontSize: largeFilter ? 12 : 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              if (trailing != null) ...[
                SizedBox(width: largeFilter ? 6 : 3),
                Icon(trailing, size: largeFilter ? 16 : 11, color: (dark ? Colors.white : Colors.black87)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}


class _EmptyFeedBorder extends CustomPainter {
  final Color color;
  const _EmptyFeedBorder(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 1 || size.height <= 1) return;
    final path = Path()..addRRect(RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(0.5), const Radius.circular(16),
    ));
    final paint = Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 1;
    for (final metric in path.computeMetrics()) {
      for (double start = 0; start < metric.length; start += 6) {
        final end = (start + 3).clamp(0.0, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(start, end), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _EmptyFeedBorder oldDelegate) => oldDelegate.color != color;
}

class _FeedHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _FeedHeaderDelegate({required this.extent, required this.background, required this.child, this.gradient});
  final Gradient? gradient;
  final double extent;
  final Color background;
  final Widget child;
  @override
  double get minExtent => extent;
  @override
  double get maxExtent => extent;
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) =>
      DecoratedBox(decoration: BoxDecoration(color: background, gradient: gradient), child: ClipRect(child: OverflowBox(
        alignment: Alignment.topLeft, minHeight: extent, maxHeight: extent,
        child: child,
      )));
  @override
  bool shouldRebuild(covariant _FeedHeaderDelegate oldDelegate) =>
      extent != oldDelegate.extent || background != oldDelegate.background || gradient != oldDelegate.gradient || child != oldDelegate.child;
}

/// Keeps drag state local: moving the control never rebuilds the post feed.
class _MovableTravelControl extends StatefulWidget {
  const _MovableTravelControl({
    required this.topReserve,
    required this.showBackToTop,
    required this.transitioning,
    required this.onBackToTop,
    required this.child,
  });
  final double topReserve;
  final ValueNotifier<bool> showBackToTop;
  final bool transitioning;
  final VoidCallback onBackToTop;
  final Widget child;

  @override
  State<_MovableTravelControl> createState() => _MovableTravelControlState();
}

class _MovableTravelControlState extends State<_MovableTravelControl> {
  static const _storageKey = 'home_travel_control_position_v1';
  // Normalized coordinates survive screen-size and orientation changes.
  double _x = 1.0;
  double _y = 1.0;
  bool _interacted = false;
  Future<void> _pendingSave = Future<void>.value();

  @override
  void initState() {
    super.initState();
    _restorePosition();
  }

  Future<void> _restorePosition() async {
    try {
      final stored = await SecureStorage.instance.getJson(_storageKey);
      final x = stored['x'];
      final y = stored['y'];
      if (!mounted || _interacted || x is! num || y is! num ||
          !x.isFinite || !y.isFinite) return;
      setState(() {
        _x = x.clamp(0.0, 1.0).toDouble();
        _y = y.clamp(0.0, 1.0).toDouble();
      });
    } catch (error) {
      debugPrint('[TRAVEL_BUTTON] position restore failed: $error');
    }
  }

  void _finishDrag({double? resolvedY}) {
    setState(() {
      _x = _x < 0.5 ? 0.0 : 1.0;
      if (resolvedY != null) _y = resolvedY;
    });
    final position = <String, dynamic>{'x': _x, 'y': _y};
    // Serialize writes so a rapid second drag cannot save an older position.
    _pendingSave = _pendingSave.then((_) async {
      try {
        await SecureStorage.instance.saveJson(_storageKey, position);
      } catch (error) {
        debugPrint('[TRAVEL_BUTTON] position save failed: $error');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: widget.showBackToTop,
      builder: (context, visible, _) {
        final showTop = visible && !widget.transitioning;
        return LayoutBuilder(builder: (context, constraints) {
          final buttonWidth = 62.widthMultiplier + 20.0;
          final buttonHeight = 62.widthMultiplier + 28.0;
          const left = 16.0;
          const upSize = 40.0;
          const upGap = 12.0;
          final right = (constraints.maxWidth - buttonWidth - 16.0)
              .clamp(left, double.infinity).toDouble();
          final bottom = (constraints.maxHeight - buttonHeight - 16.0)
              .clamp(0.0, double.infinity).toDouble();
          final top = widget.topReserve.clamp(0.0, bottom).toDouble();
          final dx = right - left;
          final dy = bottom - top;

          // Up always stays just above Travel's original bottom-right spot.
          // Its position does not use the saved or dragged Travel coordinates.
          final upTop = (bottom - upSize - upGap)
              .clamp(0.0, bottom).toDouble();
          final upLeft = constraints.maxWidth - 16.0 - upSize;

          double safeTravelTop(double x, double y) {
            final travelLeft = left + dx * x;
            final travelTop = top + dy * y;
            if (!showTop ||
                travelLeft + buttonWidth <= upLeft - 4.0 ||
                travelLeft >= upLeft + upSize + 4.0 ||
                travelTop + buttonHeight <= upTop - 4.0 ||
                travelTop >= upTop + upSize + 4.0) {
              return travelTop;
            }

            // Leave both controls tappable when Travel is dragged over Up.
            final above = upTop - buttonHeight - 4.0;
            final below = upTop + upSize + 4.0;
            if (above >= top &&
                (below > bottom ||
                    (travelTop - above).abs() < (below - travelTop).abs())) {
              return above;
            }
            if (below <= bottom) return below;
            return travelTop;
          }

          void finishDrag() {
            final snappedX = _x < 0.5 ? 0.0 : 1.0;
            final resolvedTop = safeTravelTop(snappedX, _y);
            _finishDrag(
              resolvedY: dy > 0
                  ? ((resolvedTop - top) / dy).clamp(0.0, 1.0).toDouble()
                  : null,
            );
          }

          return Stack(
            children: [
              Positioned(
                left: left + dx * _x,
                top: safeTravelTop(_x, _y),
                width: buttonWidth,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onPanStart: (_) => _interacted = true,
                    onPanUpdate: (details) {
                      setState(() {
                        if (dx > 0) {
                          _x = (_x + details.delta.dx / dx)
                              .clamp(0.0, 1.0).toDouble();
                        }
                        if (dy > 0) {
                          _y = (_y + details.delta.dy / dy)
                              .clamp(0.0, 1.0).toDouble();
                        }
                      });
                    },
                    onPanEnd: (_) => finishDrag(),
                    onPanCancel: finishDrag,
                    child: widget.child,
                  ),
                ),
              ),
              if (showTop)
                Positioned(
                  right: 16.0,
                  top: upTop,
                  child: FloatingActionButton.small(
                    heroTag: 'home-back-to-top',
                    tooltip: 'Back to top',
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF258C25),
                    shape: const CircleBorder(
                      side: BorderSide(color: Color(0xFF32B526), width: 2),
                    ),
                    onPressed: widget.onBackToTop,
                    child: const Icon(Icons.arrow_upward_rounded, size: 24),
                  ),
                ),
            ],
          );
        });
      },
    );
  }
}
