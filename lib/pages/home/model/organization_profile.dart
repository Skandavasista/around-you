// To parse this JSON data, do
//
//     final organizationProfileModel = organizationProfileModelFromJson(jsonString);

import 'dart:convert';

OrganizationProfileModel organizationProfileModelFromJson(String str) =>
    OrganizationProfileModel.fromJson(json.decode(str));

String organizationProfileModelToJson(OrganizationProfileModel data) =>
    json.encode(data.toJson());

class OrganizationProfileModel {
  final List<Profile>? profile;

  OrganizationProfileModel({this.profile});

  factory OrganizationProfileModel.fromJson(Map<String, dynamic> json) =>
      OrganizationProfileModel(
        profile:
            json["profile"] == null
                ? []
                : List<Profile>.from(
                  json["profile"]!.map((x) => Profile.fromJson(x)),
                ),
      );

  Map<String, dynamic> toJson() => {
    "profile":
        profile == null
            ? []
            : List<dynamic>.from(profile!.map((x) => x.toJson())),
  };
}

class Profile {
  final String? organizationId;
  final String? profilePic;
  final String? organizationName;
  final String? organizationFcmToken;
  final String? organizationHandle;
  final int? organizationType;
  final String? phoneNumber;
  final String? emailAddress;
  final String? organizationBio;
  final String? organizationWebsite;
  final String? name;
  final String? designation;
  final bool? isDeleted;
  final DateTime? createdDatetime;
  final dynamic updatedDatetime;
  final int? totalPosts;
  final bool? orgIsVerified;

  Profile({
    this.organizationId,
    this.profilePic,
    this.organizationName,
    this.organizationFcmToken,
    this.organizationHandle,
    this.organizationType,
    this.phoneNumber,
    this.emailAddress,
    this.organizationBio,
    this.organizationWebsite,
    this.name,
    this.designation,
    this.isDeleted,
    this.createdDatetime,
    this.updatedDatetime,
    this.totalPosts,
    this.orgIsVerified,
  });

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
    organizationId: json["organization_id"],
    profilePic: json["profile_pic"],
    organizationName: json["organization_name"],
    organizationFcmToken: json["organization_fcm_token"],
    organizationHandle: json["organization_handle"],
    organizationType: json["organization_type"],
    phoneNumber: json["phone_number"],
    emailAddress: json["email_address"],
    organizationBio: json["organization_bio"],
    organizationWebsite: json["organization_website"],
    name: json["name"],
    designation: json["designation"],
    isDeleted: json["is_deleted"],
    createdDatetime:
        json["created_datetime"] == null
            ? null
            : DateTime.parse(json["created_datetime"]),
    updatedDatetime: json["updated_datetime"],
    totalPosts: json["total_posts"],
    orgIsVerified: json["org_is_verified"],
  );

  Map<String, dynamic> toJson() => {
    "organization_id": organizationId,
    "profile_pic": profilePic,
    "organization_name": organizationName,
    "organization_fcm_token": organizationFcmToken,
    "organization_handle": organizationHandle,
    "organization_type": organizationType,
    "phone_number": phoneNumber,
    "email_address": emailAddress,
    "organization_bio": organizationBio,
    "organization_website": organizationWebsite,
    "name": name,
    "designation": designation,
    "is_deleted": isDeleted,
    "created_datetime": createdDatetime?.toIso8601String(),
    "updated_datetime": updatedDatetime,
    "total_posts": totalPosts,
    "org_is_verified": orgIsVerified,
  };
}
