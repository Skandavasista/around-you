// import 'package:ezy_ops_fe/core/user_notifier/repository/user_repo.dart';
import 'package:flutter/material.dart';
import 'package:rename/platform_file_editors/abs_platform_file_editor.dart';
import 'package:upgrader/upgrader.dart';

class UpgraderUtil {
  UpgraderUtil._();

  static UpgraderUtil? _instance;

  static UpgraderUtil get instance {
    _instance ??= UpgraderUtil._();

    return _instance!;
  }

  static String? minAppVersion;

  static Future init() async {
    try {
      // final response = await UserRepository().getMinAppVersion();
      // minAppVersion = response;
    } catch (e) {
      minAppVersion = null;
      logger.e(e);
    }
  }

  static upgradeWrapper({required Widget child}) {
    return UpgradeAlert(
      barrierDismissible: false,
      showLater: false,
      showIgnore: false,
      showReleaseNotes: false,
      shouldPopScope: () {
        return false;
      },
      upgrader: Upgrader(
        durationUntilAlertAgain: Duration(seconds: 0),
        messages: CustomUpgraderMessages(),
        debugLogging: true,
        minAppVersion: minAppVersion ?? '1.0.0',
      ),
      child: child,
    );
  }
}

class CustomUpgraderMessages extends UpgraderMessages {
  @override
  String message(UpgraderMessage messageKey) {
    if (messageKey == UpgraderMessage.body) {
      return "A new version of {{appName}} is available!\nVersion {{currentAppStoreVersion}} is available";
    }
    // Messages that are not provided above can still use the default values.
    return super.message(messageKey) ?? '';
  }
}
