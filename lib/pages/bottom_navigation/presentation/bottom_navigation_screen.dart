import 'package:around_you/constants/constants.dart';
import 'package:around_you/constants/image_path.dart';
import 'package:around_you/pages/create_post/domain/create_post_cubit.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/home/domain/home_state.dart';
import 'package:around_you/pages/home/screen/around_you_chat_webview_screen.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';

import 'package:around_you/utils/storage_utils.dart';
import 'package:convex_bottom_bar/convex_bottom_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:around_you/pages/bottom_navigation/domain/bottom_navigation_state.dart';
import 'package:around_you/pages/bottom_navigation/domain/botton_navigation_cubit.dart';
import 'package:around_you/pages/bottom_navigation/presentation/widget/animated_create_post_button.dart';
import 'package:around_you/pages/home/screen/home_screen.dart';
import 'package:around_you/pages/chat/screen/chat_screen.dart';

class MyConvexTextStyle extends StyleHook {
  @override
  double get activeIconSize => 26;

  @override
  double get iconSize => 22;

  @override
  double get activeIconMargin => 6;

  // ✅ must take (Color, String?) in new version
  @override
  TextStyle textStyle(Color color, String? activeLabel) {
    return CustomTextStyle.body4R(
      color: AppColors.neutral05,
    ).copyWith(fontSize: 8.widthMultiplier);
  }
}

class BottomNavigationBars extends StatefulWidget {
  const BottomNavigationBars({super.key});

  @override
  State<BottomNavigationBars> createState() => _BottomNavigationBarsState();
}

class _BottomNavigationBarsState extends State<BottomNavigationBars>
    with SingleTickerProviderStateMixin {
  late final BottomNavigationCubit homeCubit;
  bool isUser = false;
  final GlobalKey<HomeScreenState> _homeScreenKey = GlobalKey<HomeScreenState>();

  @override
  void initState() {
    super.initState();
    getUserType();
    homeCubit = context.read<BottomNavigationCubit>();
  }

  void getUserType() async {
    String type = await SecureStorage.instance.read(AppStrings.userType) ?? '';

    setState(() {
      isUser = type == 'user';
    });
    homeCubit.isUser(isUser);
    context.read<HomeCubit>().onUserType(type);
  }

  ({String icon}) getHomeNavItemData({
    required int index,
    required int selectedIndex,
  }) {
    switch (index) {
      case 0:
        return (icon: selectedIndex == 0 ? ImagePath.homes : ImagePath.homes);
      case 1:
        return (
          icon: selectedIndex == 1 ? ImagePath.discount : ImagePath.discount,
        );
      case 2:
        return (
          icon: selectedIndex == 2 ? ImagePath.addIcon : ImagePath.addIcon,
        );
      case 3:
        return (
          icon: selectedIndex == 3 ? ImagePath.bloggers : ImagePath.bloggers,
        );
      case 4:
        return (icon: selectedIndex == 4 ? ImagePath.sms : ImagePath.sms);
      default:
        return (icon: ImagePath.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final HomeCubit homeCubits = context.read<HomeCubit>();

    return BlocBuilder<BottomNavigationCubit, BottomNavigationState>(
      builder: (context, state) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        List<Widget> _pages = [
          HomeScreen(key: _homeScreenKey, callApi: true),
          if (state.isUser)
            HomeScreen(key: ValueKey('discount_1'), callApi: false),
          AroundYouChatWebViewScreen(key: ValueKey('around_you_chat_2')),
          if (state.isUser)
            HomeScreen(key: ValueKey('blogger_3'), callApi: false),
          ChatScreen(key: ValueKey('chat_4')),
        ];
        final safeIndex = state.selectedIndex.clamp(0, _pages.length - 1);
        final scaffold = Scaffold(
          backgroundColor: isDark ? Colors.black : AppColors.neutral09,
          bottomNavigationBar:
              state.isUser
                  ? _threeItemNavigation(context, state, homeCubits, isDark)
                  : StyleProvider(
                    style: MyConvexTextStyle(),
                    child: ConvexAppBar(
                      // Keyed on the selected tab so the highlight follows a
                      // programmatic change — opening Around You AI from the Explore
                      // card, for instance.
                      //
                      // ConvexAppBar keeps its own _currentIndex, and its
                      // didUpdateWidget only reacts to `controller` or `count`
                      // changing, never to a new initialActiveIndex. Without this key
                      // the right page opens while the bar still highlights the old
                      // tab. Changing the key rebuilds the bar so initialActiveIndex
                      // is read again.
                      //
                      // Cheap with this style: fixedCircle pins the convex shape to
                      // the centre item (isFixed() uses count ~/ 2), so there is no
                      // travelling indicator animation to lose.
                      key: ValueKey('nav-${_pages.length}-$safeIndex'),
                      backgroundColor:
                          isDark ? Colors.black : AppColors.neutral09,
                      color: const Color.fromARGB(255, 0, 0, 0),
                      activeColor:
                          isDark ? AppColors.neutral01 : AppColors.neutral09,
                      style: TabStyle.fixedCircle, // keeps FAB fixed at center

                      items: [
                        TabItem(
                          activeIcon: Icon(
                            Icons.home_rounded,
                            color:
                                isDark
                                    ? AppColors.neutral09
                                    : AppColors.neutral01,
                          ),
                          icon: Icon(
                            Icons.home_outlined,
                            color: AppColors.neutral05,
                          ),
                          title: "Home",
                        ),
                        if (isUser)
                          TabItem(
                            activeIcon: Icon(
                              Icons.sell_rounded,
                              size: 20,
                              color:
                                  isDark
                                      ? AppColors.neutral09
                                      : AppColors.neutral01,
                            ),
                            icon: Icon(
                              Icons.sell_outlined,
                              size: 20,
                              color: AppColors.neutral05,
                            ),
                            title: "Sales & Offers",
                          ),
                        TabItem(
                          icon: SizedBox(
                            width: 56.widthMultiplier,
                            height: 56.widthMultiplier,
                            child: Center(
                              child: IgnorePointer(
                                child: Padding(
                                  padding: EdgeInsets.all(4.widthMultiplier),
                                  child: Container(
                                    padding: EdgeInsets.all(4.widthMultiplier),
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Color(0xFF0E1A12),
                                    ),
                                    child: AnimatedCreatePostButton(
                                      isDark: isDark,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (isUser)
                          TabItem(
                            activeIcon: Icon(
                              Icons.groups_rounded,
                              color:
                                  isDark
                                      ? AppColors.neutral09
                                      : AppColors.neutral01,
                            ),
                            icon: Icon(
                              Icons.groups_outlined,
                              color: AppColors.neutral05,
                            ),
                            title: "Bloggers",
                          ),
                        TabItem(
                          activeIcon: Icon(
                            Icons.chat_rounded,
                            color:
                                isDark
                                    ? AppColors.neutral09
                                    : AppColors.neutral01,
                          ),
                          icon: Icon(
                            Icons.chat_outlined,
                            color: AppColors.neutral05,
                          ),
                          title: "Chat",
                        ),
                      ],
                      initialActiveIndex: state.selectedIndex,
                      onTap: (int index) {
                        // Refresh even when Home is already selected.
                        if (index == 0 && homeCubits.state.userType == UserType.organization) {
                          final home = _homeScreenKey.currentState;
                          if (home != null) {
                            home.refreshOrganizationHomeStatus();
                          } else {
                            homeCubits.fetchOrgVerifiedStatus();
                          }
                        }
                        if (index == 0 && state.selectedIndex == 0) {
                          _homeScreenKey.currentState?.scrollToTop();
                          return;
                        }
                        if (state.isUser) {
                          if (index != 2) {
                            homeCubit.setAppNavigationBarIndex(index);
                            homeCubits.clearPost();
                          }
                        } else {
                          if (index != 1) {
                            homeCubit.setAppNavigationBarIndex(index);
                            homeCubits.clearPost();
                          }
                          if (index == 1) {
                            final cubit = context.read<CreatePostCubit>();

                            cubit.reset();
                            cubit.roleBasedAccess();
                            cubit.clearBlogger();
                            cubit.saveUserType();
                            // cubit.getLocation(); // if needed
                          }
                        }

                        if (index >= 0 && index < _pages.length) {
                          homeCubit.setAppNavigationBarIndex(index);
                          homeCubits.clearPost();
                          if (index == 3) {
                            homeCubits.onMostBloggedSpotChanged(false);
                            homeCubits.onlyFollowedBlogger(false);
                          }
                          if (index == 0) {
                            homeCubits.roleBasedAccess(
                              isUserProfileNeedToCall: false,
                            );
                          }
                          if (isUser) {
                            switch (index) {
                              case 0:
                                homeCubits.onChangeSecondaryUserType(
                                  userType: UserType.user,
                                  isUserProfileNeedToCall: false,
                                );
                                break;
                              case 1:
                                homeCubits.onChangeSecondaryUserType(
                                  userType: UserType.organization,
                                  isUserProfileNeedToCall: false,
                                );
                                break;
                              case 3:
                                homeCubits.onChangeSecondaryUserType(
                                  userType: UserType.blogger,
                                  isUserProfileNeedToCall: false,
                                );
                                break;
                            }
                          }
                        }
                      },
                    ),
                  ),
          body: IndexedStack(index: safeIndex, children: _pages),
        );
        // The scrolling Home header does not cover the status-bar inset.
        // Use the theme here, except for the dark green Travel Mode header.
        return BlocSelector<HomeCubit, HomeState, bool>(
          selector: (feed) => safeIndex == 0 &&
              feed.userType == UserType.user &&
              (feed.isTraveledMode || feed.turnedOnTravelMode),
          builder: (context, travelHeader) {
            final darkStatusBackground = isDark || travelHeader;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: darkStatusBackground ? Brightness.light : Brightness.dark,
                statusBarBrightness: darkStatusBackground ? Brightness.dark : Brightness.light,
                systemNavigationBarColor: isDark ? Colors.black : Colors.white,
                systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
              ),
              child: scaffold,
            );
          },
        );
      },
    );
  }

  // Three visible tabs for signed-in users. Keep original Cubit indices
  // (Home=0, AI=2, Chat=4) so other navigation calls continue to work.
  Widget _threeItemNavigation(
    BuildContext context,
    BottomNavigationState state,
    HomeCubit feedCubit,
    bool isDark,
  ) {
    final background = isDark ? Colors.black : AppColors.neutral09;
    final active = const Color(0xFF32B526);
    final inactive = isDark ? Colors.white70 : Colors.black54;

    void selectTab(int index) {
      if (state.selectedIndex == index) {
        if (index == 0) _homeScreenKey.currentState?.scrollToTop();
        return;
      }
      homeCubit.setAppNavigationBarIndex(index);

      // Home stays mounted in the IndexedStack. AI and Chat do not own
      // its feed, so switching tabs must not clear its posts or reset its
      // secondary role/category (which would desync the selected chips).
      if (index == 0) {
        debugPrint('[FEED] Home tab resumed; keeping category and filters');
        feedCubit.refreshCurrentFeed();
      }
    }

    Widget sideTab({
      required int index,
      required IconData icon,
      required IconData selectedIcon,
      required String title,
    }) {
      final selected = state.selectedIndex == index;
      return Expanded(
        child: InkWell(
          onTap: () => selectTab(index),
          child: SizedBox(
            height: 60,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  selected ? selectedIcon : icon,
                  size: 23,
                  color: selected ? active : inactive,
                ),
                const SizedBox(height: 3),
                Text(
                  title,
                  style: TextStyle(
                    color: selected ? active : inactive,
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      bottom: true,
      maintainBottomViewPadding: true,
      child: Container(
      height: 76,
      decoration: BoxDecoration(
        color: background,
        border: Border(
          top: BorderSide(
            color: isDark ? Colors.white12 : Colors.black12,
            width: 0.5,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          sideTab(
            index: 0,
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
            title: 'Home',
          ),
          Expanded(
            child: Center(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => selectTab(2),
                child: SizedBox(
                  height: 76,
                  width: 88,
                  child: Center(
                    child: Transform.translate(
                       offset: const Offset(0, -7),
                       child: AnimatedCreatePostButton(isDark: isDark),
                     ),
                  ),
                ),
              ),
            ),
          ),
          sideTab(
            index: 4,
            icon: Icons.chat_bubble_outline,
            selectedIcon: Icons.chat_bubble,
            title: 'Chat',
          ),
        ],
      ),
      ),
    );
  }
}
