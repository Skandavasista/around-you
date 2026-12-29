import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/create_post/model/generated_preassigned_model.dart';
import 'package:around_you/pages/profile/model/blogger_followed_by_user.dart';

import 'package:around_you/pages/profile/model/blogger_profile.dart';

import 'package:around_you/pages/profile/model/blogger_user_profile_model.dart'
    hide Profile;
import 'package:around_you/pages/profile/model/edit_blogger_model.dart';
import 'package:around_you/pages/profile/model/edit_organization_profile.dart'
    hide Profile;
import 'package:around_you/pages/profile/model/organization_profile_model.dart'
    hide Profile;
import 'package:around_you/pages/profile/model/organization_user_profile.dart';
import 'package:around_you/pages/profile/model/profile_model.dart';
import 'package:around_you/pages/profile/model/user_leadership_model.dart';
import 'package:around_you/pages/profile/model/user_profile_model.dart';
import 'package:around_you/pages/profile/model/voted_post_model.dart';
import 'package:around_you/pages/profile/screen/unblock_screen.dart';
import 'package:around_you/pages/profile/screen/widget/my_activities/post_commnet.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/shared/widgets/textfield/custom_text_field_with_label.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import 'package:google_maps_flutter/google_maps_flutter.dart' show LatLng;

class ProfileState extends Equatable {
  final ApiStatus apiStatus;
  final Map<String, dynamic> v2Header;
  final ApiStatus v2HeaderStatus;
  final UserProfileModel? userProfileModel;
  final BloggerProfileModel? bloggerProfileModel;
  final OrganizationProfileModel? organizationProfileModel;

  final ApiStatus blockedApiStatus;
  final ApiStatus unblockedApiStatus;
  final ApiStatus getSavePostApiStatus;
  final ApiStatus getLikedPostApiStatus;
  final ApiStatus getCommentPostApiStatus;
  final ApiStatus companyProfileApiStatus;
  final ApiStatus getBloggerFollowedUser;
  final ApiStatus bloggerFollowersCountApiStatus;
  final ApiStatus followedUser;
  final List<UnBlockPage> listOfUnBlockUser;
  final int userType;
  final int postType;
  final List<CommonPostWidgetDetails> userPostModel;
  final List<VotedPostModel> votedModel;
  final List<PostCommentParms> postCommentList;
  final List<UserLeaderShipModel> leaderShipParms;
  final ApiStatus leaderShipApiStatus;
  final int leaderFilter;
  final FieldState<TextEditingController> nameController;
  final FieldState<TextEditingController> genderController;
  final FieldState<TextEditingController> dobController;
  final FieldState<TextEditingController> usernameController;
  final FieldState<TextEditingController> locationController;
  final FieldState<TextEditingController> companyName;
  final FieldState<TextEditingController> companyEmail;
  final FieldState<TextEditingController> companyHandle;
  final FieldState<TextEditingController> companyBio;
  final FieldState<TextEditingController> companyPhoneNumber;
  final FieldState<TextEditingController> companyWebsiteUrl;
  final FieldState<TextEditingController> companyContactPersonName;
  final FieldState<String> companyType;
  final FieldState<String> designationType;
  final String selectedProfilePicPath;
  final List<EditUserProfileModel> editUserProfileModel;
  final List<String> selectedInterest;
  final GenratePreAssignedUrlModel? genratePreAssignedUrlModel;
  final ApiStatus adultContentApiStatus;
  final ApiStatus createPostApiStatus;
  final bool containAdultContent;

  /// True while a newly picked profile photo is still being uploaded or
  /// scanned for adult content.
  ///
  /// Submit buttons stay locked for this whole window. Gating only on
  /// [containAdultContent] was not enough: that flag is false until the scan
  /// answers, so anyone tapping Continue quickly got past an unscanned photo.
  /// It also covers the upload itself — pressing Continue mid-upload saved the
  /// previous URL, which is why a perfectly normal photo change appeared not
  /// to take effect.
  ///
  /// A computed getter, not a field, so copyWith/props/the constructor are
  /// untouched. Both statuses always settle on success or failed, so this can
  /// never latch on.
  bool get profilePhotoScanPending =>
      createPostApiStatus.isLoading || adultContentApiStatus.isLoading;
  final ApiStatus updateProfile;
  final ApiStatus privacyPolicy;
  final ApiStatus termAndCondition;
  final double lat;
  final double long;
  final bool location;
  final String termAndConditionText;
  final String privacyPolicyText;
  final ApiStatus followedBloggerApiStatus;
  final List<UnBlockPage> listOfFollowedBlogger;
  final BloggerUserProfileModel? bloggerUserProfileModel;
  final LatLng? selectedLatLong;
  final EditBloggerResponse? editBloggerResponse;
  final OrganizationEditModel? organizationEditModel;
  final List<BloggerFollowedByUser>? followedBloggerUser;
  final int bloggerFollowersCount;
  final int companyTypeIndex;
  final int selectedIndex;
  final ApiStatus categoryApiStatus;
  final int currentPage;
  final bool hasMore;
  final bool isLoadingMore;

  // Pagination for the blogger's followers list (followedBloggerUser).
  final int followersPage;
  final bool followersHasMore;
  final bool followersLoadingMore;

  // Pagination for the "following" list (listOfFollowedBlogger).
  final int followingPage;
  final bool followingHasMore;
  final bool followingLoadingMore;

  final List<Profile> userProfile;
  final String locationReason;
  final List<BloggerProfile> bloggerProfile;
  final LatLng? locationUpdateLatLong;
  final OrganizationUserProfileModel? organizationUserProfileModel;
  final ApiStatus deleteApiStatus;
  ProfileState({
    required this.apiStatus,
    this.v2Header = const {},
    this.v2HeaderStatus = ApiStatus.int,
    this.userProfileModel,
    this.bloggerProfileModel,
    this.organizationProfileModel,
    required this.listOfUnBlockUser,
    required this.blockedApiStatus,
    required this.getBloggerFollowedUser,
    required this.bloggerFollowersCountApiStatus,
    required this.followedUser,
    required this.getSavePostApiStatus,
    required this.getLikedPostApiStatus,
    required this.getCommentPostApiStatus,
    required this.unblockedApiStatus,
    required this.postType,
    required this.userType,
    required this.userPostModel,
    required this.votedModel,
    required this.postCommentList,
    required this.leaderShipParms,
    required this.leaderShipApiStatus,
    required this.leaderFilter,
    required this.dobController,
    required this.companyPhoneNumber,
    required this.genderController,
    required this.nameController,
    required this.usernameController,
    required this.locationController,
    required this.selectedProfilePicPath,
    required this.editUserProfileModel,
    required this.selectedInterest,
    this.genratePreAssignedUrlModel,
    required this.adultContentApiStatus,
    required this.createPostApiStatus,
    required this.containAdultContent,
    required this.updateProfile,
    required this.lat,
    required this.long,
    required this.location,
    required this.privacyPolicy,
    required this.termAndCondition,
    required this.privacyPolicyText,
    required this.termAndConditionText,
    required this.followedBloggerApiStatus,
    required this.listOfFollowedBlogger,
    this.bloggerUserProfileModel,
    this.selectedLatLong,
    required this.companyBio,
    required this.companyEmail,
    required this.companyHandle,
    required this.companyName,
    required this.companyProfileApiStatus,
    required this.companyType,
    this.editBloggerResponse,
    this.followedBloggerUser,
    required this.bloggerFollowersCount,
    this.organizationEditModel,
    required this.companyTypeIndex,
    required this.companyWebsiteUrl,
    required this.companyContactPersonName,
    required this.designationType,
    required this.selectedIndex,
    required this.categoryApiStatus,
    required this.currentPage,
    required this.hasMore,
    required this.isLoadingMore,
    this.followersPage = 0,
    this.followersHasMore = true,
    this.followersLoadingMore = false,
    this.followingPage = 0,
    this.followingHasMore = true,
    this.followingLoadingMore = false,
    required this.userProfile,
    required this.locationReason,
    required this.bloggerProfile,
    this.locationUpdateLatLong,
    this.organizationUserProfileModel,
    required this.deleteApiStatus,
  });
  factory ProfileState.init() {
    return ProfileState(
      apiStatus: ApiStatus.int,
      userProfileModel: null,
      bloggerProfileModel: null,
      organizationProfileModel: null,
      listOfUnBlockUser: [],
      blockedApiStatus: ApiStatus.int,
      getSavePostApiStatus: ApiStatus.int,
      unblockedApiStatus: ApiStatus.int,
      getLikedPostApiStatus: ApiStatus.int,
      followedUser: ApiStatus.int,
      getCommentPostApiStatus: ApiStatus.int,
      companyProfileApiStatus: ApiStatus.int,
      getBloggerFollowedUser: ApiStatus.int,
      bloggerFollowersCountApiStatus: ApiStatus.int,
      postType: 0,
      userType: 1,
      userPostModel: [],
      votedModel: [],
      postCommentList: [],
      leaderShipParms: [],
      leaderShipApiStatus: ApiStatus.int,
      leaderFilter: 0,
      nameController: FieldState.initial(value: TextEditingController()),
      dobController: FieldState.initial(value: TextEditingController()),
      genderController: FieldState.initial(value: TextEditingController()),
      usernameController: FieldState.initial(value: TextEditingController()),
      locationController: FieldState.initial(value: TextEditingController()),
      companyBio: FieldState.initial(value: TextEditingController()),
      companyEmail: FieldState.initial(value: TextEditingController()),
      companyHandle: FieldState.initial(value: TextEditingController()),
      companyName: FieldState.initial(value: TextEditingController()),
      companyPhoneNumber: FieldState.initial(value: TextEditingController()),
      companyWebsiteUrl: FieldState.initial(value: TextEditingController()),
      companyContactPersonName: FieldState.initial(
        value: TextEditingController(),
      ),
      companyType: FieldState.initial(value: ''),
      designationType: FieldState.initial(value: ''),
      selectedProfilePicPath: '',
      editUserProfileModel: [],
      selectedInterest: [],
      adultContentApiStatus: ApiStatus.int,
      genratePreAssignedUrlModel: null,
      createPostApiStatus: ApiStatus.int,
      containAdultContent: false,
      updateProfile: ApiStatus.int,
      lat: 0.0,
      long: 0.0,
      location: false,
      privacyPolicy: ApiStatus.int,
      termAndCondition: ApiStatus.int,
      termAndConditionText: '',
      privacyPolicyText: '',
      followedBloggerApiStatus: ApiStatus.int,
      listOfFollowedBlogger: [],
      bloggerUserProfileModel: null,
      selectedLatLong: null,
      editBloggerResponse: null,
      followedBloggerUser: null,
      bloggerFollowersCount: 0,
      organizationEditModel: null,
      companyTypeIndex: 0,
      selectedIndex: 0,
      categoryApiStatus: ApiStatus.int,
      currentPage: 0,
      hasMore: true,
      isLoadingMore: false,
      userProfile: [],
      locationReason: '',
      bloggerProfile: [],
      locationUpdateLatLong: null,
      organizationUserProfileModel: null,
      deleteApiStatus: ApiStatus.int,
    );
  }
  ProfileState copyWith({
    Map<String, dynamic>? v2Header,
    ApiStatus? v2HeaderStatus,
    ApiStatus? apiStatus,
    UserProfileModel? userProfileModel,
    BloggerProfileModel? bloggerProfileModel,
    OrganizationProfileModel? organizationProfileModel,
    List<UnBlockPage>? listOfUnBlockUser,
    ApiStatus? blockedApiStatus,
    ApiStatus? unblockedApiStatus,
    ApiStatus? getSavePostApiStatus,
    ApiStatus? getLikedPostApiStatus,
    ApiStatus? getCommentPostApiStatus,
    ApiStatus? getBloggerFollowedUser,
    ApiStatus? bloggerFollowersCountApiStatus,
    ApiStatus? followedUser,
    int? userType,
    int? postType,
    List<CommonPostWidgetDetails>? userPostModel,
    List<VotedPostModel>? votedModel,
    List<PostCommentParms>? postCommentList,
    List<UserLeaderShipModel>? leaderShipParms,
    ApiStatus? leaderShipApiStatus,
    int? leaderFilter,
    FieldState<TextEditingController>? nameController,
    FieldState<TextEditingController>? genderController,
    FieldState<TextEditingController>? dobController,
    FieldState<TextEditingController>? usernameController,
    FieldState<TextEditingController>? locationController,
    FieldState<TextEditingController>? companyPhoneNumber,
    FieldState<TextEditingController>? companyWebsiteUrl,
    FieldState<TextEditingController>? companyContactPersonName,
    FieldState<String>? companyType,
    FieldState<String>? designationType,
    String? selectedProfilePicPath,
    List<EditUserProfileModel>? editUserProfileModel,
    List<String>? selectedInterest,
    GenratePreAssignedUrlModel? genratePreAssignedUrlModel,
    bool clearProfilePic = false,
    ApiStatus? adultContentApiStatus,
    ApiStatus? createPostApiStatus,
    bool? containAdultContent,
    ApiStatus? updateProfile,
    double? lat,
    double? long,
    bool? location,
    ApiStatus? termAndCondition,
    ApiStatus? privacyPolicy,
    String? termAndConditionText,
    String? privacyPolicyText,
    ApiStatus? followedBloggerApiStatus,
    List<UnBlockPage>? listOfFollowedBlogger,
    BloggerUserProfileModel? bloggerUserProfileModel,
    LatLng? selectedLatLong,
    FieldState<TextEditingController>? companyName,
    FieldState<TextEditingController>? companyEmail,
    FieldState<TextEditingController>? companyHandle,
    FieldState<TextEditingController>? companyBio,

    ApiStatus? companyProfileApiStatus,
    EditBloggerResponse? editBloggerResponse,
    List<BloggerFollowedByUser>? followedBloggerUser,
    int? bloggerFollowersCount,
    OrganizationEditModel? organizationEditModel,
    int? companyTypeIndex,
    int? selectedIndex,
    ApiStatus? categoryApiStatus,
    int? currentPage,
    bool? hasMore,
    bool? isLoadingMore,
    int? followersPage,
    bool? followersHasMore,
    bool? followersLoadingMore,
    int? followingPage,
    bool? followingHasMore,
    bool? followingLoadingMore,
    List<Profile>? userProfile,
    String? locationReason,
    List<BloggerProfile>? bloggerProfile,
    LatLng? locationUpdateLatLong,
    OrganizationUserProfileModel? organizationUserProfileModel,
    ApiStatus? deleteApiStatus,
  }) {
    return ProfileState(
      apiStatus: apiStatus ?? this.apiStatus,
      v2Header: v2Header ?? this.v2Header,
      v2HeaderStatus: v2HeaderStatus ?? this.v2HeaderStatus,
      userProfileModel: userProfileModel ?? this.userProfileModel,
      bloggerProfileModel: bloggerProfileModel ?? this.bloggerProfileModel,
      organizationProfileModel:
          organizationProfileModel ?? this.organizationProfileModel,
      listOfUnBlockUser: listOfUnBlockUser ?? this.listOfUnBlockUser,
      blockedApiStatus: blockedApiStatus ?? this.blockedApiStatus,
      unblockedApiStatus: unblockedApiStatus ?? this.unblockedApiStatus,
      userType: userType ?? this.userType,
      postType: postType ?? this.postType,
      getSavePostApiStatus: getSavePostApiStatus ?? this.getSavePostApiStatus,
      userPostModel: userPostModel ?? this.userPostModel,
      votedModel: votedModel ?? this.votedModel,
      getLikedPostApiStatus:
          getLikedPostApiStatus ?? this.getLikedPostApiStatus,
      getCommentPostApiStatus:
          getCommentPostApiStatus ?? this.getCommentPostApiStatus,
      postCommentList: postCommentList ?? this.postCommentList,
      leaderShipParms: leaderShipParms ?? this.leaderShipParms,
      leaderShipApiStatus: leaderShipApiStatus ?? this.leaderShipApiStatus,
      leaderFilter: leaderFilter ?? this.leaderFilter,
      nameController: nameController ?? this.nameController,
      genderController: genderController ?? this.genderController,
      dobController: dobController ?? this.dobController,
      usernameController: usernameController ?? this.usernameController,
      selectedProfilePicPath:
          clearProfilePic
              ? ''
              : (selectedProfilePicPath ?? this.selectedProfilePicPath),
      editUserProfileModel: editUserProfileModel ?? this.editUserProfileModel,
      selectedInterest: selectedInterest ?? this.selectedInterest,
      adultContentApiStatus:
          adultContentApiStatus ?? this.adultContentApiStatus,
      genratePreAssignedUrlModel:
          clearProfilePic
              ? null
              : (genratePreAssignedUrlModel ??
                  this.genratePreAssignedUrlModel),
      createPostApiStatus: createPostApiStatus ?? this.createPostApiStatus,
      containAdultContent: containAdultContent ?? this.containAdultContent,
      updateProfile: updateProfile ?? this.updateProfile,
      lat: lat ?? this.lat,
      long: long ?? this.long,
      location: location ?? this.location,
      termAndCondition: termAndCondition ?? this.termAndCondition,
      privacyPolicy: privacyPolicy ?? this.privacyPolicy,
      termAndConditionText: termAndConditionText ?? this.termAndConditionText,
      privacyPolicyText: privacyPolicyText ?? this.privacyPolicyText,
      followedBloggerApiStatus:
          followedBloggerApiStatus ?? this.followedBloggerApiStatus,
      listOfFollowedBlogger:
          listOfFollowedBlogger ?? this.listOfFollowedBlogger,
      locationController: locationController ?? this.locationController,
      bloggerUserProfileModel:
          bloggerUserProfileModel ?? this.bloggerUserProfileModel,
      selectedLatLong: selectedLatLong ?? this.selectedLatLong,
      companyName: companyName ?? this.companyName,
      companyEmail: companyEmail ?? this.companyEmail,
      companyHandle: companyHandle ?? this.companyHandle,
      companyBio: companyBio ?? this.companyBio,
      companyProfileApiStatus:
          companyProfileApiStatus ?? this.companyProfileApiStatus,
      editBloggerResponse: editBloggerResponse ?? this.editBloggerResponse,
      getBloggerFollowedUser:
          getBloggerFollowedUser ?? this.getBloggerFollowedUser,
      bloggerFollowersCountApiStatus:
          bloggerFollowersCountApiStatus ?? this.bloggerFollowersCountApiStatus,
      followedUser: followedUser ?? this.followedUser,
      followedBloggerUser: followedBloggerUser ?? this.followedBloggerUser,
      bloggerFollowersCount:
          bloggerFollowersCount ?? this.bloggerFollowersCount,
      organizationEditModel:
          organizationEditModel ?? this.organizationEditModel,
      companyPhoneNumber: companyPhoneNumber ?? this.companyPhoneNumber,
      companyType: companyType ?? this.companyType,
      companyTypeIndex: companyTypeIndex ?? this.companyTypeIndex,
      companyWebsiteUrl: companyWebsiteUrl ?? this.companyWebsiteUrl,
      companyContactPersonName:
          companyContactPersonName ?? this.companyContactPersonName,
      designationType: designationType ?? this.designationType,
      selectedIndex: selectedIndex ?? this.selectedIndex,
      categoryApiStatus: categoryApiStatus ?? this.categoryApiStatus,
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      followersPage: followersPage ?? this.followersPage,
      followersHasMore: followersHasMore ?? this.followersHasMore,
      followersLoadingMore: followersLoadingMore ?? this.followersLoadingMore,
      followingPage: followingPage ?? this.followingPage,
      followingHasMore: followingHasMore ?? this.followingHasMore,
      followingLoadingMore: followingLoadingMore ?? this.followingLoadingMore,
      userProfile: userProfile ?? this.userProfile,
      locationReason: locationReason ?? this.locationReason,
      bloggerProfile: bloggerProfile ?? this.bloggerProfile,
      locationUpdateLatLong:
          locationUpdateLatLong ?? this.locationUpdateLatLong,
      organizationUserProfileModel:
          organizationUserProfileModel ?? this.organizationUserProfileModel,
      deleteApiStatus: deleteApiStatus ?? this.deleteApiStatus,
    );
  }

  @override
  List<Object?> get props => [
    v2Header,
    v2HeaderStatus,
    apiStatus,
    userProfileModel,
    bloggerProfileModel,
    organizationProfileModel,
    listOfUnBlockUser,
    blockedApiStatus,
    unblockedApiStatus,
    postType,
    userType,
    getSavePostApiStatus,
    userPostModel,
    votedModel,
    getLikedPostApiStatus,
    getCommentPostApiStatus,
    postCommentList,
    leaderShipParms,
    leaderShipApiStatus,
    leaderFilter,
    usernameController,
    nameController,
    genderController,
    dobController,
    selectedProfilePicPath,
    editUserProfileModel,
    selectedInterest,
    genratePreAssignedUrlModel,
    adultContentApiStatus,
    createPostApiStatus,
    containAdultContent,
    updateProfile,
    lat,
    long,
    location,
    termAndCondition,
    privacyPolicy,
    termAndConditionText,
    privacyPolicyText,
    followedBloggerApiStatus,
    listOfFollowedBlogger,
    locationController,
    bloggerUserProfileModel,
    selectedLatLong,
    companyName,
    companyEmail,
    companyHandle,
    companyBio,
    companyProfileApiStatus,
    editBloggerResponse,
    getBloggerFollowedUser,
    bloggerFollowersCountApiStatus,
    followedUser,
    followedBloggerUser,
    bloggerFollowersCount,
    organizationEditModel,
    companyPhoneNumber,
    companyType,
    companyTypeIndex,
    companyWebsiteUrl,
    companyContactPersonName,
    designationType,
    selectedIndex,
    categoryApiStatus,
    currentPage,
    hasMore,
    isLoadingMore,
    followersPage,
    followersHasMore,
    followersLoadingMore,
    followingPage,
    followingHasMore,
    followingLoadingMore,
    userProfile,
    locationReason,
    bloggerProfile,
    locationUpdateLatLong,
    organizationUserProfileModel,
    deleteApiStatus,
  ];
}
