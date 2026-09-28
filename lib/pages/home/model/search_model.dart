// To parse JSON data:
// final searchResults = searchModelFromJson(jsonString);

import 'dart:convert';

List<SearchModel> searchModelFromJson(String str) => List<SearchModel>.from(
  json.decode(str).map((x) => SearchModel.fromJson(x)),
);

String searchModelToJson(List<SearchModel> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class SearchModel {
  final String? userId;
  final String? username;
  final String? fullName;
  final String? profilePic;
  final String? entityType;

  // Blogger specific
  final String? bloggerId;
  final String? bloggerName;
  final String? bloggerHandle;
  final double? latitude;
  final double? longitude;

  SearchModel({
    this.userId,
    this.username,
    this.fullName,
    this.profilePic,
    this.entityType,
    this.bloggerId,
    this.bloggerName,
    this.bloggerHandle,
    this.latitude,
    this.longitude,
  });

  SearchModel copyWith({
    String? userId,
    String? username,
    String? fullName,
    String? profilePic,
    String? entityType,
    String? bloggerId,
    String? bloggerName,
    String? bloggerHandle,
    double? latitude,
    double? longitude,
  }) => SearchModel(
    userId: userId ?? this.userId,
    username: username ?? this.username,
    fullName: fullName ?? this.fullName,
    profilePic: profilePic ?? this.profilePic,
    entityType: entityType ?? this.entityType,
    bloggerId: bloggerId ?? this.bloggerId,
    bloggerName: bloggerName ?? this.bloggerName,
    bloggerHandle: bloggerHandle ?? this.bloggerHandle,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
  );

  factory SearchModel.fromJson(Map<String, dynamic> json) => SearchModel(
    userId: json["user_id"],
    username: json["username"],
    fullName: json["full_name"],
    profilePic: json["profile_pic"],
    entityType: json["entity_type"],
    bloggerId: json["blogger_id"],
    bloggerName: json["blogger_name"],
    bloggerHandle: json["blogger_handle"],
    latitude: json["latitude"]?.toDouble(),
    longitude: json["longitude"]?.toDouble(),
  );

  Map<String, dynamic> toJson() => {
    "user_id": userId,
    "username": username,
    "full_name": fullName,
    "profile_pic": profilePic,
    "entity_type": entityType,
    "blogger_id": bloggerId,
    "blogger_name": bloggerName,
    "blogger_handle": bloggerHandle,
    "latitude": latitude,
    "longitude": longitude,
  };
}
