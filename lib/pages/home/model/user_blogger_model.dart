// To parse this JSON data, do
//
//     final userBloggerModel = userBloggerModelFromJson(jsonString);

import 'dart:convert';

List<UserBloggerModel> userBloggerModelFromJson(String str) =>
    List<UserBloggerModel>.from(
      json.decode(str).map((x) => UserBloggerModel.fromJson(x)),
    );

String userBloggerModelToJson(List<UserBloggerModel> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

class UserBloggerModel {
  final String? postId;
  final String? bloggerId;
  final String? bloggerName;
  final String? bloggerHandle;
  final String? profilePic;
  final bool? isUserVoted;
  final dynamic isUserUpvoted;
  final String? caption;
  final String? language;
  final List<String>? mediaFiles;
  final int? postType;
  final String? placeName;
  final DateTime? datetime;
  final int? totalComments;
  final int? totalUpvotes;
  final double? latitude;
  final double? longitude;
  final int? ratings;
  final bool? userIsFollow;
  final bool? userSavedPost;
  final double? googleDistanceKm;
  final bool? blogIsVerified;

  UserBloggerModel({
    this.postId,
    this.bloggerId,
    this.bloggerName,
    this.bloggerHandle,
    this.profilePic,
    this.isUserVoted,
    this.isUserUpvoted,
    this.caption,
    this.language,
    this.mediaFiles,
    this.postType,
    this.placeName,
    this.datetime,
    this.totalComments,
    this.totalUpvotes,
    this.latitude,
    this.longitude,
    this.ratings,
    this.userIsFollow,
    this.userSavedPost,
    this.googleDistanceKm,
    this.blogIsVerified,
  });

  UserBloggerModel copyWith({
    String? postId,
    String? bloggerId,
    String? bloggerName,
    String? bloggerHandle,
    String? profilePic,
    bool? isUserVoted,
    dynamic isUserUpvoted,
    String? caption,
    String? language,
    List<String>? mediaFiles,
    int? postType,
    String? placeName,
    DateTime? datetime,
    int? totalComments,
    int? totalUpvotes,
    double? latitude,
    double? longitude,
    int? ratings,
    bool? userIsFollow,
    bool? userSavedPost,
    double? googleDistanceKm,
    bool? blogIsVerified,
  }) => UserBloggerModel(
    postId: postId ?? this.postId,
    bloggerId: bloggerId ?? this.bloggerId,
    bloggerName: bloggerName ?? this.bloggerName,
    bloggerHandle: bloggerHandle ?? this.bloggerHandle,
    profilePic: profilePic ?? this.profilePic,
    isUserVoted: isUserVoted ?? this.isUserVoted,
    isUserUpvoted: isUserUpvoted ?? this.isUserUpvoted,
    caption: caption ?? this.caption,
    language: language ?? this.language,
    mediaFiles: mediaFiles ?? this.mediaFiles,
    postType: postType ?? this.postType,
    placeName: placeName ?? this.placeName,
    datetime: datetime ?? this.datetime,
    totalComments: totalComments ?? this.totalComments,
    totalUpvotes: totalUpvotes ?? this.totalUpvotes,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    ratings: ratings ?? this.ratings,
    userIsFollow: userIsFollow ?? this.userIsFollow,
    userSavedPost: userSavedPost ?? this.userSavedPost,
    googleDistanceKm: googleDistanceKm ?? this.googleDistanceKm,
    blogIsVerified: blogIsVerified ?? this.blogIsVerified,
  );

  factory UserBloggerModel.fromJson(Map<String, dynamic> json) =>
      UserBloggerModel(
        postId: json["post_id"],
        bloggerId: json["blogger_id"],
        bloggerName: json["blogger_name"],
        bloggerHandle: json["blogger_handle"],
        profilePic: json["profile_pic"],
        isUserVoted: json["is_user_voted"],
        isUserUpvoted: json["is_user_upvoted"],
        caption: json["caption"],
        language: json["language"],
        mediaFiles:
            json["media_files"] == null
                ? []
                : List<String>.from(json["media_files"]!.map((x) => x)),
        postType: json["post_type"],
        placeName: json["place_name"],
        datetime:
            json["datetime"] == null ? null : DateTime.parse(json["datetime"]),
        totalComments: json["total_comments"],
        totalUpvotes: json["total_upvotes"],
        latitude: json["latitude"]?.toDouble(),
        longitude: json["longitude"]?.toDouble(),
        ratings: json["ratings"],
        userIsFollow: json["user_is_follow"],
        userSavedPost: json["user_saved_post"],
        googleDistanceKm: json["Google_Distance_Km"]?.toDouble(),
        blogIsVerified: json["blog_is_verified"],
      );

  Map<String, dynamic> toJson() => {
    "post_id": postId,
    "blogger_id": bloggerId,
    "blogger_name": bloggerName,
    "blogger_handle": bloggerHandle,
    "profile_pic": profilePic,
    "is_user_voted": isUserVoted,
    "is_user_upvoted": isUserUpvoted,
    "caption": caption,
    "language": language,
    "media_files":
        mediaFiles == null ? [] : List<dynamic>.from(mediaFiles!.map((x) => x)),
    "post_type": postType,
    "place_name": placeName,
    "datetime": datetime?.toIso8601String(),
    "total_comments": totalComments,
    "total_upvotes": totalUpvotes,
    "latitude": latitude,
    "longitude": longitude,
    "ratings": ratings,
    "user_is_follow": userIsFollow,
    "user_saved_post": userSavedPost,
    "Google_Distance_Km": googleDistanceKm,
    "blog_is_verified": blogIsVerified,
  };
}
