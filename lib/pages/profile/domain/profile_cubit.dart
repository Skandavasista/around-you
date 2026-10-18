import 'dart:developer';
import 'dart:io';
import 'package:around_you/constants/constants.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/core/user_notifier/user_cubit.dart';
import 'package:around_you/pages/chat/domain/chat_cubit.dart';
import 'package:around_you/pages/create_post/domain/create_post_cubit.dart';
import 'package:around_you/pages/create_post/model/generated_preassigned_model.dart';
import 'package:around_you/pages/create_post/repository/create_post_repository.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/onboarding/domain/onboarding_cubit.dart';
import 'package:around_you/pages/onboarding/repository/onboarding_repository.dart';
import 'package:around_you/pages/onboarding/widget/adult_content_pop.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/pages/profile/model/blogger_commnet_model.dart';
import 'package:around_you/pages/profile/model/blogger_followed_by_user.dart';
import 'package:around_you/pages/profile/model/blogger_profile.dart';
import 'package:around_you/pages/profile/model/blogger_user_profile_model.dart';
import 'package:around_you/pages/profile/model/edit_blogger_model.dart';
import 'package:around_you/pages/profile/model/edit_organization_profile.dart';
import 'package:around_you/pages/profile/model/following_user.dart';
import 'package:around_you/pages/profile/model/organization_comment_model.dart';
import 'package:around_you/pages/profile/model/organization_profile_model.dart';
import 'package:around_you/pages/profile/model/organization_user_profile.dart';
import 'package:around_you/pages/profile/model/profile_model.dart';
import 'package:around_you/pages/profile/model/save_blogger_post.dart';
import 'package:around_you/pages/profile/model/save_organization_post_model.dart';
import 'package:around_you/pages/profile/model/save_user_post_model.dart';
import 'package:around_you/pages/profile/model/unblock_user.dart';
import 'package:around_you/pages/profile/model/user_comment_model.dart';
import 'package:around_you/pages/profile/model/user_leadership_model.dart';
import 'package:around_you/pages/profile/model/user_profile_model.dart';
import 'package:around_you/pages/profile/model/voted_post_model.dart';
import 'package:around_you/pages/profile/repository/profile_repository.dart';
import 'package:around_you/pages/profile/screen/unblock_screen.dart';
import 'package:around_you/pages/profile/screen/widget/my_activities/post_commnet.dart';
import 'package:around_you/router/api_route.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/utils/snack_bar.dart';
import 'package:around_you/utils/validators.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/extensions/date_extensions.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/utils/app_debouncer.dart';
import 'package:around_you/utils/storage_utils.dart';
import 'package:around_you/utils/toast_util.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' show LatLng;

import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;

class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit() : super(ProfileState.init()) {
    _appDeBouncer = AppDeBouncer(delay: const Duration(milliseconds: 800));
  }

  late AppDeBouncer _appDeBouncer;
  ProfileRepository profileRepository = ProfileRepository();
  final ImagePicker _picker = ImagePicker();
  final CreatePostRepository createPostRepository = CreatePostRepository();
  final OnboardingRepository onboardingRepository = OnboardingRepository();
  void getUserProfile() async {
    emit(state.copyWith(apiStatus: ApiStatus.loading));
    try {
      final response = await profileRepository.getUserProfile();
      final data = UserProfileModel.fromJson(response);
      emit(
        state.copyWith(userProfileModel: data, apiStatus: ApiStatus.success),
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(state.copyWith(apiStatus: ApiStatus.failed));
    }
  }

  void clearHomeCubit() {
    emit(ProfileState.init());
  }

  void getUserProfileById({
    String? userId,
    int? categoryType,
    bool isLoadMore = false,
    int limit = 10,
  }) async {
    // Prevent loading more when no more data
    if (isLoadMore && (!state.hasMore || state.isLoadingMore)) return;
    if (isLoadMore) {
      emit(state.copyWith(isLoadingMore: true));
    } else if (state.selectedIndex > 0) {
      emit(state.copyWith(categoryApiStatus: ApiStatus.loading));
    } else {
      emit(
        state.copyWith(
          apiStatus: ApiStatus.loading,

          currentPage: 0,
          hasMore: true,
          userPostModel: [],
        ),
      );
    }

    try {
      final response = await profileRepository.getUserProfileById(
        userId ?? '',
        state.selectedIndex,
        isLoadMore ? state.currentPage + 1 : 0,
      );
      final data = UserProfileModel.fromJson(response);
      List<CommonPostWidgetDetails> newPosts = [];
      for (int i = 0; i < (data.posts?.length ?? 0); i++) {
        final item = data.posts?[i];
        newPosts.add(
          CommonPostWidgetDetails(
            fullName: item?.fullName ?? '',
            dateTimeAgo: item?.datetime?.timeAgo() ?? '',
            postId: item?.postId ?? '',
            caption: item?.caption ?? '',
            isUserUpVoted: item?.isUserVoted,
            upVoteCount: item?.totalUpvotes,
            midea: item?.mediaFiles,
            profile: item?.profilePic,
            lat: item?.latitude,
            long: item?.longitude,
            isUserPost: true,
            userName: item?.username,
            userId: item?.userId,
            status: item?.status,
            commentCount: item?.totalComments,
            isEdit:
                item?.userId ==
                navigatorKey.currentContext!
                    .read<HomeCubit>()
                    .state
                    .userProfileModel
                    ?.profile
                    ?.firstOrNull
                    ?.userId,
            postType: item?.postType ?? 0,
            subType: item?.emotionalTag ?? item?.emergencyType ?? 0,
            userType: 'user',
            isEmotionalTag: item?.emotionalTag != null,
            emergencyType: item?.emergencyType,
            emotionalTag: '${item?.emotionalTag ?? ''}',
            placeName: item?.placeName?.extractPlace(),
            isUserSaved: item?.userSavedPost,
          ),
        );
      }

      final combinedPosts = _dedupeByPostId(
        isLoadMore ? [...state.userPostModel, ...newPosts] : newPosts,
      );

      emit(
        state.copyWith(
          userProfileModel: data,
          userPostModel: combinedPosts,
          currentPage: isLoadMore ? state.currentPage + 1 : 0,
          hasMore: newPosts.length >= limit,
          isLoadingMore: false,
          apiStatus: ApiStatus.success,
          categoryApiStatus: ApiStatus.success,
          userProfile: data.profile ?? state.userProfile,
        ),
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(
        state.copyWith(
          apiStatus: ApiStatus.failed,
          categoryApiStatus: ApiStatus.failed,
          isLoadingMore: false,
        ),
      );
    }
  }

  /// Removes duplicate posts by postId. Duplicate posts produce duplicate
  /// widget keys, which crashes the profile list build ("Duplicate keys
  /// found") so no posts render even when the API returned data.
  List<CommonPostWidgetDetails> _dedupeByPostId(
    List<CommonPostWidgetDetails> posts,
  ) {
    final seen = <String>{};
    return [
      for (final p in posts)
        if ((p.postId ?? '').isEmpty || seen.add(p.postId!)) p,
    ];
  }

  void getBloggerProfile({
    required String bloggerId,
    bool isLoadMore = false,
    int limit = 10,
  }) async {
    // Prevent loading more when no more data
    if (isLoadMore && (!state.hasMore || state.isLoadingMore)) return;

    if (isLoadMore) {
      emit(state.copyWith(isLoadingMore: true));
    } else if (state.selectedIndex > 0) {
      emit(state.copyWith(categoryApiStatus: ApiStatus.loading));
    } else {
      emit(
        state.copyWith(
          apiStatus: ApiStatus.loading,
          currentPage: 0,
          hasMore: true,
          userPostModel: [],
        ),
      );
    }

    try {
      final response = await profileRepository.getBloggerProfile(
        bloggerId,
        isLoadMore ? state.currentPage + 1 : 0,
        state.selectedIndex,
      );

      final data = BloggerProfileModel.fromJson(response);

      // Map posts into common model
      List<CommonPostWidgetDetails> newPosts = [];
      for (int i = 0; i < (data.posts?.length ?? 0); i++) {
        final item = data.posts![i];
        newPosts.add(
          CommonPostWidgetDetails(
            fullName: item.bloggerName ?? '',
            dateTimeAgo: item.datetime?.timeAgo() ?? '',
            postId: item.postId ?? '',
            caption: item.caption ?? '',
            isUserUpVoted: item.isUserVoted ?? false,
            upVoteCount: item.totalUpvotes,
            midea: item.mediaFiles,
            profile: item.profilePic,
            isBloggerPost: true,
            rating: item.ratings,
            userId: item.bloggerId,
            commentCount: item.totalComments,
            userName: item.bloggerHandle,
            userType: 'blogger',
            isUserPost: true, // bookmark on profile when viewing as user
            postType: item.postType,
            isUserSaved: item.userSavedPost,
            lat: item.latitude,
            long: item.longitude,
            placeName: item.placeName?.extractPlace(),
            isFollowed: data.profile?.firstOrNull?.userIsFollow ?? false,
            formActivities: true,
            blogIsVerified: item.blogIsVerified,
          ),
        );
      }

      // Combine new posts if loading more, de-duplicating by postId. Duplicate
      // posts would produce duplicate widget keys and crash the list build
      // (so nothing renders even though the API returned data).
      final combined =
          isLoadMore ? [...state.userPostModel, ...newPosts] : newPosts;
      final seenPostIds = <String>{};
      final combinedPosts = [
        for (final p in combined)
          if ((p.postId ?? '').isEmpty || seenPostIds.add(p.postId!)) p,
      ];

      emit(
        state.copyWith(
          bloggerProfileModel: data,
          userPostModel: combinedPosts,
          // 0-based page: fresh load fetched page 0, so the next load-more
          // requests page 1 (offset 10) — no overlapping/duplicate posts.
          currentPage: isLoadMore ? state.currentPage + 1 : 0,
          hasMore: newPosts.length >= limit,
          isLoadingMore: false,
          apiStatus: ApiStatus.success,
          categoryApiStatus: ApiStatus.success,
          bloggerProfile: data.profile ?? state.bloggerProfile,
        ),
      );
    } catch (e, st) {
      // Log the real error — getErrorMessage is null for non-ApiException
      // (e.g. a runtime/type error), which would otherwise be swallowed.
      log('getBloggerProfile failed: $e', stackTrace: st);
      emit(
        state.copyWith(
          apiStatus: ApiStatus.failed,
          categoryApiStatus: ApiStatus.failed,
          isLoadingMore: false,
        ),
      );
    }
  }

  void getBloggerUserProfile({
    required String bloggerId,
    bool isLoadMore = false,
    int limit = 10,
  }) async {
    if (isLoadMore && (!state.hasMore || state.isLoadingMore)) return;

    if (isLoadMore) {
      emit(state.copyWith(isLoadingMore: true));
    } else if (state.selectedIndex > 0) {
      emit(state.copyWith(categoryApiStatus: ApiStatus.loading));
    } else {
      emit(
        state.copyWith(
          apiStatus: ApiStatus.loading,
          currentPage: 0,
          hasMore: true,
          userPostModel: [],
        ),
      );
    }

    try {
      final response = await profileRepository.getBloggerUserProfile(
        bloggerId,
        state.selectedIndex,
        isLoadMore ? state.currentPage + 1 : 0,
      );
      final data = BloggerUserProfileModel.fromJson(response);
      List<CommonPostWidgetDetails> newPosts = [];
      for (int i = 0; i < (data.posts?.length ?? 0); i++) {
        final item = data.posts![i];
        newPosts.add(
          CommonPostWidgetDetails(
            fullName: item.fullName ?? '',
            dateTimeAgo: item.datetime?.timeAgo() ?? '',
            postId: item.postId ?? '',
            caption: item.caption ?? '',
            isUserUpVoted: item.isUserVoted ?? false,
            upVoteCount: item.totalUpvotes,
            midea: item.mediaFiles,
            profile: item.profilePic,
            emergencyType: item.emergencyType,
            isEmotionalTag: item.emotionalTag != null,
            emotionalTag:
                item.emotionalTag != null ? '${item.emotionalTag}' : null,
            status: item.status,
            userId: item.userId,
            commentCount: item.totalComments,
            userName: item.username,
            userType: 'user',
            isUserPost: true,
            postType: item.postType,
            isUserSaved: item.userSavedPost,
            lat: item.latitude,
            long: item.longitude,
            placeName: item.placeName?.extractPlace(),
            isFollowed: data.profile?.firstOrNull?.userIsFollow ?? false,
            formActivities: false,
          ),
        );
      }

      // Combine new posts if loading more
      final combinedPosts = _dedupeByPostId(
        isLoadMore ? [...state.userPostModel, ...newPosts] : newPosts,
      );

      emit(
        state.copyWith(
          bloggerUserProfileModel: data,
          userPostModel: combinedPosts,
          currentPage: isLoadMore ? state.currentPage + 1 : 0,
          hasMore: newPosts.length >= limit,
          isLoadingMore: false,
          apiStatus: ApiStatus.success,
          categoryApiStatus: ApiStatus.success,
        ),
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(state.copyWith(apiStatus: ApiStatus.failed));
    }
  }

  void getOrganizationUserProfile({
    required String bloggerId,
    bool isLoadMore = false,
    int limit = 10,
  }) async {
    if (isLoadMore && (!state.hasMore || state.isLoadingMore)) return;

    if (isLoadMore) {
      emit(state.copyWith(isLoadingMore: true));
    } else if (state.selectedIndex > 0) {
      emit(state.copyWith(categoryApiStatus: ApiStatus.loading));
    } else {
      emit(
        state.copyWith(
          apiStatus: ApiStatus.loading,
          currentPage: 0,
          hasMore: true,
          userPostModel: [],
        ),
      );
    }

    try {
      final response = await profileRepository.getOrganizationUserProfile(
        bloggerId,
        state.selectedIndex,
        isLoadMore ? state.currentPage + 1 : 0,
      );
      final data = OrganizationUserProfileModel.fromJson(response);
      List<CommonPostWidgetDetails> newPosts = [];
      for (int i = 0; i < (data.posts?.length ?? 0); i++) {
        final item = data.posts![i];
        newPosts.add(
          CommonPostWidgetDetails(
            fullName: item.fullName ?? '',
            dateTimeAgo: item.datetime?.timeAgo() ?? '',
            postId: item.postId ?? '',
            caption: item.caption ?? '',
            isUserUpVoted: item.isUserVoted ?? false,
            upVoteCount: item.totalUpvotes,
            midea: item.mediaFiles,
            profile: item.profilePic,
            emergencyType: item.emergencyType,
            isEmotionalTag: item.emotionalTag != null,
            emotionalTag:
                item.emotionalTag != null ? '${item.emotionalTag}' : null,
            status: item.status,
            userId: item.userId,
            commentCount: item.totalComments,
            userName: item.username,
            userType: 'user',
            isUserPost: true,
            postType: item.postType,
            isUserSaved: item.userSavedPost,
            lat: item.latitude,
            long: item.longitude,
            placeName: item.placeName?.extractPlace(),
            formActivities: false,
          ),
        );
      }

      // Combine new posts if loading more
      final combinedPosts = _dedupeByPostId(
        isLoadMore ? [...state.userPostModel, ...newPosts] : newPosts,
      );

      emit(
        state.copyWith(
          organizationUserProfileModel: data,
          userPostModel: combinedPosts,
          // 0-based page index: fresh load fetched page 0, so the next
          // load-more requests page 1 (offset 10), not page 2 (offset 20).
          currentPage: isLoadMore ? state.currentPage + 1 : 0,
          hasMore: newPosts.length >= limit,
          isLoadingMore: false,
          apiStatus: ApiStatus.success,
          categoryApiStatus: ApiStatus.success,
        ),
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(state.copyWith(apiStatus: ApiStatus.failed));
    }
  }

  void getOrganizationProfile(
    String organizationId, {
    bool isLoadMore = false,
    int limit = 10,
  }) async {
    // Prevent loading more when already loading or no more data
    if (isLoadMore && (!state.hasMore || state.isLoadingMore)) return;

    if (isLoadMore) {
      emit(state.copyWith(isLoadingMore: true));
    } else if (state.selectedIndex > 0) {
      emit(state.copyWith(categoryApiStatus: ApiStatus.loading));
    } else {
      emit(
        state.copyWith(
          apiStatus: ApiStatus.loading,
          currentPage: 0,
          hasMore: true,
          userPostModel: [],
        ),
      );
    }

    try {
      final response = await profileRepository.getOrganizationProfile(
        organizationId,
        isLoadMore ? state.currentPage + 1 : 0,
      );

      final data = OrganizationProfileModel.fromJson(response);

      // Map posts into your common widget model
      List<CommonPostWidgetDetails> newPosts = [];
      for (int i = 0; i < (data.posts?.length ?? 0); i++) {
        final post = data.posts![i];
        newPosts.add(
          CommonPostWidgetDetails(
            fullName: post.organizationName ?? '',
            dateTimeAgo: post.datetime?.timeAgo() ?? '',
            postId: post.postId ?? '',
            caption: post.caption ?? '',
            isUserUpVoted: post.isUserVoted ?? false,
            upVoteCount: post.totalUpvotes,
            midea: post.mediaFiles,
            profile: post.profilePic,
            isOrganizationPost: true,
            userId: post.organizationId,
            userName: post.organizationHandle,
            userType: 'organization',
            postType: post.postType,
            isUserPost: true,
            isUserSaved: post.userSavedPost,

            lat: post.latitude,
            long: post.longitude,
            commentCount: post.totalComments,
            propertyStatus: post.propertyStatus,
            orgIsVerified: post.orgIsVerified,
            formActivities: false,
          ),
        );
      }

      // Combine existing posts if paginating
      final combinedPosts = _dedupeByPostId(
        isLoadMore ? [...state.userPostModel, ...newPosts] : newPosts,
      );

      emit(
        state.copyWith(
          organizationProfileModel: data,
          userPostModel: combinedPosts,
          currentPage: isLoadMore ? state.currentPage + 1 : 0,
          hasMore: newPosts.length >= limit,
          isLoadingMore: false,
          apiStatus: ApiStatus.success,
          categoryApiStatus: ApiStatus.success,
        ),
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(
        state.copyWith(
          apiStatus: ApiStatus.failed,
          categoryApiStatus: ApiStatus.failed,
          isLoadingMore: false,
        ),
      );
    }
  }

  void getBlockedUser() async {
    emit(state.copyWith(blockedApiStatus: ApiStatus.loading));

    try {
      final response = await profileRepository.getBlockedUser();
      final List<dynamic> jsonList = response;

      final List<UnblockUserModel> posts =
          jsonList
              .map(
                (item) =>
                    UnblockUserModel.fromJson(item as Map<String, dynamic>),
              )
              .toList();
      final List<UnBlockPage> userPostmodel =
          posts.map((item) {
            return UnBlockPage(
              fullName: item.fullname,

              userName: item.username,
              id: item.userId,
              userProfile: item.profilePic,
              entityType: item.userType,
            );
          }).toList();
      emit(
        state.copyWith(
          blockedApiStatus: ApiStatus.success,
          listOfUnBlockUser: userPostmodel,
        ),
      );
    } catch (e) {
      emit(state.copyWith(blockedApiStatus: ApiStatus.failed));
    }
  }

  void getBlockedBlogUser() async {
    emit(state.copyWith(blockedApiStatus: ApiStatus.loading));

    try {
      final response = await profileRepository.getBlockedBlogsUser();
      final List<dynamic> jsonList = response;

      final List<UnblockUserModel> posts =
          jsonList
              .map(
                (item) =>
                    UnblockUserModel.fromJson(item as Map<String, dynamic>),
              )
              .toList();
      final List<UnBlockPage> userPostmodel =
          posts.map((item) {
            return UnBlockPage(
              fullName: item.fullname,

              userName: item.username,
              id: item.userId,
              userProfile: item.profilePic,
              entityType: item.userType,
            );
          }).toList();
      emit(
        state.copyWith(
          blockedApiStatus: ApiStatus.success,
          listOfUnBlockUser: userPostmodel,
        ),
      );
    } catch (e) {
      emit(state.copyWith(blockedApiStatus: ApiStatus.failed));
    }
  }

  void getBlockedOrgsUser() async {
    emit(state.copyWith(blockedApiStatus: ApiStatus.loading));

    try {
      final response = await profileRepository.getBlockedOrgsUser();
      final List<dynamic> jsonList = response;

      final List<UnblockUserModel> posts =
          jsonList
              .map(
                (item) =>
                    UnblockUserModel.fromJson(item as Map<String, dynamic>),
              )
              .toList();
      final List<UnBlockPage> userPostmodel =
          posts.map((item) {
            return UnBlockPage(
              fullName: item.fullname,

              userName: item.username,
              id: item.userId,
              userProfile: item.profilePic,
              entityType: item.userType,
            );
          }).toList();
      emit(
        state.copyWith(
          blockedApiStatus: ApiStatus.success,
          listOfUnBlockUser: userPostmodel,
        ),
      );
    } catch (e) {
      emit(state.copyWith(blockedApiStatus: ApiStatus.failed));
    }
  }

  void unBlockUser(String id) async {
    emit(state.copyWith(unblockedApiStatus: ApiStatus.loading));
    try {
      final userType =
          navigatorKey.currentContext?.read<HomeCubit>().state.userType;
      await profileRepository.unBlockUser(
        id: id,
        apiEndpoint:
            userType == UserType.user
                ? ApiRoute.unblockedUser
                : userType == UserType.blogger
                ? ApiRoute.unblockedBlogUser
                : ApiRoute.unblockedOrgsUser,
      );
      emit(state.copyWith(unblockedApiStatus: ApiStatus.success));
      if (userType == UserType.user) {
        getBlockedUser();
      } else if (userType == UserType.blogger) {
        getBlockedBlogUser();
      } else if (userType == UserType.organization) {
        getBlockedOrgsUser();
      }

      AppRoutes.appRouter.pop();
    } catch (e) {
      emit(state.copyWith(unblockedApiStatus: ApiStatus.failed));
    }
  }

  void onPostTypeChange(int value) {
    emit(state.copyWith(postType: value));
    if (state.postType == 0) {
      getUserSavePost();
    } else if (state.postType == 1) {
      getLikedPost();
    } else if (state.postType == 2) {
      getUserPostsComment();
    }
  }

  void onUserTypeChanged(int value) {
    emit(state.copyWith(userType: value));
    if (state.postType == 0) {
      getUserSavePost();
    } else if (state.postType == 1) {
      getLikedPost();
    } else if (state.postType == 2) {
      getUserPostsComment();
    }
  }

  void getUserSavePost({bool loadMore = false}) async {
    if (loadMore && (state.isLoadingMore || !state.hasMore)) return;

    emit(
      state.copyWith(
        getSavePostApiStatus:
            loadMore ? state.getSavePostApiStatus : ApiStatus.loading,
        isLoadingMore: loadMore,
      ),
    );

    try {
      final response = await profileRepository.getSavedPost(
        postType: userType(),
        offset: loadMore ? state.currentPage + 1 : 0, // pagination
      );

      List<CommonPostWidgetDetails> newPosts = [];

      if (state.userType == 0) {
        final jsonList = response as List<dynamic>;
        final posts =
            jsonList
                .map(
                  (item) => SaveOrganizationPostModel.fromJson(
                    item as Map<String, dynamic>,
                  ),
                )
                .toList();

        newPosts =
            posts
                .map(
                  (item) => CommonPostWidgetDetails(
                    fullName: item.organizationName,
                    dateTimeAgo: item.datetime.timeAgo(),
                    postId: item.postId,
                    caption: item.caption,
                    isUserUpVoted: item.isUserVoted,
                    upVoteCount: item.totalUpvotes,
                    midea: item.mediaFiles,
                    profile: item.profilePic,
                    // isOrganizationPost: true,
                    isUserPost: true,
                    userId: item.organizationId,
                    userName: item.organizationHandle,
                    userType: 'organization',
                    postType: item.postType,
                    isUserSaved: item.userSavedPost,
                    lat: item.latitude,
                    long: item.longitude,
                    commentCount: item.totalComments,
                    propertyStatus: item.propertyStatus,
                    orgIsVerified: item.orgIsVerified,
                  ),
                )
                .toList();
      } else if (state.userType == 1) {
        final jsonList = response as List<dynamic>;
        final posts =
            jsonList
                .map(
                  (item) =>
                      SaveUserPostModel.fromJson(item as Map<String, dynamic>),
                )
                .toList();

        newPosts =
            posts
                .map(
                  (item) => CommonPostWidgetDetails(
                    commentCount: item.totalComments,
                    fullName: item.fullName,
                    dateTimeAgo: item.datetime.timeAgo(),
                    postId: item.postId,
                    caption: item.caption,
                    isUserUpVoted: item.isUserVoted,
                    upVoteCount: item.totalUpvotes,
                    midea: item.mediaFiles,
                    profile: item.profilePic,
                    isUserPost: true,
                    userId: item.userId,
                    userName: item.username,
                    userType: 'user',
                    postType: item.postType,
                    isUserSaved: item.userSavedPost,
                    lat: item.latitude,
                    long: item.longitude,
                    emergencyType: item.emergencyType,
                    status: item.status,
                    emotionalTag:
                        item.emotionalTag != null
                            ? '${item.emotionalTag}'
                            : null,
                    placeName: item.placeName?.extractPlace(),
                  ),
                )
                .toList();
      } else if (state.userType == 2) {
        final jsonList = response as List<dynamic>;
        final posts =
            jsonList
                .map(
                  (item) =>
                      SaveBloggerModel.fromJson(item as Map<String, dynamic>),
                )
                .toList();

        newPosts =
            posts
                .map(
                  (item) => CommonPostWidgetDetails(
                    fullName: item.bloggerName,
                    dateTimeAgo: item.datetime.toLocal().timeAgo(),
                    postId: item.postId,
                    caption: item.caption,
                    // Backend sends `is_user_voted` (not `is_user_upvoted`) for
                    // saved blogger posts — use it so the heart shows filled.
                    isUserUpVoted: item.isUserVoted,
                    upVoteCount: item.totalUpvotes,
                    midea: item.mediaFiles,
                    profile: item.profilePic,
                    isBloggerPost: true,
                    rating: item.ratings,
                    userId: item.bloggerId,
                    userName: item.bloggerHandle,
                    postType: item.postType,
                    userType: 'blogger',
                    isUserPost: true,
                    isUserSaved: item.userSavedPost,
                    lat: item.latitude,
                    long: item.longitude,
                    placeName: item.placeName.extractPlace(),
                    isFollowed: item.userIsFollow,
                    commentCount: item.totalComments,
                    blogIsVerified: item.blogIsVerified,
                    formActivities: true,
                  ),
                )
                .toList();
      }

      emit(
        state.copyWith(
          getSavePostApiStatus: ApiStatus.success,
          userPostModel:
              loadMore ? [...state.userPostModel, ...newPosts] : newPosts,
          currentPage: loadMore ? state.currentPage + 1 : 0,
          hasMore: newPosts.length >= 5,
          isLoadingMore: false,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          getSavePostApiStatus: ApiStatus.failed,
          isLoadingMore: false,
        ),
      );
    }
  }

  String userType() {
    switch (state.userType) {
      case 0:
        return "organization";
      case 1:
        return "users";
      case 2:
        return "bloggers";
      default:
        return "users";
    }
  }

  void getLikedPost({bool loadMore = false}) async {
    // 🧩 Prevent multiple or unnecessary calls
    if (loadMore && (state.isLoadingMore || !state.hasMore)) return;

    emit(
      state.copyWith(
        getLikedPostApiStatus:
            loadMore ? state.getLikedPostApiStatus : ApiStatus.loading,
        isLoadingMore: loadMore,
      ),
    );

    try {
      final int nextPage = loadMore ? state.currentPage + 1 : 0;

      final response = await profileRepository.getLikedPost(
        postType: userType(),
        offset: nextPage, // pagination offset or page number
      );

      final jsonList = response as List<dynamic>;

      List<VotedPostModel> newPosts =
          jsonList
              .map(
                (item) => VotedPostModel.fromJson(item as Map<String, dynamic>),
              )
              .toList();

      emit(
        state.copyWith(
          getLikedPostApiStatus: ApiStatus.success,
          votedModel:
              loadMore
                  ? [...state.votedModel, ...newPosts]
                  : newPosts, // append or replace
          currentPage: nextPage,
          hasMore:
              newPosts.length >= 20, // assuming backend returns 10 per page
          isLoadingMore: false,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          getLikedPostApiStatus: ApiStatus.failed,
          isLoadingMore: false,
        ),
      );
    }
  }

  void getUserPostsComment({bool loadMore = false}) async {
    // Prevent unnecessary calls
    if (loadMore && (state.isLoadingMore || !state.hasMore)) return;

    emit(
      state.copyWith(
        getCommentPostApiStatus:
            loadMore ? state.getCommentPostApiStatus : ApiStatus.loading,
        isLoadingMore: loadMore,
      ),
    );

    try {
      final int nextPage = loadMore ? state.currentPage + 1 : 0;

      final response = await profileRepository.getPostComment(
        postType: userType(),
        offset: nextPage,
      );

      final jsonList = response as List<dynamic>;

      List<PostCommentParms> newPosts = [];

      if (jsonList.isNotEmpty) {
        if (state.userType == 0) {
          final posts =
              jsonList
                  .map(
                    (item) => OrganizationCommentModel.fromJson(
                      item as Map<String, dynamic>,
                    ),
                  )
                  .toList();

          newPosts =
              posts
                  .map(
                    (item) => PostCommentParms(
                      comment: item.commentText ?? "",
                      media: item.mediaFiles ?? "",
                    ),
                  )
                  .toList();
        } else if (state.userType == 1) {
          final posts =
              jsonList
                  .map(
                    (item) =>
                        UserCommentModel.fromJson(item as Map<String, dynamic>),
                  )
                  .toList();

          newPosts =
              posts
                  .map(
                    (item) => PostCommentParms(
                      comment: item.commentText ?? "",
                      media: item.mediaFiles ?? "",
                    ),
                  )
                  .toList();
        } else if (state.userType == 2) {
          final posts =
              jsonList
                  .map(
                    (item) => BloggerCommentModel.fromJson(
                      item as Map<String, dynamic>,
                    ),
                  )
                  .toList();

          newPosts =
              posts
                  .map(
                    (item) => PostCommentParms(
                      comment: item.commentText ?? "",
                      media: item.mediaFiles ?? "",
                    ),
                  )
                  .toList();
        }
      }

      emit(
        state.copyWith(
          getCommentPostApiStatus: ApiStatus.success,
          postCommentList:
              loadMore ? [...state.postCommentList, ...newPosts] : newPosts,
          currentPage: nextPage,
          hasMore: newPosts.length >= 20,
          isLoadingMore: false,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          getCommentPostApiStatus: ApiStatus.failed,
          isLoadingMore: false,
        ),
      );
    }
  }

  void getUserLeaderShip() async {
    emit(state.copyWith(leaderShipApiStatus: ApiStatus.loading));
    try {
      // final position = await Geolocator.getCurrentPosition(
      //   desiredAccuracy: LocationAccuracy.high,
      // );
      final lat = await SecureStorage.instance.read(AppStrings.lat);
      final long = await SecureStorage.instance.read(AppStrings.long);
      final isTraveledMode =
          navigatorKey.currentContext!.read<HomeCubit>().state.isTraveledMode;
      final response = await profileRepository.getUserLeaderShip(
        postType: dateFilter(),
        lat:
            isTraveledMode
                ? lat != null
                    ? double.tryParse(lat)
                    : 12.9629
                : null,
        long:
            isTraveledMode
                ? long != null
                    ? double.tryParse(long)
                    : 77.5775
                : null,
      );
      final List<dynamic> jsonList = response;
      if (jsonList.isNotEmpty) {
        final List<UserLeaderShipModel> posts =
            jsonList
                .map(
                  (item) => UserLeaderShipModel.fromJson(
                    item as Map<String, dynamic>,
                  ),
                )
                .toList();

        emit(
          state.copyWith(
            leaderShipApiStatus: ApiStatus.success,
            leaderShipParms: posts,
          ),
        );
      } else {
        emit(
          state.copyWith(
            leaderShipApiStatus: ApiStatus.success,
            leaderShipParms: [],
          ),
        );
      }
    } catch (e) {
      emit(state.copyWith(leaderShipApiStatus: ApiStatus.failed));
    }
  }

  String dateFilter() {
    switch (state.leaderFilter) {
      case 0:
        return 'alltime';
      case 1:
        return 'daily';
      case 2:
        return 'monthly';
      case 3:
        return 'yearly';
      default:
        return 'alltime';
    }
  }

  void onDateFilterChanged(int value) {
    emit(state.copyWith(leaderFilter: value));
    getUserLeaderShip();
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
        DateTime.now().year - 18,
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

  void onGenderChanged(String value) {
    emit(
      state.copyWith(
        genderController: state.genderController.copyWith(
          value: TextEditingController(text: value),
        ),
      ),
    );
  }

  void onSelectedInterest(String value) {
    List<String> selectedValue = List.of(state.selectedInterest);
    if (selectedValue.contains(value)) {
      selectedValue.remove(value);
    } else {
      selectedValue.add(value);
    }
    emit(state.copyWith(selectedInterest: selectedValue));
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

  /// Remove the current profile picture (a newly-picked one or the existing
  /// server image), so saving the profile clears it.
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

  void getProfile() async {
    try {
      final response = await profileRepository.getUserEditProfile();

      final List<dynamic> jsonList = response;
      if (jsonList.isNotEmpty) {
        final List<EditUserProfileModel> posts =
            jsonList
                .map(
                  (item) => EditUserProfileModel.fromJson(
                    item as Map<String, dynamic>,
                  ),
                )
                .toList();
        emit(state.copyWith(editUserProfileModel: posts));
        initData();
      }
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void initData() {
    emit(
      state.copyWith(
        nameController: state.nameController.copyWith(
          value: TextEditingController(
            text: state.editUserProfileModel.firstOrNull?.fullName ?? '',
          ),
        ),
        genderController: state.genderController.copyWith(
          value: TextEditingController(
            text: state.editUserProfileModel.firstOrNull?.gender ?? '',
          ),
        ),
        dobController: state.dobController.copyWith(
          value: TextEditingController(
            text: state.editUserProfileModel.firstOrNull?.dob ?? '',
          ),
        ),
        usernameController: state.usernameController.copyWith(
          value: TextEditingController(
            text: state.editUserProfileModel.firstOrNull?.username ?? '',
          ),
        ),
        selectedInterest:
            state.editUserProfileModel.firstOrNull?.interests ?? [],
        selectedProfilePicPath:
            state.editUserProfileModel.firstOrNull?.profilePic ?? '',
        lat: state.editUserProfileModel.firstOrNull?.latitude ?? 0.0,
        long: state.editUserProfileModel.firstOrNull?.longitude ?? 0.0,
      ),
    );
    getPlaceNameFromCoordinates(
      state.editUserProfileModel.firstOrNull?.latitude ?? 0.0,
      state.editUserProfileModel.firstOrNull?.longitude ?? 0.0,
    );
  }

  void updateProfile() async {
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
    emit(state.copyWith(updateProfile: ApiStatus.loading));
    try {
      await profileRepository.updateUserDetails(
        fullName: state.nameController.value.text.trim(),
        profile:
            state.selectedProfilePicPath.contains('http')
                ? state.selectedProfilePicPath.withoutQuery
                : state.genratePreAssignedUrlModel?.publicUrl ?? '',
        dob: state.dobController.value.text.trim(),
        gender: state.genderController.value.text.trim(),
        list: state.selectedInterest,
        lat:
            state.location
                ? state.locationUpdateLatLong?.latitude ?? state.lat
                : null,
        long:
            state.location
                ? state.locationUpdateLatLong?.longitude ?? state.long
                : null,
      );
      emit(state.copyWith(updateProfile: ApiStatus.success));
      AppRoutes.appRouter.pop();
      navigatorKey.currentContext?.read<HomeCubit>().getUserProfile();
    } catch (e) {
      emit(state.copyWith(updateProfile: ApiStatus.failed));
    }
  }

  void deleteUserProfile() async {
    emit(state.copyWith(deleteApiStatus: ApiStatus.loading));
    try {
      final userType =
          navigatorKey.currentContext?.read<HomeCubit>().state.userType;
      await profileRepository.deleteUser(
        userType == UserType.user
            ? ApiRoute.updateUser
            : userType == UserType.blogger
            ? ApiRoute.deleteBlogger
            : ApiRoute.deleteOrgs,
      );
      AppRoutes.appRouter.go(Routes.signin);
      SecureStorage.instance.deleteAll();

      navigatorKey.currentContext?.read<HomeCubit>().clearHomeCubit();
      navigatorKey.currentContext?.read<UserCubit>().clearHomeCubit();
      navigatorKey.currentContext?.read<OnboardingCubit>().clearHomeCubit();
      navigatorKey.currentContext?.read<CreatePostCubit>().clearHomeCubit();
      navigatorKey.currentContext?.read<ChatCubit>().clearHomeCubit();
      clearHomeCubit();
      deleteCurrentUser();
      emit(state.copyWith(deleteApiStatus: ApiStatus.success));
    } catch (e) {
      emit(state.copyWith(deleteApiStatus: ApiStatus.failed));
      log(e.getErrorMessage ?? '');
    }
  }

  Future<void> deleteCurrentUser() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;

      if (user != null) {
        await user.delete();
      } else {}
    } catch (e) {
      print("Error deleting user: $e");
    }
  }

  void getLocation() async {
    try {
      final response = await profileRepository.getLocation();
      emit(
        state.copyWith(
          location: response["Location_Update"],
          locationReason: response['Reason'],
        ),
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void getTermAndCondition() async {
    emit(state.copyWith(termAndCondition: ApiStatus.loading));
    try {
      final response = await profileRepository.getTermAndCondition();
      emit(state.copyWith(termAndConditionText: response));
      emit(state.copyWith(termAndCondition: ApiStatus.success));
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(state.copyWith(termAndCondition: ApiStatus.failed));
    }
  }

  void getPrivacyPolicy() async {
    emit(state.copyWith(privacyPolicy: ApiStatus.loading));
    try {
      final response = await profileRepository.getPrivacyPolicy();
      emit(state.copyWith(privacyPolicyText: response));
      emit(state.copyWith(privacyPolicy: ApiStatus.success));
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(state.copyWith(privacyPolicy: ApiStatus.failed));
    }
  }

  /// Loads the list of bloggers the current user follows. Call with
  /// [isLoadMore] true from the screen's scroll listener to append the next
  /// page. (The backend paginates this endpoint via limit/offset — previously
  /// only offset 0 was ever fetched, so extra follows were silently missing.)
  Future<void> getFollowedBlogger({bool isLoadMore = false}) async {
    if (isLoadMore &&
        (!state.followingHasMore || state.followingLoadingMore)) {
      return;
    }

    if (isLoadMore) {
      emit(state.copyWith(followingLoadingMore: true));
    } else {
      emit(
        state.copyWith(
          followedBloggerApiStatus: ApiStatus.loading,
          followingPage: 0,
          followingHasMore: true,
        ),
      );
    }

    try {
      final page = isLoadMore ? state.followingPage + 1 : 0;
      final response = await profileRepository.getFollowedBlogger(
        offset: page * _followListLimit,
      );
      final List<dynamic> jsonList = response;
      final List<FollowingBlogger> posts =
          jsonList
              .map(
                (item) =>
                    FollowingBlogger.fromJson(item as Map<String, dynamic>),
              )
              .toList();
      final List<UnBlockPage> newItems =
          posts.map((item) {
            return UnBlockPage(
              fullName: item.bloggerName,
              userName: item.bloggerHandle,
              id: item.bloggerId,
              userProfile: item.profilePic,
            );
          }).toList();

      final existing =
          isLoadMore ? state.listOfFollowedBlogger : const <UnBlockPage>[];

      // De-dupe by blogger id to keep list keys unique across pages.
      final seen = <String>{};
      final combined = <UnBlockPage>[];
      for (final u in [...existing, ...newItems]) {
        if (seen.add(u.id ?? '')) combined.add(u);
      }

      final grew = combined.length > existing.length;
      final hasMore =
          newItems.length >= _followListLimit && (!isLoadMore || grew);

      emit(
        state.copyWith(
          listOfFollowedBlogger: combined,
          followedBloggerApiStatus: ApiStatus.success,
          followingPage: page,
          followingHasMore: hasMore,
          followingLoadingMore: false,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          // Keep the already-loaded list on a load-more failure.
          followedBloggerApiStatus:
              isLoadMore ? ApiStatus.success : ApiStatus.failed,
          followingLoadingMore: false,
        ),
      );
      log(e.getErrorMessage ?? '');
    }
  }

  Future<void> getPlaceNameFromCoordinates(double lat, double long) async {
    List<Placemark> placemarks = await placemarkFromCoordinates(lat, long);

    if (placemarks.isNotEmpty) {
      Placemark place = placemarks.first;
      emit(
        state.copyWith(
          locationController: state.locationController.copyWith(
            value: TextEditingController(
              text:
                  "${place.name}, ${place.locality}, ${place.administrativeArea}, ${place.country}",
            ),
          ),
        ),
      );
    }
  }

  void selectedLocation({required LatLng? latLong, required String address}) {
    emit(
      state.copyWith(
        locationUpdateLatLong: latLong,
        locationController: state.locationController.copyWith(
          value: TextEditingController(text: address),
        ),
      ),
    );
  }

  void getEditBloggerProfile() async {
    try {
      final response = await profileRepository.getBloggerEditProfile();
      final data = EditBloggerResponse.fromJson(response);

      emit(state.copyWith(editBloggerResponse: data));
      initBloggerDetails();
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void updateBloggerProfile() async {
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
    emit(state.copyWith(updateProfile: ApiStatus.loading));
    try {
      await profileRepository.updateBloggerDetails(
        fullName: state.companyName.value.text.trim(),
        profile:
            state.selectedProfilePicPath.contains('http')
                ? state.selectedProfilePicPath.withoutQuery
                : state.genratePreAssignedUrlModel?.publicUrl ?? '',
        bio: state.companyBio.value.text.trim(),
      );
      emit(state.copyWith(updateProfile: ApiStatus.success));
      AppRoutes.appRouter.pop();
      navigatorKey.currentContext?.read<HomeCubit>().getBloggerProfile();
    } catch (e) {
      emit(state.copyWith(updateProfile: ApiStatus.failed));
    }
  }

  void initBloggerDetails() {
    final blogger = state.editBloggerResponse?.profile.firstOrNull;

    emit(
      state.copyWith(
        companyBio: state.companyBio.copyWith(
          value: TextEditingController(text: blogger?.bloggerBio ?? ''),
        ),
        companyName: state.companyName.copyWith(
          value: TextEditingController(text: blogger?.bloggerName ?? ''),
        ),
        companyEmail: state.companyEmail.copyWith(
          value: TextEditingController(text: blogger?.bloggerMail ?? ''),
        ),
        companyHandle: state.companyHandle.copyWith(
          value: TextEditingController(text: blogger?.bloggerHandle ?? ''),
        ),
        selectedProfilePicPath: blogger?.profilePic ?? '',
      ),
    );
  }

  /// Page size for the followers / following lists.
  static const int _followListLimit = 10;

  /// Loads the blogger's followers list. Call with [isLoadMore] true from the
  /// screen's scroll listener to append the next page.
  Future<void> getFollowedUser({bool isLoadMore = false}) async {
    if (isLoadMore &&
        (!state.followersHasMore || state.followersLoadingMore)) {
      return;
    }

    if (isLoadMore) {
      emit(state.copyWith(followersLoadingMore: true));
    } else {
      emit(
        state.copyWith(
          getBloggerFollowedUser: ApiStatus.loading,
          followersPage: 0,
          followersHasMore: true,
        ),
      );
    }

    try {
      final page = isLoadMore ? state.followersPage + 1 : 0;
      final responseJson = await profileRepository.getBloggerFollowedUser(
        offset: page * _followListLimit,
        limit: _followListLimit,
      );
      final List<dynamic> jsonList = responseJson;
      final List<BloggerFollowedByUser> newItems =
          jsonList
              .map(
                (item) => BloggerFollowedByUser.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList();

      final existing =
          isLoadMore
              ? (state.followedBloggerUser ?? const <BloggerFollowedByUser>[])
              : const <BloggerFollowedByUser>[];

      // De-dupe by userId so an overlapping page can't create duplicate list
      // keys (and duplicate rows).
      final seen = <String>{};
      final combined = <BloggerFollowedByUser>[];
      for (final u in [...existing, ...newItems]) {
        if (seen.add(u.userId)) combined.add(u);
      }

      // Stop paging when a full page didn't come back, or when a load-more
      // added no NEW rows (guards against an endpoint that ignores offset and
      // returns the same list each time — otherwise we'd loop forever).
      final grew = combined.length > existing.length;
      final hasMore =
          newItems.length >= _followListLimit && (!isLoadMore || grew);

      emit(
        state.copyWith(
          getBloggerFollowedUser: ApiStatus.success,
          followedBloggerUser: combined,
          followersPage: page,
          followersHasMore: hasMore,
          followersLoadingMore: false,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          // Keep the already-loaded list on a load-more failure.
          getBloggerFollowedUser:
              isLoadMore ? ApiStatus.success : ApiStatus.failed,
          followersLoadingMore: false,
        ),
      );
    }
  }

  void getBloggerFollowersCount() async {
    emit(state.copyWith(bloggerFollowersCountApiStatus: ApiStatus.loading));
    try {
      final response = await profileRepository.getBloggerFollowersCount();
      final followers =
          response is Map<String, dynamic> && response['followers'] is num
              ? (response['followers'] as num).toInt()
              : 0;
      emit(
        state.copyWith(
          bloggerFollowersCountApiStatus: ApiStatus.success,
          bloggerFollowersCount: followers,
        ),
      );
    } catch (e) {
      emit(state.copyWith(bloggerFollowersCountApiStatus: ApiStatus.failed));
    }
  }

  void getEditOrganizationProfile() async {
    try {
      final response = await profileRepository.getOrganizationEditProfile();
      final data = OrganizationEditModel.fromJson(response);

      emit(state.copyWith(organizationEditModel: data));
      initOrganizationDetails();
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void updateOrganizationProfile() async {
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
    // This path had no validation whatsoever — it went straight to the API,
    // so an organization could save an empty or part-typed phone number.
    final phoneError = Validators.phoneNumber(
      state.companyPhoneNumber.value.text,
    );
    if (phoneError != null) {
      emit(
        state.copyWith(
          companyPhoneNumber: state.companyPhoneNumber.copyWith(
            error: phoneError,
          ),
          updateProfile: ApiStatus.failed,
        ),
      );
      AppSnackBar.show(text: phoneError);
      return;
    }

    emit(state.copyWith(updateProfile: ApiStatus.loading));
    try {
      await profileRepository.updateOrganizationDetails(
        fullName: state.companyName.value.text.trim(),
        profile:
            state.selectedProfilePicPath.contains('http')
                ? state.selectedProfilePicPath.withoutQuery
                : state.genratePreAssignedUrlModel?.publicUrl ?? '',
        bio: state.companyBio.value.text.trim(),
        designation: state.designationType.value,
        website: state.companyWebsiteUrl.value.text.trim(),
        phoneNumber: state.companyPhoneNumber.value.text.trim(),
        name: state.companyContactPersonName.value.text,
      );
      emit(state.copyWith(updateProfile: ApiStatus.success));
      AppRoutes.appRouter.pop();
      navigatorKey.currentContext?.read<HomeCubit>().getOrganizationProfile();
    } catch (e) {
      emit(state.copyWith(updateProfile: ApiStatus.failed));
    }
  }

  void initOrganizationDetails() {
    final blogger = state.organizationEditModel?.profile.firstOrNull;
    final companyListIndex = [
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
    final rawType = blogger?.organizationType ?? 0;
    final normalizedTypeIndex =
        rawType > 0 ? rawType - 1 : rawType; // API can be 1-based.
    final safeTypeIndex =
        normalizedTypeIndex >= 0 &&
                normalizedTypeIndex < companyListIndex.length
            ? normalizedTypeIndex
            : 0;
    emit(
      state.copyWith(
        companyBio: state.companyBio.copyWith(
          value: TextEditingController(text: blogger?.organizationBio ?? ''),
        ),
        companyName: state.companyName.copyWith(
          value: TextEditingController(text: blogger?.organizationName ?? ''),
        ),
        companyEmail: state.companyEmail.copyWith(
          value: TextEditingController(text: blogger?.emailAddress ?? ''),
        ),
        companyHandle: state.companyHandle.copyWith(
          value: TextEditingController(text: blogger?.organizationHandle ?? ''),
        ),
        companyPhoneNumber: state.companyHandle.copyWith(
          value: TextEditingController(text: blogger?.phoneNumber ?? ''),
        ),
        companyType: state.companyType.copyWith(
          value: companyListIndex[safeTypeIndex],
        ),
        companyTypeIndex: safeTypeIndex,
        companyWebsiteUrl: state.companyWebsiteUrl.copyWith(
          value: TextEditingController(
            text: blogger?.organizationWebsite ?? '',
          ),
        ),
        companyContactPersonName: state.companyContactPersonName.copyWith(
          value: TextEditingController(text: blogger?.name ?? ''),
        ),
        designationType: state.designationType.copyWith(
          value: blogger?.designation ?? '',
        ),
        selectedProfilePicPath: blogger?.profilePic ?? '',
      ),
    );
  }

  void onCompanyTypeChanged(String value, int index) {
    emit(
      state.copyWith(
        companyType: state.companyType.copyWith(value: value),
        companyTypeIndex: index,
      ),
    );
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

  void designationTypeChnaged(String value) {
    state.copyWith(
      designationType: state.designationType.copyWith(error: '', value: value),
    );
  }

  void deletePost({required String postId, required int index}) async {
    try {
      await profileRepository.deletePost(postId: postId);
      List<CommonPostWidgetDetails> updatedPosts = List.of(state.userPostModel);
      updatedPosts.removeAt(index);

      emit(state.copyWith(userPostModel: updatedPosts));
    } catch (e) {}
  }

  void onSelectedCategory({
    required int selectedIndex,
    bool? isUser,
    bool? isBlogger,
    bool? isOrganization,
    required String userId,
    bool? isBloggerUser,
    bool? isOrganizationUser,
  }) {
    emit(state.copyWith(selectedIndex: selectedIndex, userPostModel: []));
    if (isUser ?? false) {
      getUserProfileById(userId: userId);
    } else if (isBlogger ?? false) {
      getBloggerProfile(bloggerId: userId);
    } else if (isOrganization ?? false) {
      getOrganizationProfile(userId);
    } else if (isBloggerUser ?? false) {
      getBloggerUserProfile(bloggerId: userId);
    } else if (isOrganizationUser ?? false) {
      getOrganizationUserProfile(bloggerId: userId);
    }
  }

  void followUser({required String bloggerId, required bool isFollow}) async {
    // Make a copy of the posts
    List<CommonPostWidgetDetails> posts = List.of(state.userPostModel ?? []);

    // Update all posts with the same bloggerId
    posts =
        posts.map((post) {
          if (post.userId == bloggerId) {
            return post.copyWith(isFollowed: isFollow);
          }
          return post;
        }).toList();

    // Emit the updated state immediately
    emit(state.copyWith(userPostModel: posts));

    try {
      // Call API once
      await profileRepository.followUser(userId: bloggerId, isFollow: isFollow);
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void onUnsaveUserPost({
    required String postId,
    required int index,
    bool? fromSave,
  }) async {
    List<CommonPostWidgetDetails> posts = List.of(state.userPostModel);

    if (index != -1) {
      final updatedPost = state.userPostModel[index].copyWith(
        isUserSaved: false,
      );

      posts[index] = updatedPost;
      if (fromSave == true) {
        posts.removeAt(index);
      }
      emit(state.copyWith(userPostModel: posts));

      try {
        await profileRepository.onUnSaveUserPost(postId: postId);
      } catch (e) {
        log(e.getErrorMessage ?? '');
      }
    }
  }

  void onSaveUserPost({
    required String postId,
    required String postType,

    required int index,
  }) async {
    List<CommonPostWidgetDetails> posts = List.of(state.userPostModel);

    if (index != -1) {
      final updatedPost = state.userPostModel[index].copyWith(
        isUserSaved: true,
      );

      posts[index] = updatedPost;
      emit(state.copyWith(userPostModel: posts));

      try {
        await profileRepository.onSaveUserPost(
          postId: postId,
          postType: postType,
        );
      } catch (e) {
        log(e.getErrorMessage ?? '');
      }
    }
  }

  //   String postTypes() {
  //   if (state.userType == UserType.user) {
  //     switch (state.secondaryUserType) {
  //       case UserType.user:
  //         return "users";
  //       case UserType.organization:
  //         return "organization";
  //       case UserType.blogger:
  //         return "blogger";
  //     }
  //   } else {
  //     switch (state.secondaryUserType) {
  //       case UserType.user:
  //         return "users";
  //       case UserType.organization:
  //         return "organization";
  //       case UserType.blogger:
  //         return "blogger";
  //     }
  //   }
  // }
  void onLiked(int index, String postid, bool isLiked) {
    List<CommonPostWidgetDetails> posts = List.of(state.userPostModel);

    if (index != -1) {
      final updatedPost = state.userPostModel[index].copyWith(
        upVoteCount:
            isLiked
                ? posts[index].upVoteCount! + 1
                : posts[index].upVoteCount! - 1,
        isUserUpVoted: isLiked,
      );

      posts[index] = updatedPost;

      emit(state.copyWith(userPostModel: posts));
    }
  }

  void upVotedUserPost(String postId, bool isLiked) async {
    try {
      await profileRepository.upVotedUserPost(postId, isLiked, isLiked);
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void upVotedUserOrgsPost(String postId, bool isLiked) async {
    try {
      await profileRepository.upVotedUserOrgsPost(postId, isLiked);
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void upVotedUserBlogsPost(String postId, bool isLiked) async {
    try {
      await profileRepository.upVotedUserBloggerPost(postId, isLiked);
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void clearLeaderShipBoard() {
    emit(state.copyWith(leaderShipParms: []));
  }

  void onBlockUser({
    required String bloggerId,
    required int index,
    bool? popFromTheScreen,
  }) async {
    List<CommonPostWidgetDetails> posts = List.of(state.userPostModel ?? []);

    try {
      await profileRepository.blockUser(userId: bloggerId);

      final updatedPosts =
          posts.where((post) => post.userId != bloggerId).toList();
      if (popFromTheScreen ?? false) {
        AppRoutes.appRouter.pop();
        navigatorKey.currentContext?.read<HomeCubit>().roleBasedAccess(
          isUserProfileNeedToCall: false,
        );
      }
      emit(state.copyWith(userPostModel: updatedPosts));
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void onBlockBloggerProfileUser({
    required String bloggerId,
    required int index,
    bool? popFromTheScreen,
  }) async {
    List<CommonPostWidgetDetails> posts = List.of(state.userPostModel ?? []);

    try {
      await profileRepository.blockBlockUser(userId: bloggerId);

      final updatedPosts =
          posts.where((post) => post.userId != bloggerId).toList();
      if (popFromTheScreen ?? false) {
        AppRoutes.appRouter.pop();
        navigatorKey.currentContext?.read<HomeCubit>().roleBasedAccess(
          isUserProfileNeedToCall: false,
        );
      }
      emit(state.copyWith(userPostModel: updatedPosts));
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void onBlockOrganizationProfileUser({
    required String bloggerId,
    required int index,
    bool? popFromTheScreen,
  }) async {
    List<CommonPostWidgetDetails> posts = List.of(state.userPostModel ?? []);

    try {
      await profileRepository.blockOrganizationUser(userId: bloggerId);

      final updatedPosts =
          posts.where((post) => post.userId != bloggerId).toList();
      if (popFromTheScreen ?? false) {
        AppRoutes.appRouter.pop();
        navigatorKey.currentContext?.read<HomeCubit>().roleBasedAccess(
          isUserProfileNeedToCall: false,
        );
      }
      emit(state.copyWith(userPostModel: updatedPosts));
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void clearData() {
    emit(ProfileState.init());
  }

  /// Adjusts a post's comment count by [delta]. Defaults to +1 so the existing
  /// add-comment caller is unchanged; deleting passes a negative delta. The
  /// result is clamped at 0 — a count can never be driven negative by a stale
  /// local number.
  void updateCommentCount(String postId, {int delta = 1}) {
    List<CommonPostWidgetDetails>? updatedPosts =
        state.userPostModel.map((post) {
          if (post.postId == postId) {
            final next = (post.commentCount ?? 0) + delta;
            return post.copyWith(commentCount: next < 0 ? 0 : next);
          }
          return post;
        }).toList();
    emit(state.copyWith(userPostModel: updatedPosts));
  }
}

extension UrlCleaner on String {
  /// Returns the base URL without any query parameters
  String get withoutQuery {
    return split('?')[0];
  }
}
