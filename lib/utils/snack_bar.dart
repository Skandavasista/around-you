import 'package:around_you/router/app_routes.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';

abstract class AppSnackBar {
  AppSnackBar._();

  static void show({
    BuildContext? context,
    Widget? content,
    String? text,
    Duration? duration,
    Color? color,
    EdgeInsets? margin,
    bool showAtTop = false, // 👈 new flag
  }) {
    appSnackBarMWidget(
      context: context ?? navigatorKey.currentState!.context,
      duration: duration,
      color: color,
      margin: margin,
      content:
          content ??
          Text(
            text ?? 'Oops! Message is not clear.',
            style: CustomTextStyle.body2M(),
          ),
      showAtTop: showAtTop,
    );
  }

  static void close({BuildContext? context}) {
    ScaffoldMessenger.of(
      context ?? navigatorKey.currentState!.context,
    ).hideCurrentSnackBar();
  }

  static void appSnackBarMWidget({
    required BuildContext context,
    required Widget content,
    Color? color,
    Duration? duration,
    EdgeInsets? margin,
    bool showAtTop = false,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: content,
        elevation: 5,
        backgroundColor: color,
        duration: duration ?? const Duration(seconds: 3),
        behavior:
            showAtTop ? SnackBarBehavior.floating : SnackBarBehavior.fixed,
        margin:
            showAtTop
                ? (margin ??
                    EdgeInsets.only(
                      top: MediaQuery.of(context).padding.top + 16,
                    ))
                : margin,
      ),
    );
  }
}
