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
  final List<Post>? posts;

  OrganizationProfileModel({this.profile, this.posts});

  factory OrganizationProfileModel.fromJson(Map<String, dynamic> json) =>
      OrganizationProfileModel(
        profile:
            json["profile"] == null
                ? []
                : List<Profile>.from(
                  json["profile"]!.map((x) => Profile.fromJson(x)),
                ),
        posts:
            json["posts"] == null
                ? []
                : List<Post>.from(json["posts"]!.map((x) => Post.fromJson(x))),
      );

  Map<String, dynamic> toJson() => {
    "profile":
        profile == null
            ? []
            : List<dynamic>.from(profile!.map((x) => x.toJson())),
    "posts":
        posts == null ? [] : List<dynamic>.from(posts!.map((x) => x.toJson())),
  };
}

class Post {
  final String? postId;
  final String? organizationId;
  final bool? orgIsvoted;
  final String? organizationName;
  final String? organizationHandle;
  final String? profilePic;
  final String? caption;
  final String? language;
  final List<String>? mediaFiles;
  final int? postType;
  final DateTime? datetime;
  final int? totalComments;
  final int? totalUpvotes;
  final double? latitude;
  final double? longitude;
  final bool? userSavedPost;
  final bool? isUserVoted;
  final String? propertyStatus;
  final bool? orgIsVerified;
  Post({
    this.postId,
    this.organizationId,
    this.orgIsvoted,
    this.organizationName,
    this.organizationHandle,
    this.profilePic,
    this.caption,
    this.language,
    this.mediaFiles,
    this.postType,
    this.datetime,
    this.totalComments,
    this.totalUpvotes,
    this.latitude,
    this.longitude,
    this.isUserVoted,
    this.userSavedPost,
    this.propertyStatus,
    this.orgIsVerified,
  });

  factory Post.fromJson(Map<String, dynamic> json) => Post(
    postId: json["post_id"],
    organizationId: json["organization_id"],
    orgIsvoted: json["org_isvoted"],
    organizationName: json["organization_name"],
    organizationHandle: json["organization_handle"],
    profilePic: json["profile_pic"],
    caption: json["caption"],
    language: json["language"],
    mediaFiles:
        json["media_files"] == null
            ? []
            : List<String>.from(json["media_files"]!.map((x) => x)),
    postType: json["post_type"],
    datetime:
        json["datetime"] == null ? null : DateTime.parse(json["datetime"]),
    totalComments: json["total_comments"],
    totalUpvotes: json["total_upvotes"],
    latitude: json["latitude"],
    longitude: json["longitude"],
    isUserVoted: json["is_user_voted"],
    userSavedPost: json["user_saved_post"],
    propertyStatus: json["property_status"],
    orgIsVerified: json["org_is_verified"],
  );

  Map<String, dynamic> toJson() => {
    "post_id": postId,
    "organization_id": organizationId,
    "org_isvoted": orgIsvoted,
    "organization_name": organizationName,
    "organization_handle": organizationHandle,
    "profile_pic": profilePic,
    "caption": caption,
    "language": language,
    "media_files":
        mediaFiles == null ? [] : List<dynamic>.from(mediaFiles!.map((x) => x)),
    "post_type": postType,
    "datetime": datetime?.toIso8601String(),
    "total_comments": totalComments,
    "total_upvotes": totalUpvotes,
    "latitude": latitude,
    "longitude": longitude,
    "is_user_voted": isUserVoted,
    "user_saved_post": userSavedPost,
    "property_status": propertyStatus,
    "org_is_verified": orgIsVerified,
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
