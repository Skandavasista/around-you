import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/router/api_route.dart';
import 'package:around_you/utils/geo_precision.dart';

class CreatePostRepository {
  static final dio = DioUtil();
  Future<dynamic> generatePreassignedUrl({required String extension}) async {
    final body = {"folder": "user-posts", "file_extension": '.$extension'};
    final response = await dio.post(
      ApiRoute.generatedPreassignedUrl,
      body: body,
    );
    return response;
  }

  Future<dynamic> generateOrganizationPreassignedUrl({
    required String extension,
    required String folder,
  }) async {
    final body = {"folder": folder, "file_extension": '.$extension'};
    final response = await dio.post(
      ApiRoute.orgGeneratedPreassignedUrl,
      body: body,
    );
    return response;
  }

  Future<dynamic> generateBloggerPreassignedUrl({
    required String extension,
    required String folder,
  }) async {
    final body = {"folder": folder, "file_extension": '.$extension'};
    final response = await dio.post(
      ApiRoute.blogGeneratedPreassignedUrl,
      body: body,
    );
    return response;
  }

  Future<dynamic> checkAdultContent(String publicUrl) async {
    final body = {"media_files": publicUrl};
    final response = await dio.post(ApiRoute.checkUserPost, body: body);
    return response;
  }

  Future<dynamic> checkAdultContentOrganization(String publicUrl) async {
    final body = {"media_files": publicUrl};
    final response = await dio.post(ApiRoute.checkOrgPost, body: body);
    return response;
  }

  Future<dynamic> checkAdultContentBlogger(String publicUrl) async {
    final body = {"media_files": publicUrl};
    final response = await dio.post(ApiRoute.checkBlogsPost, body: body);
    return response;
  }

  Future<dynamic> createUserRegularPost({
    required List<String> media_files,
    required String caption,
    required int visibility,
    required bool isEdit,
    String? postId,
    List<String>? aiTags,
  }) async {
    if (!isEdit && (aiTags == null || aiTags.isEmpty)) {
      return createSharePostV2(
        mediaFiles: media_files, caption: caption, visibility: visibility,
      );
    }
    final body = {
      "media_files": media_files,
      "visibility": visibility,
      "caption": caption,
      "language": "en",
      "post_id": postId,
      if (aiTags != null && aiTags.isNotEmpty) "ai_tags": aiTags,
    };
    body.removeWhere((key, value) => value == null);
    final response =
        await isEdit
            ? dio.put(ApiRoute.userRegularPost, body: body)
            : dio.post(ApiRoute.userRegularPost, body: body);
    return response;
  }

  Future<dynamic> createRentalPost({
    required List<String> mediaFiles,
    required String caption,
    required double lat,
    required double long,
    required bool isEdit,
    String? postId,
    int? state,
    List<String>? aiTags,
  }) async {
    final body = {
      "media_files": mediaFiles,
      "latitude": lat.asApiCoordinate,
      "longitude": long.asApiCoordinate,
      "caption": caption,
      "language": "en",
      "post_id": postId,
      if (isEdit) "status": state,
      if (aiTags != null && aiTags.isNotEmpty) "ai_tags": aiTags,
    };
    body.removeWhere((key, value) => value == null);
    final response =
        await isEdit
            ? dio.put(ApiRoute.rentalPost, body: body)
            : dio.post(ApiRoute.rentalPost, body: body);
    return response;
  }

  Future<dynamic> createEmergencyPost({
    required List<String> mediaFiles,
    required String caption,
    required double lat,
    required double long,
    required int emergencyType,
    required bool isEdit,
    int? state,
    String? postId,
    List<String>? aiTags,
  }) async {
    final body = {
      "media_files": mediaFiles,
      "latitude": lat.asApiCoordinate,
      "longitude": long.asApiCoordinate,
      "emergency_type": emergencyType,
      "caption": caption,
      "language": "en",
      "post_id": postId,
      if (isEdit) "status": state,
      if (aiTags != null && aiTags.isNotEmpty) "ai_tags": aiTags,
    };
    body.removeWhere((key, value) => value == null);
    final response =
        await isEdit
            ? dio.put(ApiRoute.userEmergency, body: body)
            : dio.post(ApiRoute.userEmergency, body: body);
    return response;
  }

  Future<dynamic> createLostFoundPost({
    required List<String> mediaFiles,
    required String caption,
    required double lat,
    required double long,
    required bool isEdit,
    String? postId,
    int? state,
    List<String>? aiTags,
  }) async {
    final body = {
      "media_files": mediaFiles,
      "latitude": lat.asApiCoordinate,
      "longitude": long.asApiCoordinate,
      "caption": caption,
      "language": "en",
      "post_id": postId,
      if (isEdit) "status": state,
      if (aiTags != null && aiTags.isNotEmpty) "ai_tags": aiTags,
    };
    body.removeWhere((key, value) => value == null);
    final response =
        await isEdit
            ? dio.put(ApiRoute.lostAndFound, body: body)
            : dio.post(ApiRoute.lostAndFound, body: body);
    return response;
  }

  Future<dynamic> createDropMemoryPost({
    required List<String> mediaFiles,
    required String caption,
    required double lat,
    required double long,
    required String placeName,
    required int emotionalTag,
    required bool isEdit,
    String? postId,
    List<String>? aiTags,
  }) async {
    final body = {
      "media_files": mediaFiles,
      "latitude": lat.asApiCoordinate,
      "longitude": long.asApiCoordinate,
      "place_name": placeName,
      "emotional_tag": emotionalTag,
      "caption": caption,
      "language": "en",
      "post_id": postId,
      if (aiTags != null && aiTags.isNotEmpty) "ai_tags": aiTags,
    };
    body.removeWhere((key, value) => value == null);
    final response =
        await isEdit
            ? dio.put(ApiRoute.dropMemoryPost, body: body)
            : dio.post(ApiRoute.dropMemoryPost, body: body);
    return response;
  }

  Future<dynamic> createLocalEventPost({
    required List<String> mediaFiles,
    required String caption,
    required double lat,
    required double long,
    required String placeName,
    required int emotionalTag,
    required bool isEdit,
    String? postId,
    List<String>? aiTags,
  }) async {
    final body = {
      "media_files": mediaFiles,
      "latitude": lat.asApiCoordinate,
      "longitude": long.asApiCoordinate,
      "place_name": placeName,
      "emotional_tag": emotionalTag,
      "caption": caption,
      "language": "en",
      "post_id": postId,
      if (aiTags != null && aiTags.isNotEmpty) "ai_tags": aiTags,
    };
    body.removeWhere((key, value) => value == null);
    final response =
        await isEdit
            ? dio.put(ApiRoute.localEventPost, body: body)
            : dio.post(ApiRoute.localEventPost, body: body);
    return response;
  }

  Future<dynamic> createOrganizationPost({
    required List<String> mediaFiles,
    required String caption,
    required double lat,
    required double long,
    required String startTime,
    required String closeTime,
    required bool isEdit,
    /// When false, [from_time]/[to_time] are omitted (edit caption-only, or Real Estate/PG update).
    required bool includeOfferTimelineFields,
    String? postId,
    String? propertyStatus,
    List<String>? aiTags,
  }) async {
    final body = <String, dynamic>{
      "media_files": mediaFiles,
      "latitude": lat.asApiCoordinate,
      "longitude": long.asApiCoordinate,
      "caption": caption,
      "language": "en",
      "post_id": postId,
      "property_status": propertyStatus,
      if (aiTags != null && aiTags.isNotEmpty) "ai_tags": aiTags,
    };
    body.removeWhere((key, value) => value == null || value == "");
    if (includeOfferTimelineFields) {
      body["from_time"] = startTime.isNotEmpty ? startTime : null;
      body["to_time"] = closeTime.isNotEmpty ? closeTime : null;
    }
    final response =
        await isEdit
            ? dio.put(ApiRoute.createOrganizationPost, body: body)
            : dio.post(ApiRoute.createOrganizationPost, body: body);
    return response;
  }

  Future<dynamic> createBloggerPost({
    required List<String> mediaFiles,
    required String caption,
    required double lat,
    required double long,
    required int rating,
    required String placeName,
    required int type,
    required bool isEdit,
    String? postId,
    List<String>? aiTags,
  }) async {
    final body = {
      "media_files": mediaFiles,
      "latitude": lat.asApiCoordinate,
      "longitude": long.asApiCoordinate,
      "caption": caption,
      "language": "en",
      "place_name": placeName,
      "type": type + 1,
      "ratings": rating,
      "post_id": postId,
      if (aiTags != null && aiTags.isNotEmpty) "ai_tags": aiTags,
    };
    body.removeWhere((key, value) => value == null);
    final response =
        await isEdit
            ? dio.put(ApiRoute.createBlogPost, body: body)
            : dio.post(ApiRoute.createBlogPost, body: body);
    return response;
  }

  // V2 creation methods. Legacy methods remain available for tags and edits.
  Future<dynamic> createSharePostV2({
    required List<String> mediaFiles,
    required String caption,
    required int visibility,
  }) async {
    if (visibility != 1 && visibility != 2) {
      throw ArgumentError.value(visibility, 'visibility');
    }
    return dio.post(ApiRoute.v2SharePost, body: {
      'media_files': mediaFiles,
      'caption': caption,
      'visibility': visibility,
    });
  }

  Future<dynamic> createWhatsNewV2({
    required List<String> mediaFiles,
    required String caption,
    required double lat,
    required double long,
    required bool showLocation,
  }) async {
    return dio.post(ApiRoute.v2WhatsNew, body: {
      'media_files': mediaFiles,
      'caption': caption,
      'latitude': lat.asApiCoordinate,
      'longitude': long.asApiCoordinate,
      'show_location': showLocation,
    });
  }

  Future<dynamic> createNeedHelpV2({
    required List<String> mediaFiles,
    required String caption,
    required double lat,
    required double long,
    required int postType,
    required int status,
    int? subEmergency,
    required bool showLocation,
  }) async {
    if (postType != 2 && postType != 3) {
      throw ArgumentError.value(postType, 'postType');
    }
    if (status < 1 || status > 3) {
      throw ArgumentError.value(status, 'status');
    }
    if (postType == 3 && subEmergency != null) {
      throw ArgumentError('Lost and Found cannot have subEmergency');
    }
    return dio.post(ApiRoute.v2NeedHelp, body: {
      'media_files': mediaFiles,
      'caption': caption,
      'latitude': lat.asApiCoordinate,
      'longitude': long.asApiCoordinate,
      'post_type': postType,
      'status': status,
      if (subEmergency != null) 'sub_emergency': subEmergency,
      'show_location': showLocation,
    });
  }

  Future<dynamic> createMemoryV2({
    required List<String> mediaFiles,
    required String caption,
    required double lat,
    required double long,
    int? emotionalTag,
    required bool showLocation,
  }) async {
    return dio.post(ApiRoute.v2Memory, body: {
      'media_files': mediaFiles,
      'caption': caption,
      'latitude': lat.asApiCoordinate,
      'longitude': long.asApiCoordinate,
      if (emotionalTag != null) 'emotional_tag': emotionalTag,
      'show_location': showLocation,
    });
  }

  Future<dynamic> createOrganizationPostV2({
    required List<String> mediaFiles,
    required String caption,
    double? lat,
    double? long,
    String? startTime,
    String? closeTime,
    String? propertyStatus,
    required bool showLocation,
  }) async {
    if ((lat == null) != (long == null)) {
      throw ArgumentError('Both coordinates must be provided together');
    }
    final from = (startTime?.isNotEmpty ?? false) ? startTime : null;
    final to = (closeTime?.isNotEmpty ?? false) ? closeTime : null;
    if ((from == null) != (to == null)) {
      throw ArgumentError('Both offer dates must be provided together');
    }
    return dio.post(ApiRoute.v2OrganizationPost, body: {
      'media_files': mediaFiles,
      'caption': caption,
      if (lat != null) 'latitude': lat.asApiCoordinate,
      if (long != null) 'longitude': long.asApiCoordinate,
      'from_time': from,
      'to_time': to,
      if (propertyStatus != null && propertyStatus.isNotEmpty)
        'property_status': propertyStatus,
      'show_location': showLocation,
    });
  }
}
