import 'dart:math';
import 'package:adaptive_theme/adaptive_theme.dart';
import 'package:around_you/core/api_client/api_exception.dart';
import 'package:around_you/shared/extensions/date_extensions.dart';
import 'package:around_you/shared/widgets/textfield/custom_text_field_with_label.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

extension FieldStateExtensions on FieldState {
  String get text {
    if (this is FieldState<TextEditingController>) {
      return (value as TextEditingController).text;
    }
    throw UnimplementedError();
  }
}

extension ObjectExtentions on Object? {
  String? get getErrorMessage {
    if (this is ApiException) {
      return (this as ApiException).errorMessage;
    }
    return null;
  }

  Color get toColor {
    return Color(int.tryParse(this?.toString() ?? '000000000') ?? 000000000);
  }
}

extension DateTimeExtensions on DateTime? {
  String get toDDMMMYYYY {
    if (this != null) {
      return DateFormat('dd MMM, yyyy').format(this!);
    }
    return '';
  }

  String get toMMMDDYYYY {
    if (this != null) {
      return DateFormat('MMM dd, yyyy').format(this!);
    }
    return '';
  }

  String get toMMMDDYYYYHHMM {
    if (this != null) {
      return DateFormat('MMM dd, yyyy | h:mm a').format(this!);
    }
    return '';
  }

  String get toDaysLeftFromNow {
    DateTime from = DateTime.now();
    if (this != null && this!.isAfter(from)) {
      DateTime to = this!;
      from = DateTime(from.year, from.month, from.day);
      to = DateTime(to.year, to.month, to.day);
      return (to.difference(from).inHours / 24).round().toCommaFormat ?? '0';
    }
    return '0';
  }
}

extension DurationExtensions on Duration? {
  String? get toHourAndMin {
    if (this != null) {
      return '${this!.inHours} h ';
    }
    return null;
  }
}

extension StringToDoubleExtension on String? {
  String get toRoundedDoubleString {
    if (this != null) {
      double? value = double.tryParse(this!);
      if (value == null) return this!;
      double roundedValue = value.truncateToDecimalPlaces(2);
      return roundedValue.toString();
    }
    return '';
  }
}

extension TruncateDoubles on double {
  double truncateToDecimalPlaces(int fractionalDigits) =>
      (this * pow(10, fractionalDigits)).truncate() / pow(10, fractionalDigits);
}

extension StringExtensions on String? {
  String get capitalize {
    if (this != null) {
      return this!.isEmpty
          ? this!
          : '${this![0].toUpperCase()}${this!.substring(1)}';
    }
    return '';
  }
}

extension DateParsing on String {
  /// Convert iOS datetime string -> `dd MMM yyyy`
  String toDDMMMYYYY() {
    try {
      final parsedDate = DateTime.parse(this).toLocal();
      return DateFormat("dd MMM yyyy").format(parsedDate);
    } catch (e) {
      return this; // return original string if parsing fails
    }
  }
}

extension DateTimeMonthName on DateTime {
  String get monthName {
    const monthNames = [
      "Jan",
      "Feb",
      "Mar",
      "Apr",
      "May",
      "June",
      "July",
      "Aug",
      "Sep",
      "Oct",
      "Nov",
      "Dec",
    ];
    return monthNames[month - 1];
  }
}

extension WeekRange on DateTime {
  String get lastToNextSundayRange {
    const monthNames = [
      "Jan",
      "Feb",
      "Mar",
      "Apr",
      "May",
      "Jun",
      "Jul",
      "Aug",
      "Sep",
      "Oct",
      "Nov",
      "Dec",
    ];

    DateTime lastSunday = subtract(Duration(days: weekday % 7));

    DateTime nextSunday = add(Duration(days: 7 - (weekday % 7)));

    String start = "${lastSunday.day} ${monthNames[lastSunday.month - 1]}";
    String end = "${nextSunday.day} ${monthNames[nextSunday.month - 1]}";

    return "$start - $end";
  }
}

extension NameFormatter on String {
  String get formattedName {
    if (isEmpty) return this;

    // Find the index of the first uppercase character (after the first char)
    int index = -1;
    for (int i = 1; i < length; i++) {
      if (this[i] == this[i].toUpperCase()) {
        index = i;
        break;
      }
    }

    if (index == -1) return this; // no uppercase found → return as is

    return '${substring(0, index)}\n${substring(index)}';
  }
}

extension ThemeModeExtension on BuildContext {
  bool get isDarkMode {
    // 1. First get system brightness safely
    final systemDark =
        MediaQuery.of(this).platformBrightness == Brightness.dark;

    // 2. Try reading AdaptiveTheme
    final theme = AdaptiveTheme.of(this);

    // 3. If AdaptiveTheme not built yet → fallback to system
    if (theme == null) return systemDark;

    // 4. Handle all theme modes correctly
    switch (theme.mode) {
      case AdaptiveThemeMode.dark:
        return true;

      case AdaptiveThemeMode.light:
        return false;

      case AdaptiveThemeMode.system:
        return systemDark;
    }
  }
}
