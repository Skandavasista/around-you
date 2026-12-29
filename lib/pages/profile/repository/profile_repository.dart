import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/router/api_route.dart';
import 'package:around_you/utils/geo_precision.dart';

class ProfileRepository {
  static final dio = DioUtil();

  Future<Map<String, dynamic>> getReachV2(String period) async {
    final response = await dio.get(ApiRoute.v2Reach, queryParams: {'period': period});
    if (response is! Map || response['creators'] is! List || response['you'] is! Map) {
      throw const FormatException('Invalid reach response');
    }
    return Map<String, dynamic>.from(response);
  }


  Future<Map<String, dynamic>> getProfileHeaderV2({String? userId}) async {
    final response = await dio.get(
      userId == null ? ApiRoute.v2MyProfileHeader : ApiRoute.v2ProfileHeader,
      queryParams: userId == null ? {} : {'user_id': userId},
    );
    final profiles = response['profile'];
    if (profiles is! List || profiles.isEmpty || profiles.first is! Map) {
      throw const FormatException('Invalid profile header response');
    }
    return Map<String, dynamic>.from(profiles.first as Map);
  }

  Future<void> followProfileV2(String userId, bool follow) async {
    await dio.post(ApiRoute.v2FollowUser, body: {'followed_user_id': userId, 'is_follow': follow});
  }

  /// Follow or unfollow an organization as the logged-in user.
  Future<void> followOrganizationV2(
    String organizationId,
    bool follow,
  ) async {
    await dio.post(
      ApiRoute.v2FollowOrg,
      body: {
        'organization_id': organizationId,
        'is_follow': follow,
      },
    );
  }

  Future<bool> getLiveNotifyV2() async {
    final response = await dio.get(ApiRoute.v2LiveNotify);
    if (response is! Map || response['notify'] is! bool) {
      throw const FormatException('Invalid notification preference response');
    }
    return response['notify'] as bool;
  }

  Future<bool> setLiveNotifyV2(bool notify) async {
    final response = await dio.put(ApiRoute.v2LiveNotify, body: {'notify': notify});
    if (response is! Map || response['notify'] is! bool) {
      throw const FormatException('Invalid live notification response');
    }
    return response['notify'] as bool;
  }

  Future<List<Map<String, dynamic>>> getFollowingV2(int offset) async {
    final response = await dio.get(ApiRoute.v2Following, queryParams: {'offset': offset, 'limit': 10});
    if (response is! List) throw const FormatException('Invalid following response');
    return response.map((item) => Map<String, dynamic>.from(item as Map)).toList();
  }

  Future<dynamic> getUserProfile() async {
    final query = {"offset": 0, "limit": 10};
    final response = await dio.get(ApiRoute.userProfile, queryParams: query);
    return response;
  }

  Future<dynamic> getUserProfileById(
    String userId,
    int postType,
    int offset,
  ) async {
    if (postType == 0) {
      return dio.get(ApiRoute.v2ProfileStats, queryParams: {
        'user_id': userId, 'limit': 10, 'offset': offset * 10, 'scroll': false,
      });
    }
    final query = {
      "offset": offset * 10,
      "limit": 10,
      "user_id": userId,
      if (postType > 0) "post_type": postType,
      if (offset > 0) "scroll": true,
    };
    final response = await dio.get(
      ApiRoute.userProfileById,
      queryParams: query,
    );
    return response;
  }

  Future<dynamic> getBloggerProfile(
    String bloggerId,
    int offset,
    int postType,
  ) async {
    final query = {
      // Step the offset by the page size (limit) so pages don't overlap and
      // produce duplicate posts on load-more.
      "offset": offset * 10,
      "limit": 10,
      "blog_id": bloggerId,
      "scroll": false,
      if (postType > 0) "post_type": postType,
    };
    final response = await dio.get(ApiRoute.bloggerProfile, queryParams: query);
    return response;
  }

  Future<dynamic> getBloggerUserProfile(
    String bloggerId,
    int postType,
    int offset,
  ) async {
    final query = {
      "offset": offset * 10,
      "limit": 10,
      "user_id": bloggerId,
      if (postType > 0) "post_type": postType,
    };
    final response = await dio.get(
      ApiRoute.bloggerUserProfile,
      queryParams: query,
    );
    return response;
  }

  Future<Map<String, dynamic>> getOrganizationUserProfileStats(
    String userId,
    int page, {
    int limit = 10,
  }
  ) async {
    final response = await dio.get(
      '${ApiRoute.baseURL}/orgs/user_profile_stats',
      queryParams: {
        'user_id': userId,
        'limit': limit,
        'offset': page * limit,
        'scroll': page > 0,
      },
    );
    if (response is! Map || response['posts'] is! List ||
        (page == 0 && (response['profile'] is! List ||
            (response['profile'] as List).isEmpty ||
            (response['profile'] as List).first is! Map))) {
      throw const FormatException('Invalid organization user profile response');
    }
    return Map<String, dynamic>.from(response);
  }

  Future<dynamic> getOrganizationUserProfile(
    String bloggerId,
    int postType,
    int offset,
  ) async {
    final query = {
      // Step the offset by the page size (limit) so pages don't overlap and
      // produce duplicate posts on load-more.
      "offset": offset * 10,
      "limit": 10,
      "user_id": bloggerId,
      if (postType > 0) "post_type": postType,
    };
    final response = await dio.get(
      ApiRoute.organizationUserProfile,
      queryParams: query,
    );
    return response;
  }

  Future<dynamic> getOrganizationProfile(
    String organization,
    int offset,
  ) async {
    final query = {
      "offset": offset * 10,
      "limit": 10,
      "org_id": organization,
      if (offset > 0) "scroll": false,
    };
    final response = await dio.get(
      ApiRoute.userOrganizationProfile,
      queryParams: query,
    );
    return response;
  }

  Future<dynamic> getBlockedUser() async {
    final query = {"offset": 0, "limit": 10};
    final response = await dio.get(ApiRoute.blockedUser, queryParams: query);
    return response;
  }

  Future<dynamic> getBlockedBlogsUser() async {
    final query = {"offset": 0, "limit": 10};
    final response = await dio.get(
      ApiRoute.blockedBlogUser,
      queryParams: query,
    );
    return response;
  }

  Future<dynamic> getBlockedOrgsUser() async {
    final query = {"offset": 0, "limit": 10};
    final response = await dio.get(
      ApiRoute.blockedOrgsUser,
      queryParams: query,
    );
    return response;
  }

  Future<dynamic> unBlockUser({
    required String id,
    required String apiEndpoint,
  }) async {
    final body = {"blocked_user_id": id};
    final response = await dio.delete(apiEndpoint, body: body);
    return response;
  }

  Future<dynamic> getSavedPost({
    required String postType,
    required int offset,
  }) async {
    final body = {"post_type": postType, "limit": 5, "offset": offset * 5};
    final response = await dio.get(ApiRoute.savedPost, queryParams: body);
    return response;
  }

  Future<dynamic> getLikedPost({
    required String postType,
    required int offset,
  }) async {
    final body = {"post_type": postType, "offset": offset * 20, "limit": 20};
    final response = await dio.get(ApiRoute.likedPost, queryParams: body);
    return response;
  }

  Future<dynamic> getPostComment({
    required String postType,
    required int offset,
  }) async {
    final body = {"post_type": postType, "offset": offset * 20, "limit": 20};
    final response = await dio.get(
      ApiRoute.commentedOnPosts,
      queryParams: body,
    );
    return response;
  }

  Future<dynamic> getUserLeaderShip({
    required String postType,
    double? lat,
    double? long,
  }) async {
    final body = {
      "period": postType,
      "latitude": lat.asApiCoordinate,
      "longitude": long.asApiCoordinate,
      "offset": 0,
      "limit": 10,
    };
    body.removeWhere((key, value) => value == null);
    final response = await dio.get(
      lat != null
          ? ApiRoute.getUserTravelLeaderShipBoard
          : ApiRoute.getUserLeaderShipBoard,
      queryParams: body,
    );
    return response;
  }
  // Future<dynamic> getUserTravelModeLeaderShip({
  //   required String postType,
  //   double? lat,
  //   double? long,
  // }) async {
  //   final body = {"period": postType, "latitude": lat, "longitude": long, "offset":0,"limit":10};
  //   body.removeWhere((key, value) => value == null);
  //   final response = await dio.get(
  //     ApiRoute.getUserTravelLeaderShipBoard,
  //     queryParams: body,
  //   );
  //   return response;
  // }

  Future<dynamic> getUserEditProfile() async {
    // final body = {"period": postType};
    final response = await dio.get(
      ApiRoute.getEditUserProfile,
      // queryParams: body,
    );
    return response;
  }

  Future<dynamic> getBloggerEditProfile() async {
    final response = await dio.get(ApiRoute.getEditBloggerProfile);
    return response;
  }

  Future<dynamic> getOrganizationEditProfile() async {
    final response = await dio.get(ApiRoute.getEditOrganizationProfile);
    return response;
  }

  Future<dynamic> updateUserDetails({
    required String fullName,

    required String dob,
    required String gender,
    required String profile,
    double? lat,
    double? long,
    required List<String> list,
  }) async {
    final body = {
      "full_name": fullName,
      "dob": dob,
      "gender": gender,
      "avathar": profile,
      "latitude": lat.asApiCoordinate,
      "longitude": long.asApiCoordinate,
      "interests": list,
      // "username": username,
      // "fcm_token": fcmToken,
    };
    body.removeWhere((key, value) => value == null);
    final response = await dio.put(ApiRoute.updateUser, body: body);
    return response;
  }

  Future<dynamic> updateBloggerDetails({
    required String fullName,

    required String bio,
    required String profile,
  }) async {
    final body = {
      "blogger_name": fullName,
      "blogger_bio": bio,
      "profile_pic": profile,
    };
    final response = await dio.put(ApiRoute.updateBlogger, body: body);
    return response;
  }

  Future<dynamic> updateOrganizationDetails({
    required String fullName,

    required String bio,
    required String profile,
    required String phoneNumber,

    required String name,
    required String designation,
    required String website,
  }) async {
    final body = {
      "profile_pic": profile,
      "organization_name": fullName,
      "phone_number": phoneNumber,
      "organization_bio": bio,
      "organization_website": website,
      "name": name,
      "designation": designation,
    };
    final response = await dio.put(ApiRoute.updateOrganization, body: body);
    return response;
  }

  Future<dynamic> deleteUser(String apiEndpoint) async {
    final response = await dio.delete(apiEndpoint);
    return response;
  }

  Future<dynamic> getBloggerFollowedUser({int offset = 0, int limit = 10}) async {
    final query = {"limit": limit, "offset": offset};
    final response = await dio.get(
      ApiRoute.getBloggerFollowedUser,
      queryParams: query,
    );
    return response;
  }

  Future<dynamic> getBloggerFollowersCount() async {
    final response = await dio.get(ApiRoute.getBloggerFollowersCount);
    return response;
  }

  Future<dynamic> getLocation() async {
    final response = await dio.get(ApiRoute.updateLocation);
    return response;
  }

  Future<dynamic> getPrivacyPolicy() async {
    final response = await dio.get(ApiRoute.privacyPolicy);
    return response;
  }

  Future<dynamic> getTermAndCondition() async {
    final response = await dio.get(ApiRoute.termAndCondition);
    return response;
  }

  Future<dynamic> getFollowedBlogger({required int offset}) async {
    final query = {"limit": 10, "offset": offset};
    final response = await dio.get(
      ApiRoute.followedBlogger,
      queryParams: query,
    );
    return response;
  }

  Future<dynamic> deletePost({required String postId}) async {
    final query = {"post_id": postId};
    final response = await dio.delete(ApiRoute.deletePost, query: query);
    return response;
  }

  Future<dynamic> followUser({
    required String userId,
    required bool isFollow,
  }) async {
    final body = {"blog_id": userId, "is_follow": isFollow};
    final response = await dio.post(ApiRoute.followUser, body: body);
    return response;
  }

  Future<dynamic> onSaveUserPost({
    required String postId,
    required String postType,
  }) async {
    final body = {"post_id": postId, "post_type": postType};
    final response = await dio.post(ApiRoute.saveUserPost, body: body);
    return response;
  }

  Future<dynamic> onUnSaveUserPost({required String postId}) async {
    final body = {"post_id": postId};
    final response = await dio.delete(ApiRoute.unSaveUserPost, body: body);
    return response;
  }

  // Unliking must remove the vote, not submit a downvote.
  Future<void> setPreviewVote(String postId, String type, bool liked) async {
    final route = type == 'organization' ? ApiRoute.upVotedUserOrgsPost
        : type == 'blogger' ? ApiRoute.upVotedUserBlogsPost
        : ApiRoute.upVotedUserPost;
    await dio.post(route, body: {
      'post_id': postId,
      'is_upvote': liked,
      'is_user_voted': liked,
    });
  }

  Future<dynamic> upVotedUserPost(
    String postId,
    bool isUpVoted,
    bool isUserUpVoted,
  ) async {
    final body = {
      "post_id": postId,
      "is_upvote": isUpVoted,
      "is_user_voted": isUserUpVoted,
    };
    final response = await dio.post(ApiRoute.upVotedUserPost, body: body);
    return response;
  }

  Future<dynamic> upVotedUserOrgsPost(String postId, bool isUpVoted) async {
    final body = {
      "post_id": postId,
      "is_upvote": isUpVoted,
      "is_user_voted": true,
    };
    final response = await dio.post(ApiRoute.upVotedUserOrgsPost, body: body);
    return response;
  }

  Future<dynamic> upVotedUserBloggerPost(String postId, bool isUpVoted) async {
    final body = {
      "post_id": postId,
      "is_upvote": isUpVoted,
      "is_user_voted": true,
    };
    final response = await dio.post(ApiRoute.upVotedUserBlogsPost, body: body);
    return response;
  }

  Future<dynamic> blockUser({required String userId}) async {
    final body = {"blocked_user_id": userId};
    final response = await dio.post(ApiRoute.blockUser, body: body);
    return response;
  }

  Future<dynamic> blockBlockUser({required String userId}) async {
    final body = {"blocked_user_id": userId};
    final response = await dio.post(ApiRoute.blockBlogUser, body: body);
    return response;
  }

  Future<dynamic> blockOrganizationUser({required String userId}) async {
    final body = {"blocked_user_id": userId};
    final response = await dio.post(ApiRoute.blockOrgsUser, body: body);
    return response;
  }
}
