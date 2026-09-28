import 'dart:async';
import 'dart:developer';

import 'package:adaptive_theme/adaptive_theme.dart';
import 'package:around_you/app/app.dart';
import 'package:around_you/constants/constants.dart';
import 'package:around_you/firebase_options.dart';
import 'package:around_you/models/locale.dart';
import 'package:around_you/service/hive/hive.dart';
import 'package:around_you/utils/bloc_observer/observer.dart';
import 'package:around_you/utils/dependency_injection/blocs/root_bloc_injection.dart';
import 'package:around_you/utils/dependency_injection/di.dart'
    show locator, setupLocator;
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:visibility_detector/visibility_detector.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // If you're going to use other Firebase services in the background, such as Firestore,
  // make sure you call `initializeApp` before using other Firebase services.
  // await Firebase.initializeApp();

  log("Handling a background message: ${message.messageId}");
}

Future<void> main() async {
  runZonedGuarded<Future<void>>(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      // Report visibility more frequently so feed video autoplay reacts
      // promptly to scrolling (the playback manager debounces internally to
      // stay smooth).
      VisibilityDetectorController.instance.updateInterval =
          const Duration(milliseconds: 100);
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      if (kReleaseMode) {
        await dotenv.load(fileName: ".env.prod");
      } else {
        await dotenv.load(fileName: ".env.dev");
      }

      await EasyLocalization.ensureInitialized();
      setupLocator();
      final HiveBoxService hive = locator<HiveBoxService>();
      await hive.init();

      // To turn off landscape mode
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
      ]);

      // SystemChrome.setSystemUIOverlayStyle(
      //   const SystemUiOverlayStyle(
      //     statusBarColor: Colors.transparent,
      //     statusBarIconBrightness: Brightness.dark, // transparent status bar
      //   ),
      // );
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );

      Bloc.observer = const Observer();
      final savedThemeMode = await AdaptiveTheme.getThemeMode();
      print(Firebase.app().options.projectId);
      print(Firebase.app().options.apiKey);
      runApp(
        EasyLocalization(
          supportedLocales: supportedLocales,
          path: 'assets/translations',
          fallbackLocale: LocaleType.english,
          child: RootBlocInjection(child: App(savedThemeMode: savedThemeMode)),
        ),
      );
    },
    (e, stack) {
      log(e.toString());
    },
  );
}
