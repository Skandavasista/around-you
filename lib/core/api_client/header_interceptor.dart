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

      if (newToken == null) return super.onError(err, handler);
      await SecureStorage.instance.write(AppStrings.accessToken, newToken);

      // Retry with new token
      final RequestOptions newOptions = err.requestOptions.copyWith(
        headers: {
          ...err.requestOptions.headers,
          'Authorization': 'Bearer $newToken',
        },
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

    // Firebase reuses its valid cached ID token and refreshes it when needed.
    // Force refresh only when the server rejects authentication (401).
    String? token;
    if (firebaseUser != null) {
      try {
        token = await firebaseUser
            .getIdToken(false)
            .timeout(const Duration(seconds: 8), onTimeout: () => null);
      } catch (_) {
        token = null;
      }
    }

    if (token != null) {
      if (await SecureStorage.instance.read(AppStrings.accessToken) != token) {
        await SecureStorage.instance.write(AppStrings.accessToken, token);
      }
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
