import 'package:adaptive_theme/adaptive_theme.dart';
import 'package:around_you/models/locale.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:equatable/equatable.dart';

import 'package:flutter/material.dart';

class AppState extends Equatable {
  final Locale locale;
  final AdaptiveThemeMode themeMode;

  const AppState({required this.locale, required this.themeMode});

  AppState copyWith({Locale? locale, AdaptiveThemeMode? themeMode}) {
    return AppState(
      locale: locale ?? this.locale,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  @override
  List<Object?> get props => [locale, themeMode];
}

final class AppInitialState extends AppState {
  AppInitialState()
    : super(
        locale: navigatorKey.currentContext?.locale ?? LocaleType.english,
        themeMode: AdaptiveThemeMode.system,
      );
}
