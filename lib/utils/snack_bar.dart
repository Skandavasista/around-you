import 'package:around_you/router/app_routes.dart';
import 'package:flutter/material.dart';

enum AppSnackBarKind { success, error, warning, info }

abstract class AppSnackBar {
  AppSnackBar._();

  // Also styles SnackBars created directly by older screens.
  static SnackBarThemeData theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return SnackBarThemeData(
      backgroundColor: dark ? const Color(0xFF202421) : const Color(0xFFF4F7F4),
      contentTextStyle: TextStyle(
        color: dark ? const Color(0xFFF1F5F1) : const Color(0xFF18251B),
        fontSize: 14, fontWeight: FontWeight.w500,
      ),
      behavior: SnackBarBehavior.floating,
      insetPadding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: dark ? const Color(0xFF414D42) : const Color(0xFFCCD9CC)),
      ),
      elevation: 6,
      showCloseIcon: true,
      closeIconColor: dark ? Colors.white70 : Colors.black54,
      actionTextColor: dark ? const Color(0xFF83DD7D) : const Color(0xFF236B26),
    );
  }

  static AppSnackBarKind _kind(String? message) {
    final text = (message ?? '').toLowerCase();
    if (RegExp(r'\b(unable|failed|failure|error|denied|invalid|rejected|unsuccessful)\b|could not|couldn.t|try again|went wrong|not successful').hasMatch(text)) {
      return AppSnackBarKind.error;
    }
    if (RegExp(r'please (select|enter|wait|enable|turn on|provide)|\b(required|warning|missing)\b').hasMatch(text)) {
      return AppSnackBarKind.warning;
    }
    if (RegExp(r'\bsuccessfully\b|\bsuccess\b|^report submitted\.?$').hasMatch(text)) {
      return AppSnackBarKind.success;
    }
    return AppSnackBarKind.info;
  }

  static void show({
    BuildContext? context,
    Widget? content,
    String? text,
    Duration? duration,
    Color? color,
    EdgeInsets? margin,
    bool showAtTop = false,
    AppSnackBarKind? kind,
  }) {
    final ctx = context ?? navigatorKey.currentState?.context;
    if (ctx == null || !ctx.mounted) return;
    appSnackBarMWidget(
      context: ctx, duration: duration, color: color, margin: margin,
      content: content ?? Text(text ?? 'Oops! Message is not clear.'),
      showAtTop: showAtTop,
      kind: kind ?? _kind(text ?? (content is Text ? content.data : null)),
    );
  }

  static void close({BuildContext? context}) {
    final ctx = context ?? navigatorKey.currentState?.context;
    if (ctx == null || !ctx.mounted) return;
    ScaffoldMessenger.maybeOf(ctx)?.hideCurrentSnackBar();
  }

  static void appSnackBarMWidget({
    required BuildContext context,
    required Widget content,
    Color? color,
    Duration? duration,
    EdgeInsets? margin,
    bool showAtTop = false,
    AppSnackBarKind? kind,
  }) {
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final type = kind ?? _kind(content is Text ? content.data : null);
    final (background, border, accent, icon) = switch (type) {
      AppSnackBarKind.success => dark
          ? (const Color(0xFF112219), const Color(0xFF285C35), const Color(0xFF56D364), Icons.check_circle_outline)
          : (const Color(0xFFEDF8EE), const Color(0xFFB9DDBE), const Color(0xFF237A32), Icons.check_circle_outline),
      AppSnackBarKind.error => dark
          ? (const Color(0xFF281719), const Color(0xFF653234), const Color(0xFFFF6464), Icons.error_outline)
          : (const Color(0xFFFFF0F0), const Color(0xFFE7BDBD), const Color(0xFFB3261E), Icons.error_outline),
      AppSnackBarKind.warning => dark
          ? (const Color(0xFF282315), const Color(0xFF5F5029), const Color(0xFFF5BF42), Icons.warning_amber_rounded)
          : (const Color(0xFFFFF8E7), const Color(0xFFE4D2A3), const Color(0xFF855C00), Icons.warning_amber_rounded),
      AppSnackBarKind.info => dark
          ? (const Color(0xFF202421), const Color(0xFF414D42), const Color(0xFF83DD7D), Icons.info_outline)
          : (const Color(0xFFF4F7F4), const Color(0xFFCCD9CC), const Color(0xFF236B26), Icons.info_outline),
    };
    final foreground = dark ? const Color(0xFFF4F4F4) : const Color(0xFF202420);
    // Keep the old helper's margin override and bottom SnackBar placement.
    // showAtTop historically selected floating behavior, not an actual top overlay.
    messenger.clearSnackBars();
    messenger.removeCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      margin: margin ?? (showAtTop
          ? EdgeInsets.only(top: MediaQuery.of(context).padding.top + 16)
          : const EdgeInsets.fromLTRB(16, 8, 16, 12)),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      elevation: 6,
      backgroundColor: background,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: border)),
      duration: duration ?? const Duration(seconds: 3),
      showCloseIcon: true,
      closeIconColor: foreground.withOpacity(.65),
      content: Row(children: [
        Container(
          width: 36, height: 36,
          decoration: BoxDecoration(color: (color ?? accent).withOpacity(.15), shape: BoxShape.circle),
          child: Icon(icon, color: accent, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(child: content is Text && content.data != null
            ? Text(content.data!, style: TextStyle(color: foreground, fontSize: 14, fontWeight: FontWeight.w500, height: 1.35))
            : DefaultTextStyle.merge(style: TextStyle(color: foreground, fontSize: 14, fontWeight: FontWeight.w500), child: content)),
      ]),
    ));
  }
}
