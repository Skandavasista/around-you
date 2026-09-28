import 'dart:convert';
import 'dart:developer';

import 'package:around_you/router/api_route.dart';
import 'package:around_you/shared/extensions/date_extensions.dart';
import 'package:around_you/utils/language_loader/language_model.dart';
import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';

import 'package:flutter/material.dart';

class DynamicLanguageLoader extends AssetLoader {
  static final DynamicLanguageLoader instance = DynamicLanguageLoader._();

  final Map<String, Map<String, dynamic>> translations = {};

  factory DynamicLanguageLoader() {
    return instance;
  }

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async {
    if (translations.isEmpty) {
      await getTranslations();
    }

    return translations[locale.toLanguageTag()]!;
  }

  Future<void> getTranslations() async {
    try {
      final response = await Dio().get('');
      final languages = TranslationsModel.fromJson(response.data).data;
      await Future.wait(
        List.generate(
          languages?.length ?? 0,
          (index) => downloadLanguage(
            languageCode: languages![index].code!,
            url: languages[index].content!,
          ),
        ),
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  Future<void> downloadLanguage({
    required String languageCode,
    required String url,
  }) async {
    try {
      final languageData = await Dio().get(url);
      translations[languageCode] = jsonDecode(languageData.data);
    } catch (e) {
      log(e.getErrorMessage ?? "");
    }
  }

  DynamicLanguageLoader._();
}
