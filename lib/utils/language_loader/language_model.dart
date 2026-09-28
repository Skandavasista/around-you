// To parse this JSON data, do
//
//     final translationsModel = translationsModelFromJson(jsonString);

import 'dart:convert';

TranslationsModel translationsModelFromJson(String str) =>
    TranslationsModel.fromJson(json.decode(str));

String translationsModelToJson(TranslationsModel data) =>
    json.encode(data.toJson());

class TranslationsModel {
  final String? status;
  final int? statusCode;
  final String? message;
  final List<LanguageData>? data;

  TranslationsModel({
    this.status,
    this.statusCode,
    this.message,
    this.data,
  });

  factory TranslationsModel.fromJson(Map<String, dynamic> json) =>
      TranslationsModel(
        status: json["status"],
        statusCode: json["statusCode"],
        message: json["message"],
        data: json["data"] == null
            ? []
            : List<LanguageData>.from(
                json["data"]!.map((x) => LanguageData.fromJson(x))),
      );

  Map<String, dynamic> toJson() => {
        "status": status,
        "statusCode": statusCode,
        "message": message,
        "data": data == null
            ? []
            : List<dynamic>.from(data!.map((x) => x.toJson())),
      };
}

class LanguageData {
  final String? id;
  final String? name;
  final String? code;
  final String? content;

  LanguageData({
    this.id,
    this.name,
    this.code,
    this.content,
  });

  factory LanguageData.fromJson(Map<String, dynamic> json) => LanguageData(
        id: json["id"],
        name: json["name"],
        code: json["code"],
        content: json["content"],
      );

  Map<String, dynamic> toJson() => {
        "id": id,
        "name": name,
        "code": code,
        "content": content,
      };
}
