import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/home/model/blogger_profile.dart';
import 'package:around_you/pages/home/model/comment_model.dart';
import 'package:around_you/pages/home/model/location_model.dart';
import 'package:around_you/pages/home/model/organization_profile.dart';
import 'package:around_you/pages/home/model/user_post_model.dart';
import 'package:around_you/pages/home/model/user_profile_model.dart';
import 'package:around_you/pages/home/screen/explore.dart';
import 'package:around_you/pages/home/screen/widget/blogger_pops.dart';
import 'package:around_you/pages/notification/model/notification_model.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class HomeState extends Equatable {
  final ApiStatus getPostApiStatus;
  final List<CommonPostWidgetDetails>? userPostModel;
  final List<LocationData>? locationData;
  final TextEditingController commentController;
  final bool isVisible;
  final List<CommentModel> postComment;
  final String commentId;
  final int tabIndex;
  final bool? isPostUpvoted;
  final int? postTotalUpvoted;
  final int categoryIndex;
  final UserType? userType;
  final UserType secondaryUserType;
  final UserType backUserType;
  final UserProfileModel? userProfileModel;
  final int distanceRange;
  final bool onlyFollowedBlogger;
  final bool mostVloggedSpot;
  final bool isTraveledMode;
  final bool mostBloggedSpot;
  final List<NearByBloggerPopUpModel> nearByBloggerPopUpModel;
  final ApiStatus nearByBloggerApiStatus;
  final bool followedBloggers;
  final List<SuggestionPost>? suggestionPostsModel;
  final List<ExplorePage> exploreResult;
  final TextEditingController searchController;

  // Pagination for Explore search (normal + travel). Kept separate from the
  // feed pagination fields below so the two never collide.
  final int searchPage;
  final bool searchHasMore;
  final bool searchLoadingMore;
  final ApiStatus exploreApiStatus;

  /// The query text the current [exploreResult]/page belong to. Used to drop a
  /// stale in-flight page whose query no longer matches the search box (live,
  /// debounced search fires overlapping requests).
  final String searchQuery;

  final OrganizationProfileModel? organizationProfileModel;
  final BloggersProfileResponse? bloggersProfileModel;
  final bool allRead;

  // 🔹 Pagination fields
  final int currentPage;
  final bool hasMore;
  final bool isLoadingMore;

  /// Opaque cursor for the NEXT page of the cursor-paginated feeds
  /// (user/org/blogger + their travel variants). Empty string means "no
  /// cursor" — i.e. request the first page. Treat as opaque; never decode it.
  final String nextCursor;
  final bool turnedOnTravelMode;
  final String? selectedDateRange;
  final ApiStatus getUserType;
  final LatLng? travelModeLatLong;
  final String commentHint;
  final bool showSendButton;
  final List<NotificationModel> notifications;
  final ApiStatus notificationApiStatus;
  final int unreadNotificationCount;

  /// True while a "load more" (next page) request for notifications is running.
  final bool isLoadingMoreNotifications;

  /// False once the last page of notifications has been fetched, so the UI
  /// stops firing further "load more" requests.
  final bool hasMoreNotifications;
  final CommonPostWidgetDetails? postById;
  final ApiStatus postByIdApiStatus;
  final List<TravelNotification> travelNotification;
  final ApiStatus postCommentApiStatus;
  final ApiStatus getCommentsApiStatus;
  // Phase 8: independent comment and reply pagination.
  final String commentsNextCursor;
  final bool hasMoreComments;
  final bool isLoadingMoreComments;
  final Map<String, String> replyNextCursors;
  final Map<String, bool> replyHasMore;
  final Set<String> loadingReplyIds;


  /// Id of the post currently being deleted (null when no delete is running).
  /// Used to swap the post's "more" menu for a loader and block re-taps.
  final String? deletingPostId;

  /// Property status filter when categoryIndex == 5 (Rentals): 0=All, 1=Available, 2=Rented, 3=Sold.
  final int propertyStatusIndex;
  final int foodPlaceTypeIndex;
  /// Organization account: from GET /orgs/get_verified_status (`is_verified`).
  final bool? orgIsVerified;
  final ApiStatus orgVerifiedApiStatus;

  /// Blogger account: from GET /blogs/get_verified_status (`is_verified`).
  final bool? blogIsVerified;
  final ApiStatus blogVerifiedApiStatus;
  final int? totalPostsCount;
  final ApiStatus totalPostsCountApiStatus;
  HomeState({
    required this.getPostApiStatus,
    this.userPostModel,
    this.locationData,
    required this.commentController,
    required this.isVisible,
    required this.postComment,
    required this.commentId,
    required this.tabIndex,
    this.isPostUpvoted,
    this.postTotalUpvoted,
    required this.categoryIndex,
    required this.userType,
    required this.secondaryUserType,
    required this.backUserType,
    this.userProfileModel,
    required this.distanceRange,
    required this.onlyFollowedBlogger,
    required this.mostVloggedSpot,
    required this.isTraveledMode,
    required this.mostBloggedSpot,
    required this.nearByBloggerPopUpModel,
    required this.nearByBloggerApiStatus,
    required this.followedBloggers,
    this.suggestionPostsModel,
    required this.exploreResult,
    required this.searchController,
    this.searchPage = 0,
    this.searchHasMore = false,
    this.searchLoadingMore = false,
    this.exploreApiStatus = ApiStatus.int,
    this.searchQuery = '',
    this.organizationProfileModel,
    this.bloggersProfileModel,
    // 🔹 Required in constructor
    required this.currentPage,
    required this.hasMore,
    required this.isLoadingMore,
    this.nextCursor = '',
    required this.turnedOnTravelMode,
    this.selectedDateRange,
    required this.getUserType,
    required this.travelModeLatLong,
    required this.commentHint,
    required this.showSendButton,
    required this.notifications,
    required this.notificationApiStatus,
    required this.allRead,
    required this.unreadNotificationCount,
    this.isLoadingMoreNotifications = false,
    this.hasMoreNotifications = false,
    this.postById,
    required this.postByIdApiStatus,
    required this.travelNotification,
    required this.postCommentApiStatus,
    this.getCommentsApiStatus = ApiStatus.int,
    this.commentsNextCursor = '',
    this.hasMoreComments = false,
    this.isLoadingMoreComments = false,
    this.replyNextCursors = const {},
    this.replyHasMore = const {},
    this.loadingReplyIds = const {},

    this.deletingPostId,
    this.propertyStatusIndex = 0,
    this.foodPlaceTypeIndex = 0,
    this.orgIsVerified,
    required this.orgVerifiedApiStatus,
    this.blogIsVerified,
    required this.blogVerifiedApiStatus,
    this.totalPostsCount,
    required this.totalPostsCountApiStatus,
  });

  factory HomeState.init() {
    return HomeState(
      getPostApiStatus: ApiStatus.int,
      userPostModel: null,
      locationData: null,
      commentController: TextEditingController(),
      isVisible: true,
      postComment: [],
      commentId: '',
      tabIndex: 1,
      isPostUpvoted: null,
      postTotalUpvoted: null,
      categoryIndex: 0,
      userType: null,
      secondaryUserType: UserType.user,
      backUserType: UserType.user,
      userProfileModel: null,
      distanceRange: 15,
      onlyFollowedBlogger: false,
      mostVloggedSpot: false,
      isTraveledMode: false,
      mostBloggedSpot: false,
      nearByBloggerPopUpModel: [],
      nearByBloggerApiStatus: ApiStatus.int,
      followedBloggers: false,
      suggestionPostsModel: null,
      exploreResult: [],
      searchController: TextEditingController(),
      organizationProfileModel: null,
      bloggersProfileModel: null,
      // 🔹 Defaults for pagination
      currentPage: 1,
      hasMore: true,
      isLoadingMore: false,
      nextCursor: '',
      turnedOnTravelMode: false,
      selectedDateRange: null,
      getUserType: ApiStatus.int,
      travelModeLatLong: null,
      commentHint: 'Add a comment...',
      showSendButton: false,
      notificationApiStatus: ApiStatus.int,
      notifications: [],
      allRead: false,
      unreadNotificationCount: 0,
      postById: null,
      postByIdApiStatus: ApiStatus.int,
      travelNotification: [],
      postCommentApiStatus: ApiStatus.int,
      deletingPostId: null,
      propertyStatusIndex: 0,
      orgIsVerified: null,
      orgVerifiedApiStatus: ApiStatus.int,
      blogIsVerified: null,
      blogVerifiedApiStatus: ApiStatus.int,
      totalPostsCount: null,
      totalPostsCountApiStatus: ApiStatus.int,
    );
  }

  HomeState copyWith({
    ApiStatus? getPostApiStatus,
    List<CommonPostWidgetDetails>? userPostModel,
    List<LocationData>? locationData,
    TextEditingController? commentController,
    bool? isVisible,
    List<CommentModel>? postComment,
    String? commentId,
    int? tabIndex,
    bool? isPostUpvoted,
    int? postTotalUpvoted,
    int? categoryIndex,
    UserType? userType,
    UserType? secondaryUserType,
    UserType? backUserType,
    UserProfileModel? userProfileModel,
    int? distanceRange,
    bool? onlyFollowedBlogger,
    bool? mostVloggedSpot,
    bool? isTraveledMode,
    bool? mostBloggedSpot,
    List<NearByBloggerPopUpModel>? nearByBloggerPopUpModel,
    ApiStatus? nearByBloggerApiStatus,
    bool? followedBloggers,
    List<SuggestionPost>? suggestionPostsModel,
    List<ExplorePage>? exploreResult,
    TextEditingController? searchController,
    int? searchPage,
    bool? searchHasMore,
    bool? searchLoadingMore,
    ApiStatus? exploreApiStatus,
    String? searchQuery,
    OrganizationProfileModel? organizationProfileModel,
    BloggersProfileResponse? bloggersProfileModel,

    // 🔹 Pagination
    int? currentPage,
    bool? hasMore,
    bool? isLoadingMore,
    String? nextCursor,
    bool? turnedOnTravelMode,
    String? selectedDateRange,
    ApiStatus? getUserType,
    LatLng? travelModeLatLong,
    bool clearTravelModeLatLong = false,
    String? commentHint,
    bool? showSendButton,
    List<NotificationModel>? notifications,
    ApiStatus? notificationApiStatus,
    bool? allRead,
    int? unreadNotificationCount,
    bool? isLoadingMoreNotifications,
    bool? hasMoreNotifications,
    CommonPostWidgetDetails? postById,
    ApiStatus? postByIdApiStatus,
    List<TravelNotification>? travelNotification,
    ApiStatus? postCommentApiStatus,
    ApiStatus? getCommentsApiStatus,
    String? commentsNextCursor,
    bool? hasMoreComments,
    bool? isLoadingMoreComments,
    Map<String, String>? replyNextCursors,
    Map<String, bool>? replyHasMore,
    Set<String>? loadingReplyIds,

    String? deletingPostId,
    bool clearDeletingPostId = false,
    int? propertyStatusIndex,
    int? foodPlaceTypeIndex,
    bool? orgIsVerified,
    ApiStatus? orgVerifiedApiStatus,
    bool? blogIsVerified,
    ApiStatus? blogVerifiedApiStatus,
    int? totalPostsCount,
    ApiStatus? totalPostsCountApiStatus,
  }) {
    return HomeState(
      getPostApiStatus: getPostApiStatus ?? this.getPostApiStatus,
      userPostModel: userPostModel ?? this.userPostModel,
      locationData: locationData ?? this.locationData,
      commentController: commentController ?? this.commentController,
      isVisible: isVisible ?? this.isVisible,
      postComment: postComment ?? this.postComment,
      commentId: commentId ?? this.commentId,
      tabIndex: tabIndex ?? this.tabIndex,
      isPostUpvoted: isPostUpvoted ?? this.isPostUpvoted,
      postTotalUpvoted: postTotalUpvoted ?? this.postTotalUpvoted,
      categoryIndex: categoryIndex ?? this.categoryIndex,
      userType: userType ?? this.userType,
      secondaryUserType: secondaryUserType ?? this.secondaryUserType,
      backUserType: backUserType ?? this.backUserType,
      userProfileModel: userProfileModel ?? this.userProfileModel,
      distanceRange: distanceRange ?? this.distanceRange,
      onlyFollowedBlogger: onlyFollowedBlogger ?? this.onlyFollowedBlogger,
      mostVloggedSpot: mostVloggedSpot ?? this.mostVloggedSpot,
      isTraveledMode: isTraveledMode ?? this.isTraveledMode,
      mostBloggedSpot: mostBloggedSpot ?? this.mostBloggedSpot,
      nearByBloggerPopUpModel:
          nearByBloggerPopUpModel ?? this.nearByBloggerPopUpModel,
      nearByBloggerApiStatus:
          nearByBloggerApiStatus ?? this.nearByBloggerApiStatus,
      followedBloggers: followedBloggers ?? this.followedBloggers,
      suggestionPostsModel: suggestionPostsModel ?? this.suggestionPostsModel,
      exploreResult: exploreResult ?? this.exploreResult,
      searchController: searchController ?? this.searchController,
      searchPage: searchPage ?? this.searchPage,
      searchHasMore: searchHasMore ?? this.searchHasMore,
      searchLoadingMore: searchLoadingMore ?? this.searchLoadingMore,
      exploreApiStatus: exploreApiStatus ?? this.exploreApiStatus,
      searchQuery: searchQuery ?? this.searchQuery,
      organizationProfileModel:
          organizationProfileModel ?? this.organizationProfileModel,
      bloggersProfileModel: bloggersProfileModel ?? this.bloggersProfileModel,
      // 🔹 Pagination
      currentPage: currentPage ?? this.currentPage,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      nextCursor: nextCursor ?? this.nextCursor,
      turnedOnTravelMode: turnedOnTravelMode ?? this.turnedOnTravelMode,
      selectedDateRange: selectedDateRange ?? this.selectedDateRange,
      getUserType: getUserType ?? this.getUserType,
      travelModeLatLong: clearTravelModeLatLong
          ? null
          : (travelModeLatLong ?? this.travelModeLatLong),
      commentHint: commentHint ?? this.commentHint,
      showSendButton: showSendButton ?? this.showSendButton,
      notificationApiStatus:
          notificationApiStatus ?? this.notificationApiStatus,
      notifications: notifications ?? this.notifications,
      allRead: allRead ?? this.allRead,
      unreadNotificationCount:
          unreadNotificationCount ?? this.unreadNotificationCount,
      isLoadingMoreNotifications:
          isLoadingMoreNotifications ?? this.isLoadingMoreNotifications,
      hasMoreNotifications: hasMoreNotifications ?? this.hasMoreNotifications,
      postById: postById ?? this.postById,
      postByIdApiStatus: postByIdApiStatus ?? this.postByIdApiStatus,
      travelNotification: travelNotification ?? this.travelNotification,
      postCommentApiStatus: postCommentApiStatus ?? this.postCommentApiStatus,
      getCommentsApiStatus: getCommentsApiStatus ?? this.getCommentsApiStatus,
      commentsNextCursor: commentsNextCursor ?? this.commentsNextCursor,
      hasMoreComments: hasMoreComments ?? this.hasMoreComments,
      isLoadingMoreComments: isLoadingMoreComments ?? this.isLoadingMoreComments,
      replyNextCursors: replyNextCursors ?? this.replyNextCursors,
      replyHasMore: replyHasMore ?? this.replyHasMore,
      loadingReplyIds: loadingReplyIds ?? this.loadingReplyIds,

      deletingPostId:
          clearDeletingPostId ? null : (deletingPostId ?? this.deletingPostId),
      propertyStatusIndex: propertyStatusIndex ?? this.propertyStatusIndex,
      foodPlaceTypeIndex: foodPlaceTypeIndex ?? this.foodPlaceTypeIndex,
      orgIsVerified: orgIsVerified ?? this.orgIsVerified,
      orgVerifiedApiStatus: orgVerifiedApiStatus ?? this.orgVerifiedApiStatus,
      blogIsVerified: blogIsVerified ?? this.blogIsVerified,
      blogVerifiedApiStatus:
          blogVerifiedApiStatus ?? this.blogVerifiedApiStatus,
      totalPostsCount: totalPostsCount ?? this.totalPostsCount,
      totalPostsCountApiStatus:
          totalPostsCountApiStatus ?? this.totalPostsCountApiStatus,
    );
  }

  @override
  List<Object?> get props => [
    getPostApiStatus,
    userPostModel,
    locationData,
    commentController,
    isVisible,
    postComment,
    commentId,
    tabIndex,
    isPostUpvoted,
    postTotalUpvoted,
    categoryIndex,
    userType,
    secondaryUserType,
    backUserType,
    userProfileModel,
    distanceRange,
    onlyFollowedBlogger,
    mostVloggedSpot,
    isTraveledMode,
    mostBloggedSpot,
    nearByBloggerPopUpModel,
    nearByBloggerApiStatus,
    followedBloggers,
    suggestionPostsModel,
    exploreResult,
    searchController,
    searchPage,
    searchHasMore,
    searchLoadingMore,
    exploreApiStatus,
    searchQuery,
    organizationProfileModel,
    bloggersProfileModel,
    // 🔹 Include in props
    currentPage,
    hasMore,
    isLoadingMore,
    nextCursor,
    turnedOnTravelMode,
    selectedDateRange,
    getUserType,
    travelModeLatLong,
    commentHint,
    showSendButton,
    notifications,
    notificationApiStatus,
    allRead,
    unreadNotificationCount,
    isLoadingMoreNotifications,
    hasMoreNotifications,
    postById,
    postByIdApiStatus,
    travelNotification,
    postCommentApiStatus,
    getCommentsApiStatus,
    commentsNextCursor,
    hasMoreComments,
    isLoadingMoreComments,
    replyNextCursors,
    replyHasMore,
    loadingReplyIds,

    deletingPostId,
    propertyStatusIndex,
    foodPlaceTypeIndex,
    orgIsVerified,
    orgVerifiedApiStatus,
    blogIsVerified,
    blogVerifiedApiStatus,
    totalPostsCount,
    totalPostsCountApiStatus,
  ];
}
