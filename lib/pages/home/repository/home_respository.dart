import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/router/api_route.dart';
import 'package:around_you/utils/geo_precision.dart';

class HomeRespository {
  static final dio = DioUtil();

  Future<dynamic> getOrgVerifiedStatus() async {
    return dio.get(ApiRoute.orgsGetVerifiedStatus);
  }

  Future<dynamic> getBlogVerifiedStatus() async {
    return dio.get(ApiRoute.blogsGetVerifiedStatus);
  }

  Future<dynamic> getOrganizationTotalPosts() async {
    return dio.get(ApiRoute.orgsGetTotalPosts);
  }

  Future<dynamic> getBloggerTotalPosts() async {
    return dio.get(ApiRoute.blogsGetTotalPosts);
  }

  Future<dynamic> getUserPost({
    int? tabIndex,
    int? filterType,
    String? cursor,
  }) async {
    // Cursor pagination: first page sends cursor="null"; later pages send the
    // previous response's next_cursor. Never send `offset` (that would put the
    // backend in legacy offset mode and change the response shape).
    final query = {
      "limit": 5,
      "post_type": filterType,
      "filter_type": tabIndex,
      // Always send `cursor` so the backend uses cursor mode. First page sends
      // the literal "null"; later pages send the previous next_cursor. Omitting
      // it entirely would drop back to legacy offset mode (a plain-list body).
      "cursor": (cursor != null && cursor.isNotEmpty) ? cursor : 'null',
    };
    query.removeWhere((key, value) => value == null);
    final response = await dio.get(ApiRoute.userPost, queryParams: query);
    return response;
  }

  Future<dynamic> postComment({
    required String postId,
    required String commentText,
    required bool isVisible,
    String? parentComment,
    bool? isUser,
    bool? isOrg,
    bool? isBlogger,
  }) async {
    final body = {
      "post_id": postId,
      "parent_id_comment_id": parentComment,
      "comment_text": commentText,
      "is_visible": isVisible,
      "language": "en",
    };
    body.removeWhere((key, value) => value == null || value == '');
    final response = await dio.post(
      isUser ?? false
          ? ApiRoute.postUserComment
          : isOrg ?? false
          ? ApiRoute.postUserOrgsComment
          : ApiRoute.postBloggerComment,
      body: body,
    );
    return response;
  }

  Future<dynamic> postBloggerComment({
    required String postId,
    required String commentText,
    required bool isVisible,
    String? parentComment,
  }) async {
    final body = {
      "post_id": postId,
      "parent_id_comment_id": parentComment,
      "comment_text": commentText,
      "language": "en",
    };
    body.removeWhere((key, value) => value == null || value == '');
    final response = await dio.post(ApiRoute.postBlogsComment, body: body);
    return response;
  }

  Future<dynamic> getPostComment({
    required String postId,
    int? limit,
    bool? isUser,
    bool? isOrg,
    bool? isBlogger,
  }) async {
    final query = {"post_id": postId, "limit": 10, "offset": 0};
    final response = await dio.get(
      isUser ?? false
          ? ApiRoute.postUserComment
          : isOrg ?? false
          ? ApiRoute.postUserOrgsComment
          : ApiRoute.postBloggerComment,
      queryParams: query,
    );
    return response;
  }

  Future<dynamic> getPostDetails({required String postId}) async {
    final query = {"post_id": postId};
    final response = await dio.get(ApiRoute.userPost, queryParams: query);
    return response;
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

  Future<dynamic> getOrganizationPost({
    required int tabIndex,
    int? offset,
  }) async {
    final query = {
      "limit": 5,
      "offset": (offset ?? 0) * 5,
      "filter_type": tabIndex,
    };
    final response = await dio.get(ApiRoute.orgsPost, queryParams: query);
    return response;
  }

  Future<dynamic> getBlogsPost({
    required int tabIndex,
    int? postType,
    int? offset,
  }) async {
    //"offset": tabIndex post_type:postType
    final query = {
      "limit": 5,
      "post_type": postType,
      "filter_type": tabIndex,
      "offset": (offset ?? 0) * 5,
    };
    query.removeWhere((key, value) => value == null);
    final response = await dio.get(ApiRoute.blogsPost, queryParams: query);
    return response;
  }

  Future<dynamic> getOrgPostComment({
    required String postId,
    int? limit,
  }) async {
    final query = {"post_id": postId, "limit": 10, "offset": 0};

    final response = await dio.get(
      ApiRoute.postOrgsComment,
      queryParams: query,
    );
    return response;
  }

  Future<dynamic> getBlogsPostComment({
    required String postId,
    int? limit,
  }) async {
    final query = {"post_id": postId, "limit": 10, "offset": 0};
    final response = await dio.get(
      ApiRoute.postBlogsComment,
      queryParams: query,
    );
    return response;
  }

  Future<dynamic> postOrgsComment({
    required String postId,
    required String commentText,
    required bool isVisible,
    String? parentComment,
  }) async {
    final body = {
      "post_id": postId,
      "parent_id_comment_id": parentComment,
      "comment_text": commentText,
      "is_visible": isVisible,
      "language": "en",
    };
    body.removeWhere((key, value) => value == null || value == '');
    final response = await dio.post(ApiRoute.postOrgsComment, body: body);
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

  Future<dynamic> upVotedOrgsPost(String postId, bool isUpVoted) async {
    final body = {
      "post_id": postId,
      "is_upvote": isUpVoted,
      "is_user_voted": true,
    };
    final response = await dio.post(ApiRoute.upVotedOrgsPost, body: body);
    return response;
  }

  Future<dynamic> upVotedBloggerPost(String postId, bool isUpVoted) async {
    final body = {"post_id": postId, "is_upvote": isUpVoted};
    final response = await dio.post(ApiRoute.upVotedBlogsPost, body: body);
    return response;
  }

  Future<dynamic> getUserProfile() async {
    final query = {"limit": 0, "offset": 0};
    final response = await dio.get(ApiRoute.userProfile, queryParams: query);
    return response;
  }

  Future<dynamic> getOrganizationProfile() async {
    final response = await dio.get(ApiRoute.organizationProfile);
    return response;
  }

  Future<dynamic> getBloggerProfile() async {
    final response = await dio.get(ApiRoute.bloggersProfile);
    return response;
  }

  Future<dynamic> getUserOrganizationPost({
    required int tabIndex,
    required int filterType,
    int? distance,
    String? userTime,
    int? category,
    String? cursor,
    String? propertyStatus,
  }) async {
    final query = {
      "limit": 5,
      "filter_type": filterType,
      "distance": distance,
      "category": category,
      "user_time": userTime,
      "property_status": propertyStatus,
      // Always send `cursor` so the backend uses cursor mode. First page sends
      // the literal "null"; later pages send the previous next_cursor. Omitting
      // it entirely would drop back to legacy offset mode (a plain-list body).
      "cursor": (cursor != null && cursor.isNotEmpty) ? cursor : 'null',
    };
    query.removeWhere((key, value) => value == null || value == '');
    final response = await dio.get(
      ApiRoute.getUserOrganizationPost,
      queryParams: query,
    );
    return response;
  }

  Future<dynamic> getUserBloggerPost({
    required int tabIndex,
    required int filterType,
    int? distance,
    String? userTime,
    required bool isFollowed,
    int? category,
    String? cursor,
  }) async {
    final query = {
      "limit": 5,
      "filter_type": filterType,
      "distance": distance,
      "is_followed": isFollowed,
      "category": category,
      // Always send `cursor` so the backend uses cursor mode. First page sends
      // the literal "null"; later pages send the previous next_cursor. Omitting
      // it entirely would drop back to legacy offset mode (a plain-list body).
      "cursor": (cursor != null && cursor.isNotEmpty) ? cursor : 'null',
    };
    query.removeWhere((key, value) => value == null);
    final response = await dio.get(
      ApiRoute.getUserBlogPost,
      queryParams: query,
    );
    return response;
  }

  Future<dynamic> getTravelModeBloggerPost({
    required int tabIndex,
    required int filterType,
    int? distance,
    String? userTime,
    int? category,
    double? latitude,
    double? longitude,
    bool? isFollowed,
    String? cursor,
  }) async {
    final query = {
      "latitude": latitude.asApiCoordinate,
      "longitude": longitude.asApiCoordinate,
      "limit": 5,
      "filter_type": filterType,
      "distance": distance,
      "is_followed": isFollowed,
      "category": category,
      // Always send `cursor` so the backend uses cursor mode. First page sends
      // the literal "null"; later pages send the previous next_cursor. Omitting
      // it entirely would drop back to legacy offset mode (a plain-list body).
      "cursor": (cursor != null && cursor.isNotEmpty) ? cursor : 'null',
    };
    query.removeWhere((key, value) => value == null);
    final response = await dio.get(
      ApiRoute.travelModeBlogger,
      queryParams: query,
    );
    return response;
  }

  Future<dynamic> getTravelModeUserPost({
    required int tabIndex,
    required int filterType,
    int? distance,
    String? userTime,
    int? category,
    double? latitude,
    double? longitude,
    String? cursor,
  }) async {
    final query = {
      "latitude": latitude.asApiCoordinate,
      "longitude": longitude.asApiCoordinate,
      "limit": 5,
      "filter_type": filterType,
      "post_type": category,
      // Always send `cursor` so the backend uses cursor mode. First page sends
      // the literal "null"; later pages send the previous next_cursor. Omitting
      // it entirely would drop back to legacy offset mode (a plain-list body).
      "cursor": (cursor != null && cursor.isNotEmpty) ? cursor : 'null',
    };
    query.removeWhere((key, value) => value == null);
    final response = await dio.get(ApiRoute.travelModeUser, queryParams: query);
    return response;
  }

  Future<dynamic> getTravelModeOrganizationPost({
    required int tabIndex,
    required int filterType,
    int? distance,
    String? userTime,
    int? category,
    double? latitude,
    double? longitude,
    String? cursor,
    String? propertyStatus,
  }) async {
    final query = {
      "latitude": latitude.asApiCoordinate,
      "longitude": longitude.asApiCoordinate,
      "limit": 5,
      "filter_type": filterType,
      "distance": distance,
      "category": category,
      "user_time": userTime,
      "property_status": propertyStatus,
      // Always send `cursor` so the backend uses cursor mode. First page sends
      // the literal "null"; later pages send the previous next_cursor. Omitting
      // it entirely would drop back to legacy offset mode (a plain-list body).
      "cursor": (cursor != null && cursor.isNotEmpty) ? cursor : 'null',
    };

    // remove null or empty values
    query.removeWhere((key, value) => value == null || value == '');

    final response = await dio.get(
      ApiRoute.travelModeOrganization,
      queryParams: query,
    );

    // ✅ Return the decoded JSON directly
    // Dio auto-decodes JSON in `response.data`, so just return that
    return response;
  }

  Future<dynamic> getMostBloggedSpot({
    int? category,
    required int distance,
    required bool isFollowed,
    double? lat,
    double? long,
    int? limit,
  }) async {
    final query = {
      "category": category,
      "distance": distance,
      "is_followed": isFollowed,
      "limit": limit,
      "latitude": lat.asApiCoordinate,
      "longitude": long.asApiCoordinate,
    };
    query.removeWhere(
      (key, value) => value == null || (value is double && value == 0.0),
    );

    final response = await dio.get(
      lat == null || lat == 0.0
          ? ApiRoute.mostBlogger
          : ApiRoute.mostTravelBlogger,
      queryParams: query,
    );
    return response;
  }

  Future<dynamic> getExplore({
    required String name,
    double? lat,
    double? long,
    int offset = 0,
    int limit = 10,
  }) async {
    final query = {
      "name": name,
      "offset": offset,
      "limit": limit,
      "latitude": lat.asApiCoordinate,
      "longitude": long.asApiCoordinate,
    };
    query.removeWhere((key, value) => value == null || value == '');
    final response = await dio.get(
      lat != null ? ApiRoute.exploreTraveModeNormal : ApiRoute.exploreNormal,
      queryParams: query,
    );
    return response;
  }

  Future<dynamic> getTravelModeExplore() async {
    final response = await dio.get(ApiRoute.assignBlogsRole);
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

  Future<dynamic> blockUser({
    required String userId,
    required String apiRoutes,
  }) async {
    final body = {"blocked_user_id": userId};
    final response = await dio.post(apiRoutes, body: body);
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

  /// [entityType] is 'post' or 'comment' and [entityId] that thing's own id.
  /// [reportingEntity]/[reportingEntityId] are the account filing the report.
  ///
  /// Note: `reporting_entity_id` is not yet in the deployed schema for
  /// POST /report/ (which lists only entity_type, entity_id, reporting_entity
  /// and reporting_reason). The payload declares no additionalProperties, so
  /// the extra field is ignored today and starts being stored the moment the
  /// backend adds it — no further app release needed.
  Future<dynamic> reportUser({
    required String entityType,
    required String entityId,
    required String reportingEntity,
    required String reportingEntityId,
    required String reportingReason,
  }) async {
    final body = {
      "entity_type": entityType,
      "entity_id": entityId,
      "reporting_entity": reportingEntity,
      "reporting_entity_id": reportingEntityId,
      "reporting_reason": reportingReason,
    };
    final response = await dio.post(ApiRoute.reportUser, body: body);
    return response;
  }

  Future<dynamic> deleteComment({
    required String commentId,
    required String apiEndpoint,
  }) async {
    final query = {"comment_id": commentId};
    final response = await dio.delete(apiEndpoint, query: query);
    return response;
  }

  Future<dynamic> deletePost({
    required String postId,
    required String apiEndpoint,
  }) async {
    final query = {"post_id": postId};
    final response = await dio.delete(apiEndpoint, query: query);
    return response;
  }

  Future<dynamic> postDetailsById({
    required String postId,
    required String apiEndPoint,
  }) async {
    final query = {"post_id": postId};
    final response = await dio.get(apiEndPoint, queryParams: query);
    return response;
  }

  Future<dynamic> getTravelNotification({double? lat, double? long}) async {
    final query = {"latitude": lat.asApiCoordinate, "longitude": long.asApiCoordinate};
    final response = await dio.get(
      ApiRoute.getTravelNotification,
      queryParams: query,
    );
    return response;
  }
}
