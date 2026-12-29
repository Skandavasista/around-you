import 'package:flutter/foundation.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/router/api_route.dart';
import 'package:around_you/utils/geo_precision.dart';

class HomeRespository {
  static final dio = DioUtil();

  Future<void> sendEngagement({required String sessionId,
      required bool maps, required List<Map<String, dynamic>> events}) async {
    if (!maps) {
      debugPrint('[ENGAGEMENT] view batch is_all=${events.map((e) => e["is_all"]).toList()}');
    }
    final response = await dio.post(maps ? ApiRoute.v2MapOpens : ApiRoute.v2ViewEvents,
      body: {'session_id': sessionId, 'events': events});
    if (response is! Map || response['accepted'] is! int) {
      throw const FormatException('Invalid engagement response');
    }
    debugPrint('[ENGAGEMENT] ${maps ? "maps_open" : "view"} sent=${events.length} accepted=${response['accepted']}');
  }


  void _logFeedQuery(String endpoint, Map<String, dynamic> query) {
    final safe = Map<String, dynamic>.of(query)
      ..remove('session_id')
      ..remove('cursor')
      ..remove('latitude')
      ..remove('longitude');
    debugPrint('[FEED] GET $endpoint query=$safe '
        'cursor=${query.containsKey('cursor')} '
        'coordinates=${query.containsKey('latitude') && query.containsKey('longitude')}');
  }

  void _feedResponse(String endpoint, dynamic response) {
    if (response is Map) {
      final rows = response['posts'] ?? response['data'];
      debugPrint('[FEED] $endpoint keys=${response.keys.join(",")} '
          'count=${rows is List ? rows.length : "not-list"} '
          'has_more=${response['has_more'] ?? (response['pagination'] is Map ? response['pagination']['has_more'] : null)}');
      if (rows is List && rows.isNotEmpty && rows.first is Map) {
        final first = rows.first as Map;
        debugPrint('[FEED] first row keys=${first.keys.join(",")} source=${first['source']}');
      }
    } else {
      debugPrint('[FEED] $endpoint shape=${response.runtimeType} count=${response is List ? response.length : "not-list"}');
    }
  }

  Future<Map<String, dynamic>> getHomeStage2({
    required String sessionId,
    required int seen,
    int? postType,
  }) async {
    final query = <String, dynamic>{
      'session_id': sessionId, 'seen': seen,
      if (postType != null) 'post_type': postType,
    };
    final timer = Stopwatch()..start();
    _logFeedQuery('/users/stage2', query);
    final response = await dio.get(ApiRoute.v2Stage2, queryParams: query);
    timer.stop();
    debugPrint('[FEED] /users/stage2 elapsed_ms=${timer.elapsedMilliseconds}');
    _feedResponse('/users/stage2', response);
    if (response is! Map || response['posts'] is! List ||
        response['seen'] is! int || response['catalog_complete'] is! bool) {
      throw const FormatException('Invalid Stage 2 response');
    }
    return Map<String, dynamic>.from(response);
  }

  Future<Map<String, dynamic>> getHomeStage1({
    required String sessionId,
    String? cursor,
    int? postType,
    bool within10km = false,
    int? distanceKm,
    String? userTime,
    String? propertyStatus,
    int foodPlaceTypeIndex = 0,
  }) async {
    final query = <String, dynamic>{
      'session_id': sessionId,
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      if (postType != null) 'post_type': postType,
      if (within10km) 'within_10km': true,
      if (distanceKm != null) 'distance_km': distanceKm,
      if (userTime != null && userTime.isNotEmpty) 'user_time': userTime,
      if (postType == 10) 'property_status': propertyStatus ?? 'all',
      if (postType == 6 && distanceKm != null && distanceKm >= 1 &&
          distanceKm <= 20 && foodPlaceTypeIndex >= 1 && foodPlaceTypeIndex <= 3)
        'food_place': foodPlaceTypeIndex,
    };
    final timer = Stopwatch()..start();
    _logFeedQuery('/users/stage1', query);
    final response = await dio.get(ApiRoute.v2Stage1, queryParams: query);
    timer.stop();
    debugPrint('[FEED] /users/stage1 elapsed_ms=${timer.elapsedMilliseconds}');
    _feedResponse('/users/stage1', response);
    if (response is! Map || response['posts'] is! List ||
        response['has_more'] is! bool) {
      throw const FormatException('Invalid Stage 1 response');
    }
    return Map<String, dynamic>.from(response);
  }


  Future<Map<String, dynamic>> getTravelStage2({
    required String sessionId,
    required double latitude,
    required double longitude,
    required int seen,
    int? postType,
  }) async {
    final query = <String, dynamic>{
      'session_id': sessionId,
      'latitude': latitude.asApiCoordinate,
      'longitude': longitude.asApiCoordinate, 'seen': seen,
      if (postType != null) 'post_type': postType,
    };
    final timer = Stopwatch()..start();
    _logFeedQuery('/users/travel/stage2', query);
    final response = await dio.get(ApiRoute.v2TravelStage2, queryParams: query);
    timer.stop();
    debugPrint('[FEED] /users/travel/stage2 elapsed_ms=${timer.elapsedMilliseconds}');
    _feedResponse('/users/travel/stage2', response);
    if (response is! Map || response['posts'] is! List ||
        response['seen'] is! int || response['catalog_complete'] is! bool) {
      throw const FormatException('Invalid Stage 2 response');
    }
    debugPrint('[TRAVEL] /users/travel/stage2 response validated; coordinates sent=true');
    return Map<String, dynamic>.from(response);
  }

  Future<Map<String, dynamic>> getTravelStage1({
    required String sessionId,
    required double latitude,
    required double longitude,
    String? cursor,
    int? postType,
    bool within10km = false,
    int? distanceKm,
    String? userTime,
    String? propertyStatus,
    int foodPlaceTypeIndex = 0,
  }) async {
    final query = <String, dynamic>{
      'session_id': sessionId,
      'latitude': latitude.asApiCoordinate,
      'longitude': longitude.asApiCoordinate,
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
      if (postType != null) 'post_type': postType,
      if (within10km) 'within_10km': true,
      if (distanceKm != null) 'distance_km': distanceKm,
      if (userTime != null && userTime.isNotEmpty) 'user_time': userTime,
      if (postType == 10) 'property_status': propertyStatus ?? 'all',
      if (postType == 6 && distanceKm != null && distanceKm >= 1 &&
          distanceKm <= 20 && foodPlaceTypeIndex >= 1 && foodPlaceTypeIndex <= 3)
        'food_place': foodPlaceTypeIndex,
    };
    final timer = Stopwatch()..start();
    _logFeedQuery('/users/travel/stage1', query);
    final response = await dio.get(ApiRoute.v2TravelStage1, queryParams: query);
    timer.stop();
    debugPrint('[FEED] /users/travel/stage1 elapsed_ms=${timer.elapsedMilliseconds}');
    _feedResponse('/users/travel/stage1', response);
    if (response is! Map || response['posts'] is! List ||
        response['has_more'] is! bool) {
      throw const FormatException('Invalid Stage 1 response');
    }
    debugPrint('[TRAVEL] /users/travel/stage1 response validated; coordinates sent=true');
    return Map<String, dynamic>.from(response);
  }


  Future<Map<String, dynamic>> getLocalReachV2({
    required int distance,
    double? latitude,
    double? longitude,
  }) async {
    if (![20, 30, 40, 50].contains(distance) ||
        (latitude == null) != (longitude == null)) {
      throw ArgumentError('Invalid local reach parameters');
    }
    final response = await dio.get(
      latitude == null ? ApiRoute.v2LocalReach : ApiRoute.v2TravelLocalReach,
      queryParams: {
        'distance': distance,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      },
    );
    if (response is! Map || response['creators'] is! List || response['you'] is! Map) {
      throw const FormatException('Invalid local reach response');
    }
    return Map<String, dynamic>.from(response);
  }

  Future<String> getRankChipV2() async {
    final response = await dio.get(ApiRoute.v2RankChip);
    if (response is! Map || response['chip'] is! String ||
        (response['chip'] as String).trim().isEmpty) {
      throw const FormatException('Invalid rank chip response');
    }
    return response['chip'] as String;
  }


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
    debugPrint("[FEED] GET /users/posts category=$filterType");
    final response = await dio.get(ApiRoute.userPost, queryParams: query);
    _feedResponse("/users/posts", response);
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

  // V2 reads are additive: legacy comment callers remain unchanged.
  Future<Map<String, dynamic>> getCommentsV2({
    required String postId,
    required bool organizationPost,
    bool organizationViewer = false,
    int limit = 20,
    String? cursor,
  }) => _getCommentThreadV2(
    postId: postId, organizationPost: organizationPost,
    organizationViewer: organizationViewer, limit: limit, cursor: cursor,
  );

  Future<Map<String, dynamic>> getCommentRepliesV2({
    required String postId,
    required String commentId,
    required bool organizationPost,
    bool organizationViewer = false,
    int limit = 20,
    String? cursor,
  }) => _getCommentThreadV2(
    postId: postId, commentId: commentId,
    organizationPost: organizationPost,
    organizationViewer: organizationViewer, limit: limit, cursor: cursor,
  );

  Future<Map<String, dynamic>> _getCommentThreadV2({
    required String postId,
    String? commentId,
    required bool organizationPost,
    required bool organizationViewer,
    required int limit,
    String? cursor,
  }) async {
    if (postId.trim().isEmpty || limit < 1 ||
        (commentId != null && commentId.trim().isEmpty) ||
        (organizationViewer && !organizationPost)) {
      throw ArgumentError('Invalid V2 comment parameters');
    }
    final replies = commentId != null;
    final endpoint = organizationViewer
        ? (replies ? ApiRoute.v2OrgReplies : ApiRoute.v2OrgComments)
        : organizationPost
            ? (replies ? ApiRoute.v2UserOrgReplies : ApiRoute.v2UserOrgComments)
            : (replies ? ApiRoute.v2UserReplies : ApiRoute.v2UserComments);
    final response = await dio.get(endpoint, queryParams: {
      'post_id': postId,
      if (commentId != null) 'comment_id': commentId,
      'limit': limit,
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
    });
    if (response is! Map || response['pagination'] is! Map ||
        (replies ? response['data'] is! Map : response['data'] is! List)) {
      throw const FormatException('Invalid V2 comment response');
    }
    final pagination = response['pagination'] as Map;
    if (pagination['has_more'] is! bool ||
        (pagination['next_cursor'] != null && pagination['next_cursor'] is! String) ||
        (replies && (response['data'] as Map)['replies'] is! List)) {
      throw const FormatException('Invalid V2 comment pagination or replies');
    }
    debugPrint('[COMMENTS] ${replies ? "replies" : "top"} '
        'count=${replies ? ((response["data"] as Map)["replies"] as List).length : (response["data"] as List).length} '
        'has_more=${pagination["has_more"]}');
    return Map<String, dynamic>.from(response);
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
    // Organization dashboard only. Offset/limit follow the existing list convention.
    final response = await dio.get(ApiRoute.v2OrganizationPost, queryParams: {
      'limit': 5, 'offset': (offset ?? 0) * 5,
    });
    final dynamic rows = response is List ? response : response is Map
        ? (response['posts'] ?? response['data']) : null;
    if (rows is! List || rows.any((row) => row is! Map)) {
      throw const FormatException('Unexpected organization posts V2 response');
    }
    debugPrint('[ORG_POSTS_V2] count=${rows.length} offset=${(offset ?? 0) * 5}');
    if (rows.isNotEmpty) debugPrint('[ORG_POSTS_V2] row keys=${(rows.first as Map).keys.join(",")}');
    return rows;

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
    debugPrint("[FEED] GET /users/org_posts category=$category distance=$distance filter=$filterType");
    final response = await dio.get(
      ApiRoute.getUserOrganizationPost,
      queryParams: query,
    );
    _feedResponse("/users/org_posts", response);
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

  Future<dynamic> followFeedAuthor({
    required String userId,
    required bool isFollow,
    required String authorType,
  }) async {
    if (authorType == 'blogger') {
      return followUser(userId: userId, isFollow: isFollow);
    }
    if (authorType != 'user' && authorType != 'organization') {
      throw ArgumentError('Unsupported author type');
    }
    return dio.post(
      authorType == 'user' ? ApiRoute.v2FollowUser : ApiRoute.v2FollowOrg,
      body: {
        if (authorType == 'user') 'followed_user_id': userId,
        if (authorType == 'organization') 'organization_id': userId,
        'is_follow': isFollow,
      },
    );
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

  Future<dynamic> getPostDetailsV2(String postId) async {
    debugPrint('[DETAIL] GET /users/postv2');
    return dio.get(ApiRoute.v2Post, queryParams: {'post_id': postId});
  }

  Future<bool?> getDetailUserFollow(String userId) async {
    final response = await dio.get(ApiRoute.v2ProfileHeader,
        queryParams: {'user_id': userId});
    if (response is Map && response['profile'] is List &&
        (response['profile'] as List).isNotEmpty) {
      final row = (response['profile'] as List).first;
      if (row is Map && row['is_following'] is bool) return row['is_following'] as bool;
    }
    return null;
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
