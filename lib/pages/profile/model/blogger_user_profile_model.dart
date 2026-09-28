import 'dart:convert';

BloggerUserProfileModel bloggerUserProfileModelFromJson(String str) =>
    BloggerUserProfileModel.fromJson(json.decode(str));

String bloggerUserProfileModelToJson(BloggerUserProfileModel data) =>
    json.encode(data.toJson());

class BloggerUserProfileModel {
  final List<Profile>? profile;
  final List<Post>? posts;

  BloggerUserProfileModel({this.profile, this.posts});

  factory BloggerUserProfileModel.fromJson(Map<String, dynamic> json) =>
      BloggerUserProfileModel(
        profile:
            json["profile"] == null
                ? []
                : List<Profile>.from(
                  json["profile"].map((x) => Profile.fromJson(x)),
                ),
        posts:
            json["posts"] == null
                ? []
                : List<Post>.from(json["posts"].map((x) => Post.fromJson(x))),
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

class Profile {
  final String? userId;
  final String? username;
  final String? fullName;
  final String? profilePic;
  final int? numberOfPosts;
  final int? myFollowedBloggers;
  final bool? userIsFollow; // ✅ added key

  Profile({
    this.userId,
    this.username,
    this.fullName,
    this.profilePic,
    this.numberOfPosts,
    this.myFollowedBloggers,
    this.userIsFollow,
  });

  factory Profile.fromJson(Map<String, dynamic> json) => Profile(
    userId: json["user_id"],
    username: json["username"],
    fullName: json["full_name"],
    profilePic: json["profile_pic"],
    numberOfPosts: json["number_of_posts"],
    myFollowedBloggers: json["my_followed_bloggers"],
    userIsFollow: json["user_is_follow"], // ✅ added mapping
  );

  Map<String, dynamic> toJson() => {
    "user_id": userId,
    "username": username,
    "full_name": fullName,
    "profile_pic": profilePic,
    "number_of_posts": numberOfPosts,
    "my_followed_bloggers": myFollowedBloggers,
    "user_is_follow": userIsFollow, // ✅ added in toJson
  };
}

class Post {
  final String? postId;
  final String? userId;
  final String? username;
  final String? fullName;
  final String? profilePic;
  final bool? isUserVoted;
  final bool? isUserUpvoted;
  final String? caption;
  final String? language;
  final List<String>? mediaFiles;
  final int? postType;
  final double? latitude;
  final double? longitude;
  final int? emergencyType;
  final dynamic emotionalTag;
  final int? status;
  final String? placeName;
  final DateTime? datetime;
  final int? totalComments;
  final int? totalUpvotes;
  final bool? userSavedPost;
  final bool? isEditable;
  final bool? blogIsVerified;

  Post({
    this.postId,
    this.userId,
    this.username,
    this.fullName,
    this.profilePic,
    this.isUserVoted,
    this.isUserUpvoted,
    this.caption,
    this.language,
    this.mediaFiles,
    this.postType,
    this.latitude,
    this.longitude,
    this.emergencyType,
    this.emotionalTag,
    this.status,
    this.placeName,
    this.datetime,
    this.totalComments,
    this.totalUpvotes,
    this.userSavedPost,
    this.isEditable,
    this.blogIsVerified,
  });

  factory Post.fromJson(Map<String, dynamic> json) => Post(
    postId: json["post_id"],
    userId: json["user_id"],
    username: json["username"],
    fullName: json["full_name"],
    profilePic: json["profile_pic"],
    isUserVoted: json["is_user_voted"],
    isUserUpvoted: json["is_user_upvoted"],
    caption: json["caption"],
    language: json["language"],
    mediaFiles:
        json["media_files"] == null
            ? []
            : List<String>.from(json["media_files"].map((x) => x)),
    postType: json["post_type"],
    latitude: (json["latitude"] as num?)?.toDouble(),
    longitude: (json["longitude"] as num?)?.toDouble(),
    emergencyType: json["emergency_type"],
    emotionalTag: json["emotional_tag"],
    status: json["status"],
    placeName: json["place_name"],
    datetime:
        json["datetime"] == null ? null : DateTime.parse(json["datetime"]),
    totalComments: json["total_comments"],
    totalUpvotes: json["total_upvotes"],
    userSavedPost: json["user_saved_post"],
    isEditable: json["is_editable"],
    blogIsVerified: json["blog_is_verified"],
  );

  Map<String, dynamic> toJson() => {
    "post_id": postId,
    "user_id": userId,
    "username": username,
    "full_name": fullName,
    "profile_pic": profilePic,
    "is_user_voted": isUserVoted,
    "is_user_upvoted": isUserUpvoted,
    "caption": caption,
    "language": language,
    "media_files":
        mediaFiles == null ? [] : List<dynamic>.from(mediaFiles!.map((x) => x)),
    "post_type": postType,
    "latitude": latitude,
    "longitude": longitude,
    "emergency_type": emergencyType,
    "emotional_tag": emotionalTag,
    "status": status,
    "place_name": placeName,
    "datetime": datetime?.toIso8601String(),
    "total_comments": totalComments,
    "total_upvotes": totalUpvotes,
    "user_saved_post": userSavedPost,
    "is_editable": isEditable,
    "blog_is_verified": blogIsVerified,
  };
}
