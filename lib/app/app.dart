// import 'dart:developer';

// import 'package:awesome_notifications/awesome_notifications.dart';
import 'dart:developer';

import 'package:adaptive_theme/adaptive_theme.dart';
import 'package:around_you/app/domain/app_cubit.dart';
import 'package:around_you/app/domain/app_state.dart';
import 'package:around_you/app/force_update_gate.dart';
import 'package:around_you/models/locale.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/router/app_routes.dart' show AppRoutes, navigatorKey;

import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/utils/snack_bar.dart';
import 'package:around_you/utils/dependency_injection/blocs/root_bloc_injection.dart';
import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../responsive/app_screen_util.dart';

class App extends StatefulWidget {
  final AdaptiveThemeMode? savedThemeMode;
  const App({super.key, this.savedThemeMode});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  FirebaseMessaging messaging = FirebaseMessaging.instance;

  // function forces flutter to rebuild material app when app language changes
  void rebuildAllChildren(BuildContext context) {
    void rebuild(Element el) {
      el.markNeedsBuild();
      el.visitChildren(rebuild);
    }

    (context as Element).visitChildren(rebuild);
  }

  @override
  void initState() {
    super.initState();
    initFirebaseMessaging();
    setupInteractedMessage();
    if (widget.savedThemeMode == null) {
      context.read<AppCubit>().setTheme(AdaptiveThemeMode.system);
    }
  }

  Future<void> setupInteractedMessage() async {
    // Get any messages which caused the application to open from
    // a terminated state.
    RemoteMessage? initialMessage =
        await FirebaseMessaging.instance.getInitialMessage();

    if (initialMessage != null) {
      _handleMessage(initialMessage);
    }

    // Also handle any interaction when the app is in the background via a
    // Stream listener
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessage);
  }

  void _handleMessage(RemoteMessage message) {}

  /// Sets messaging up WITHOUT asking for permission.
  ///
  /// This used to call FirebaseMessaging.requestPermission() here, which put
  /// the system notification dialog on the very first screen at launch —
  /// before sign-in and before any explanation. The request now happens from
  /// the permission disclosure shown after login
  /// (see requestNotificationPermission).
  ///
  /// Everything below is silent setup and has to stay at start-up: the
  /// notification channel and the foreground listener must exist before a
  /// message can arrive.
  void initFirebaseMessaging() async {
    // For apple platforms, ensure the APNS token is available before making any FCM plugin API calls
    final apnsToken = await FirebaseMessaging.instance.getAPNSToken();
    if (apnsToken != null) {
      // APNS token is available, make FCM plugin API requests...
    }

    await AwesomeNotifications().initialize(null, <NotificationChannel>[
      NotificationChannel(
        channelKey: 'notifications',
        channelName: 'Notifications',
        channelDescription: 'Firebase Notifications',
        importance: NotificationImportance.High,
        playSound: true,
        enableVibration: true,
        enableLights: true,
      ),
    ]);

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      log('Got a message whilst in the foreground!');
      log('Message data: ${message.data}');

      final RemoteNotification? notification = message.notification;
      final AndroidNotification? android = message.notification?.android;
      final AppleNotification? appleNotification = message.notification?.apple;

      if (message.notification != null) {
        log('Message also contained a notification: ${message.notification}');
      }

      if (notification != null &&
          (android != null || appleNotification != null)) {
        AwesomeNotifications().createNotification(
          content: NotificationContent(
            id: 20,
            channelKey: 'notifications',
            title: message.notification?.title ?? '',
            body: message.notification?.body ?? '',
          ),
        );
      }

      // Push arrived while the app is in the foreground: pull the in-app list
      // so the notification screen / badge reflects the new item immediately,
      // instead of staying stale until a cold restart.
      _refreshInAppNotifications();
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      final RemoteNotification? notification = message.notification;
      final AndroidNotification? android = message.notification?.android;

      if (notification != null && android != null) {
        AwesomeNotifications().createNotification(
          content: NotificationContent(
            id: int.parse(message.senderId ?? '1234567'),
            channelKey: 'notifications',
            title: message.notification?.title,
            body: message.notification?.body,
          ),
        );
      }
      _refreshInAppNotifications();
    });
  }

  /// Best-effort refresh of the in-app notification list.
  /// Safe to call early in the app lifecycle: silently no-ops if the
  /// HomeCubit isn't reachable yet (e.g., during splash / pre-login).
  void _refreshInAppNotifications() {
    final ctx = navigatorKey.currentContext;
    if (ctx == null) return;
    try {
      final hc = ctx.read<HomeCubit>();
      hc.loadNotifications();
      if (hc.state.isTraveledMode) {
        hc.getTravelNotification();
      }
    } catch (_) {
      // HomeCubit not provided in the current subtree yet; ignore.
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(360, 800),
      minTextAdapt: true,
      builder: (BuildContext context, Widget? child) {
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            return OrientationBuilder(
              builder: (BuildContext context, Orientation orientation) {
                AppScreenUtil().init(constraints, orientation);
                context.setLocale(context.locale);
                return RootBlocInjection(
                  child: BlocConsumer<AppCubit, AppState>(
                    listener: (context, state) {
                      context.setLocale(state.locale ?? LocaleType.english);
                      // rebuildAllChildren(context);
                    },
                    builder: (context, state) {
                      return AdaptiveTheme(
                        light: ThemeData(
                          scaffoldBackgroundColor: AppColors.neutral09,
                          brightness: Brightness.light,
                          snackBarTheme: AppSnackBar.theme(Brightness.light),
                          useMaterial3: true,
                        ),
                        dark: ThemeData(
                          scaffoldBackgroundColor: AppColors.neutral01,
                          brightness: Brightness.dark,
                          snackBarTheme: AppSnackBar.theme(Brightness.dark),
                          useMaterial3: true,
                        ),
                        initial: widget.savedThemeMode ?? state.themeMode,

                        builder: (theme, darkTheme) {
                          return MaterialApp.router(
                            builder: (context, child) {
                              // Default for routes without a system-bar-aware AppBar.
                              // Standard AppBars may override this for their own background.
                              final isDark = Theme.of(context).brightness == Brightness.dark;
                              return AnnotatedRegion<SystemUiOverlayStyle>(
                                value: SystemUiOverlayStyle(
                                  statusBarColor: Colors.transparent,
                                  statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
                                  statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
                                  systemNavigationBarColor: isDark ? Colors.black : Colors.white,
                                  systemNavigationBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
                                ),
                                child: ForceUpdateGate(
                                  child: child ?? const SizedBox.shrink(),
                                ),
                              );
                            },
                            title: 'Around you',
                            color: AppColors.neutral09,
                            debugShowCheckedModeBanner: false,
                            localizationsDelegates:
                                context.localizationDelegates,
                            supportedLocales: context.supportedLocales,
                            locale: context.locale,
                            routerConfig: AppRoutes.appRouter,
                            theme: theme,
                            darkTheme: darkTheme,
                          );
                        },
                      );
                    },
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}
