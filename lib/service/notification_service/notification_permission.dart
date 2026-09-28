import 'dart:developer';

import 'package:firebase_messaging/firebase_messaging.dart';

/// Asks the OS for permission to send notifications.
///
/// Deliberately NOT called during app start-up. It used to run from
/// `App.initState`, so the system dialog appeared on the very first screen —
/// before sign-in, and before the user had been told what notifications are
/// for. Google Play requires the in-app disclosure to come first and the
/// request to follow an affirmative action, so this is now invoked from the
/// permission disclosure shown after login.
///
/// Channel registration and the message listeners still run at start-up: they
/// have to exist before a message can arrive, and neither shows a prompt.
Future<void> requestNotificationPermission() async {
  try {
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    switch (settings.authorizationStatus) {
      case AuthorizationStatus.authorized:
        log('Notifications: permission granted');
      case AuthorizationStatus.provisional:
        log('Notifications: provisional permission granted');
      default:
        log('Notifications: permission declined or not determined');
    }
  } catch (e) {
    // Declining is a normal outcome and must never break the sign-in flow.
    log('Notifications: permission request failed: $e');
  }
}
