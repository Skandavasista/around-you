
import 'dart:convert';

OrganizationProfileModel organizationProfileModelFromJson(String str) =>
    OrganizationProfileModel.fromJson(json.decode(str));

String organizationProfileModelToJson(OrganizationProfileModel data) =>
    json.encode(data.toJson());

/// Safely converts API values to integers.
int? _parseInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  return int.tryParse(value.toString());
}

/// Safely converts API values to doubles.
double? _parseDouble(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

/// Safely converts API values to booleans.
bool? _parseBool(dynamic value) {
  if (value == null) return null;
  if (value is bool) return value;

  final normalized = value.toString().trim().toLowerCase();

  if (normalized == 'true' || normalized == '1') {
    return true;
  }

  if (normalized == 'false' || normalized == '0') {
    return false;
  }

  return null;
}

/// Safely converts API values to DateTime.
DateTime? _parseDateTime(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}

class OrganizationProfileModel {
  final List<Profile>? profile;
  final List<Post>? posts;

  OrganizationProfileModel({
    this.profile,
    this.posts,
  });

  factory OrganizationProfileModel.fromJson(
    Map<String, dynamic> json,
  ) =>
      OrganizationProfileModel(
        profile: json["profile"] == null
            ? []
            : List<Profile>.from(
                json["profile"]!.map(
                  (x) => Profile.fromJson(x),
                ),
              ),
        posts: json["posts"] == null
            ? []
            : List<Post>.from(
                json["posts"]!.map(
                  (x) => Post.fromJson(x),
                ),
              ),
      );

  Map<String, dynamic> toJson() => {
        "profile": profile == null
            ? []
            : List<dynamic>.from(
                profile!.map((x) => x.toJson()),
              ),
        "posts": posts == null
            ? []
            : List<dynamic>.from(
                posts!.map((x) => x.toJson()),
              ),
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
        orgIsvoted: _parseBool(json["org_isvoted"]),
        organizationName: json["organization_name"],
        organizationHandle: json["organization_handle"],
        profilePic: json["profile_pic"],
        caption: json["caption"],
        language: json["language"],
        mediaFiles: json["media_files"] == null
            ? []
            : List<String>.from(
                json["media_files"]!.map((x) => x),
              ),
        postType: _parseInt(json["post_type"]),
        datetime: _parseDateTime(json["datetime"]),
        totalComments: _parseInt(json["total_comments"]),
        totalUpvotes: _parseInt(json["total_upvotes"]),
        latitude: _parseDouble(json["latitude"]),
        longitude: _parseDouble(json["longitude"]),
        isUserVoted: _parseBool(json["is_user_voted"]),
        userSavedPost: _parseBool(json["user_saved_post"]),
        propertyStatus: json["property_status"],
        orgIsVerified: _parseBool(json["org_is_verified"]),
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
        "media_files": mediaFiles == null
            ? []
            : List<dynamic>.from(
                mediaFiles!.map((x) => x),
              ),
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

  // Organization profile statistics.
  final int? followers;

  // Whether the logged-in user follows this organization.
  final bool? isFollowing;

  // Nullable until the API provides these statistics.
  final int? mapsOpens;
  final int? views;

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
    this.followers,
    this.isFollowing,
    this.mapsOpens,
    this.views,
  });

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
        organizationId: json["organization_id"],
        profilePic: json["profile_pic"],
        organizationName: json["organization_name"],
        organizationFcmToken: json["organization_fcm_token"],
        organizationHandle: json["organization_handle"],
        organizationType: _parseInt(json["organization_type"]),
        phoneNumber: json["phone_number"],
        emailAddress: json["email_address"],
        organizationBio: json["organization_bio"],
        organizationWebsite: json["organization_website"],
        name: json["name"],
        designation: json["designation"],
        isDeleted: _parseBool(json["is_deleted"]),
        createdDatetime: _parseDateTime(json["created_datetime"]),
        updatedDatetime: json["updated_datetime"],

        // Support both organization post count response fields.
        totalPosts: _parseInt(json["number_of_posts"]) ??
            _parseInt(json["total_posts"]),

        orgIsVerified: _parseBool(json["org_is_verified"]),

        // Organization followers and following status.
        followers: _parseInt(json["followers"]),
        isFollowing: _parseBool(json["is_following"]),

        // Optional engagement statistics.
        mapsOpens: _parseInt(json["map_opens"]) ?? _parseInt(json["maps_opens"]),
        views: _parseInt(json["views"]),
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

        // Organization profile statistics.
        "followers": followers,
        "is_following": isFollowing,
        "maps_opens": mapsOpens,
        "views": views,
      };
}
