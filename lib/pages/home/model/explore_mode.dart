import 'dart:convert';

List<ExploreUserModel> exploreUserModelFromJson(String str) =>
    List<ExploreUserModel>.from(
      json.decode(str).map((x) => ExploreUserModel.fromJson(x)),
    );

String exploreUserModelToJson(List<ExploreUserModel> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class ExploreUserModel {
  final String? entityId;
  final String? entityUsername;
  final String? entityFullname;
  final String? profilePic;
  final String? entityType;
  final double? latitude;
  final double? longitude;

  ExploreUserModel({
    this.entityId,
    this.entityUsername,
    this.entityFullname,
    this.profilePic,
    this.entityType,
    this.latitude,
    this.longitude,
  });

  factory ExploreUserModel.fromJson(Map<String, dynamic> json) =>
      ExploreUserModel(
        entityId: json["entity_id"],
        entityUsername: json["entity_username"],
        entityFullname: json["entity_fullname"],
        profilePic: json["profile_pic"],
        entityType: json["entity_type"],
        latitude:
            json["latitude"] == null
                ? null
                : (json["latitude"] as num).toDouble(),
        longitude:
            json["longitude"] == null
                ? null
                : (json["longitude"] as num).toDouble(),
      );

  Map<String, dynamic> toJson() => {
    "entity_id": entityId,
    "entity_username": entityUsername,
    "entity_fullname": entityFullname,
    "profile_pic": profilePic,
    "entity_type": entityType,
    "latitude": latitude,
    "longitude": longitude,
  };
}
