class OrganizationPostModel {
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
  final int? ratings;
  final String? bloggerName;
  final String? bloggerId;
  final String? bloggerHandel;
  final bool? blogIsVoted;
  final bool? userSavedPost;
  final String? placeName;
  final double? googleDistanceKm;
  final double? latitude;
  final double? longitude;
  final String? propertyStatus;
  final bool? orgIsVerified;
  final bool? blogIsVerified;
  final DateTime? fromTime;
  final DateTime? toTime;

  OrganizationPostModel({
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
    this.ratings,
    this.bloggerName,
    this.blogIsVoted,
    this.bloggerHandel,
    this.userSavedPost,
    this.placeName,
    this.googleDistanceKm,
    this.bloggerId,
    this.propertyStatus,
    this.orgIsVerified,
    this.blogIsVerified,
    this.fromTime,
    this.toTime,
  });

  OrganizationPostModel copyWith({
    String? postId,
    String? organizationId,
    bool? orgIsvoted,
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
    int? ratings,
    String? bloggerName,
    String? bloggerHandel,
    bool? blogIsVoted,
    bool? userSavedPost,
    String? placeName,
    double? googleDistanceKm,
    double? latitude,
    double? longitude,
    String? bloggerId,
    String? propertyStatus,
    bool? orgIsVerified,
    bool? blogIsVerified,
    DateTime? fromTime,
    DateTime? toTime,
  }) => OrganizationPostModel(
    postId: postId ?? this.postId,
    organizationId: organizationId ?? this.organizationId,
    orgIsvoted: orgIsvoted ?? this.orgIsvoted,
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
    ratings: ratings ?? this.ratings,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    bloggerName: bloggerName ?? this.bloggerName,
    bloggerHandel: bloggerHandel ?? this.bloggerHandel,
    blogIsVoted: blogIsVoted ?? this.blogIsVoted,
    userSavedPost: userSavedPost ?? this.userSavedPost,
    placeName: placeName ?? this.placeName,
    googleDistanceKm: googleDistanceKm ?? this.googleDistanceKm,
    bloggerId: bloggerId ?? this.bloggerId,
    propertyStatus: propertyStatus ?? this.propertyStatus,
    orgIsVerified: orgIsVerified ?? this.orgIsVerified,
    blogIsVerified: blogIsVerified ?? this.blogIsVerified,
    fromTime: fromTime ?? this.fromTime,
    toTime: toTime ?? this.toTime,
  );

  factory OrganizationPostModel.fromJson(Map<String, dynamic> json) =>
      OrganizationPostModel(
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
        ratings: json["ratings"],
        bloggerName: json["blogger_name"],
        bloggerHandel: json["blogger_handle"],
        blogIsVoted: json["blog_isvoted"],
        userSavedPost: json["user_saved_post"],
        placeName: json["place_name"],
        bloggerId: json["blogger_id"],
        latitude: json["latitude"]?.toDouble(),
        longitude: json["longitude"]?.toDouble(),
        googleDistanceKm: json["Google_Distance_Km"]?.toDouble(),
        propertyStatus: json["property_status"],
        orgIsVerified: json["org_is_verified"],
        blogIsVerified: json["blog_is_verified"],
        fromTime:
            json["from_time"] == null ? null : DateTime.tryParse(json["from_time"]),
        toTime: json["to_time"] == null ? null : DateTime.tryParse(json["to_time"]),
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
    "ratings": ratings,
    "blogger_name": bloggerName,
    "blogger_handle": bloggerHandel,
    "blog_isvoted": blogIsVoted,
    "user_saved_post": userSavedPost,
    "place_name": placeName,
    "Google_Distance_Km": googleDistanceKm,
    "blogger_id": bloggerId,
    "latitude": latitude,
    "longitude": longitude,
    "property_status": propertyStatus,
    "org_is_verified": orgIsVerified,
    "blog_is_verified": blogIsVerified,
    "from_time": fromTime?.toIso8601String(),
    "to_time": toTime?.toIso8601String(),
  };
}
