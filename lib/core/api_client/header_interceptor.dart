// import 'dart:developer';
// import 'package:around_you/constants/constants.dart';
// import 'package:around_you/core/user_notifier/user_cubit.dart';
// import 'package:around_you/router/app_routes.dart';
// import 'package:around_you/utils/storage_utils.dart';
// import 'package:dio/dio.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';

// ///1. Create default header
// ///2. Add token if exists
// ///3. Add other header params if passed
// ///4. Refresh the token if [_authErrorCode]
// class AuthInterceptor extends QueuedInterceptor {
//   /// Dio instance to fetch refresh token.
//   /// Main dio instance will be blocked by [AuthInterceptor].
//   /// That's why creating a new dio instance
//   final Dio _alternateDio = Dio(
//       BaseOptions(
//         // baseUrl: Const.apiUrl,
//       ),
//     )
//     ..interceptors.add(
//       LogInterceptor(
//         responseBody: true,
//         logPrint: (Object object) {
//           log("$object");
//         },
//       ),
//     );

//   static const int _authErrorCode = 401;

//   @override
//   void onRequest(
//     RequestOptions options,
//     RequestInterceptorHandler handler,
//   ) async {
//     try {
//       if (await _hasRequestTokenExpired()) {
//         options = options.copyWith(
//           headers: await _createHeader(options.headers),
//         );
//         handler.next(options);
//       } else {
//         _sendAuthError(handler, options);
//       }
//     } catch (_) {
//       _sendAuthError(handler, options);
//     }
//   }

//   @override
//   void onError(DioError err, ErrorInterceptorHandler handler) async {
//     if (err.response?.statusCode != _authErrorCode) {
//       return super.onError(err, handler);
//     }
//     try {
//       // In case of [_authErrorCode] trying to get new token.
//       // Retrying the existing request.
//       final requestOptions = err.requestOptions.copyWith(
//         headers: await _createHeader(err.requestOptions.headers),
//       );
//       // Sending back the response with new auth token
//       final Response response = await _alternateDio.fetch(requestOptions);
//       handler.resolve(response);
//     } catch (_) {}
//     super.onError(err, handler);
//   }

//   Future<Map<String, dynamic>> _createHeader(
//     Map<String, dynamic>? headers,
//   ) async {
//     //Create default header

//     Map<String, dynamic> tempHeader = {
//       'accept': 'application/json',
//       'Content-Type': 'application/json',
//     };

//     if (headers != null) {
//       tempHeader.addAll(headers);
//     }
//     final accessToken = await SecureStorage.instance.read(
//       AppStrings.accessToken,
//     );

//     final token = accessToken?.isNotEmpty == true ? accessToken : null;

//     //Add token if exists
//     if (token != null) {
//       tempHeader['authorization'] = 'Bearer $token';
//     } else {
//       tempHeader.remove('authorization');
//     }

//     return tempHeader;
//   }

//   ///Checks validity of refresh token and access token
//   ///Also updates the access token if it is expired.
//   ///<br>
//   ///Returns false if refreshToken is expired
//   ///Returns true if all tokens are valid.
//   ///Returns true if both tokens are null because on this case no auth is required.
//   ///Returns true if token is refreshed
//   Future<bool> _hasRequestTokenExpired() async {
//     const refreshToken = null;

//     final token =
//         navigatorKey.currentState!.context.read<UserCubit>().state.accessToken;

//     final accessToken = token.isNotEmpty ? token : null;
//     if (refreshToken == null && accessToken == null) {
//       return true;
//     }
//     if (refreshToken == null || accessToken == null) {
//       return true;
//     }
//     return false;
//   }

//   /// All tokens have expired. Throwing [DioError] with
//   /// status code [_authErrorCode] so that the app logs out.
//   void _sendAuthError(
//     RequestInterceptorHandler handler,
//     RequestOptions options,
//   ) {
//     handler.reject(
//       DioError(
//         requestOptions: options,
//         response: Response(requestOptions: options, statusCode: _authErrorCode),
//       ),
//     );
//   }
// }

import 'dart:developer';
import 'package:around_you/constants/constants.dart';
import 'package:around_you/utils/storage_utils.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthInterceptor extends QueuedInterceptor {
  final Dio _alternateDio =
      Dio()
        ..interceptors.add(
          LogInterceptor(
            responseBody: true,
            requestBody: true,
            logPrint: (object) => log("$object"),
          ),
        );

  static const int _authErrorCode = 401;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final updatedHeaders = await _createHeader(options.headers);
      options = options.copyWith(headers: updatedHeaders);
      handler.next(options);
    } catch (e) {
      _sendAuthError(handler, options);
    }
  }

  @override
  void onError(DioError err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode != _authErrorCode) {
      return super.onError(err, handler);
    }

    try {
      // 🔥 Force refresh Firebase ID token. Bounded for the same reason as
      // _createHeader: an unbounded refresh here leaves the retry hanging.
      final newToken = await FirebaseAuth.instance.currentUser
          ?.getIdToken(true)
          .timeout(const Duration(seconds: 8), onTimeout: () => null);

      if (newToken != null) {
        await SecureStorage.instance.write(AppStrings.accessToken, newToken);
      }

      // Retry with new token
      final RequestOptions newOptions = err.requestOptions.copyWith(
        headers: await _createHeader(err.requestOptions.headers),
      );

      final response = await _alternateDio.fetch(newOptions);
      return handler.resolve(response);
    } catch (e) {
      return super.onError(err, handler);
    }
  }

  // ---------------- CREATE HEADER ---------------- //

  Future<Map<String, dynamic>> _createHeader(
    Map<String, dynamic>? headers,
  ) async {
    final firebaseUser = FirebaseAuth.instance.currentUser;

    // 🔥 Always request a fresh Firebase token.
    //
    // Bounded: this is a network round trip that runs before EVERY request and
    // sits outside Dio's own timeouts, so when it stalls the request never
    // leaves - the app just appears frozen. On timeout or failure we fall back
    // to the stored token, which is normally still valid, rather than sending
    // the request with no Authorization header at all (that would 401 and be
    // retried, refreshing again).
    String? token;
    if (firebaseUser != null) {
      try {
        token = await firebaseUser
            .getIdToken(true)
            .timeout(const Duration(seconds: 8), onTimeout: () => null);
      } catch (_) {
        token = null;
      }
    }

    if (token != null) {
      await SecureStorage.instance.write(AppStrings.accessToken, token);
    } else {
      token = await SecureStorage.instance.read(AppStrings.accessToken);
    }

    final updatedHeader = {
      'accept': 'application/json',
      'Content-Type': 'application/json',
      if (headers != null) ...headers,
      if (token != null) 'Authorization': 'Bearer $token',
    };

    return updatedHeader;
  }

  // ---------------- SEND AUTH ERROR ---------------- //

  void _sendAuthError(
    RequestInterceptorHandler handler,
    RequestOptions options,
  ) {
    handler.reject(
      DioError(
        requestOptions: options,
        response: Response(requestOptions: options, statusCode: _authErrorCode),
      ),
    );
  }
}
