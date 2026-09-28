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
}
