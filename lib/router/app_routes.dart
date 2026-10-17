import 'package:around_you/pages/bottom_navigation/presentation/bottom_navigation_screen.dart';
import 'package:around_you/pages/chat/screen/chat_detail_screen.dart';
import 'package:around_you/pages/chat/screen/chat_request_screen.dart';
import 'package:around_you/pages/chat/screen/chat_screen.dart';
import 'package:around_you/pages/create_post/screen/create_post.dart';
import 'package:around_you/pages/google_maps/google_search.dart';
import 'package:around_you/pages/home/screen/around_you_chat_webview_screen.dart';
import 'package:around_you/pages/home/screen/explore.dart';
import 'package:around_you/pages/home/screen/post_comment.dart';
import 'package:around_you/pages/home/screen/post_commnet_by_id.dart';
import 'package:around_you/pages/notification/screen/notification.dart';
import 'package:around_you/pages/onboarding/permissions/permission_disclosure_screen.dart';
import 'package:around_you/pages/onboarding/auth/screen/sign_in.dart';
import 'package:around_you/pages/onboarding/auth/screen/sign_up_with_phone.dart';
import 'package:around_you/pages/onboarding/auth/screen/verify_otp.dart';
import 'package:around_you/pages/onboarding/basic_details/basic_detail.dart';
import 'package:around_you/pages/onboarding/blogger/blogger_basic_details.dart';
import 'package:around_you/pages/onboarding/interests/interests.dart';
import 'package:around_you/pages/onboarding/location_permission/location_permission.dart';
import 'package:around_you/pages/onboarding/onboarding_screen/onboarding_screen.dart';
import 'package:around_you/pages/onboarding/organization/organization_basic_detail_screen.dart';
import 'package:around_you/pages/onboarding/user_name/user_name.dart';
import 'package:around_you/pages/onboarding/what_bring_around_you.dart/what_bring_around_you.dart';
import 'package:around_you/pages/profile/screen/blogger_followed_by_user.dart';
import 'package:around_you/pages/profile/screen/blogger_profile.dart';
import 'package:around_you/pages/profile/screen/blogger_user_profile.dart';
import 'package:around_you/pages/profile/screen/edit_blogger_profile.dart';
import 'package:around_you/pages/profile/screen/edit_organization_profile.dart';
import 'package:around_you/pages/profile/screen/edit_profile.dart';
import 'package:around_you/pages/profile/screen/followed_blogger.dart';
import 'package:around_you/pages/profile/screen/leadership_board.dart';
import 'package:around_you/pages/profile/screen/organization_profile.dart';
import 'package:around_you/pages/profile/screen/organization_user_profile.dart';
import 'package:around_you/pages/profile/screen/profile.dart';
import 'package:around_you/pages/profile/screen/settings.dart';
import 'package:around_you/pages/profile/screen/unblock_screen.dart';
import 'package:around_you/pages/profile/screen/widget/community_guidelines.dart';
import 'package:around_you/pages/profile/screen/widget/my_activities.dart';
import 'package:around_you/pages/profile/screen/widget/my_activities/video_player_for_post.dart';
import 'package:around_you/pages/profile/screen/widget/about_us.dart';
import 'package:around_you/pages/profile/screen/widget/contact_us.dart';
import 'package:around_you/pages/profile/screen/widget/help_center.dart';
import 'package:around_you/pages/profile/screen/widget/privacy_policy.dart';
import 'package:around_you/pages/profile/screen/widget/term_and_condition.dart';
import 'package:around_you/pages/splash/splash_page.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:flutter/material.dart';

import 'package:go_router/go_router.dart';

/// Root class to handle app routes using [GoRouter].
/// [Routes] class to define common app routes as static
/// instances.

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class AppRoutes {
  static final GoRouter _router = GoRouter(
    initialLocation: Routes.splash,
    navigatorKey: navigatorKey,
    routes: [
      GoRoute(
        path: Routes.splash,
        builder: (BuildContext context, GoRouterState state) {
          return const SplashPage();
        },
      ),
      GoRoute(
        path: Routes.onboarding,
        builder: (BuildContext context, GoRouterState state) {
          return const OnboardingScreen();
        },
      ),
      GoRoute(
        path: Routes.locationPermission,
        builder: (BuildContext context, GoRouterState state) {
          return const LocationPermissionSreen();
        },
      ),
      GoRoute(
        path: Routes.createUsername,
        builder: (BuildContext context, GoRouterState state) {
          return const CreateUserName();
        },
      ),
      GoRoute(
        path: Routes.whatBringAroundYou,
        builder: (BuildContext context, GoRouterState state) {
          return const WhatBringAroundYou();
        },
      ),
      GoRoute(
        path: Routes.interest,
        builder: (BuildContext context, GoRouterState state) {
          return const Interests();
        },
      ),
      GoRoute(
        path: Routes.bottonNavigation,
        builder: (BuildContext context, GoRouterState state) {
          // Uses the root-provided BottomNavigationCubit rather than creating
          // a second one here.
          //
          // A route-local instance meant anything outside this route — the
          // Explore screen, splash's selectedIndex(), onboarding's reset,
          // logout's init() — was talking to the root cubit while the bar and
          // the IndexedStack obeyed this private one, so none of those calls
          // reached the screen. Entering this route no longer resets the tab
          // by itself; the explicit resets listed above do that, and they now
          // actually take effect.
          return const BottomNavigationBars();
        },
      ),
      GoRoute(
        path: Routes.notification,
        builder: (BuildContext context, GoRouterState state) {
          return const NotificationScreen();
        },
      ),

      GoRoute(
        path: Routes.signWithPhoneNumber,
        builder: (BuildContext context, GoRouterState state) {
          return const SignUpWithPhone();
        },
      ),
      GoRoute(
        path: Routes.verifyOtp,
        builder: (BuildContext context, GoRouterState state) {
          return const VerifyOtp();
        },
      ),

      GoRoute(
        path: Routes.basicDetail,
        builder: (BuildContext context, GoRouterState state) {
          return const BasicDetailScreen();
        },
      ),
      GoRoute(
        path: Routes.permissionDisclosure,
        builder: (BuildContext context, GoRouterState state) {
          return const PermissionDisclosureScreen();
        },
      ),
      GoRoute(
        path: Routes.postCommnetScreen,
        builder: (BuildContext context, GoRouterState state) {
          final postId = state.extra as CommonPostWidgetDetails;
          return PostCommentScreen(postCommentParms: postId);
        },
      ),
      GoRoute(
        path: Routes.organizationScreen1,
        builder: (BuildContext context, GoRouterState state) {
          return OrganizationBasicDetailScreen1();
        },
      ),
      // GoRoute(
      //   path: Routes.organizationAdditionalInfo,
      //   builder: (BuildContext context, GoRouterState state) {
      //     return OrganizationAdditionalInfo();
      //   },
      // ),
      GoRoute(
        path: Routes.bloggerBasicDetails,
        builder: (BuildContext context, GoRouterState state) {
          return BloggerBasicDetails();
        },
      ),
      GoRoute(
        path: Routes.searchPlace,
        builder: (BuildContext context, GoRouterState state) {
          final isFromEditScreen = state.extra as bool?;
          return LocationSearchScreen(
            isForEditScreen: isFromEditScreen ?? false,
          );
        },
      ),
      GoRoute(
        path: Routes.signin,
        builder: (BuildContext context, GoRouterState state) {
          return SignInWithPhone();
        },
      ),
      // GoRoute(
      //   path: Routes.test,
      //   builder: (BuildContext context, GoRouterState state) {
      //     return RangeSelector();
      //   },
      // ),
      GoRoute(
        path: Routes.chatScreen,
        builder: (BuildContext context, GoRouterState state) {
          return ChatScreen();
        },
      ),
      GoRoute(
        path: Routes.requestScreen,
        builder: (BuildContext context, GoRouterState state) {
          return ChatRequestScreen();
        },
      ),
      GoRoute(
        path: Routes.chatDetailsScreen,
        builder: (BuildContext context, GoRouterState state) {
          final parms = state.extra as ChatDetailsScreenParms;
          return ChatDetailScreen(parms: parms);
        },
      ),
      GoRoute(
        path: Routes.profile,
        builder: (BuildContext context, GoRouterState state) {
          final profileParms = state.extra as ProfileParms;
          return MyProfile(profileParms: profileParms);
        },
      ),
      GoRoute(
        path: Routes.explore,
        builder: (BuildContext context, GoRouterState state) {
          return ExploreScreen();
        },
      ),
      GoRoute(
        path: Routes.aroundYouChatWebView,
        builder: (BuildContext context, GoRouterState state) {
          return const AroundYouChatWebViewScreen();
        },
      ),
      GoRoute(
        path: Routes.bloggerProfile,
        builder: (BuildContext context, GoRouterState state) {
          final id = state.extra as String;
          return BloggerProfileProfile(id: id);
        },
      ),
      GoRoute(
        path: Routes.organizationProfile,
        builder: (BuildContext context, GoRouterState state) {
          final id = state.extra as String;
          return OrganizationProfileProfile(id: id);
        },
      ),
      GoRoute(
        path: Routes.unBlockUser,
        builder: (BuildContext context, GoRouterState state) {
          return UnblockScreen();
        },
      ),
      GoRoute(
        path: Routes.myActivities,
        builder: (BuildContext context, GoRouterState state) {
          return MyActivities();
        },
      ),
      GoRoute(
        path: Routes.leaderBoard,
        builder: (BuildContext context, GoRouterState state) {
          return LeaderboardScreen();
        },
      ),
      GoRoute(
        path: Routes.settings,
        builder: (BuildContext context, GoRouterState state) {
          return Settings();
        },
      ),
      GoRoute(
        path: Routes.editProfile,
        builder: (BuildContext context, GoRouterState state) {
          return EditProfile();
        },
      ),
      GoRoute(
        path: Routes.termAndCondition,
        builder: (BuildContext context, GoRouterState state) {
          return TermAndCondition();
        },
      ),
      GoRoute(
        path: Routes.privacyPolicy,
        builder: (BuildContext context, GoRouterState state) {
          return PrivacyPolicy();
        },
      ),
      GoRoute(
        path: Routes.communityGuidelines,
        builder: (BuildContext context, GoRouterState state) {
          return const CommunityGuidelines();
        },
      ),
      GoRoute(
        path: Routes.aboutUs,
        builder: (BuildContext context, GoRouterState state) {
          return AboutUs();
        },
      ),
      GoRoute(
        path: Routes.contactUs,
        builder: (BuildContext context, GoRouterState state) {
          return ContactUs();
        },
      ),
      GoRoute(
        path: Routes.helpCenter,
        builder: (BuildContext context, GoRouterState state) {
          return HelpCenter();
        },
      ),
      GoRoute(
        path: Routes.createPost,
        builder: (BuildContext context, GoRouterState state) {
          final parms = state.extra as ChatScreenParms?;
          return CreatePostScreen(parms: parms);
        },
      ),
      GoRoute(
        path: Routes.followedBlogger,
        builder: (BuildContext context, GoRouterState state) {
          return FollowedBlogger();
        },
      ),
      GoRoute(
        path: Routes.bloggerUserProfile,
        builder: (BuildContext context, GoRouterState state) {
          final id = state.extra as String;
          return BloggerUserProfileProfile(id: id);
        },
      ),
      GoRoute(
        path: Routes.editBloggerProfile,
        builder: (BuildContext context, GoRouterState state) {
          return EditBloggerBasicDetails();
        },
      ),
      GoRoute(
        path: Routes.editOrganizationProfile,
        builder: (BuildContext context, GoRouterState state) {
          return EditOrganizationBasicDetail();
        },
      ),
      GoRoute(
        path: Routes.bloggerFollowedByUser,
        builder: (BuildContext context, GoRouterState state) {
          return BloggerFollowedByUser();
        },
      ),
      GoRoute(
        path: Routes.videoPlayer,
        builder: (BuildContext context, GoRouterState state) {
          final url = state.extra as String;
          return VideoPlayerForPost(url: url);
        },
      ),
      GoRoute(
        path: Routes.postById,
        builder: (BuildContext context, GoRouterState state) {
          final url = state.extra as String;
          return PostCommentByIdScreen(id: url);
        },
      ),
      GoRoute(
        path: Routes.organizationUserProfile,
        builder: (BuildContext context, GoRouterState state) {
          final url = state.extra as String;
          return OrganizationUserProfile(id: url);
        },
      ),
    ],
  );

  static GoRouter get appRouter => _router;
}
