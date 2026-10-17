import 'package:around_you/constants/constants.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/core/user_notifier/models/user_data.dart';
import 'package:around_you/core/user_notifier/repository/user_repo.dart';
import 'package:around_you/pages/bottom_navigation/domain/botton_navigation_cubit.dart';
import 'package:around_you/pages/chat/domain/chat_cubit.dart';
import 'package:around_you/pages/create_post/domain/create_post_cubit.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/onboarding/domain/onboarding_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/onboarding/permissions/permission_disclosure_gate.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/extensions/date_extensions.dart';
import 'package:around_you/utils/snack_bar.dart';
import 'package:around_you/utils/storage_utils.dart';
import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:jwt_decoder/jwt_decoder.dart';

class UserState extends Equatable {
  final String accessToken;
  final UserData? userData;
  final ApiStatus getProfileApiStatus;

  const UserState({
    required this.accessToken,
    required this.getProfileApiStatus,
    required this.userData,
  });

  const UserState.init()
    : this(accessToken: '', userData: null, getProfileApiStatus: ApiStatus.int);

  UserState copyWith({
    String? accessToken,
    UserData? userData,
    ApiStatus? getProfileApiStatus,
  }) {
    return UserState(
      accessToken: accessToken ?? this.accessToken,
      getProfileApiStatus: getProfileApiStatus ?? this.getProfileApiStatus,
      userData: userData ?? this.userData,
    );
  }

  @override
  List<Object?> get props {
    return [accessToken, userData];
  }
}

class UserCubit extends Cubit<UserState> {
  UserCubit() : super(const UserState.init());

  /// Custom-claim values can arrive as a real bool, or (depending on the
  /// backend / serialization) as the string "true" or the number 1. Treat all
  /// of those as true so navigation doesn't break on a type mismatch.
  bool _claimIsTrue(dynamic value) =>
      value == true || value == 'true' || value == 1;

  void handleUserNavigation({String? accessToken}) async {
    if (accessToken == null || accessToken.isEmpty) {
      AppRoutes.appRouter.go(Routes.signWithPhoneNumber);
      return;
    }

    // Save token always
    saveTokenInStorage(accessToken: accessToken);

    // Decode claims
    Map<String, dynamic> claims = JwtDecoder.decode(accessToken);

    String? role = claims['role']?.toString();
    dynamic permissions = claims['profile_permission'] ?? {};

    bool canProfile = _claimIsTrue(permissions['profile']);
    bool canLocation = _claimIsTrue(permissions['location']);
    bool canInterest = _claimIsTrue(permissions['interests']);

    // 🔴 Firebase custom claims (role / profile_permission) are baked into the
    // ID token when it is minted. After the user finishes onboarding the server
    // updates these claims, but a still-valid cached token keeps the OLD claims
    // for up to an hour. On devices holding such a stale token the permissions
    // decode as false and the user is wrongly sent back to basicDetail.
    // Force-refresh the token once to pull the latest claims before deciding.
    final firebaseUser = FirebaseAuth.instance.currentUser;
    final bool permissionsLookIncomplete =
        role == null ||
        (role == 'user' && !(canProfile && canLocation && canInterest)) ||
        ((role == 'blogger' || role == 'organization') && !canProfile);
    if (firebaseUser != null && permissionsLookIncomplete) {
      try {
        // Bounded. getIdToken(true) is a network round trip with no timeout of
        // its own, and nothing below can run until it returns - so when it
        // stalls the app sits on the splash screen forever with no error. On
        // timeout we fall through with the claims we already have, which is
        // exactly what the catch below already does when the refresh fails.
        final refreshed = await firebaseUser
            .getIdToken(true)
            .timeout(const Duration(seconds: 8), onTimeout: () => null);
        if (refreshed != null && refreshed.isNotEmpty) {
          saveTokenInStorage(accessToken: refreshed);
          claims = JwtDecoder.decode(refreshed);
          role = claims['role']?.toString();
          permissions = claims['profile_permission'] ?? {};
          canProfile = _claimIsTrue(permissions['profile']);
          canLocation = _claimIsTrue(permissions['location']);
          canInterest = _claimIsTrue(permissions['interests']);
        }
      } catch (_) {
        // Keep the original (possibly stale) claims if refresh fails.
      }
    }

    // 🔴 The JWT `role` claim is the authoritative source of truth for the
    // account type. Persist it here so the rest of the app (splash, bottom-nav,
    // create-post) reads the correct user type. Previously `AppStrings.userType`
    // was only written during onboarding and never re-synced on a returning
    // login, so a device holding an empty/stale value would fall through to the
    // `onUserType` default (blogger) even when the token clearly says `user`.
    if (role != null && role.isNotEmpty) {
      await SecureStorage.instance.write(AppStrings.userType, role);
    }

    final currentRoutes = await SecureStorage.instance.read(
      AppStrings.currentUserState,
    );

    if (currentRoutes == Routes.onboarding) {
      AppRoutes.appRouter.go(Routes.onboarding);
    } else if (role == null &&
        canProfile == false &&
        canLocation == false &&
        canInterest == false) {
      AppRoutes.appRouter.go(Routes.whatBringAroundYou);
    } else if ((role == 'user' && canProfile && canLocation && canInterest) ||
        ((role == 'blogger' || role == 'organization') && canProfile) ||
        currentRoutes == Routes.bottonNavigation) {
      AppRoutes.appRouter.go(Routes.bottonNavigation);
    } else if ((role == 'user' && canProfile && canLocation) ||
        currentRoutes == Routes.interest) {
      AppRoutes.appRouter.go(Routes.interest);
    } else if ((role == 'user' && canProfile) ||
        currentRoutes == Routes.searchPlace) {
      print("Navigating to Search Place");
      AppRoutes.appRouter.go(Routes.searchPlace, extra: false);
    } else if (role == 'user' || currentRoutes == Routes.basicDetail) {
      AppRoutes.appRouter.go(Routes.basicDetail);
    } else if (role == 'blogger') {
      AppRoutes.appRouter.go(Routes.bloggerBasicDetails);
    } else if (role == 'organization') {
      AppRoutes.appRouter.go(Routes.organizationScreen1);
    } else {
      AppRoutes.appRouter.go(Routes.onboarding);
    }
  }

  Future<String> getValidToken() async {
    final storedToken = await SecureStorage.instance.read(
      AppStrings.accessToken,
    );

    // (A) If no token → return empty
    if (storedToken == null || storedToken.isEmpty) {
      return "";
    }

    // (B) Check expiry
    final isExpired = JwtDecoder.isExpired(storedToken);

    if (!isExpired) {
      // Token is still valid
      return storedToken;
    }

    // (C) Token expired → refresh token
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return "";

    // Bounded, and never allowed to throw: this runs on the splash path too,
    // and an uncaught error here left the caller's await hanging, stranding the
    // user on the splash screen. A null result falls through to the empty
    // return below, which routes to sign-in - the same as before.
    String? newToken;
    try {
      newToken = await user
          .getIdToken(true)
          .timeout(const Duration(seconds: 8), onTimeout: () => null);
    } catch (_) {
      newToken = null;
    }

    if (newToken != null && newToken.isNotEmpty) {
      await SecureStorage.instance.write(AppStrings.accessToken, newToken);
      return newToken;
    }

    return "";
  }

  void saveTokenInStorage({required String accessToken}) {
    emit(state.copyWith(accessToken: accessToken));
    SecureStorage.instance.write(AppStrings.accessToken, accessToken);
  }

  Future<UserData?> getUserProfile() async {
    emit(state.copyWith(getProfileApiStatus: ApiStatus.loading));

    try {
      final response = await UserRepository.getUserProfile();
      final userData = UserData.fromJson(response['data']);
      emit(
        state.copyWith(
          getProfileApiStatus: ApiStatus.success,
          userData: userData,
        ),
      );
      return userData;
    } catch (e) {
      AppSnackBar.show(text: e.getErrorMessage);

      emit(state.copyWith(getProfileApiStatus: ApiStatus.failed));
    }
    return null;
  }

  Future<String?> getTokenFromStorage() async {
    final accessToken = await SecureStorage.instance.read(
      AppStrings.accessToken,
    );
    if (accessToken?.isNotEmpty == true) {
      emit(state.copyWith(accessToken: accessToken));

      handleUserNavigation(accessToken: accessToken);
    } else {
      AppRoutes.appRouter.go(Routes.signWithPhoneNumber);
    }
    return null;
  }

  void checkIfUserLoggedIn() async {
    final token = await getValidToken();
    if (token.isNotEmpty) {
      emit(state.copyWith(accessToken: token));

      // Google Play requires a prominent disclosure before any runtime
      // permission is requested. The screen writes the flag and calls back in,
      // so the branches below run untouched on the second pass.
      if (await PermissionDisclosureGate.routeIfNeeded()) return;

      handleUserNavigation(accessToken: token);
      // getTokenFromStorage();
    } else {
      AppRoutes.appRouter.go(Routes.signWithPhoneNumber);
    }
  }

  // Future<void> saveFcm() async {
  //   try {
  //     final token = await FirebaseMessaging.instance.getToken();
  //     if (token != null) {
  //       // await DashboardPageRepo.saveFcm(token: token);
  //     }
  //     FirebaseMessaging.instance.onTokenRefresh.listen((fcmToken) async {
  //       // await DashboardPageRepo.saveFcm(token: fcmToken);
  //     }).onError((err) {
  //       logger.e(err);
  //     });
  //   } catch (e, st) {
  //     logger.e(e);
  //     logger.e(st);
  //   }
  // }

  Future<void> logOut() async {
    final GoogleSignIn googleSignIn = GoogleSignIn();

    // Capture cubit references BEFORE the async gaps so we don't read the
    // BuildContext after awaits.
    final ctx = navigatorKey.currentContext;
    final homeCubit = ctx?.read<HomeCubit>();
    final profileCubit = ctx?.read<ProfileCubit>();
    final createPostCubit = ctx?.read<CreatePostCubit>();
    final chatCubit = ctx?.read<ChatCubit>();
    final onboardingCubit = ctx?.read<OnboardingCubit>();
    final bottomNavCubit = ctx?.read<BottomNavigationCubit>();

    // 🔴 Sign out of Firebase FIRST. Otherwise FirebaseAuth.currentUser stays
    // valid and the AuthInterceptor regenerates + re-saves the access token via
    // getIdToken(true) on the next request, so clearing storage has no effect.
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    try {
      await googleSignIn.signOut();
    } catch (_) {}

    // Now clear local storage (await so it actually completes before nav).
    await SecureStorage.instance.deleteAll();

    emit(UserState.init());

    // Reset every account-scoped cubit so no data from the previous account
    // leaks into the next login (feed, profile, create-post media, chats,
    // onboarding, bottom-nav). AppCubit (theme/locale) is intentionally kept.
    homeCubit?.clearHomeCubit();
    profileCubit?.clearHomeCubit();
    createPostCubit?.reset();
    chatCubit?.clearHomeCubit();
    onboardingCubit?.clearHomeCubit();
    bottomNavCubit?.init();

    AppRoutes.appRouter.go(Routes.signWithPhoneNumber);
  }

  void onUserDataChange(UserData userData) {
    emit(state.copyWith(userData: userData));
  }

  void saveUserLastScreenRoutes(String route) async {
    await SecureStorage.instance.write(AppStrings.currentUserState, route);
  }

  void clearHomeCubit() {
    emit(UserState.init());
  }
}
