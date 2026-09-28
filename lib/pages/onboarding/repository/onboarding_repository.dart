import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/router/api_route.dart';
import 'package:around_you/utils/geo_precision.dart';

class OnboardingRepository {
  static final dio = DioUtil();
  Future<dynamic> suggestUserName({required String search}) async {
    final query = {"username": search};
    final response = await dio.get(
      ApiRoute.suggestUserName,
      queryParams: query,
    );
    return response;
  }

  Future<dynamic> assignUserRole() async {
    final response = await dio.post(ApiRoute.assignUserRole);
    return response;
  }

  Future<dynamic> assignOrganizationRole() async {
    final response = await dio.post(ApiRoute.assignOrganizationRole);
    return response;
  }

  Future<dynamic> assignBloggerRole() async {
    final response = await dio.post(ApiRoute.assignBlogsRole);
    return response;
  }

  Future<dynamic> createUserProfile({
    required String name,
    required String gender,
    required String dob,
    required String userName,
    required String fcm,
    String? profile,
  }) async {
    final body = {
      "full_name": name,
      "username": userName,
      "fcm_token": fcm,
      "dob": dob,
      "gender": gender,
      "avathar": profile,
    };
    body.removeWhere((key, value) => value?.isEmpty == true || value == null);
    final response = await dio.post(ApiRoute.createUserProfile, body: body);
    return response;
  }

  Future<dynamic> updateUserProfile({
    double? lat,
    double? long,
    List<String>? intrest,
  }) async {
    final body = {"latitude": lat.asApiCoordinate, "longitude": long.asApiCoordinate, "interests": intrest};
    body.removeWhere((key, value) => value == null || value == 'null');
    final response = await dio.patch(ApiRoute.createUserProfile, body: body);
    return response;
  }

  Future<dynamic> createCompanyProfile({
    required String name,
    required String fcmToken,
    required String handle,
    required String email,
    required String phoneNumber,
    required String bio,
    required int type,
    String? profile,
    double? latitude,
    double? longitude,
    String? placeName,
  }) async {
    final body = {
      "profile_pic": profile,
      "organization_name": name,
      "organization_fcm_token": fcmToken,
      "organization_handle": handle,
      "organization_type": type,
      "phone_number": phoneNumber,
      "email_address": email,
      "organization_bio": bio,
      "latitude": latitude.asApiCoordinate,
      "longitude": longitude.asApiCoordinate,
    };
    body.removeWhere(
      (key, value) => value == null || value == -1 || value == '',
    );
    final response = dio.post(ApiRoute.createOrganizationProfile, body: body);
    return response;
  }

  Future<dynamic> createBloggerProfile({
    required String name,
    required String fcmToken,
    required String handle,
    required String email,

    required String bio,

    String? profile,
  }) async {
    final body = {
      "profile_pic": profile,
      "blogger_name": name,
      "blogger_handle": handle,
      "fcm_token": fcmToken,
      "email_address": email,
      "blogger_bio": bio,
    };
    body.removeWhere(
      (key, value) => value == null || value == -1 || value == '',
    );
    final response = dio.post(ApiRoute.createloggerProfile, body: body);
    return response;
  }

  Future<dynamic> suggestOrgsName({required String search}) async {
    final query = {"organization_handle": search};
    final response = await dio.get(ApiRoute.suggestOrgName, queryParams: query);
    return response;
  }

  Future<dynamic> suggestblogName({required String search}) async {
    final query = {"blogger_handle": search};
    final response = await dio.get(
      ApiRoute.suggestBlogsName,
      queryParams: query,
    );
    return response;
  }

  Future<dynamic> checkOrganizationHandel({required String search}) async {
    final query = {"organization_handle": search};
    final response = await dio.get(ApiRoute.checkOrgName, queryParams: query);
    return response;
  }

  Future<dynamic> checkUserName({required String search}) async {
    final query = {"username": search};
    final response = await dio.get(ApiRoute.checkUserName, queryParams: query);
    return response;
  }

  Future<dynamic> checkBloggerHandle({required String search}) async {
    final query = {"blogger_handle": search};
    final response = await dio.get(ApiRoute.checkBlogsName, queryParams: query);
    return response;
  }

  Future<dynamic> addAdditionalInfo({
    required String websiteUrl,
    required String name,
    required String designation,
  }) async {
    final body = {
      "organization_website": websiteUrl,
      "name": name,
      "designation": designation,
    };
    final response = await dio.patch(
      ApiRoute.createOrganizationProfile,
      body: body,
    );
    return response;
  }

  Future<dynamic> checkCompanyWebsiteUrl({required String url}) async {
    final query = {"organization_website": url};
    final response = await dio.get(ApiRoute.checkUrl, queryParams: query);
    return response;
  }
}
