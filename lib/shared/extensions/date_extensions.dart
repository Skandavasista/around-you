import 'dart:developer';

import 'package:around_you/core/api_client/api_exception.dart';
import 'package:around_you/router/api_route.dart';
import 'package:easy_localization/easy_localization.dart';

extension ObjectExtentions on Object? {
  String? get getErrorMessage {
    if (this is ApiException) {
      return (this as ApiException).errorMessage;
    }
    return null;
  }

  int? get getStatusCode {
    if (this is ApiException) {
      return (this as ApiException).statusCode;
    }
    return null;
  }
}

extension DateExtensions on DateTime? {
  String get toDDMMMYYY {
    if (this != null) {
      return DateFormat('dd MMM yyyy').format(this!);
    }
    return '';
  }

  String get toYYYMMDD {
    if (this != null) {
      return DateFormat('yyyy-MM-dd').format(this!);
    }
    return '';
  }

  String get toDDMMM {
    if (this != null) {
      return DateFormat('dd MMM').format(this!);
    }
    return '';
  }

  String get toHHMM {
    if (this != null) {
      return DateFormat('hh:mm a').format(this!);
    }
    return '';
  }

  /// return dates format like
  /// 12:45 PM on 12 Jan 2023
  String get hhmmOndddMMMyyyy {
    if (this != null) {
      return DateFormat('hh:mm a \'on\' dd MMM yyyy').format(this!);
    }
    return '';
  }

  String get getMonthName {
    if (this != null) {
      return DateFormat("MMMM").format(DateTime(0, this!.month));
    }
    return '';
  }

  String get getDayName {
    if (this != null) {
      return DateFormat("EEEE").format(DateTime(0, this!.day));
    }
    return '';
  }
}

extension CommaExtentions on num? {
  String? get toCommaFormat {
    if (this != null) {
      return NumberFormat('##,##,###.##').format(this!);
    }
    return null;
  }
}

extension ExtensionOnData on dynamic {
  String get parseName {
    return (this?.firstName?.toString().capitalize ?? '') +
        (this?.middleName?.isNotEmpty == true
            ? ' ${this?.middleName?.toString().capitalize}'
            : '') +
        (this?.lastName?.isNotEmpty == true
            ? ' ${this?.lastName?.toString().capitalize}'
            : '');
  }

  String get parseAddress {
    return (this?.houseNumber?.isNotEmpty == true
            ? '${this?.houseNumber?.toString().capitalize ?? ''}, '
            : '') +
        (this?.lineOne?.isNotEmpty == true
            ? '${this?.lineOne?.toString().capitalize}'
            : '') +
        (this?.lineTwo?.isNotEmpty == true
            ? ', ${this?.lineTwo?.toString().capitalize}'
            : '');
  }

  String get parseAddressWithoutHomeNumber {
    return (this?.lineOne?.isNotEmpty == true
            ? '${this?.lineOne?.toString().capitalize}'
            : '') +
        (this?.lineTwo?.isNotEmpty == true
            ? ', ${this?.lineTwo?.toString().capitalize}'
            : '');
  }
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

extension PageExtensions on int? {
  List<String> get toPageCountList {
    if (this != null) {
      final List<String> pages = [];
      final pageCount = this! / PAGE_LIMIT.ceil();
      for (int i = 1; i <= pageCount; i++) {
        pages.add('$i');
      }
      return pages;
    }
    return [];
  }

  int get toPageCount {
    if (this != null) {
      return (this! / PAGE_LIMIT).ceil();
    }
    return 0;
  }
}

extension DurationExtensions on Duration? {
  String? get toHourAndMin {
    final hasMinutes = this!.inMinutes.remainder(60) > 0;
    if (this != null) {
      return '${this!.inHours > 0 ? '${this!.inHours}h' : ''}  ${hasMinutes ? '${this!.inMinutes.remainder(60)}min' : ''} ';
    }
    return null;
  }
}

extension TimeAgo on DateTime {
  String timeAgo() {
    final now = DateTime.now();

    // Backend time has no timezone → Dart treats it as UTC.
    // Fix: Convert it to local manually if needed.
    DateTime corrected = this;

    // If the parsed time appears 5–6 hours in the future,
    // it means Dart treated your IST timestamp as UTC.
    final rawDiff = corrected.difference(now);

    if (rawDiff.isNegative == false &&
        rawDiff.inHours >= 5 &&
        rawDiff.inHours <= 6) {
      corrected = corrected.subtract(const Duration(hours: 5, minutes: 30));
    }

    // Now calculate the actual difference
    final diff = now.difference(corrected);
    if (diff.isNegative) {
      return "0s ago";
    }

    if (diff.inSeconds < 60) {
      return "${diff.inSeconds}s ago";
    } else if (diff.inMinutes < 60) {
      return "${diff.inMinutes}m ago";
    } else if (diff.inHours < 24) {
      return "${diff.inHours}h ago";
    } else if (diff.inDays < 7) {
      return "${diff.inDays}d ago";
    } else if (diff.inDays < 30) {
      return "${(diff.inDays / 7).floor()}w ago";
    } else if (diff.inDays < 365) {
      return "${(diff.inDays / 30).floor()}m ago";
    } else {
      return "${(diff.inDays / 365).floor()}y ago";
    }
  }
}

extension PlaceExtractor on String {
  String extractPlace() {
    List<String> parts =
        split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

    if (parts.isEmpty) {
      return '';
    } else if (parts.length == 1) {
      return parts.first;
    } else if (parts.length >= 2) {
      return '${parts.last}';
    }
    return this;
  }

  String extractPlaces2() {
    List<String> parts =
        split(' ').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

    if (parts.isEmpty) {
      return '';
    } else if (parts.length > 4) {
      return '${parts[0]} ${parts[1]} ${parts[2]} ${parts[3]}'.replaceAll(
        ',',
        '',
      );
    } else if (parts.length > 3) {
      return '${parts[0]} ${parts[1]} ${parts[2]}'.replaceAll(',', '');
    } else if (parts.length > 2) {
      return '${parts[0]} ${parts[1]}'.replaceAll(',', '');
    } else if (parts.length == 2) {
      return '${parts.first} ${parts.last}'.replaceAll(',', '');
    } else if (parts.length == 1) {
      return parts.first;
    }
    return this;
  }
}
