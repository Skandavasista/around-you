import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/router/api_route.dart';

class UserRepository {
  static final _dioUtils = DioUtil();
  static Future<dynamic> getUserProfile() async {
    // final response = await _dioUtils.get(ApiRoute.userProfile);

    // return response;
  }

  // Future<String> getMinAppVersion() async {
  //   final response = await _dioUtils.get(ApiRoute.appVersion);
  //   return response["data"];
  // }
}
