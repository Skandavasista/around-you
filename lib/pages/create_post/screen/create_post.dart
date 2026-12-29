import 'dart:async';
import 'package:around_you/constants/image_path.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/bottom_navigation/domain/botton_navigation_cubit.dart';
import 'package:around_you/pages/create_post/create_post_tags.dart';
import 'package:around_you/pages/create_post/domain/create_post_cubit.dart';
import 'package:around_you/pages/create_post/domain/create_post_state.dart';
import 'package:around_you/pages/create_post/screen/meida_selection.dart';
import 'package:around_you/pages/create_post/screen/around_you_share_form_screen.dart';
import 'package:around_you/pages/create_post/screen/rating_widget.dart';
import 'package:around_you/pages/google_maps/screen/google_map.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/home/domain/home_state.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/video_s.dart';
import 'package:around_you/shared/widgets/app_crousal_with_indicator.dart';
import 'package:around_you/shared/widgets/buttons/app_clickable.dart';
import 'package:around_you/shared/widgets/date_range_popup/domain/date_range_popup_cubit.dart';
import 'package:around_you/shared/widgets/date_range_popup/presentation/date_range.dart';
import 'package:around_you/shared/widgets/dropdown/app_dropdown.dart';
import 'package:around_you/shared/widgets/loader/gradient_loader.dart';
import 'package:around_you/shared/widgets/textfield/custom_text_field_with_label.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:around_you/utils/snack_bar.dart';
import 'package:carousel_slider/carousel_slider.dart'
    as carousel_slider_controller;

import 'package:flutter/material.dart' hide CarouselController;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:google_places_flutter/google_places_flutter.dart';
import 'package:google_places_flutter/model/prediction.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

bool _isWithinIndia(double lat, double lon) {
  const latMin = 8.0667, latMax = 37.1000;
  const lonMin = 68.1167, lonMax = 97.4167;
  return lat >= latMin && lat <= latMax && lon >= lonMin && lon <= lonMax;
}

class ChatScreenParms {
  final String caption;
  final List<String> media;
  final int postType;
  final int subPostType;
  final LatLng latlong;
  final bool isEdit;
  final bool isEmotionalTag;
  final String posrId;
  final String userId;
  final int status;
  final String userType;
  final int rating;
  final bool isBlogger;
  final bool isOrganization;
  final String propertyStatus;
  final String offerFromTime;
  final String offerToTime;
  ChatScreenParms({
    required this.caption,
    required this.latlong,
    required this.media,
    required this.postType,
    required this.subPostType,
    required this.isEdit,
    required this.isEmotionalTag,
    required this.posrId,
    required this.userId,
    required this.status,
    required this.userType,
    required this.rating,
    required this.isBlogger,
    required this.isOrganization,
    required this.propertyStatus,
    this.offerFromTime = '',
    this.offerToTime = '',
  });
}

/// Visibility note shown under the location box when creating a post.
///
/// Bloggers and organization Real Estate & PG posts reach 20 km; everything a
/// regular user posts reaches 10 km. This is product copy — keep it exactly as
/// written.
const String kRadius20kmNote =
    'Your posts will be visible to users within a 20 km radius of your post '
    'location. Users who enter this 20 km range will also be able to see your '
    'posts.';

const String kRadius10kmNote =
    'Your posts are visible within a 10 km radius of your post location. For '
    'all post types except Regular, users who enter this 10 km range can also '
    'see your posts. Regular posts are visible only to people currently within '
    'the 10 km radius.';

class CreatePostScreen extends StatefulWidget {
  final ChatScreenParms? parms;
  const CreatePostScreen({super.key, this.parms});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  late final CreatePostCubit createPostCubit;
  late final TextEditingController _customTagController;
  late final FocusNode _searchPlaceFocusNode;
  late final TextEditingController _manualAddressController;
  Timer? _manualAddressDebounce;
  bool _manualAddressEntryEnabled = false;
  bool _manualAddressGeocodeLoading = false;
  late final String _googleMapsApiKey;

  AroundShareType? get _modernEditType {
    final p = widget.parms;
    if (p == null || !p.isEdit || p.isOrganization || p.isBlogger ||
        !['user', 'users'].contains(p.userType.toLowerCase())) return null;
    if (p.isEmotionalTag || p.postType == 4) return AroundShareType.memory;
    return switch (p.postType) {
      1 => AroundShareType.post,
      2 || 3 => AroundShareType.help,
      5 => AroundShareType.whatsNew,
      _ => null,
    };
  }

  @override
  void initState() {
    super.initState();
    _customTagController = TextEditingController();
    _searchPlaceFocusNode = FocusNode();
    _manualAddressController = TextEditingController();
    _googleMapsApiKey = dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';
    createPostCubit = context.read<CreatePostCubit>();
    if (_modernEditType != null) return;
    createPostCubit.reset();
    createPostCubit.onIsEditChanged(widget.parms?.isEdit ?? false);
    if (widget.parms?.isEdit == true) {
      // Sync user type before dataInit so the first frame is not UserType.user
      // (roleBasedAccess is async and caused a flash of the user category UI).
      createPostCubit.seedUserTypeForEdit(widget.parms);
      createPostCubit.dataInit(widget.parms);
    } else {
      createPostCubit.roleBasedAccess();
      createPostCubit.clearBlogger();
      createPostCubit.saveUserType();
      getLocation();
    }
  }

  @override
  void dispose() {
    _manualAddressDebounce?.cancel();
    _customTagController.dispose();
    _searchPlaceFocusNode.dispose();
    _manualAddressController.dispose();
    super.dispose();
  }

  void _scheduleManualAddressGeocode() {
    _manualAddressDebounce?.cancel();
    _manualAddressDebounce = Timer(const Duration(milliseconds: 900), () {
      if (!mounted || !_manualAddressEntryEnabled) return;
      _geocodeManualAddress(_manualAddressController.text.trim());
    });
  }

  Future<void> _geocodeManualAddress(String input) async {
    if (input.isEmpty || input.length < 6) return;
    setState(() => _manualAddressGeocodeLoading = true);
    try {
      final results = await locationFromAddress(input);
      if (results.isEmpty) return;
      final first = results.first;
      if (!_isWithinIndia(first.latitude, first.longitude)) {
        AppSnackBar.show(text: "Please select a location within India.");
        return;
      }
      createPostCubit.onLocationSelected(
        LatLng(first.latitude, first.longitude),
      );
      createPostCubit.onPlaceControllerChanged(input);
    } catch (_) {
      // Keep UX quiet; user can continue search/map selection.
    } finally {
      if (mounted) {
        setState(() => _manualAddressGeocodeLoading = false);
      }
    }
  }

  getLocation() async {
    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
    createPostCubit.onLocationSelected(
      LatLng(position.latitude, position.longitude),
    );
  }

  final emergency = [
    'Medical Emergencies',
    'Blood-Related Emergencies',
    'Fire Accidents',
    'Road Accidents',
    'Road Closures',
    'Natural Disasters',
    'Gas Leaks and Chemical Hazards',
    'Crime or Public Safety Threats',
    'Utility or Infrastructure Failures',
    'Public Health Emergencies',
    'Others',
  ];
  final emotionalTags = ['😀', '😞', '😨', '😡', '🤮', '😯', '🙂'];
  final List<String> type = [
    'Restaurant and Hotel',
    "Fast Food and Street Food",
    'Travel',
    'Fashion and Apparel',
    'Cafe and Parlours',
    'Resorts',
  ];
  final category = [
    'Regular',
    'Emergency',
    'Lost and Found',
    'Rentals',
    'Drop A Memory',
    'Local Events',
    "What's New",
  ];
  final blogger = [
    'Restaurant and Hotel',
    'Fast Food and Street Food',
    'Travel',
    'Fashion and Apparel',
    'Cafe and Parlours',
    'Resorts',
    'Pub',
  ];
  final organization = [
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
  @override
  Widget build(BuildContext context) {
    final editType = _modernEditType;
    if (editType != null) {
      final p = widget.parms!;
      final home = context.read<HomeCubit>();
      final profileCubit = context.read<ProfileCubit>();
      final profile = home.state.userProfileModel?.profile?.firstOrNull;
      final location = p.latlong;
      return AroundYouShareFormScreen(
        type: editType,
        username: profile?.username ?? 'You',
        profileImageUrl: profile?.profilePic,
        editPostId: p.posrId,
        initialCaption: p.caption,
        existingMedia: p.media,
        initialPostType: p.postType,
        initialSubType: p.subPostType,
        initialStatus: p.status,
        initialLocation: location.latitude == 0 && location.longitude == 0 ? null : location,
        onUpdated: () {
          profileCubit.getUserProfileById(userId: p.userId);
          home.refreshAfterPostEdit();
        },
      );
    }
    final isDark = context.isDarkMode;
    return BlocListener<CreatePostCubit, CreatePostState>(
      listener: (context, state) {
        if (state.redirectToHome) {
          // Navigator.of(context).pop(); // close CreatePostScreen
          context.read<BottomNavigationCubit>().setAppNavigationBarIndex(0);
        }
      },
      child: PopScope(
        onPopInvokedWithResult: (didPop, result) {
          if ((widget.parms?.isEdit ?? false) &&
              (widget.parms?.userType == 'user' ||
                  widget.parms?.userType == 'users')) {
            context.read<ProfileCubit>().getUserProfileById(
              userId: widget.parms?.userId ?? '',
            );
          }
        },
        child: Scaffold(
          backgroundColor: isDark ? AppColors.neutral10 : AppColors.neutral09,

          body: SafeArea(
            // Bottom inset only: keeps anything pinned to the bottom - a Continue
            // button, an input bar, a sign-in link - clear of the system navigation
            // bar. top is false because the top inset is already handled.
            top: false,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.widthMultiplier),
              child: BlocBuilder<CreatePostCubit, CreatePostState>(
                builder: (context, state) {
                  final isEditPost = widget.parms?.isEdit ?? false;
                  final editUserType = widget.parms?.userType.toLowerCase() ?? '';
                  final isBloggerEdit =
                      isEditPost &&
                      ((widget.parms?.isBlogger ?? false) ||
                          editUserType == 'blogger');
                  final orgType =
                      context
                          .read<HomeCubit>()
                          .state
                          .organizationProfileModel
                          ?.profile
                          ?.firstOrNull
                          ?.organizationType;
                  // organizationType is 1-based; "Real Estate and PG" == 6.
                  // Matches checks in create_post_cubit.createOrganizationalPost
                  // and the Property Status dropdown above.
                  final isOrgRealEstateOrPg = orgType == 6;
                  final isRegularUserPost =
                      state.userType == UserType.user &&
                      (state.selectedCategory.value == 'Regular' ||
                          (isEditPost &&
                              !(widget.parms?.isEmotionalTag ?? false) &&
                              widget.parms?.postType == 1));
                  final isWhatsNew = !isEditPost &&
                      state.userType == UserType.user &&
                      state.selectedCategory.value == "What's New";
                  final shouldShowLocationSection =
                      !isRegularUserPost &&
                      // Blogger post creation/edit: show map area.
                      (state.userType == UserType.blogger ||
                          isBloggerEdit ||
                          // User: show after category is chosen; in edit always show.
                          (state.userType == UserType.user &&
                              (state.selectedCategory.value.isNotEmpty ||
                                  isEditPost)) ||
                          // Organization Real Estate & PG: map only when creating.
                          (state.userType == UserType.organization &&
                              isOrgRealEstateOrPg &&
                              !isEditPost));
                  // Which radius applies to this post. Null for anything that
                  // shows the location box without a stated radius, so the note
                  // is omitted rather than guessed at.
                  final String? locationRadiusNote =
                      (state.userType == UserType.blogger || isBloggerEdit)
                          ? kRadius20kmNote
                          : (state.userType == UserType.organization &&
                              isOrgRealEstateOrPg)
                          ? kRadius20kmNote
                          : state.userType == UserType.user
                          ? kRadius10kmNote
                          : null;
                  // Blogger edit does not support changing location: map only.
                  final showLocationControls =
                      !isEditPost ||
                      (!isBloggerEdit && state.userType != UserType.blogger);
                  return Column(
                    children: [
                      40.toVerticalSizedBox,
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          GestureDetector(
                            onTap: () {
                              createPostCubit.clear();
                              context
                                  .read<BottomNavigationCubit>()
                                  .setAppNavigationBarIndex(0);
                              if (widget.parms?.isEdit ?? false) {
                                AppRoutes.appRouter.pop();
                              } else {
                                context.read<HomeCubit>().roleBasedAccess(
                                  isUserProfileNeedToCall: false,
                                );
                              }
                              AppRoutes.appRouter.pop();
                            },
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.widthMultiplier,
                                vertical: 6.heightMultiplier,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary01,
                                borderRadius: BorderRadius.circular(
                                  12.radiusMultiplier,
                                ),
                              ),
                              child: Text(
                                "Cancel",
                                style: CustomTextStyle.body3R(
                                  color: AppColors.neutral09, // same text color
                                ),
                              ),
                            ),
                          ),
                          Text('Create Post', style: CustomTextStyle.body2M()),
                          if (state.createPostApiStatus == ApiStatus.loading ||
                              state.createOrganizationalPostApiStatus ==
                                  ApiStatus.loading)
                            const GradientCircularProgressIndicator()
                          else
                            GestureDetector(
                              onTap: () {
                                if (state.userType == UserType.user) {
                                  switch (state.selectedCategory.value) {
                                    case "What's New":
                                      createPostCubit.postWhatsNew(
                                        showLocation: state.showLocation,
                                      );
                                      break;
                                    case 'Regular':
                                      {
                                        createPostCubit.postUserRegularPost(
                                          widget.parms?.isEdit ?? false,
                                          widget.parms?.posrId ?? '',
                                        );
                                        break;
                                      }
                                    case 'Rentals':
                                      {
                                        createPostCubit.postRentalPost(
                                          widget.parms?.isEdit ?? false,
                                          widget.parms?.posrId ?? '',
                                        );
                                        break;
                                      }
                                    case 'Emergency':
                                      {
                                        createPostCubit.postEmergencyPost(
                                          widget.parms?.isEdit ?? false,
                                          widget.parms?.posrId ?? '',
                                        );
                                        break;
                                      }
                                    case 'Lost and Found':
                                      {
                                        createPostCubit.postLostFoundPost(
                                          widget.parms?.isEdit ?? false,
                                          widget.parms?.posrId ?? '',
                                        );
                                        break;
                                      }
                                    case 'Drop A Memory':
                                      {
                                        createPostCubit.postDropMemoryPost(
                                          widget.parms?.isEdit ?? false,
                                          widget.parms?.posrId ?? '',
                                        );
                                        break;
                                      }
                                    case 'Local Events':
                                      {
                                        createPostCubit.postLocalEventPost(
                                          widget.parms?.isEdit ?? false,
                                          widget.parms?.posrId ?? '',
                                        );
                                        break;
                                      }
                                  }
                                } else if (state.userType == UserType.blogger) {
                                  createPostCubit.addBloggerPost(
                                    widget.parms?.isEdit ?? false,
                                    widget.parms?.posrId ?? '',
                                  );
                                } else if (state.userType ==
                                    UserType.organization) {
                                  createPostCubit.createOrganizationalPost(
                                    widget.parms?.isEdit ?? false,
                                    widget.parms?.posrId ?? '',
                                  );
                                } else if (state.selectedCategory.value.isEmpty) {
                                  AppSnackBar.show(
                                    showAtTop: true,
                                    text: "Please Select Category ",
                                  );
                                }
                              },
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12.widthMultiplier,
                                  vertical: 6.heightMultiplier,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primary01,
                                  borderRadius: BorderRadius.circular(
                                    12.radiusMultiplier,
                                  ),
                                ),
                                child: Text(
                                  widget.parms?.isEdit == true
                                      ? "Update"
                                      : "Publish",
                                  style: CustomTextStyle.body3R(
                                    color: AppColors.neutral09,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      12.toVerticalSizedBox,
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              20.toVerticalSizedBox,
                              Row(
                                children: [
                                  BlocBuilder<HomeCubit, HomeState>(
                                    builder: (context, state) {
                                      return ClipOval(child: ImageLoader.profileAvatar(state.userType == UserType.organization ? state.organizationProfileModel?.profile?.firstOrNull?.profilePic : state.userType == UserType.blogger ? state.bloggersProfileModel?.profile.firstOrNull?.profilePic : state.userProfileModel?.profile?.firstOrNull?.profilePic, width: 48.widthMultiplier, height: 48.heightMultiplier));
                                    },
                                  ),
                                  8.toHorizontalSizedBox,
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      BlocBuilder<HomeCubit, HomeState>(
                                        builder: (context, state) {
                                          return Text(
                                            state
                                                    .userProfileModel
                                                    ?.profile
                                                    ?.firstOrNull
                                                    ?.username ??
                                                state
                                                    .organizationProfileModel
                                                    ?.profile
                                                    ?.firstOrNull
                                                    ?.organizationName ??
                                                state
                                                    .bloggersProfileModel
                                                    ?.profile
                                                    .firstOrNull
                                                    ?.bloggerName ??
                                                "",
                                            style: CustomTextStyle.body2B(),
                                          );
                                        },
                                      ),
                                      Builder(
                                        builder: (context) {
                                          final canChange = state.selectedCategory.value == 'Regular';
                                          final label = Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                state.visibility == 2 ? Icons.location_on_outlined : Icons.public,
                                                size: 18.widthMultiplier,
                                                color: isDark ? AppColors.neutral08 : AppColors.neutral04,
                                              ),
                                              4.toHorizontalSizedBox,
                                              Text(
                                                state.visibility == 2 ? 'Local' : 'Public',
                                                style: CustomTextStyle.body4R().copyWith(fontSize: 12),
                                              ),
                                              if (canChange)
                                                Icon(Icons.keyboard_arrow_down, size: 18,
                                                  color: isDark ? AppColors.neutral08 : AppColors.neutral04),
                                            ],
                                          );
                                          if (!canChange) return label;
                                          return PopupMenuButton<int>(
                                            tooltip: 'Choose post visibility',
                                            initialValue: state.visibility,
                                            position: PopupMenuPosition.under,
                                            onSelected: createPostCubit.onVisibilityChanged,
                                            itemBuilder: (context) => const [
                                              PopupMenuItem<int>(
                                                value: 1,
                                                child: Row(children: [Icon(Icons.public, size: 20), SizedBox(width: 10), Text('Public')]),
                                              ),
                                              PopupMenuItem<int>(
                                                value: 2,
                                                child: Row(children: [Icon(Icons.location_on_outlined, size: 20), SizedBox(width: 10), Text('Local')]),
                                              ),
                                            ],
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(vertical: 6),
                                              child: label,
                                            ),
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                ],
                              ),

                              // 16.toVerticalSizedBox,
                              // Text(
                              //   "What do you want to talk about?",
                              //   style: CustomTextStyle.heading2M(
                              //     color: AppColors.neutral05,
                              //   ),
                              // ),
                              16.toVerticalSizedBox,
                              CustomTextFieldWithLabel(
                                controller: state.captionController.value,
                                contentPadding: EdgeInsets.all(
                                  16.heightMultiplier,
                                ),
                                disableBorder: isDark,
                                controllerTextStyle: CustomTextStyle.body2R()
                                    .copyWith(
                                      color:
                                          isDark
                                              ? AppColors.neutral09
                                              : AppColors.black,
                                    ),

                                fillcolor:
                                    isDark
                                        ? AppColors.neutral01
                                        : AppColors.neutral09,

                                hint: "Caption",

                                hintTextStyle: CustomTextStyle.body2B(
                                  color:
                                      isDark
                                          ? AppColors.neutral07
                                          : AppColors.neutral05,
                                ),

                                onChanged: (value) {},
                                minLines: 1,
                                maxLines: 4,
                                inputFormatters: [
                                  WordLimitingTextInputFormatter(150),
                                ],
                              ),

                              GestureDetector(
                                onTap: () {
                                  if (widget.parms?.isEdit == false ||
                                      widget.parms?.isEdit == null) {
                                    MeidaSelectionBottomSheet.show(
                                      onCameraTap: () {
                                        createPostCubit.pickFromCamera(
                                          isBlogger:
                                              state.userType == UserType.blogger,
                                          isOrganization:
                                              state.userType ==
                                              UserType.organization,
                                          isUserPost:
                                              state.userType == UserType.user,
                                        );
                                      },
                                      onGalleryTap: () {
                                        createPostCubit.pickMedia(
                                          isBlogger:
                                              state.userType == UserType.blogger,
                                          isOrganization:
                                              state.userType ==
                                              UserType.organization,
                                          isUserPost:
                                              state.userType == UserType.user,
                                        );
                                      },
                                      isDark: isDark,
                                    );
                                  }
                                },
                                child: Builder(
                                  builder: (context) {
                                    final hasMedia =
                                        state.selectedFiles.isNotEmpty ||
                                        state.editSelectedPost.isNotEmpty;
                                    return Container(
                                      margin: EdgeInsets.symmetric(
                                        vertical: 16.heightMultiplier,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            hasMedia
                                                ? Colors.transparent
                                                : AppColors.neutral11.withOpacity(
                                                  0.5,
                                                ),
                                        borderRadius: BorderRadius.circular(
                                          12.radiusMultiplier,
                                        ),
                                      ),
                                      child: Column(
                                        children: [
                                          if (state
                                              .createPostApiStatus
                                              .isLoading) ...[
                                            SizedBox(
                                              width: double.infinity,
                                              height: 300.heightMultiplier,
                                              child: Column(
                                                children: [
                                                  120.toVerticalSizedBox,
                                                  Center(
                                                    child: Padding(
                                                      padding:
                                                          EdgeInsets.symmetric(
                                                            horizontal:
                                                                16.widthMultiplier,
                                                          ),
                                                      child: LinearProgressIndicator(
                                                        value:
                                                            state
                                                                .prgressIndecator,
                                                        backgroundColor:
                                                            AppColors.neutral06,
                                                        valueColor:
                                                            AlwaysStoppedAnimation<
                                                              Color
                                                            >(
                                                              AppColors.primary01,
                                                            ),
                                                        minHeight: 12,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              5,
                                                            ), // Rounded corners
                                                      ),
                                                    ),
                                                  ),
                                                  20.toVerticalSizedBox,
                                                  Text(
                                                    state.prgressIndecator < 0.80
                                                        ? "Uploading ..."
                                                        : "Checking Adult Content",
                                                    style: CustomTextStyle.body2B(
                                                      color: AppColors.primary01,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ] else if (state
                                                  .selectedFiles
                                                  .isEmpty &&
                                              state.editSelectedPost.isEmpty) ...[
                                            120.toVerticalSizedBox,
                                            ImageLoader.assetSvg(
                                              ImagePath.uploadPost,
                                            ),
                                            Padding(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: 20.widthMultiplier,
                                              ),
                                              child: Text(
                                                "Choose an image or video that you want to upload",
                                                style: CustomTextStyle.body2R(),
                                                textAlign: TextAlign.center,
                                              ),
                                            ),
                                            Container(
                                              margin: EdgeInsets.symmetric(
                                                vertical: 32.heightMultiplier,
                                              ),
                                              padding: EdgeInsets.all(
                                                12.widthMultiplier,
                                              ),
                                              decoration: BoxDecoration(
                                                color: AppColors.primary01,
                                                borderRadius:
                                                    BorderRadius.circular(
                                                      8.radiusMultiplier,
                                                    ),
                                              ),
                                              child: Text(
                                                "Choose a file...",
                                                style: CustomTextStyle.body1M(
                                                  color: AppColors.neutral09,
                                                ),
                                              ),
                                            ),
                                            20.toVerticalSizedBox,
                                          ] else ...[
                                            ClipRRect(
                                              borderRadius: BorderRadius.circular(
                                                12.radiusMultiplier,
                                              ),
                                              child: AppCrouselWithIndicator(
                                                padding: EdgeInsets.zero,
                                                hide:
                                                    (state.selectedFiles.isEmpty
                                                        ? state
                                                            .editSelectedPost
                                                            .length
                                                        : state
                                                            .selectedFiles
                                                            .length) >
                                                    1,
                                                itemList: [
                                                  // ✅ Existing post media (URLs from backend)
                                                  if (state
                                                      .selectedFiles
                                                      .isEmpty) ...[
                                                    ...state.editSelectedPost.map(
                                                      (url) {
                                                        return MediaPreview(
                                                          url: url,
                                                          isLocal: false,
                                                          autoPlay: false,
                                                          height: 370,
                                                          width: double.infinity,
                                                        );
                                                      },
                                                    ),
                                                  ],

                                                  // ✅ Newly selected local files
                                                  ...state.selectedFiles.map((
                                                    file,
                                                  ) {
                                                    final ext =
                                                        file.extension
                                                            ?.toLowerCase();

                                                    if ([
                                                      "jpg",
                                                      "jpeg",
                                                      "png",
                                                      "gif",
                                                      "webp",
                                                    ].contains(ext)) {
                                                      return SizedBox(
                                                        width: double.infinity,
                                                        height: 370,
                                                        child: Stack(
                                                          fit: StackFit.expand,
                                                          children: [
                                                            // Was a raw
                                                            // Image.file with
                                                            // BoxFit.cover in a
                                                            // fixed 370-high box,
                                                            // so any photo whose
                                                            // aspect ratio didn't
                                                            // match got cropped —
                                                            // a portrait shot
                                                            // showed only a centre
                                                            // slice. MediaPreview
                                                            // shows the whole
                                                            // image (contain) over
                                                            // a blurred fill, and
                                                            // is already what the
                                                            // edit and video
                                                            // branches use.
                                                            MediaPreview(
                                                              url: file.path!,
                                                              isLocal: true,
                                                              autoPlay: false,
                                                              height: 370,
                                                              width:
                                                                  double.infinity,
                                                            ),
                                                            Positioned(
                                                              right:
                                                                  12.widthMultiplier,
                                                              top:
                                                                  10.widthMultiplier,
                                                              child: Row(
                                                                mainAxisSize:
                                                                    MainAxisSize
                                                                        .min,
                                                                children: [
                                                                  // Add more media (enforces 5 image / 1 video limits).
                                                                  GestureDetector(
                                                                    onTap: () {
                                                                      createPostCubit.pickMedia(
                                                                        isBlogger:
                                                                            state
                                                                                .userType ==
                                                                            UserType
                                                                                .blogger,
                                                                        isOrganization:
                                                                            state
                                                                                .userType ==
                                                                            UserType
                                                                                .organization,
                                                                        isUserPost:
                                                                            state
                                                                                .userType ==
                                                                            UserType
                                                                                .user,
                                                                      );
                                                                    },
                                                                    child: Container(
                                                                      padding:
                                                                          EdgeInsets.all(
                                                                            2.widthMultiplier,
                                                                          ),
                                                                      decoration: BoxDecoration(
                                                                        shape:
                                                                            BoxShape
                                                                                .circle,
                                                                        color:
                                                                            AppColors
                                                                                .primary01,
                                                                      ),
                                                                      child: Icon(
                                                                        Icons.add,
                                                                        color:
                                                                            AppColors
                                                                                .neutral09,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                  8.toHorizontalSizedBox,
                                                                  GestureDetector(
                                                                    onTap: () {
                                                                      createPostCubit.removeImage(
                                                                        state
                                                                            .selectedFiles
                                                                            .indexOf(
                                                                              file,
                                                                            ),
                                                                      );
                                                                    },
                                                                    child: Container(
                                                                      padding:
                                                                          EdgeInsets.all(
                                                                            2.widthMultiplier,
                                                                          ),
                                                                      decoration: BoxDecoration(
                                                                        shape:
                                                                            BoxShape
                                                                                .circle,
                                                                        color:
                                                                            AppColors
                                                                                .neutral01,
                                                                      ),
                                                                      child: Icon(
                                                                        Icons
                                                                            .delete,
                                                                        color:
                                                                            AppColors
                                                                                .neutral09,
                                                                      ),
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      );
                                                    } else if ([
                                                      "mp4",
                                                      "mov",
                                                      "avi",
                                                      "mkv",
                                                    ].contains(ext)) {
                                                      // Inline video preview
                                                      // (auto-plays), restored per
                                                      // request. MediaPreview
                                                      // lazy-inits the decoder on
                                                      // visibility, retries on
                                                      // failure, and falls back to
                                                      // a "Tap to play" surface if
                                                      // init throws. It also draws
                                                      // its own delete button for
                                                      // isLocal. NOTE: on some GPUs
                                                      // the native decoder can hard
                                                      // -crash while playing certain
                                                      // videos — that is inherent to
                                                      // inline playback.
                                                      return MediaPreview(
                                                        url: file.path!,
                                                        isLocal: true,
                                                        autoPlay: true,
                                                        height: 370,
                                                        width: double.infinity,
                                                        // Same index the image
                                                        // branch above uses. The
                                                        // widget used to delete
                                                        // index 0 regardless, so
                                                        // removing a video that
                                                        // sat after images took
                                                        // the first image
                                                        // instead.
                                                        onDelete:
                                                            () => createPostCubit
                                                                .removeImage(
                                                                  state
                                                                      .selectedFiles
                                                                      .indexOf(
                                                                        file,
                                                                      ),
                                                                ),
                                                      );
                                                    }
                                                    return const SizedBox();
                                                  }),
                                                ],
                                                height: 370,
                                                carouselController:
                                                    carousel_slider_controller.CarouselSliderController(),
                                                autoPlay: false,
                                              ),

                                              // state.selectedProfilePicPath.contains("http")
                                              //     ? ImageLoader.cachedNetworkImage(
                                              //       state.selectedProfilePicPath,
                                              //     )
                                              //     : ImageLoader.file(
                                              //       // height: 400.widthMultiplier,
                                              //       width: double.infinity,
                                              //       fit: BoxFit.cover,
                                              //       state.selectedProfilePicPath,
                                              //     ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                              // Text("Category", style: CustomTextStyle.body1B()),
                              // 4.toVerticalSizedBox,
                              24.toVerticalSizedBox,
                              if (state.userType == UserType.user) ...[
                                AppDropdown(
                                  disabled: widget.parms?.isEdit ?? false,
                                  hintText: "Choose Category",
                                  fillColor: Colors.transparent,
                                  iconColor:
                                      isDark
                                          ? AppColors.neutral05
                                          : AppColors.neutral01,
                                  borderColor:
                                      isDark
                                          ? AppColors.neutral05
                                          : AppColors.neutral01,
                                  hintTextStyle: CustomTextStyle.body2B(
                                    color:
                                        isDark
                                            ? AppColors.neutral07
                                            : AppColors.neutral05,
                                  ),
                                  list:
                                      state.userType == UserType.user
                                          ? category
                                          : type,
                                  callback: (dynamic value) {
                                    createPostCubit.onSelectedCategoryChanged(
                                      value,
                                      category.indexOf(value),
                                    );
                                  },
                                  selectedValue:
                                      category.contains(
                                            state.selectedCategory.value,
                                          )
                                          ? state.selectedCategory.value
                                          : null,
                                ),
                                16.toVerticalSizedBox,
                              ],

                              if (state.userType == UserType.user &&
                                  (state.selectedCategory.value == 'Emergency' ||
                                      state.selectedCategory.value ==
                                          'Drop A Memory'))
                                AppDropdown(
                                  iconColor:
                                      isDark
                                          ? AppColors.neutral05
                                          : AppColors.neutral01,
                                  borderColor:
                                      isDark
                                          ? AppColors.neutral05
                                          : AppColors.neutral01,
                                  disabled: widget.parms?.isEdit ?? false,
                                  hintText:
                                      state.selectedCategory.value == 'Emergency'
                                          ? "Choose Sub Category"
                                          : "Choose Emotion",
                                  fillColor: Colors.transparent,
                                  hintTextStyle: CustomTextStyle.body2B(
                                    color: AppColors.neutral05,
                                  ),
                                  list:
                                      state.selectedCategory.value == 'Emergency'
                                          ? emergency
                                          : emotionalTags,
                                  callback: (dynamic value) {
                                    if (widget.parms?.isEdit ?? false) return;
                                    createPostCubit.onSelectedSubCategoryChanged(
                                      value,
                                      state.selectedCategory.value == 'Emergency'
                                          ? emergency.indexOf(value)
                                          : emotionalTags.indexOf(value),
                                    );
                                  },
                                  selectedValue:
                                      (() {
                                        final options =
                                            state.selectedCategory.value ==
                                                    'Emergency'
                                                ? emergency
                                                : emotionalTags;
                                        final selected =
                                            state.selectedSubCategory.value;
                                        return options.contains(selected)
                                            ? selected
                                            : null;
                                      })(),
                                ),
                              if (state.userType == UserType.user &&
                                  (state.selectedCategory.value == 'Emergency' ||
                                      state.selectedCategory.value ==
                                          'Lost and Found' ||
                                      state.selectedCategory.value ==
                                          'Rentals')) ...[
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "Status",
                                      style: CustomTextStyle.body2B(),
                                    ),
                                    Transform.scale(
                                      scale: 0.9,
                                      child: Switch(
                                        value:
                                            widget.parms?.isEdit ?? false
                                                ? state.deleteAfter30Days
                                                : true,
                                        onChanged: (value) {
                                          createPostCubit
                                              .onDeleteAfter30DaysChanged(value);
                                        },
                                        inactiveThumbColor: AppColors.neutral09,
                                        inactiveTrackColor: AppColors.neutral11,
                                        activeColor: AppColors.primary01,
                                        activeTrackColor: AppColors.primary01,
                                        thumbColor:
                                            WidgetStateProperty.resolveWith<
                                              Color
                                            >((states) {
                                              if (states.contains(
                                                WidgetState.selected,
                                              )) {
                                                return AppColors.neutral09;
                                              }
                                              return Colors.grey;
                                            }),
                                        trackOutlineColor:
                                            WidgetStateProperty.resolveWith<
                                              Color?
                                            >((Set<WidgetState> states) {
                                              if (states.contains(
                                                WidgetState.selected,
                                              )) {
                                                return Colors.transparent;
                                              }
                                              return Colors.transparent;
                                            }),
                                      ),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 8.heightMultiplier,
                                    vertical: 8.widthMultiplier,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary05.withOpacity(0.5),
                                    borderRadius: BorderRadius.circular(
                                      8.radiusMultiplier,
                                    ),
                                  ),
                                  child: Text(
                                    "After 30 days it will be marked as inactive. You have to update it to continue or closed if you are done with this post",
                                  ),
                                ),
                              ],

                              if (state.userType == UserType.blogger) ...[
                                AppDropdown(
                                  hintTextStyle: CustomTextStyle.body2B(
                                    color:
                                        isDark
                                            ? AppColors.neutral07
                                            : AppColors.neutral05,
                                  ),
                                  iconColor:
                                      isDark
                                          ? AppColors.neutral05
                                          : AppColors.neutral01,
                                  borderColor:
                                      isDark
                                          ? AppColors.neutral05
                                          : AppColors.neutral01,
                                  disabled: widget.parms?.isEdit ?? false,
                                  title: "Category",

                                  titleTextStyle: CustomTextStyle.body2B(
                                    color:
                                        isDark
                                            ? AppColors.neutral07
                                            : AppColors.neutral05,
                                  ).copyWith(fontWeight: FontWeight.w700),
                                  hintText: "Choose Category",
                                  fillColor: Colors.transparent,

                                  list:
                                      state.userType == UserType.blogger
                                          ? blogger
                                          : organization,
                                  callback: (dynamic value) {
                                    final selected = blogger.indexOf(value);
                                    createPostCubit.onSelectedCategoryChanged(
                                      value,
                                      selected == -1 ? 0 : selected,
                                    );
                                  },
                                  selectedValue:
                                      (state.userType == UserType.blogger
                                                  ? blogger
                                                  : organization)
                                              .contains(
                                                state.selectedCategory.value,
                                              )
                                          ? state.selectedCategory.value
                                          : null,
                                ),
                                16.toVerticalSizedBox,
                              ],
                              if (state.userType == UserType.blogger) ...[
                                16.toVerticalSizedBox,
                                StarRating(
                                  selectedColor: AppColors.primary01,
                                  unselectedColor: AppColors.neutral06,
                                  currentRating: state.rating,
                                  onRatingChanged: (int value) {
                                    createPostCubit.onRatingChanged(value);
                                  },
                                ),
                                16.toVerticalSizedBox,
                              ],
                              if (state.userType == UserType.organization) ...[
                                if (context
                                        .read<HomeCubit>()
                                        .state
                                        .organizationProfileModel
                                        ?.profile
                                        ?.first
                                        .organizationType ==
                                    6) ...[
                                  AppDropdown(
                                    borderColor:
                                        isDark
                                            ? AppColors.neutral05
                                            : AppColors.neutral01,
                                    fillColor:
                                        isDark
                                            ? AppColors.neutral01
                                            : AppColors.neutral07,
                                    hintTextStyle: CustomTextStyle.body2B(
                                      color:
                                          isDark
                                              ? AppColors.neutral07
                                              : AppColors.neutral05,
                                    ),
                                    list: ["Available", "Rented", "Sold"],
                                    selectedValue:
                                        state.propertyStatus.isEmpty
                                            ? null
                                            : state.propertyStatus,
                                    callback: (dynamic value) {
                                      createPostCubit.onPropertyStatusChanged(
                                        value as String,
                                      );
                                    },
                                    hintText: "Property Status",
                                    iconColor: AppColors.neutral06,
                                  ),
                                ] else ...[
                                  if (!(widget.parms?.isEdit ?? false)) ...[
                                    AppDropdown(
                                      borderColor:
                                          isDark
                                              ? AppColors.neutral05
                                              : AppColors.neutral01,
                                      fillColor:
                                          isDark
                                              ? AppColors.neutral01
                                              : AppColors.neutral07,
                                      hintTextStyle: CustomTextStyle.body2B(
                                        color:
                                            isDark
                                                ? AppColors.neutral07
                                                : AppColors.neutral05,
                                      ),
                                      list: ["Yes", "No"],
                                      selectedValue:
                                          ["Yes", "No"].contains(
                                                state.offerController.value.text,
                                              )
                                              ? state.offerController.value.text
                                              : null,
                                      callback: (dynamic value) {
                                        createPostCubit.onOfferChanged(value);
                                      },
                                      hintText: "offers/events available?",
                                      icon: ImagePath.offer,
                                      iconColor:
                                          state.offerController.value.text ==
                                                  'Yes'
                                              ? AppColors.primary01
                                              : AppColors.neutral06,
                                    ),
                                    if (state.offerController.value.text ==
                                        'Yes') ...[
                                      16.toVerticalSizedBox,
                                      Row(
                                        children: [
                                          Expanded(
                                            child: AppClickable(
                                              onPressed: () {
                                                final cubit =
                                                    context
                                                        .read<DateRangeCubit>();
                                                DateRangePopup.show(
                                                  cubit: cubit,
                                                  context: context,
                                                  isFormOrganizationScreen: false,
                                                  // An offer cannot have started in the past. Editing is
                                                  // exempt: an existing offer may legitimately have begun
                                                  // before today, and blocking it would make such a post
                                                  // uneditable.
                                                  minDate: (widget.parms?.isEdit ?? false)
                                                      ? null
                                                      : DateTime.now(),
                                                  onPressed: (value) {
                                                    createPostCubit
                                                        .onStartChanged(value);
                                                  },
                                                ).then((value) {});
                                              },
                                              child: AbsorbPointer(
                                                child: CustomTextFieldWithLabel(
                                                  controllerTextStyle:
                                                      CustomTextStyle.body2B(
                                                        color:
                                                            isDark
                                                                ? AppColors
                                                                    .neutral07
                                                                : AppColors
                                                                    .neutral05,
                                                      ),
                                                  controller:
                                                      state.orgsStartTime.value,
                                                  disableBorder: true,
                                                  hint: "Open Date",
                                                  contentPadding: EdgeInsets.all(
                                                    16.heightMultiplier,
                                                  ),
                                                  fillcolor:
                                                      isDark
                                                          ? AppColors.neutral01
                                                          : AppColors.neutral07,
                                                  hintTextStyle:
                                                      CustomTextStyle.body2B(
                                                        color:
                                                            isDark
                                                                ? AppColors
                                                                    .neutral07
                                                                : AppColors
                                                                    .neutral05,
                                                      ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          12.toHorizontalSizedBox,
                                          Expanded(
                                            child: AppClickable(
                                              onPressed: () {
                                                final cubit =
                                                    context
                                                        .read<DateRangeCubit>();
                                                DateRangePopup.show(
                                                  cubit: cubit,
                                                  context: context,
                                                  isFormOrganizationScreen: false,
                                                  // An offer cannot have started in the past. Editing is
                                                  // exempt: an existing offer may legitimately have begun
                                                  // before today, and blocking it would make such a post
                                                  // uneditable.
                                                  minDate: (widget.parms?.isEdit ?? false)
                                                      ? null
                                                      : DateTime.now(),
                                                  onPressed: (value) {
                                                    createPostCubit.onEndChanged(
                                                      value,
                                                    );
                                                  },
                                                ).then((value) {});
                                              },
                                              child: AbsorbPointer(
                                                child: CustomTextFieldWithLabel(
                                                  controllerTextStyle:
                                                      CustomTextStyle.body2B(
                                                        color:
                                                            isDark
                                                                ? AppColors
                                                                    .neutral07
                                                                : AppColors
                                                                    .neutral05,
                                                      ),
                                                  controller:
                                                      state.orgClosingTime.value,
                                                  disableBorder: true,
                                                  hint: "Close Date",
                                                  contentPadding: EdgeInsets.all(
                                                    16.heightMultiplier,
                                                  ),
                                                  fillcolor:
                                                      isDark
                                                          ? AppColors.neutral01
                                                          : AppColors.neutral07,
                                                  hintTextStyle:
                                                      CustomTextStyle.body2B(
                                                        color:
                                                            isDark
                                                                ? AppColors
                                                                    .neutral07
                                                                : AppColors
                                                                    .neutral05,
                                                      ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ] else ...[
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'Update offers/timelines?',
                                            style: CustomTextStyle.body2B(
                                              color:
                                                  isDark
                                                      ? AppColors.neutral08
                                                      : AppColors.neutral01,
                                            ),
                                          ),
                                        ),
                                        Transform.scale(
                                          scale: 0.8,
                                          child: Switch(
                                            value:
                                                state
                                                    .orgShoppingEditIncludeOfferTimeline,
                                            onChanged: (v) {
                                              createPostCubit
                                                  .onOrgShoppingEditOfferTimelineToggle(
                                                    v,
                                                  );
                                            },
                                            inactiveThumbColor:
                                                AppColors.neutral09,
                                            inactiveTrackColor:
                                                AppColors.neutral11,
                                            activeColor: AppColors.primary01,
                                            activeTrackColor: AppColors.primary01,
                                            thumbColor:
                                                WidgetStateProperty.resolveWith<
                                                  Color
                                                >((states) {
                                                  if (states.contains(
                                                    WidgetState.selected,
                                                  )) {
                                                    return AppColors.neutral09;
                                                  }
                                                  return Colors.grey;
                                                }),
                                            trackOutlineColor:
                                                WidgetStateProperty.resolveWith<
                                                  Color?
                                                >((Set<WidgetState> states) {
                                                  if (states.contains(
                                                    WidgetState.selected,
                                                  )) {
                                                    return Colors.transparent;
                                                  }
                                                  return Colors.transparent;
                                                }),
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (state
                                        .orgShoppingEditIncludeOfferTimeline) ...[
                                      16.toVerticalSizedBox,
                                      AppDropdown(
                                        borderColor:
                                            isDark
                                                ? AppColors.neutral05
                                                : AppColors.neutral01,
                                        fillColor:
                                            isDark
                                                ? AppColors.neutral01
                                                : AppColors.neutral07,
                                        hintTextStyle: CustomTextStyle.body2B(
                                          color:
                                              isDark
                                                  ? AppColors.neutral07
                                                  : AppColors.neutral05,
                                        ),
                                        list: ["Yes", "No"],
                                        selectedValue:
                                            ["Yes", "No"].contains(
                                                  state
                                                      .offerController
                                                      .value
                                                      .text,
                                                )
                                                ? state.offerController.value.text
                                                : null,
                                        callback: (dynamic value) {
                                          createPostCubit.onOfferChanged(value);
                                        },
                                        hintText: "offers/events available?",
                                        icon: ImagePath.offer,
                                        iconColor:
                                            state.offerController.value.text ==
                                                    'Yes'
                                                ? AppColors.primary01
                                                : AppColors.neutral06,
                                      ),
                                      if (state.offerController.value.text ==
                                          'Yes') ...[
                                        16.toVerticalSizedBox,
                                        Row(
                                          children: [
                                            Expanded(
                                              child: AppClickable(
                                                onPressed: () {
                                                  final cubit =
                                                      context
                                                          .read<DateRangeCubit>();
                                                  DateRangePopup.show(
                                                    cubit: cubit,
                                                    context: context,
                                                    isFormOrganizationScreen:
                                                        false,
                                                        // An offer cannot have started in the past. Editing is
                                                        // exempt: an existing offer may legitimately have begun
                                                        // before today, and blocking it would make such a post
                                                        // uneditable.
                                                        minDate: (widget.parms?.isEdit ?? false)
                                                            ? null
                                                            : DateTime.now(),
                                                    onPressed: (value) {
                                                      createPostCubit
                                                          .onStartChanged(value);
                                                    },
                                                  ).then((value) {});
                                                },
                                                child: AbsorbPointer(
                                                  child: CustomTextFieldWithLabel(
                                                    controllerTextStyle:
                                                        CustomTextStyle.body2B(
                                                          color:
                                                              isDark
                                                                  ? AppColors
                                                                      .neutral07
                                                                  : AppColors
                                                                      .neutral05,
                                                        ),
                                                    controller:
                                                        state.orgsStartTime.value,
                                                    disableBorder: true,
                                                    hint: "Open Date",
                                                    contentPadding:
                                                        EdgeInsets.all(
                                                          16.heightMultiplier,
                                                        ),
                                                    fillcolor:
                                                        isDark
                                                            ? AppColors.neutral01
                                                            : AppColors.neutral07,
                                                    hintTextStyle:
                                                        CustomTextStyle.body2B(
                                                          color:
                                                              isDark
                                                                  ? AppColors
                                                                      .neutral07
                                                                  : AppColors
                                                                      .neutral05,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            12.toHorizontalSizedBox,
                                            Expanded(
                                              child: AppClickable(
                                                onPressed: () {
                                                  final cubit =
                                                      context
                                                          .read<DateRangeCubit>();
                                                  DateRangePopup.show(
                                                    cubit: cubit,
                                                    context: context,
                                                    isFormOrganizationScreen:
                                                        false,
                                                        // An offer cannot have started in the past. Editing is
                                                        // exempt: an existing offer may legitimately have begun
                                                        // before today, and blocking it would make such a post
                                                        // uneditable.
                                                        minDate: (widget.parms?.isEdit ?? false)
                                                            ? null
                                                            : DateTime.now(),
                                                    onPressed: (value) {
                                                      createPostCubit
                                                          .onEndChanged(value);
                                                    },
                                                  ).then((value) {});
                                                },
                                                child: AbsorbPointer(
                                                  child: CustomTextFieldWithLabel(
                                                    controllerTextStyle:
                                                        CustomTextStyle.body2B(
                                                          color:
                                                              isDark
                                                                  ? AppColors
                                                                      .neutral07
                                                                  : AppColors
                                                                      .neutral05,
                                                        ),
                                                    controller:
                                                        state
                                                            .orgClosingTime
                                                            .value,
                                                    disableBorder: true,
                                                    hint: "Close Date",
                                                    contentPadding:
                                                        EdgeInsets.all(
                                                          16.heightMultiplier,
                                                        ),
                                                    fillcolor:
                                                        isDark
                                                            ? AppColors.neutral01
                                                            : AppColors.neutral07,
                                                    hintTextStyle:
                                                        CustomTextStyle.body2B(
                                                          color:
                                                              isDark
                                                                  ? AppColors
                                                                      .neutral07
                                                                  : AppColors
                                                                      .neutral05,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ],
                                  ],
                                ],
                                16.toVerticalSizedBox,
                              ],
                              // Tags (Optional) - just above location
                              if (!isWhatsNew && !isEditPost) ...[
                                Builder(
                                  builder: (context) {
                                    String currentCategory =
                                        state.selectedCategory.value;
                                    if (state.userType == UserType.organization) {
                                      final orgTypes =
                                          context
                                              .read<HomeCubit>()
                                              .state
                                              .organizationProfileModel
                                              ?.profile
                                              ?.firstOrNull
                                              ?.organizationType;
                                      final orgTypeIndex =
                                          orgTypes != null && orgTypes == 0
                                              ? 0
                                              : (orgTypes ?? 0) - 1;
                                      final idx = (orgTypeIndex).clamp(
                                        0,
                                        organization.length - 1,
                                      );
                                      currentCategory = organization[idx];
                                    }
                                    final tagList =
                                        createPostCategoryTags[currentCategory] ??
                                        [];
                                    final customTags =
                                        state.selectedTags
                                            .where((t) => !tagList.contains(t))
                                            .toList();
                                    final allDisplayTags = [
                                      ...tagList,
                                      ...customTags,
                                    ];
                                    if (currentCategory.isEmpty)
                                      return const SizedBox.shrink();
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        16.toVerticalSizedBox,
                                        Text(
                                          'Tags',
                                          style: CustomTextStyle.body2B(
                                            color:
                                                isDark
                                                    ? AppColors.neutral08
                                                    : AppColors.neutral01,
                                          ),
                                        ),
                                        8.toVerticalSizedBox,
                                        if (allDisplayTags.isNotEmpty)
                                          Wrap(
                                            spacing: 8.widthMultiplier,
                                            runSpacing: 8.heightMultiplier,
                                            children:
                                                allDisplayTags.map((tag) {
                                                  final isSelected = state
                                                      .selectedTags
                                                      .contains(tag);
                                                  return GestureDetector(
                                                    onTap:
                                                        () => createPostCubit
                                                            .onTagToggled(tag),
                                                    child: Container(
                                                      padding: EdgeInsets.symmetric(
                                                        horizontal:
                                                            10.widthMultiplier,
                                                        vertical:
                                                            6.heightMultiplier,
                                                      ),
                                                      decoration: BoxDecoration(
                                                        color:
                                                            isSelected
                                                                ? AppColors
                                                                    .primary01
                                                                : (isDark
                                                                    ? AppColors
                                                                        .neutral02
                                                                    : AppColors
                                                                        .neutral07),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              16.radiusMultiplier,
                                                            ),
                                                        border: Border.all(
                                                          color:
                                                              isSelected
                                                                  ? AppColors
                                                                      .primary01
                                                                  : (isDark
                                                                      ? AppColors
                                                                          .neutral06
                                                                      : AppColors
                                                                          .neutral05),
                                                          width:
                                                              0.5.widthMultiplier,
                                                        ),
                                                      ),
                                                      child: Text(
                                                        '#$tag',
                                                        style: CustomTextStyle.body4R(
                                                          fontSize:
                                                              11.textMultiplier,
                                                          color:
                                                              isSelected
                                                                  ? AppColors
                                                                      .neutral09
                                                                  : (isDark
                                                                      ? AppColors
                                                                          .neutral08
                                                                      : AppColors
                                                                          .neutral02),
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                }).toList(),
                                          ),
                                        12.toVerticalSizedBox,
                                        ValueListenableBuilder<TextEditingValue>(
                                          valueListenable: _customTagController,
                                          builder: (context, value, _) {
                                            final hasText =
                                                value.text.trim().isNotEmpty;
                                            return CustomTextFieldWithLabel(
                                              controller: _customTagController,
                                              hint: 'Add custom tag...',
                                              disableBorder: isDark,
                                              contentPadding:
                                                  EdgeInsets.symmetric(
                                                    horizontal:
                                                        12.widthMultiplier,
                                                    vertical: 12.heightMultiplier,
                                                  ),
                                              fillcolor:
                                                  isDark
                                                      ? AppColors.neutral02
                                                      : AppColors.neutral07,
                                              hintTextStyle:
                                                  CustomTextStyle.body2R(
                                                    color: AppColors.neutral05,
                                                  ),
                                              controllerTextStyle:
                                                  CustomTextStyle.body2R(
                                                    color:
                                                        isDark
                                                            ? AppColors.neutral09
                                                            : AppColors.neutral01,
                                                  ),
                                              suffix: TextButton(
                                                onPressed:
                                                    hasText
                                                        ? () {
                                                          final tag =
                                                              _customTagController
                                                                  .text
                                                                  .trim();
                                                          if (tag.isEmpty) return;
                                                          createPostCubit
                                                              .onTagToggled(tag);
                                                          _customTagController
                                                              .clear();
                                                          FocusScope.of(
                                                            context,
                                                          ).unfocus();
                                                        }
                                                        : null,
                                                child: Container(
                                                  padding: EdgeInsets.symmetric(
                                                    horizontal:
                                                        12.widthMultiplier,
                                                    vertical: 6.heightMultiplier,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        hasText
                                                            ? AppColors.primary01
                                                            : (isDark
                                                                ? AppColors
                                                                    .neutral03
                                                                : AppColors
                                                                    .neutral06),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          8.radiusMultiplier,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    'Add',
                                                    style: CustomTextStyle.body3M(
                                                      color:
                                                          hasText
                                                              ? AppColors
                                                                  .neutral09
                                                              : AppColors
                                                                  .neutral05,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                        if (state.tagsRequiredError)
                                          Padding(
                                            padding: EdgeInsets.only(
                                              top: 6.heightMultiplier,
                                            ),
                                            child: Text(
                                              'Please select at least one tag',
                                              style: CustomTextStyle.body3R(
                                                color: AppColors.semantic01,
                                              ),
                                            ),
                                          ),
                                        16.toVerticalSizedBox,
                                      ],
                                    );
                                  },
                                ),
                              ],
                              if (isWhatsNew) ...[
                                Text(
                                  'Your post category is automatically determined from your caption.',
                                  style: CustomTextStyle.body4R(),
                                ),
                                SwitchListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: const Text('Show location on post'),
                                  subtitle: const Text('Coordinates are still sent for nearby discovery.'),
                                  value: state.showLocation,
                                  activeColor: AppColors.primary01,
                                  onChanged: createPostCubit.onShowLocationChanged,
                                ),
                              ],
                              if (shouldShowLocationSection)
                                Container(
                                  margin: EdgeInsets.symmetric(
                                    vertical: 16.heightMultiplier,
                                  ),
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 12.widthMultiplier,
                                    vertical: 12.heightMultiplier,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      width: 0.5.widthMultiplier,
                                      color:
                                          isDark
                                              ? AppColors.neutral08
                                              : AppColors.neutral03,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      12.radiusMultiplier,
                                    ),
                                  ),

                                  child: Column(
                                    children: [
                                      if (showLocationControls) ...[
                                        16.toVerticalSizedBox,
                                        if ((widget.parms?.isEdit ?? false) &&
                                            (state.userType ==
                                                    UserType.organization ||
                                                state.userType ==
                                                    UserType.blogger))
                                          Container(
                                            decoration: BoxDecoration(
                                              color:
                                                  isDark
                                                      ? AppColors.neutral01
                                                      : AppColors.neutral09,
                                              borderRadius: BorderRadius.circular(
                                                12.radiusMultiplier,
                                              ),
                                              border: Border.all(
                                                color:
                                                    isDark
                                                        ? AppColors.neutral08
                                                        : AppColors.neutral03,
                                              ),
                                            ),
                                            child: CustomTextFieldWithLabel(
                                              controller:
                                                  state.placeController.value,
                                              readOnly: true,
                                              disableBorder: true,
                                              disableFillColor:
                                                  isDark
                                                      ? AppColors.neutral01
                                                      : AppColors.neutral09,
                                              hint:
                                                  "Search place (e.g. Mysore Palace Mysore)",
                                              contentPadding: EdgeInsets.all(
                                                16.heightMultiplier,
                                              ),
                                              fillcolor: Colors.transparent,
                                              hintTextStyle:
                                                  CustomTextStyle.body3R(
                                                    color: AppColors.neutral05,
                                                  ),
                                              controllerTextStyle:
                                                  CustomTextStyle.body3R(
                                                    color:
                                                        isDark
                                                            ? AppColors.neutral09
                                                            : AppColors.neutral01,
                                                  ),
                                              prefix: Icon(
                                                Icons.search,
                                                color:
                                                    isDark
                                                        ? AppColors.neutral09
                                                        : AppColors.neutral01,
                                                size: 22,
                                              ),
                                              maxLines: null,
                                              minLines: 1,
                                              onChanged: (_) {},
                                            ),
                                          )
                                        else
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              GestureDetector(
                                                behavior: HitTestBehavior.opaque,
                                                onTap: () {
                                                  FocusScope.of(
                                                    context,
                                                  ).unfocus();
                                                  _searchPlaceFocusNode
                                                      .requestFocus();
                                                },
                                                child: GooglePlaceAutoCompleteTextField(
                                                  focusNode:
                                                      _searchPlaceFocusNode,
                                                  googleAPIKey: _googleMapsApiKey,
                                                  textEditingController:
                                                      state.placeController.value,
                                                  isCrossBtnShown: false,
                                                  countries: const ["in"],
                                                  debounceTime: 800,
                                                  isLatLngRequired: true,
                                                  maxLines: null,
                                                  itemBuilder: (
                                                    BuildContext context,
                                                    int index,
                                                    Prediction prediction,
                                                  ) {
                                                    return Padding(
                                                      padding: EdgeInsets.symmetric(
                                                        horizontal:
                                                            12.widthMultiplier,
                                                        vertical:
                                                            10.heightMultiplier,
                                                      ),
                                                      child: Text(
                                                        prediction.description ??
                                                            '',
                                                        style: CustomTextStyle.body3R(
                                                          color:
                                                              isDark
                                                                  ? AppColors
                                                                      .neutral09
                                                                  : AppColors
                                                                      .neutral01,
                                                        ),
                                                        maxLines: null,
                                                        overflow:
                                                            TextOverflow.visible,
                                                        softWrap: true,
                                                      ),
                                                    );
                                                  },
                                                  boxDecoration: BoxDecoration(
                                                    color:
                                                        isDark
                                                            ? AppColors.neutral01
                                                            : AppColors.neutral09,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          12.radiusMultiplier,
                                                        ),
                                                  ),
                                                  itemClick: (Prediction place) {
                                                    context
                                                        .read<CreatePostCubit>()
                                                        .onPlaceControllerChanged(
                                                          place.description ?? '',
                                                        );
                                                    FocusScope.of(
                                                      context,
                                                    ).unfocus();
                                                  },
                                                  getPlaceDetailWithLatLng: (
                                                    place,
                                                  ) {
                                                    final lat = double.tryParse(
                                                      place.lat ?? '',
                                                    );
                                                    final lng = double.tryParse(
                                                      place.lng ?? '',
                                                    );
                                                    final name =
                                                        place.description;

                                                    if (lat == null ||
                                                        lng == null) {
                                                      return;
                                                    }

                                                    if (!_isWithinIndia(
                                                      lat,
                                                      lng,
                                                    )) {
                                                      ScaffoldMessenger.of(
                                                        context,
                                                      ).showSnackBar(
                                                        const SnackBar(
                                                          content: Text(
                                                            "Please select a location within India.",
                                                          ),
                                                        ),
                                                      );
                                                      return;
                                                    }

                                                    final newLatLng = LatLng(
                                                      lat,
                                                      lng,
                                                    );
                                                    context
                                                        .read<CreatePostCubit>()
                                                        .onLocationSelected(
                                                          newLatLng,
                                                        );
                                                    context
                                                        .read<CreatePostCubit>()
                                                        .onPlaceControllerChanged(
                                                          name ?? "",
                                                        );
                                                        // Runs after itemClick's unfocus: the package fetches
                                                        // place details asynchronously and rebuilds the field,
                                                        // bringing the keyboard back. Dismiss once the frame
                                                        // settles; tapping the field still reopens it.
                                                        WidgetsBinding.instance.addPostFrameCallback((_) {
                                                          FocusManager.instance.primaryFocus?.unfocus();
                                                        });
                                                  },
                                                  inputDecoration: InputDecoration(
                                                    filled: true,
                                                    prefixIcon: Icon(
                                                      Icons.search,
                                                      color:
                                                          isDark
                                                              ? AppColors
                                                                  .neutral09
                                                              : AppColors
                                                                  .neutral01,
                                                      size: 22,
                                                    ),
                                                    fillColor:
                                                        isDark
                                                            ? AppColors.neutral01
                                                            : AppColors.neutral09,
                                                    hintText:
                                                        "Search place (e.g. Mysore Palace Mysore)",
                                                    hintMaxLines: 2,
                                                    hintStyle:
                                                        CustomTextStyle.body3R(
                                                          color:
                                                              AppColors.neutral05,
                                                        ),
                                                    contentPadding:
                                                        EdgeInsets.all(
                                                          16.heightMultiplier,
                                                        ),
                                                    border: OutlineInputBorder(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            20.radiusMultiplier,
                                                          ),
                                                      borderSide: BorderSide(
                                                        color:
                                                            isDark
                                                                ? AppColors
                                                                    .neutral08
                                                                : AppColors
                                                                    .neutral03,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              8.toVerticalSizedBox,
                                              Align(
                                                alignment: Alignment.centerRight,
                                                child: AppClickable(
                                                  onPressed: () async {
                                                    await createPostCubit
                                                        .fillSearchWithCurrentLocation();
                                                  },
                                                  child: Text(
                                                    'Fetch current location',
                                                    style: CustomTextStyle.body3M(
                                                      color: AppColors.primary01,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              // if (!(widget.parms?.isEdit ?? false))
                                              Row(
                                                children: [
                                                  Expanded(
                                                    child: Padding(
                                                      padding: EdgeInsets.only(
                                                        top: 12.heightMultiplier,
                                                      ),
                                                      child: Text(
                                                        'Place not in search? Enter address manually',
                                                        style: CustomTextStyle.body4R(
                                                          color:
                                                              isDark
                                                                  ? AppColors
                                                                      .neutral09
                                                                  : AppColors
                                                                      .neutral10,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  Switch(
                                                    value:
                                                        _manualAddressEntryEnabled,
                                                    activeColor:
                                                        AppColors.primary01,
                                                    onChanged: (v) {
                                                      setState(() {
                                                        _manualAddressEntryEnabled =
                                                            v;
                                                      });
                                                      if (!v) {
                                                        _manualAddressDebounce
                                                            ?.cancel();
                                                        _manualAddressController
                                                            .clear();
                                                      }
                                                    },
                                                  ),
                                                ],
                                              ),
                                              if (_manualAddressEntryEnabled) ...[
                                                12.toVerticalSizedBox,
                                                CustomTextFieldWithLabel(
                                                  controller:
                                                      _manualAddressController,
                                                  contentPadding: EdgeInsets.all(
                                                    16.heightMultiplier,
                                                  ),
                                                  disableBorder: true,
                                                  hint:
                                                      'Enter full address (area, city, PIN).',
                                                  maxLines: 1,
                                                  onChanged: (_) {
                                                    _scheduleManualAddressGeocode();
                                                  },
                                                  fillcolor:
                                                      isDark
                                                          ? AppColors.neutral01
                                                          : AppColors.neutral07,
                                                  hintTextStyle:
                                                      CustomTextStyle.body2B(
                                                        color:
                                                            isDark
                                                                ? AppColors
                                                                    .neutral07
                                                                : AppColors
                                                                    .neutral05,
                                                      ),
                                                  controllerTextStyle:
                                                      CustomTextStyle.body2B(
                                                        color:
                                                            isDark
                                                                ? AppColors
                                                                    .neutral07
                                                                : AppColors
                                                                    .neutral05,
                                                      ),
                                                ),
                                                if (_manualAddressGeocodeLoading) ...[
                                                  8.toVerticalSizedBox,
                                                  Row(
                                                    children: [
                                                      SizedBox(
                                                        width: 18,
                                                        height: 18,
                                                        child:
                                                            CircularProgressIndicator(
                                                              strokeWidth: 2,
                                                              color:
                                                                  AppColors
                                                                      .primary01,
                                                            ),
                                                      ),
                                                      SizedBox(
                                                        width: 10.widthMultiplier,
                                                      ),
                                                      Text(
                                                        'Finding location...',
                                                        style: CustomTextStyle.body4R(
                                                          color:
                                                              isDark
                                                                  ? AppColors
                                                                      .neutral05
                                                                  : AppColors
                                                                      .neutral04,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ],
                                            ],
                                          ),
                                        if (!isEditPost) ...[
                                          16.toVerticalSizedBox,
                                          Text(
                                            "If not found, search using area + city or type the address, and mention the place name in the caption.",
                                            style: CustomTextStyle.body4R(
                                              color:
                                                  isDark
                                                      ? AppColors.neutral09
                                                      : AppColors.neutral10,
                                            ),
                                          ),
                                        ],
                                      ],
                                      16.toVerticalSizedBox,
                                      SizedBox(
                                        height: 300.heightMultiplier,
                                        width: double.infinity,
                                        child: GoogleMapsScreen(
                                          initialPosition:
                                              state.selectedLocation ??
                                              LatLng(
                                                double.parse('12.9629'),
                                                double.parse('77.5775'),
                                              ),
                                        ),
                                      ),
                                      // ],
                                    ],
                                  ),
                                ),
                              if (shouldShowLocationSection &&
                                  locationRadiusNote != null)
                                Padding(
                                  padding: EdgeInsets.only(
                                    left: 4.widthMultiplier,
                                    right: 4.widthMultiplier,
                                    bottom: 4.heightMultiplier,
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        Icons.info_outline,
                                        size: 14.widthMultiplier,
                                        color:
                                            isDark
                                                ? AppColors.neutral07
                                                : AppColors.neutral04,
                                      ),
                                      6.toHorizontalSizedBox,
                                      Expanded(
                                        child: Text(
                                          locationRadiusNote,
                                          style: CustomTextStyle.body4R(
                                            color:
                                                isDark
                                                    ? AppColors.neutral07
                                                    : AppColors.neutral04,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                              20.toVerticalSizedBox,
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class WordLimitingTextInputFormatter extends TextInputFormatter {
  final int maxWords;

  WordLimitingTextInputFormatter(this.maxWords);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Split by whitespace and remove empty values
    final words = newValue.text.trim().split(RegExp(r'\s+'));

    if (words.length > maxWords) {
      // If word limit exceeded, keep old value
      return oldValue;
    }
    return newValue;
  }
}
