class OrganizationUserProfileModel {
  final List<UserProfile>? profile;
  final List<Post>? posts;

  OrganizationUserProfileModel({this.profile, this.posts});

  factory OrganizationUserProfileModel.fromJson(Map<String, dynamic> json) =>
      OrganizationUserProfileModel(
        profile:
            json["profile"] == null
                ? []
                : List<UserProfile>.from(
                  json["profile"]!.map((x) => UserProfile.fromJson(x)),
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
  final String? userId;
  final String? username;
  final String? profilePic;
  final String? fullName;
  final bool? isUserVoted;
  final dynamic isUserUpvoted;
  final String? postId;
  final String? caption;
  final String? language;
  final List<String>? mediaFiles;
  final int? postType;
  final double? latitude;
  final double? longitude;
  final int? emergencyType;
  final int? status;
  final dynamic emotionalTag;
  final String? placeName;
  final DateTime? datetime;
  final int? totalComments;
  final int? totalUpvotes;
  final bool? userSavedPost;
  final bool? isEditable;

  Post({
    this.userId,
    this.username,
    this.profilePic,
    this.fullName,
    this.isUserVoted,
    this.isUserUpvoted,
    this.postId,
    this.caption,
    this.language,
    this.mediaFiles,
    this.postType,
    this.latitude,
    this.longitude,
    this.emergencyType,
    this.status,
    this.emotionalTag,
    this.placeName,
    this.datetime,
    this.totalComments,
    this.totalUpvotes,
    this.userSavedPost,
    this.isEditable,
  });

  factory Post.fromJson(Map<String, dynamic> json) => Post(
    userId: json["user_id"],
    username: json["username"],
    profilePic: json["profile_pic"],
    fullName: json["full_name"],
    isUserVoted: json["is_user_voted"],
    isUserUpvoted: json["is_user_upvoted"],
    postId: json["post_id"],
    caption: json["caption"],
    language: json["language"],
    mediaFiles:
        json["media_files"] == null
            ? []
            : List<String>.from(json["media_files"]!.map((x) => x)),
    postType: json["post_type"],
    latitude: json["latitude"]?.toDouble(),
    longitude: json["longitude"]?.toDouble(),
    emergencyType: json["emergency_type"],
    status: json["status"],
    emotionalTag: json["emotional_tag"],
    placeName: json["place_name"],
    datetime:
        json["datetime"] == null ? null : DateTime.parse(json["datetime"]),
    totalComments: json["total_comments"],
    totalUpvotes: json["total_upvotes"],
    userSavedPost: json["user_saved_post"],
    isEditable: json["is_editable"],
  );

  Map<String, dynamic> toJson() => {
    "user_id": userId,
    "username": username,
    "profile_pic": profilePic,
    "full_name": fullName,
    "is_user_voted": isUserVoted,
    "is_user_upvoted": isUserUpvoted,
    "post_id": postId,
    "caption": caption,
    "language": language,
    "media_files":
        mediaFiles == null ? [] : List<dynamic>.from(mediaFiles!.map((x) => x)),
    "post_type": postType,
    "latitude": latitude,
    "longitude": longitude,
    "emergency_type": emergencyType,
    "status": status,
    "emotional_tag": emotionalTag,
    "place_name": placeName,
    "datetime": datetime?.toIso8601String(),
    "total_comments": totalComments,
    "total_upvotes": totalUpvotes,
    "user_saved_post": userSavedPost,
    "is_editable": isEditable,
  };
}

class UserProfile {
  final String? userId;
  final String? username;
  final String? fullName;
  final String? profilePic;
  final int? numberOfPosts;
  final int? myFollowedBloggers;

  UserProfile({
    this.userId,
    this.username,
    this.fullName,
    this.profilePic,
    this.numberOfPosts,
    this.myFollowedBloggers,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    userId: json["user_id"],
    username: json["username"],
    fullName: json["full_name"],
    profilePic: json["profile_pic"],
    numberOfPosts: json["number_of_posts"],
    myFollowedBloggers: json["my_followed_bloggers"],
  );

  Map<String, dynamic> toJson() => {
    "user_id": userId,
    "username": username,
    "full_name": fullName,
    "profile_pic": profilePic,
    "number_of_posts": numberOfPosts,
    "my_followed_bloggers": myFollowedBloggers,
  };
}
