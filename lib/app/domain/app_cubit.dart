import 'package:adaptive_theme/adaptive_theme.dart';
import 'package:around_you/app/domain/app_state.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AppCubit extends Cubit<AppState> {
  AppCubit() : super(AppInitialState());

  void changeLocale(Locale locale) {
    emit(state.copyWith(locale: locale));
  }

  void setTheme(AdaptiveThemeMode mode) {
    final ctx = navigatorKey.currentContext;

    if (ctx != null) {
      switch (mode) {
        case AdaptiveThemeMode.light:
          AdaptiveTheme.of(ctx).setLight();
          break;
        case AdaptiveThemeMode.dark:
          AdaptiveTheme.of(ctx).setDark();
          break;
        case AdaptiveThemeMode.system:
          AdaptiveTheme.of(ctx).setSystem();
          break;
      }
    }

    emit(state.copyWith(themeMode: mode));
  }
}
