import 'dart:developer';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:around_you/constants/constants.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/core/user_notifier/user_cubit.dart';
import 'package:around_you/pages/bottom_navigation/domain/botton_navigation_cubit.dart';
import 'package:around_you/pages/chat/domain/chat_cubit.dart';
import 'package:around_you/pages/create_post/model/generated_preassigned_model.dart';
import 'package:around_you/pages/create_post/repository/create_post_repository.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/onboarding/domain/onboarding_state.dart';
import 'package:around_you/pages/onboarding/permissions/permission_disclosure_gate.dart';
import 'package:around_you/pages/onboarding/model/suggest_user_model.dart';
import 'package:around_you/pages/onboarding/repository/onboarding_repository.dart';
import 'package:around_you/pages/onboarding/widget/adult_content_pop.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/extensions/date_extensions.dart';
import 'package:around_you/utils/app_debouncer.dart';
import 'package:around_you/utils/storage_utils.dart';
import 'package:around_you/utils/validators.dart';
import 'package:around_you/utils/snack_bar.dart';
import 'package:around_you/utils/toast_util.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

class OnboardingCubit extends Cubit<OnboardingState> {
  OnboardingCubit() : super(OnboardingState.init()) {
    _appDeBouncer = AppDeBouncer(delay: const Duration(milliseconds: 800));
  }
  final GoogleSignIn googleSignIn = GoogleSignIn();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final OnboardingRepository onboardingRepository = OnboardingRepository();
  final CreatePostRepository createPostRepository = CreatePostRepository();
  late AppDeBouncer _appDeBouncer;
  final ImagePicker _picker = ImagePicker();
  // firebase google login
  // firebase google login
  Future<String?> signInWithGoogleAndGetFirebaseToken() async {
    emit(state.copyWith(googleLoginApiStatus: ApiStatus.loading));

    try {
      // 🚀 Force Google Account Picker
      await googleSignIn.signOut();
      // await googleSignIn.disconnect();

      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // 🔑 Sign in to Firebase using Google credentials
      final UserCredential userCredential = await _auth.signInWithCredential(
        credential,
      );

      final firebaseIdToken = await _completeFirebaseSignIn(
        userCredential,
      );
      emit(state.copyWith(googleLoginApiStatus: ApiStatus.success));
      return firebaseIdToken;
    } catch (e, stackTrace) {
      emit(state.copyWith(googleLoginApiStatus: ApiStatus.failed));
      log("❌ Google Sign-In Failed", error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// Everything that happens after a provider credential becomes a Firebase
  /// session: ID token, Firestore user document, and routing.
  ///
  /// Shared by Google and Apple so the two cannot drift. Lifted unchanged out
  /// of signInWithGoogleAndGetFirebaseToken; the caller emits its own success
  /// status afterwards, exactly as before.
  Future<String?> _completeFirebaseSignIn(UserCredential userCredential) async {
      final firebaseUser = userCredential.user;
      if (firebaseUser == null) throw Exception("Firebase user is null");

      // 🔥 Get fresh Firebase ID Token
      final String firebaseIdToken = await firebaseUser.getIdToken(true) ?? '';

      log("🔥 Firebase ID Token: $firebaseIdToken");

      // Save access token (temporary for API calls)
      await SecureStorage.instance.write(
        AppStrings.accessToken,
        firebaseIdToken,
      );

      emailChanged();

      // 🔍 Fetch user document from Firestore
      final userDoc =
          await FirebaseFirestore.instance
              .collection('users')
              .doc(firebaseUser.uid)
              .get();

      if (userDoc.exists) {
        final hasCompleted = userDoc.data()?['hasCompletedOnboarding'] ?? false;

        final userType = userDoc.data()?['type'] ?? '';

        // ⭐️ ALWAYS save user type (you asked for this)
        await SecureStorage.instance.write(AppStrings.userType, userType);

        // ⭐️ Update UI
        final context = navigatorKey.currentContext!;

        context.read<BottomNavigationCubit>().isUser(userType == 'user');
        context.read<HomeCubit>().userTypeStatus(ApiStatus.success);
        context.read<BottomNavigationCubit>().selectedIndex();

        if (hasCompleted) {
          // Only after successful login to main app flow.
          context.read<HomeCubit>().onUserType(userType);
          // Returning users came straight here without ever passing the
          // disclosure gate in checkIfUserLoggedIn, so signing in with an
          // existing account never showed it.
          if (await PermissionDisclosureGate.routeIfNeeded()) {
            emit(state.copyWith(googleLoginApiStatus: ApiStatus.success));
            return firebaseIdToken;
          }
          AppRoutes.appRouter.go(Routes.bottonNavigation);
        } else {
          navigatorKey.currentContext!.read<UserCubit>().checkIfUserLoggedIn();
        }
      } else {
        // ⭐️ First-time login → Create user document
        await createUserDocument(firebaseUser);

        if (await PermissionDisclosureGate.routeIfNeeded()) {
          emit(state.copyWith(googleLoginApiStatus: ApiStatus.success));
          return firebaseIdToken;
        }
        AppRoutes.appRouter.go(Routes.whatBringAroundYou);
      }

      return firebaseIdToken;
  }

  /// Sign in with Apple.
  ///
  /// Required by App Store Review Guideline 4.8 wherever a third-party login
  /// is offered, which Google Sign-In is.
  ///
  /// Apple hands over the user's name ONLY on the very first authorisation and
  /// never again, so it is written to the Firebase profile immediately —
  /// otherwise the account is left permanently nameless. Apple also lets
  /// people hide their real address, in which case the email is a private
  /// relay that still delivers.
  Future<String?> signInWithAppleAndGetFirebaseToken() async {
    emit(state.copyWith(appleLoginApiStatus: ApiStatus.loading));
    try {
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      final oauthCredential = OAuthProvider('apple.com').credential(
        idToken: appleCredential.identityToken,
        accessToken: appleCredential.authorizationCode,
      );

      final userCredential = await _auth.signInWithCredential(oauthCredential);

      // First authorisation only: Apple will not send these again.
      final given = appleCredential.givenName ?? '';
      final family = appleCredential.familyName ?? '';
      final fullName = [given, family].where((p) => p.isNotEmpty).join(' ');
      if (fullName.isNotEmpty &&
          (userCredential.user?.displayName ?? '').isEmpty) {
        await userCredential.user?.updateDisplayName(fullName);
        await userCredential.user?.reload();
      }

      final firebaseIdToken = await _completeFirebaseSignIn(userCredential);
      emit(state.copyWith(appleLoginApiStatus: ApiStatus.success));
      return firebaseIdToken;
    } on SignInWithAppleAuthorizationException catch (e) {
      // Cancelling is not a failure; treat it as a no-op so the button resets
      // without showing an error.
      emit(
        state.copyWith(
          appleLoginApiStatus:
              e.code == AuthorizationErrorCode.canceled
                  ? ApiStatus.int
                  : ApiStatus.failed,
        ),
      );
      return null;
    } catch (e, stackTrace) {
      emit(state.copyWith(appleLoginApiStatus: ApiStatus.failed));
      log("Apple Sign-In failed", error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// The FCM token, or null when the device cannot give one yet.
  ///
  /// On iOS getToken() throws [firebase_messaging/apns-token-not-set] until
  /// APNs has registered the device, which needs the aps-environment
  /// entitlement, a real device, and a network round trip. That threw inside
  /// the try block of every profile-creation method, so a missing push token
  /// silently aborted sign-up — the screen never advanced. Android has no such
  /// step, which is why it only happened on iOS.
  ///
  /// A push token is not worth failing account creation over: the account is
  /// created without one, and the token is sent on the next profile update or
  /// refresh.
  Future<String?> _fcmTokenOrNull() async {
    try {
      final messaging = FirebaseMessaging.instance;

      // iOS hands FCM the APNs token asynchronously after launch, and
      // getToken() throws apns-token-not-set until it arrives. Waiting briefly
      // wins the race in the normal case rather than giving up on a token the
      // device is about to produce.
      //
      // Deliberately NOT calling requestPermission here: that belongs to the
      // permission disclosure screen, which Google Play requires to precede
      // the system dialog. Asking from inside a token helper would put the
      // prompt in the middle of sign-up with no explanation.
      //
      // Capped at about two seconds. This runs while the user waits on the
      // Continue button, and a missing token is survivable — it is picked up
      // on the next profile update — whereas a long freeze is not.
      // The iOS Simulator never receives an APNs token — Apple does not
      // implement it there — so polling would burn two seconds on every
      // sign-up during development waiting for something that cannot arrive.
      final onSimulator =
          Platform.environment.containsKey('SIMULATOR_DEVICE_NAME');

      if (defaultTargetPlatform == TargetPlatform.iOS && !onSimulator) {
        for (var attempt = 0; attempt < 5; attempt++) {
          if (await messaging.getAPNSToken() != null) break;
          await Future.delayed(const Duration(milliseconds: 400));
        }
      }

      return await messaging.getToken();
    } catch (e) {
      // Expected on the Simulator and on a device whose provisioning profile
      // does not yet grant aps-environment. Not a failure: the account is
      // created without a push token and it is sent on the next update.
      log('No push token available, continuing without one: $e');
      return null;
    }
  }

  Future<void> createUserDocument(User? user) async {
    final userDocRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user?.uid);

    final doc = await userDocRef.get();
    if (!doc.exists) {
      // Create the user document with initial data
      await userDocRef.set({
        'name': user?.displayName ?? '',
        'photoUrl': user?.photoURL ?? '',
        'email': user?.email ?? '',

        'createdAt': FieldValue.serverTimestamp(),
      });
      navigatorKey.currentContext!.read<ChatCubit>().currentUserId(
        user?.uid ?? '',
      );
    }
  }

  Future<void> updateTheUserType(String userType) async {
    final User? user = _auth.currentUser;
    final userDocRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user?.uid);

    final doc = await userDocRef.get();
    if (doc.exists) {
      // Create the user document with initial data
      await userDocRef.update({'type': userType});
      navigatorKey.currentContext!.read<ChatCubit>().currentUserId(
        user?.uid ?? '',
      );
    }
  }

  Future<void> onboardingCompleted() async {
    final User? user = _auth.currentUser;
    final userDocRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user?.uid);

    final doc = await userDocRef.get();
    if (doc.exists) {
      // Create the user document with initial data
      await userDocRef.update({'hasCompletedOnboarding': true});
      navigatorKey.currentContext!.read<ChatCubit>().currentUserId(
        user?.uid ?? '',
      );
    }
  }

  void onWhatBringChnaged(int index) {
    emit(state.copyWith(whatBringIndex: index));
  }

  void onDobTapped() async {
    final dob = await showDatePicker(
      context: navigatorKey.currentState!.context,
      // Calendar only: this drops the pencil/keyboard toggle that switched the
      // dialog to free text entry. Typed dates bypassed the firstDate/lastDate
      // range the calendar enforces, so the age limit below could be sidestepped.
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      firstDate: DateTime(1940),
      lastDate: DateTime(
        DateTime.now().year - 13,
        DateTime.now().month,
        DateTime.now().day,
      ),
    );
    if (dob != null) {
      onDobChanged(DateFormat('dd-MM-yyyy').format(dob));
    }
  }

  void onDobChanged(String? value) {
    state.dobController.value.text = value ?? '';
    if (value?.isNotEmpty == true && state.dobController.error.isNotEmpty) {
      emit(
        state.copyWith(dobController: state.dobController.copyWith(error: '')),
      );
    }
  }

  void onNameChanged() {
    emit(
      state.copyWith(nameController: state.nameController.copyWith(error: '')),
    );
  }

  void onUserName() {
    emit(
      state.copyWith(
        usernameController: state.usernameController.copyWith(error: ''),
        nameAvailability: NameAvailability.idle,
      ),
    );
    _appDeBouncer(() {
      if (state.usernameController.value.text.trim().isNotEmpty) {
        // On debounce: fetch suggestions AND check availability of the typed
        // name (the latter drives the green check + Continue button).
        seggestUserName();
        checkUserNameAvailability();
      }
    });
  }

  void onSuggestUserNameTapped(String value) {
    emit(
      state.copyWith(
        usernameController: state.usernameController.copyWith(
          value: TextEditingController(text: value),
          error: '',
        ),
        nameAvailability: NameAvailability.idle,
      ),
    );
    // Doc: after tapping a suggestion, re-run /check before create.
    checkUserNameAvailability();
  }

  void onGenderChanged(String value) {
    emit(
      state.copyWith(
        genderController: state.genderController.copyWith(
          value: TextEditingController(text: value),
        ),
      ),
    );
  }

  void seggestUserName() async {
    emit(state.copyWith(suggestUserNameApiStatus: ApiStatus.loading));
    try {
      final response = await onboardingRepository.suggestUserName(
        search: state.usernameController.value.text,
      );
      final data = SuggestUserNameModel.fromJson(response);
      emit(
        state.copyWith(
          suggestUserNameApiStatus: ApiStatus.success,
          suggestUserNameModel: data,
        ),
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(state.copyWith(suggestUserNameApiStatus: ApiStatus.failed));
    }
  }

  // ---------------- Username / handle availability ----------------

  /// Local UX validation (doc §6). Returns an error message, or null if valid.
  String? _handleValidationError(String raw) {
    final name = raw.trim();
    if (name.isEmpty) return 'This field is required';
    if (name.length < 3 || name.length > 15) {
      return 'Use 3 to 15 characters';
    }
    if (!RegExp(r'^[a-zA-Z0-9._]+$').hasMatch(name)) {
      return 'Only letters, numbers, "." and "_" are allowed';
    }
    if (RegExp(r'^[._]+$').hasMatch(name)) {
      return 'Name cannot be only "." or "_"';
    }
    return null;
  }

  /// /check returns { "bool": true } when TAKEN, { "bool": false } when free.
  bool _isNameTaken(dynamic response) =>
      response is Map<String, dynamic> && response['bool'] == true;

  /// Returns true only when the username is confirmed available.
  Future<bool> checkUserNameAvailability() async {
    final name = state.usernameController.value.text.trim();
    final validationError = _handleValidationError(name);
    if (validationError != null) {
      emit(
        state.copyWith(
          nameAvailability: NameAvailability.idle,
          usernameController: state.usernameController.copyWith(
            error: validationError,
          ),
        ),
      );
      return false;
    }
    emit(state.copyWith(nameAvailability: NameAvailability.checking));
    try {
      final response = await onboardingRepository.checkUserName(search: name);
      final taken = _isNameTaken(response);
      emit(
        state.copyWith(
          nameAvailability:
              taken ? NameAvailability.taken : NameAvailability.available,
          usernameController: state.usernameController.copyWith(
            error: taken ? 'This username is already taken' : '',
          ),
        ),
      );
      return !taken;
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(
        state.copyWith(
          nameAvailability: NameAvailability.error,
          usernameController: state.usernameController.copyWith(
            error: 'Could not check name. Please retry.',
          ),
        ),
      );
      return false;
    }
  }

  /// Returns true only when the blogger handle is confirmed available.
  Future<bool> checkBloggerHandleAvailability() async {
    final name = state.companyHandle.value.text.trim();
    final validationError = _handleValidationError(name);
    if (validationError != null) {
      emit(
        state.copyWith(
          nameAvailability: NameAvailability.idle,
          companyHandle: state.companyHandle.copyWith(error: validationError),
        ),
      );
      return false;
    }
    emit(state.copyWith(nameAvailability: NameAvailability.checking));
    try {
      final response = await onboardingRepository.checkBloggerHandle(
        search: name,
      );
      final taken = _isNameTaken(response);
      emit(
        state.copyWith(
          nameAvailability:
              taken ? NameAvailability.taken : NameAvailability.available,
          companyHandle: state.companyHandle.copyWith(
            error: taken ? 'This handle is already taken' : '',
          ),
        ),
      );
      return !taken;
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(
        state.copyWith(
          nameAvailability: NameAvailability.error,
          companyHandle: state.companyHandle.copyWith(
            error: 'Could not check handle. Please retry.',
          ),
        ),
      );
      return false;
    }
  }

  /// Returns true only when the organization handle is confirmed available.
  Future<bool> checkOrganizationHandleAvailability() async {
    final name = state.companyHandle.value.text.trim();
    final validationError = _handleValidationError(name);
    if (validationError != null) {
      emit(
        state.copyWith(
          nameAvailability: NameAvailability.idle,
          companyHandle: state.companyHandle.copyWith(error: validationError),
        ),
      );
      return false;
    }
    emit(state.copyWith(nameAvailability: NameAvailability.checking));
    try {
      final response = await onboardingRepository.checkOrganizationHandel(
        search: name,
      );
      final taken = _isNameTaken(response);
      emit(
        state.copyWith(
          nameAvailability:
              taken ? NameAvailability.taken : NameAvailability.available,
          companyHandle: state.companyHandle.copyWith(
            error: taken ? 'This handle is already taken' : '',
          ),
        ),
      );
      return !taken;
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(
        state.copyWith(
          nameAvailability: NameAvailability.error,
          companyHandle: state.companyHandle.copyWith(
            error: 'Could not check handle. Please retry.',
          ),
        ),
      );
      return false;
    }
  }

  void assignRole() async {
    emit(state.copyWith(assignRoleApiStatus: ApiStatus.loading));
    try {
      await onboardingRepository.assignUserRole();
      emit(state.copyWith(assignRoleApiStatus: ApiStatus.success));
      AppRoutes.appRouter.go(Routes.basicDetail);
      await SecureStorage.instance.write(AppStrings.userType, 'user');
      updateTheUserType("user");
      forceRefreshToken();
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(state.copyWith(assignRoleApiStatus: ApiStatus.failed));
    }
  }

  void assignOrganizationRole() async {
    emit(state.copyWith(assignRoleApiStatus: ApiStatus.loading));
    try {
      await onboardingRepository.assignOrganizationRole();
      emit(state.copyWith(assignRoleApiStatus: ApiStatus.success));
      AppRoutes.appRouter.go(Routes.organizationScreen1);
      await SecureStorage.instance.write(AppStrings.userType, 'organization');
      updateTheUserType("organization");
      forceRefreshToken();
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(state.copyWith(assignRoleApiStatus: ApiStatus.failed));
    }
  }

  void assignBloggerRole() async {
    emit(state.copyWith(assignRoleApiStatus: ApiStatus.loading));
    try {
      await onboardingRepository.assignBloggerRole();
      emit(state.copyWith(assignRoleApiStatus: ApiStatus.success));
      AppRoutes.appRouter.go(Routes.bloggerBasicDetails);
      await SecureStorage.instance.write(AppStrings.userType, 'blogger');
      updateTheUserType("blogger");
      forceRefreshToken();
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(state.copyWith(assignRoleApiStatus: ApiStatus.failed));
    }
  }

  bool get isValidBasicDetail {
    final name = state.nameController.value.text.isNotEmpty;
    final username = state.usernameController.value.text.isNotEmpty;
    final dob = state.dobController.value.text.isNotEmpty;
    final gender = state.genderController.value.text.isNotEmpty;
    if (!name) {
      emit(
        state.copyWith(
          nameController: state.nameController.copyWith(
            error: 'Please Enter Name',
          ),
        ),
      );
    }
    if (!username) {
      emit(
        state.copyWith(
          usernameController: state.usernameController.copyWith(
            error: 'Please Enter User Name',
          ),
        ),
      );
    }
    if (!dob) {
      emit(
        state.copyWith(
          dobController: state.dobController.copyWith(
            error: 'Please Select Date of Birth',
          ),
        ),
      );
    }
    if (!gender) {
      emit(
        state.copyWith(
          genderController: state.genderController.copyWith(
            error: 'Please Select Gender',
          ),
        ),
      );
    }
    return name && username && gender && dob;
  }

  void createProfile() async {
    // Ignore repeat taps while the create call is already in flight.
    //
    // CustomButtonWidget looks like it guards this, but its check is
    // `currentFunction is Future Function()` against a VoidCallback, which is
    // never true — so every tap runs the callback. The guard has to live here,
    // where the in-flight state actually is. The button deliberately keeps
    // working and visible; only the duplicate request is dropped.
    if (state.basicDetailApiStatus.isLoading) return;
    if (isValidBasicDetail) {
      emit(state.copyWith(basicDetailApiStatus: ApiStatus.loading));
      // Re-check availability right before create (covers a self-typed name
      // not picked from suggestions, or one taken since the last check).
      final available = await checkUserNameAvailability();
      if (!available) {
        emit(state.copyWith(basicDetailApiStatus: ApiStatus.failed));
        return;
      }
      try {
        final String? token = await _fcmTokenOrNull();
        await onboardingRepository.createUserProfile(
          name: state.nameController.value.text.trim(),
          userName: state.usernameController.value.text.trim(),
          dob: state.dobController.value.text.trim(),
          gender: state.genderController.value.text,
          fcm: token ?? '',
          profile: state.genratePreAssignedUrlModel?.publicUrl ?? '',
        );
        emit(state.copyWith(basicDetailApiStatus: ApiStatus.success));
        AppRoutes.appRouter.go(Routes.searchPlace, extra: false);
        onNameAndProfileUpdate(
          state.nameController.value.text.trim(),
          state.genratePreAssignedUrlModel?.publicUrl ?? '',
        );
      } catch (e) {
        log(e.getErrorMessage ?? '');
        // 409 => username taken at create (even if /check was false moments
        // ago). Stay on screen, flag the field, and refresh suggestions.
        if (e.getStatusCode == 409) {
          emit(
            state.copyWith(
              basicDetailApiStatus: ApiStatus.failed,
              nameAvailability: NameAvailability.taken,
              usernameController: state.usernameController.copyWith(
                error: 'This username is already taken',
              ),
            ),
          );
          seggestUserName();
        } else {
          emit(state.copyWith(basicDetailApiStatus: ApiStatus.failed));
        }
      }
    }
  }

  void updateUserProfile({
    double? lat,
    double? long,
    List<String>? intrest,
  }) async {
    emit(state.copyWith(updateUserApiStatus: ApiStatus.loading));

    try {
      if (lat != null) {
        final instance = SecureStorage.instance;
        instance.write(AppStrings.lat, lat.toString());
        instance.write(AppStrings.long, long.toString());
      }
      await onboardingRepository.updateUserProfile(
        lat: lat,
        long: long,
        intrest: intrest,
      );
      emit(state.copyWith(updateUserApiStatus: ApiStatus.success));
      if (intrest?.isNotEmpty == true) {
        onboardingCompleted();
        AppRoutes.appRouter.go(Routes.bottonNavigation);
      }
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(state.copyWith(updateUserApiStatus: ApiStatus.failed));
    }
  }

  void onSelectedIntrest(String value) {
    List<String> selectedValue = List.of(state.selectedInterse);
    if (selectedValue.contains(value)) {
      selectedValue.remove(value);
    } else {
      selectedValue.add(value);
    }
    emit(state.copyWith(selectedInterse: selectedValue));
  }

  Future<void> pickImage({
    bool? isUserPost,
    bool? isOrgsPost,
    bool? isblogger,
  }) async {
    try {
      final pickedFile = await _picker.pickImage(source: ImageSource.gallery);

      if (pickedFile != null) {
        // Clear the previous verdict as the new image is staged, so the flag
        // describes THIS picture and nothing else. Without it a rejected photo
        // would keep the save button disabled even after the user chose a
        // clean one, and the check below would be racing a stale `true`.
        emit(
          state.copyWith(
            selectedProfilePicPath: pickedFile.path,
            containAdultContent: false,
          ),
        );
        if (isUserPost ?? false) {
          createPost();
        }
        if (isOrgsPost ?? false) {
          createOrganizationProfile();
        }
        if (isblogger ?? false) {
          createBlogProfile();
        }
      }
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  /// Remove the currently selected profile picture (local preview + the
  /// uploaded URL), so onboarding submits without a profile picture.
  void removeProfilePic() {
    emit(
      state.copyWith(
        clearProfilePic: true,
        createPostApiStatus: ApiStatus.int,
      ),
    );
  }

  void createPost() async {
    emit(state.copyWith(createPostApiStatus: ApiStatus.loading));
    try {
      final extension = getFileExtension(state.selectedProfilePicPath);
      final response = await createPostRepository.generatePreassignedUrl(
        extension: extension,
      );
      final data = GenratePreAssignedUrlModel.fromJson(response);
      emit(state.copyWith(genratePreAssignedUrlModel: data));
      uploadToS3(isUserPost: true);
    } catch (e) {
      emit(state.copyWith(createPostApiStatus: ApiStatus.failed));
    }
  }

  void createOrganizationProfile() async {
    emit(state.copyWith(createPostApiStatus: ApiStatus.loading));
    try {
      final extension = getFileExtension(state.selectedProfilePicPath);
      final response = await createPostRepository
          .generateOrganizationPreassignedUrl(
            extension: extension,
            folder: "organization-profiles",
          );
      final data = GenratePreAssignedUrlModel.fromJson(response);
      emit(state.copyWith(genratePreAssignedUrlModel: data));
      uploadToS3(isOrgsPost: true);
    } catch (e) {
      emit(state.copyWith(createPostApiStatus: ApiStatus.failed));
    }
  }

  void createBlogProfile() async {
    emit(state.copyWith(createPostApiStatus: ApiStatus.loading));
    try {
      final extension = getFileExtension(state.selectedProfilePicPath);
      final response = await createPostRepository.generateBloggerPreassignedUrl(
        extension: extension,
        folder: "blogger-profiles",
      );
      final data = GenratePreAssignedUrlModel.fromJson(response);
      emit(state.copyWith(genratePreAssignedUrlModel: data));
      uploadToS3(isBlogger: true);
    } catch (e) {
      emit(state.copyWith(createPostApiStatus: ApiStatus.failed));
    }
  }

  void uploadToS3({bool? isUserPost, bool? isOrgsPost, bool? isBlogger}) async {
    try {
      final extension = getFileExtension(state.selectedProfilePicPath);
      final mimeType = _getMimeType('.$extension'); // e.g., "image/jpeg"
      final imageFile = File(state.selectedProfilePicPath);

      final uploadUrl = state.genratePreAssignedUrlModel?.uploadUrl;
      if (uploadUrl == null || uploadUrl.isEmpty) {
        throw Exception("Upload URL is missing");
      }

      final response = await http.put(
        Uri.parse(uploadUrl),
        headers: {
          'Content-Type': mimeType, // Must match what S3 expects
        },
        body: await imageFile.readAsBytes(),
      );

      if (response.statusCode == 200) {
        emit(state.copyWith(createPostApiStatus: ApiStatus.success));
        if (isUserPost ?? false) {
          checkTheAdultContent();
        }
        if (isOrgsPost ?? false) {
          checkTheAdultContentOrganization();
        }
        if (isBlogger ?? false) {
          checkTheAdultContentBlogger();
        }
      } else {
        throw Exception("Upload failed");
      }
    } catch (e) {
      ToastUtil.showAPIErrorToast(message: e.toString());
    }
  }

  void checkTheAdultContent() async {
    emit(state.copyWith(adultContentApiStatus: ApiStatus.loading));
    try {
      final response = await createPostRepository.checkAdultContent(
        state.genratePreAssignedUrlModel?.publicUrl ?? '',
      );
      emit(
        state.copyWith(
          adultContentApiStatus: ApiStatus.success,
          containAdultContent: response['Adult_Content'] ?? false,
        ),
      );
      if (response['Adult_Content'] ?? false) {
        AdultContentPop.show(
          context: navigatorKey.currentContext!,
          isCaption: false,
          isComment: false,
        );
      }
    } catch (e) {
      emit(state.copyWith(adultContentApiStatus: ApiStatus.failed));
    }
  }

  void checkTheAdultContentOrganization() async {
    emit(state.copyWith(adultContentApiStatus: ApiStatus.loading));
    try {
      final response = await createPostRepository.checkAdultContentOrganization(
        state.genratePreAssignedUrlModel?.publicUrl ?? '',
      );
      emit(
        state.copyWith(
          adultContentApiStatus: ApiStatus.success,
          containAdultContent: response['Adult_Content'] ?? false,
        ),
      );
      if (response['Adult_Content'] ?? false) {
        AdultContentPop.show(
          context: navigatorKey.currentContext!,
          isCaption: false,
          isComment: false,
        );
      }
    } catch (e) {
      emit(state.copyWith(adultContentApiStatus: ApiStatus.failed));
    }
  }

  void checkTheAdultContentBlogger() async {
    emit(state.copyWith(adultContentApiStatus: ApiStatus.loading));
    try {
      final response = await createPostRepository.checkAdultContentBlogger(
        state.genratePreAssignedUrlModel?.publicUrl ?? '',
      );
      emit(
        state.copyWith(
          adultContentApiStatus: ApiStatus.success,
          containAdultContent: response['Adult_Content'] ?? false,
        ),
      );
      if (response['Adult_Content'] ?? false) {
        AdultContentPop.show(
          context: navigatorKey.currentContext!,
          isCaption: false,
          isComment: false,
        );
      }
    } catch (e) {
      emit(state.copyWith(adultContentApiStatus: ApiStatus.failed));
    }
  }

  String getFileExtension(String path) {
    return path.split('.').last;
  }

  String _getMimeType(String ext) {
    switch (ext.toLowerCase()) {
      case ".jpg":
      case ".jpeg":
        return "image/jpeg";
      case ".png":
        return "image/png";
      case ".mp4":
        return "video/mp4";
      default:
        return "application/octet-stream";
    }
  }

  void onCompanyNameChanged() {
    emit(state.copyWith(companyName: state.companyName.copyWith(error: '')));
  }

  void onCompanyPhoneNumberChanged() {
    // Cleared the error on companyName, not the phone field, so the
    // validation message never went away as the user corrected it.
    emit(
      state.copyWith(
        companyPhoneNumber: state.companyPhoneNumber.copyWith(error: ''),
      ),
    );
  }

  void onCompanyEmailChanged() {
    emit(state.copyWith(companyName: state.companyName.copyWith(error: '')));
  }

  void onCompanyhandleChanged() {
    emit(
      state.copyWith(
        companyHandle: state.companyHandle.copyWith(error: ''),
        nameAvailability: NameAvailability.idle,
      ),
    );
    _appDeBouncer(() {
      if (state.companyHandle.value.text.trim().isNotEmpty) {
        suggestOrgsName();
        checkOrganizationHandleAvailability();
      }
    });
  }

  void onBloggerhandleChanged() {
    emit(
      state.copyWith(
        companyHandle: state.companyHandle.copyWith(error: ''),
        nameAvailability: NameAvailability.idle,
      ),
    );
    _appDeBouncer(() {
      if (state.companyHandle.value.text.trim().isNotEmpty) {
        suggestBloggerName();
        checkBloggerHandleAvailability();
      }
    });
  }

  void onCompanyBioChanged() {
    emit(state.copyWith(companyName: state.companyName.copyWith(error: '')));
  }

  void onCompanyTypeChanged(String value, int index) {
    emit(
      state.copyWith(
        companyType: state.companyType.copyWith(value: value),
        companyTypeIndex: index,
      ),
    );
  }

  void onOrgLocationSelected(LatLng selectedLocation) {
    emit(state.copyWith(orgSelectedLocation: selectedLocation));
  }

  void onOrgPlaceControllerChanged(String value) {
    emit(
      state.copyWith(
        orgPlaceController: state.orgPlaceController.copyWith(
          value: TextEditingController(text: value),
        ),
      ),
    );
  }

  /// India bounds — same as create post place search.
  bool _isWithinIndia(double lat, double lon) {
    const latMin = 8.0667, latMax = 37.1000;
    const lonMin = 68.1167, lonMax = 97.4167;
    return lat >= latMin && lat <= latMax && lon >= lonMin && lon <= lonMax;
  }

  Future<void> fillOrgSearchWithCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        AppSnackBar.show(text: 'Please turn on location services.');
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          AppSnackBar.show(text: 'Location permission denied.');
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        AppSnackBar.show(
          text: 'Location permission permanently denied. Enable in settings.',
        );
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final lat = position.latitude;
      final lon = position.longitude;
      if (!_isWithinIndia(lat, lon)) {
        AppSnackBar.show(text: 'Please select a location within India.');
        return;
      }
      onOrgLocationSelected(LatLng(lat, lon));
      final placemarks = await placemarkFromCoordinates(lat, lon);
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final parts = <String>[
          if (place.name != null && place.name!.trim().isNotEmpty)
            place.name!.trim(),
          if (place.locality != null && place.locality!.trim().isNotEmpty)
            place.locality!.trim(),
          if (place.administrativeArea != null &&
              place.administrativeArea!.trim().isNotEmpty)
            place.administrativeArea!.trim(),
          if (place.country != null && place.country!.trim().isNotEmpty)
            place.country!.trim(),
        ];
        final addr = parts.join(', ');
        onOrgPlaceControllerChanged(
          addr.isNotEmpty
              ? addr
              : '${lat.toStringAsFixed(5)}, ${lon.toStringAsFixed(5)}',
        );
      } else {
        onOrgPlaceControllerChanged(
          '${lat.toStringAsFixed(5)}, ${lon.toStringAsFixed(5)}',
        );
      }
    } catch (e, st) {
      log('fillOrgSearchWithCurrentLocation: $e', stackTrace: st);
      AppSnackBar.show(text: 'Could not get current location.');
    }
  }

  /// Geocode a manually entered address and store lat/lng + place name for the org profile API.
  Future<void> geocodeManualOrganizationAddress(String rawAddress) async {
    final address = rawAddress.trim();
    if (address.length < 5) {
      return;
    }
    emit(state.copyWith(manualOrgGeocodeLoading: true));
    try {
      final query =
          address.toLowerCase().contains('india') ? address : '$address, India';
      final locations = await locationFromAddress(query);
      if (locations.isEmpty) {
        AppSnackBar.show(
          text: 'Could not find that address. Add area, city, or PIN code.',
        );
        return;
      }
      final loc = locations.first;
      final lat = loc.latitude;
      final lon = loc.longitude;
      if (!_isWithinIndia(lat, lon)) {
        AppSnackBar.show(text: 'Please enter a location within India.');
        return;
      }
      onOrgLocationSelected(LatLng(lat, lon));
      onOrgPlaceControllerChanged(address);
    } catch (e, st) {
      log('geocodeManualOrganizationAddress: $e', stackTrace: st);
      AppSnackBar.show(
        text: 'Could not look up that address. Try a fuller address.',
      );
    } finally {
      emit(state.copyWith(manualOrgGeocodeLoading: false));
    }
  }

  void createCompanyProfile() async {
    // Ignore repeat taps while the create call is already in flight.
    //
    // CustomButtonWidget looks like it guards this, but its check is
    // `currentFunction is Future Function()` against a VoidCallback, which is
    // never true — so every tap runs the callback. The guard has to live here,
    // where the in-flight state actually is. The button deliberately keeps
    // working and visible; only the duplicate request is dropped.
    if (state.companyProfileApiStatus.isLoading) return;
    // Refuse outright, not just via the disabled button: the button is a UI
    // affordance and this is a moderation control. The flag is re-set by the
    // check that runs after every new upload, so choosing a clean photo
    // clears it rather than locking the account out.
    if (state.profilePhotoScanPending) {
      // Still uploading or scanning. Saving now would attach the previous
      // photo URL and skip the check entirely.
      AppSnackBar.show(text: 'Please wait while your photo is checked.');
      return;
    }
    if (state.containAdultContent) {
      AdultContentPop.show(
        context: navigatorKey.currentContext!,
        isCaption: false,
        isComment: false,
      );
      return;
    }
    if (state.companyTypeIndex < 0) {
      AppSnackBar.show(text: 'Please select your organization type.');
      return;
    }
    final isRealEstateAndPg =
        state.companyType.value == kOrganizationTypeRealEstateAndPg;
    if (!isRealEstateAndPg) {
      if (state.orgSelectedLocation == null ||
          state.orgPlaceController.value.text.trim().isEmpty) {
        AppSnackBar.show(
          text: 'Please search and select your organization location.',
        );
        return;
      }
    }
    // The field caps typing at 10 digits, but nothing stopped an empty
    // or part-typed number being submitted.
    // final phoneError = Validators.phoneNumber(
    //   state.companyPhoneNumber.value.text,
    // );
    // if (phoneError != null) {
    //   emit(
    //     state.copyWith(
    //       companyPhoneNumber: state.companyPhoneNumber.copyWith(
    //         error: phoneError,
    //       ),
    //     ),
    //   );
    //   AppSnackBar.show(text: phoneError);
    //   return;
    // }

    // NEW VALIDATION - PHONE NUMBER OPTIONAL FOR ORGANIZATION
    // Empty number is allowed.
    // If a number is entered, it must be valid.

    final companyPhone = state.companyPhoneNumber.value.text.trim();

    if (companyPhone.isNotEmpty) {
      final phoneError = Validators.phoneNumber(companyPhone);

      if (phoneError != null) {
        emit(
          state.copyWith(
            companyPhoneNumber: state.companyPhoneNumber.copyWith(
              error: phoneError,
            ),
          ),
        );
        AppSnackBar.show(text: phoneError);
        return;
      }
    }

    emit(state.copyWith(companyProfileApiStatus: ApiStatus.loading));
    // Re-check handle availability right before create.
    final available = await checkOrganizationHandleAvailability();
    if (!available) {
      emit(state.copyWith(companyProfileApiStatus: ApiStatus.failed));
      return;
    }
    try {
      final String? token = await _fcmTokenOrNull();
      final double? latitude;
      final double? longitude;
      final String? placeName;
      // if (isRealEstateAndPg) {
      //   latitude = null;
      //   longitude = null;
      //   placeName = null;
      // } else {
      final selected = state.orgSelectedLocation!;
      latitude = selected.latitude;
      longitude = selected.longitude;
      placeName = state.orgPlaceController.value.text.trim();
      // }
      await onboardingRepository.createCompanyProfile(
        bio: state.companyBio.value.text.trim(),
        name: state.companyName.value.text.trim(),
        type: state.companyTypeIndex + 1,
        fcmToken: token ?? '',
        handle: state.companyHandle.value.text.trim(),
        email: state.companyEmail.value.text.trim(),
        phoneNumber: state.companyPhoneNumber.value.text.trim(),
        profile: state.genratePreAssignedUrlModel?.publicUrl ?? '',
        latitude: latitude,
        longitude: longitude,
        placeName: placeName,
      );
      // addAdditionalInfo();
      emit(state.copyWith(companyProfileApiStatus: ApiStatus.success));
      onboardingCompleted();
      AppRoutes.appRouter.go(Routes.bottonNavigation);
      onNameAndProfileUpdate(
        state.companyName.value.text.trim(),
        state.genratePreAssignedUrlModel?.publicUrl ?? '',
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
      final msg = e.getErrorMessage ?? '';
      if (e.getStatusCode == 409 && msg.toLowerCase().contains('handle')) {
        // 409 taken => flag the handle and refresh suggestions.
        emit(
          state.copyWith(
            companyProfileApiStatus: ApiStatus.failed,
            nameAvailability: NameAvailability.taken,
            companyHandle: state.companyHandle.copyWith(
              error: 'This handle is already taken',
            ),
          ),
        );
        suggestOrgsName();
      } else {
        // 409 "other" (adult pic / org exists) or any other error => surface it.
        if (msg.isNotEmpty) AppSnackBar.show(text: msg);
        emit(state.copyWith(companyProfileApiStatus: ApiStatus.failed));
      }
    }
  }

  void createBolgsProfile() async {
    // Ignore repeat taps while the create call is already in flight.
    //
    // CustomButtonWidget looks like it guards this, but its check is
    // `currentFunction is Future Function()` against a VoidCallback, which is
    // never true — so every tap runs the callback. The guard has to live here,
    // where the in-flight state actually is. The button deliberately keeps
    // working and visible; only the duplicate request is dropped.
    if (state.companyProfileApiStatus.isLoading) return;
    // Refuse outright, not just via the disabled button: the button is a UI
    // affordance and this is a moderation control. The flag is re-set by the
    // check that runs after every new upload, so choosing a clean photo
    // clears it rather than locking the account out.
    if (state.profilePhotoScanPending) {
      // Still uploading or scanning. Saving now would attach the previous
      // photo URL and skip the check entirely.
      AppSnackBar.show(text: 'Please wait while your photo is checked.');
      return;
    }
    if (state.containAdultContent) {
      AdultContentPop.show(
        context: navigatorKey.currentContext!,
        isCaption: false,
        isComment: false,
      );
      return;
    }
    emit(state.copyWith(companyProfileApiStatus: ApiStatus.loading));
    // Re-check handle availability right before create.
    final available = await checkBloggerHandleAvailability();
    if (!available) {
      emit(state.copyWith(companyProfileApiStatus: ApiStatus.failed));
      return;
    }
    try {
      final String? token = await _fcmTokenOrNull();
      await onboardingRepository.createBloggerProfile(
        bio: state.companyBio.value.text.trim(),
        name: state.companyName.value.text.trim(),

        fcmToken: token ?? '',
        handle: state.companyHandle.value.text.trim(),
        email: state.companyEmail.value.text.trim(),

        profile: state.genratePreAssignedUrlModel?.publicUrl ?? '',
      );
      emit(state.copyWith(companyProfileApiStatus: ApiStatus.success));
      onboardingCompleted();
      AppRoutes.appRouter.go(Routes.bottonNavigation);
      onNameAndProfileUpdate(
        state.companyName.value.text.trim(),
        state.genratePreAssignedUrlModel?.publicUrl ?? '',
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
      final msg = e.getErrorMessage ?? '';
      if (e.getStatusCode == 409) {
        // 409 => blogger_handle taken at create. Flag field, refresh suggests.
        emit(
          state.copyWith(
            companyProfileApiStatus: ApiStatus.failed,
            nameAvailability: NameAvailability.taken,
            companyHandle: state.companyHandle.copyWith(
              error: 'This handle is already taken',
            ),
          ),
        );
        suggestBloggerName();
      } else {
        if (msg.isNotEmpty) AppSnackBar.show(text: msg);
        emit(state.copyWith(companyProfileApiStatus: ApiStatus.failed));
      }
    }
  }

  void suggestOrgsName() async {
    emit(state.copyWith(suggestUserNameApiStatus: ApiStatus.loading));
    try {
      final response = await onboardingRepository.suggestOrgsName(
        search: state.companyHandle.value.text,
      );
      final data = SuggestUserNameModel.fromJson(response);
      emit(
        state.copyWith(
          suggestUserNameApiStatus: ApiStatus.success,
          suggestUserNameModel: data,
        ),
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(state.copyWith(suggestUserNameApiStatus: ApiStatus.failed));
    }
  }

  void suggestBloggerName() async {
    emit(state.copyWith(suggestUserNameApiStatus: ApiStatus.loading));
    try {
      final response = await onboardingRepository.suggestblogName(
        search: state.companyHandle.value.text,
      );
      final data = SuggestUserNameModel.fromJson(response);
      emit(
        state.copyWith(
          suggestUserNameApiStatus: ApiStatus.success,
          suggestUserNameModel: data,
          suggestion: data.suggestions ?? [],
        ),
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(state.copyWith(suggestUserNameApiStatus: ApiStatus.failed));
    }
  }

  void onSuggestCompanyHandleTapped(String value, {bool isBlogger = false}) {
    emit(
      state.copyWith(
        companyHandle: state.companyHandle.copyWith(
          value: TextEditingController(text: value),
          error: '',
        ),
        nameAvailability: NameAvailability.idle,
      ),
    );
    // Doc: after tapping a suggestion, re-run /check before create. Blogger and
    // organization handles hit different endpoints.
    if (isBlogger) {
      checkBloggerHandleAvailability();
    } else {
      checkOrganizationHandleAvailability();
    }
  }

  void checkOrganization() async {
    try {
      await onboardingRepository.checkOrganizationHandel(
        search: state.companyHandle.value.text,
      );

      emit(
        state.copyWith(
          companyHandle: state.companyHandle.copyWith(
            error: 'Handle is alread taken.',
          ),
        ),
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void onCompanyWebSiteChanged() {
    emit(
      state.copyWith(
        companyWebsiteUrl: state.companyWebsiteUrl.copyWith(error: ''),
      ),
    );
    _appDeBouncer(() {
      if (state.companyWebsiteUrl.value.text.isNotEmpty) {
        checkWebSiteUrl();
      }
    });
  }

  void onContactPersonNameChnaged() {
    emit(
      state.copyWith(
        companyContactPersonName: state.companyContactPersonName.copyWith(
          error: '',
        ),
      ),
    );
  }

  void designationTypeChnaged(String value) {
    state.copyWith(
      designationType: state.designationType.copyWith(error: '', value: value),
    );
  }

  void addAdditionalInfo() async {
    emit(state.copyWith(additionalInfoApiStatus: ApiStatus.loading));
    try {
      await onboardingRepository.addAdditionalInfo(
        websiteUrl: state.companyWebsiteUrl.value.text.trim(),
        name: state.companyContactPersonName.value.text.trim(),
        designation: state.designationType.value,
      );
      emit(state.copyWith(additionalInfoApiStatus: ApiStatus.success));
      AppRoutes.appRouter.go(Routes.bottonNavigation);
    } catch (e) {
      emit(state.copyWith(additionalInfoApiStatus: ApiStatus.failed));
    }
  }

  void checkWebSiteUrl() async {
    try {
      final response = await onboardingRepository.checkCompanyWebsiteUrl(
        url: state.companyWebsiteUrl.value.text.trim(),
      );
      if (response['unsafe'] == true) {
        emit(
          state.copyWith(
            companyWebsiteUrl: state.companyWebsiteUrl.copyWith(
              error: 'Please Enter a valid Website url',
            ),
          ),
        );
      }
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(
        state.copyWith(
          companyWebsiteUrl: state.companyWebsiteUrl.copyWith(
            error: "Please Enter A valid url",
          ),
        ),
      );
    }
  }

  void emailChanged() {
    final FirebaseAuth auth = FirebaseAuth.instance;
    User? user = auth.currentUser;
    if (user != null) {
      String email = user.email ?? "No email found";
      emit(
        state.copyWith(
          companyEmail: state.companyEmail.copyWith(
            value: TextEditingController(text: email),
          ),
        ),
      );
    }
  }

  Future<void> onNameAndProfileUpdate(String name, String profilePic) async {
    final User? user = _auth.currentUser;
    final userDocRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user?.uid);

    final doc = await userDocRef.get();
    if (doc.exists) {
      // Create the user document with initial data
      await userDocRef.update({'name': name});
      await userDocRef.update({'photoUrl': profilePic});
      navigatorKey.currentContext!.read<ChatCubit>().currentUserId(
        user?.uid ?? '',
      );
    }
  }

  void forceRefreshToken() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      final newToken = await user.getIdToken(true); // Force refresh
      SecureStorage.instance.write(AppStrings.accessToken, newToken ?? '');
    }
  }

  void saveEmail() {
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      emit(
        state.copyWith(
          companyEmail: state.companyEmail.copyWith(
            value: TextEditingController(text: user.email),
          ),
        ),
      );
    }
  }

  void clearHomeCubit() {
    emit(OnboardingState.init());
  }
}
