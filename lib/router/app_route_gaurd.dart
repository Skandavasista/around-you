import 'package:around_you/models/user_model.dart';
import 'package:around_you/service/hive/hive.dart';
import 'package:around_you/utils/dependency_injection/di.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppRouteGuard {
  final HiveBoxService _hive = locator<HiveBoxService>();

  /// Auth guard logic for redirections
  checkAuth(BuildContext context, GoRouterState state) {
    User? user = _hive.get(_hive.userBox, 'user');
    if (user != null && user.accessToken != null) {
      return null;
    } else {
      return '/signin';
    }
  }
}
