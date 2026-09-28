class UserOrganizationModel {
  final String? postId;
  final bool? isUserVoted;
  final dynamic isUserUpvoted;
  final String? organizationId;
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
  final double? googleDistanceKm; // ✅ newly added field
  final String? propertyStatus;
  final bool? orgIsVerified;
  final DateTime? fromTime;
  final DateTime? toTime;

  UserOrganizationModel({
    this.postId,
    this.isUserVoted,
    this.isUserUpvoted,
    this.organizationId,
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
    this.userSavedPost,
    this.googleDistanceKm, // ✅ added
    this.propertyStatus,
    this.orgIsVerified,
    this.fromTime,
    this.toTime,
  });

  UserOrganizationModel copyWith({
    String? postId,
    bool? isUserVoted,
    dynamic isUserUpvoted,
    String? organizationId,
    String? organizationName,
    String? organizationHandle,
    String? profilePic,
    String? caption,
    String? language,
    List<String>? mediaFiles,
    int? postType,
    DateTime? datetime,
    int? totalComments,
    int? totalUpvotes,
    double? latitude,
    double? longitude,
    bool? userSavedPost,
    double? googleDistanceKm, // ✅ added
    String? propertyStatus,
    bool? orgIsVerified,
    DateTime? fromTime,
    DateTime? toTime,
  }) {
    return UserOrganizationModel(
      postId: postId ?? this.postId,
      isUserVoted: isUserVoted ?? this.isUserVoted,
      isUserUpvoted: isUserUpvoted ?? this.isUserUpvoted,
      organizationId: organizationId ?? this.organizationId,
      organizationName: organizationName ?? this.organizationName,
      organizationHandle: organizationHandle ?? this.organizationHandle,
      profilePic: profilePic ?? this.profilePic,
      caption: caption ?? this.caption,
      language: language ?? this.language,
      mediaFiles: mediaFiles ?? this.mediaFiles,
      postType: postType ?? this.postType,
      datetime: datetime ?? this.datetime,
      totalComments: totalComments ?? this.totalComments,
      totalUpvotes: totalUpvotes ?? this.totalUpvotes,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      userSavedPost: userSavedPost ?? this.userSavedPost,
      googleDistanceKm: googleDistanceKm ?? this.googleDistanceKm, // ✅ added
      propertyStatus: propertyStatus ?? this.propertyStatus,
      orgIsVerified: orgIsVerified ?? this.orgIsVerified,
      fromTime: fromTime ?? this.fromTime,
      toTime: toTime ?? this.toTime,
    );
  }

  factory UserOrganizationModel.fromJson(Map<String, dynamic> json) {
    return UserOrganizationModel(
      postId: json["post_id"],
      isUserVoted: json["is_user_voted"],
      isUserUpvoted: json["is_user_upvoted"],
      organizationId: json["organization_id"],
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
      latitude: json["latitude"]?.toDouble(),
      longitude: json["longitude"]?.toDouble(),
      userSavedPost: json["user_saved_post"],
      googleDistanceKm: json["Google_Distance_Km"]?.toDouble(), // ✅ added
      propertyStatus: json["property_status"],
      orgIsVerified: json["org_is_verified"],
      fromTime:
          json["from_time"] == null ? null : DateTime.tryParse(json["from_time"]),
      toTime: json["to_time"] == null ? null : DateTime.tryParse(json["to_time"]),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "post_id": postId,
      "is_user_voted": isUserVoted,
      "is_user_upvoted": isUserUpvoted,
      "organization_id": organizationId,
      "organization_name": organizationName,
      "organization_handle": organizationHandle,
      "profile_pic": profilePic,
      "caption": caption,
      "language": language,
      "media_files":
          mediaFiles == null
              ? []
              : List<dynamic>.from(mediaFiles!.map((x) => x)),
      "post_type": postType,
      "datetime": datetime?.toIso8601String(),
      "total_comments": totalComments,
      "total_upvotes": totalUpvotes,
      "latitude": latitude,
      "longitude": longitude,
      "user_saved_post": userSavedPost,
      "Google_Distance_Km": googleDistanceKm, // ✅ added
      "property_status": propertyStatus,
      "org_is_verified": orgIsVerified,
      "from_time": fromTime?.toIso8601String(),
      "to_time": toTime?.toIso8601String(),
    };
  }
}
