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
Future<void> _firebaseMessagingBackgroundHandler(
  RemoteMessage message,
) async {
  log(
    "Handling a background message: ${message.messageId}",
  );
}

Future<void> main() async {
  runZonedGuarded<Future<void>>(
    () async {
      try {
        // ============================================
        // STARTUP 1: Initialize Flutter
        // ============================================

        WidgetsFlutterBinding.ensureInitialized();

        debugPrint("STARTUP 1: Flutter initialized");

        // ============================================
        // STARTUP 2: Visibility Detector
        // ============================================

        VisibilityDetectorController.instance.updateInterval =
            const Duration(milliseconds: 100);

        debugPrint("STARTUP 2: Visibility detector configured");

        // ============================================
        // STARTUP 3: Initialize Firebase
        // ============================================

        debugPrint("STARTUP 3: Initializing Firebase...");

        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );

        debugPrint("STARTUP 4: Firebase initialized successfully");

        debugPrint(
          "Firebase Project ID: ${Firebase.app().options.projectId}",
        );

        // ============================================
        // STARTUP 5: Load Environment Variables
        // ============================================

        final String envFile =
            kReleaseMode ? ".env.prod" : ".env.dev";

        debugPrint("STARTUP 5: Loading environment: $envFile");

        await dotenv.load(fileName: envFile);

        debugPrint("STARTUP 6: Environment loaded successfully");

        final bool mapsKeyConfigured =
            (dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '').isNotEmpty;

        debugPrint(
          "Google Maps API key configured: $mapsKeyConfigured",
        );

        // ============================================
        // STARTUP 7: Localization
        // ============================================

        debugPrint("STARTUP 7: Initializing localization...");

        await EasyLocalization.ensureInitialized();

        debugPrint("STARTUP 8: Localization initialized");

        // ============================================
        // STARTUP 9: Dependency Injection
        // ============================================

        debugPrint("STARTUP 9: Setting up dependencies...");

        setupLocator();

        debugPrint("STARTUP 10: Dependencies configured");

        // ============================================
        // STARTUP 11: Initialize Hive
        // ============================================

        debugPrint("STARTUP 11: Initializing Hive...");

        final HiveBoxService hive = locator<HiveBoxService>();

        await hive.init();

        debugPrint("STARTUP 12: Hive initialized successfully");

        // ============================================
        // Device Orientation
        // ============================================

        debugPrint("STARTUP 13: Setting device orientation...");

        await SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
        ]);

        debugPrint("STARTUP 14: Device orientation configured");

        // ============================================
        // Firebase Messaging
        // ============================================

        debugPrint("STARTUP 15: Configuring Firebase Messaging...");

        FirebaseMessaging.onBackgroundMessage(
          _firebaseMessagingBackgroundHandler,
        );

        debugPrint("STARTUP 16: Firebase Messaging configured");

        // ============================================
        // Bloc Observer
        // ============================================

        Bloc.observer = const Observer();

        debugPrint("STARTUP 17: Bloc observer configured");

        // ============================================
        // Load Saved Theme
        // ============================================

        debugPrint("STARTUP 18: Loading saved theme...");

        final savedThemeMode = await AdaptiveTheme.getThemeMode();

        debugPrint("STARTUP 19: Saved theme loaded");

        // ============================================
        // Launch Application
        // ============================================

        debugPrint("STARTUP 20: Calling runApp...");

        runApp(
          EasyLocalization(
            supportedLocales: supportedLocales,
            path: 'assets/translations',
            fallbackLocale: LocaleType.english,
            child: RootBlocInjection(
              child: App(
                savedThemeMode: savedThemeMode,
              ),
            ),
          ),
        );

        debugPrint("STARTUP 21: runApp called successfully");
      } catch (e, stackTrace) {
        debugPrint("======================================");
        debugPrint("APPLICATION STARTUP ERROR");
        debugPrint("Error: $e");
        debugPrintStack(stackTrace: stackTrace);
        debugPrint("======================================");

        log(
          "Application startup error",
          error: e,
          stackTrace: stackTrace,
        );
      }
    },
    (error, stackTrace) {
      debugPrint("======================================");
      debugPrint("UNHANDLED APPLICATION ERROR");
      debugPrint("Error: $error");
      debugPrintStack(stackTrace: stackTrace);
      debugPrint("======================================");

      log(
        "Unhandled application error",
        error: error,
        stackTrace: stackTrace,
      );
    },
  );
}