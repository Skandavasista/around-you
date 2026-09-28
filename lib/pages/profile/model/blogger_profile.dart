class BloggerProfileModel {
  final List<BloggerProfile>? profile;
  final List<Post>? posts;

  BloggerProfileModel({this.profile, this.posts});

  /// Counts such as `followers` and `total_posts` are sent alongside
  /// `profile` on some responses and inside each profile object on others.
  /// Only the nested form was read, so a response carrying them at the root
  /// left the profile's own fields null and the header rendered blank.
  /// Root values are folded in as a fallback, never overwriting a nested one.
  static Map<String, dynamic> _withRootCounts(
    Map<String, dynamic> profile,
    Map<String, dynamic> root,
  ) {
    const carried = ['followers', 'total_posts', 'user_is_follow'];
    final merged = Map<String, dynamic>.from(profile);
    for (final key in carried) {
      if (merged[key] == null && root[key] != null) merged[key] = root[key];
    }
    return merged;
  }

  factory BloggerProfileModel.fromJson(Map<String, dynamic> json) =>
      BloggerProfileModel(
        profile:
            json["profile"] == null
                ? []
                : List<BloggerProfile>.from(
                  json["profile"]!.map(
                    (x) => BloggerProfile.fromJson(
                      _withRootCounts(Map<String, dynamic>.from(x as Map), json),
                    ),
                  ),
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
  final String? bloggerId;
  final String? bloggerName;
  final String? bloggerHandle;
  final String? profilePic;
  final bool? blogIsvoted;
  final String? caption;
  final String? language;
  final List<String>? mediaFiles;
  final int? postType;
  final int? ratings;
  final String? placeName;
  final DateTime? datetime;
  final int? totalComments;
  final int? totalUpvotes;
  final double? latitude;
  final double? longitude;
  final bool? userSavedPost;
  final bool? isUserVoted;
  final bool? blogIsVerified;

  Post({
    this.postId,
    this.bloggerId,
    this.bloggerName,
    this.bloggerHandle,
    this.profilePic,
    this.blogIsvoted,
    this.caption,
    this.language,
    this.mediaFiles,
    this.postType,
    this.ratings,
    this.placeName,
    this.datetime,
    this.totalComments,
    this.totalUpvotes,
    this.latitude,
    this.longitude,
    this.isUserVoted,
    this.userSavedPost,
    this.blogIsVerified,
  });

  factory Post.fromJson(Map<String, dynamic> json) => Post(
    postId: json["post_id"],
    bloggerId: json["blogger_id"],
    bloggerName: json["blogger_name"],
    bloggerHandle: json["blogger_handle"],
    profilePic: json["profile_pic"],
    blogIsvoted: json["blog_isvoted"],
    caption: json["caption"],
    language: json["language"],
    mediaFiles:
        json["media_files"] == null
            ? []
            : List<String>.from(json["media_files"]!.map((x) => x)),
    postType: json["post_type"],
    ratings: json["ratings"],
    placeName: json["place_name"],
    datetime:
        json["datetime"] == null ? null : DateTime.parse(json["datetime"]),
    totalComments: json["total_comments"],
    totalUpvotes: json["total_upvotes"],
    latitude: json["latitude"]?.toDouble(),
    longitude: json["longitude"]?.toDouble(),
    isUserVoted: json["is_user_voted"],
    userSavedPost: json["user_saved_post"],
    blogIsVerified: json["blog_is_verified"],
  );

  Map<String, dynamic> toJson() => {
    "post_id": postId,
    "blogger_id": bloggerId,
    "blogger_name": bloggerName,
    "blogger_handle": bloggerHandle,
    "profile_pic": profilePic,
    "blog_isvoted": blogIsvoted,
    "is_user_voted": isUserVoted,
    "caption": caption,
    "language": language,
    "media_files":
        mediaFiles == null ? [] : List<dynamic>.from(mediaFiles!.map((x) => x)),
    "post_type": postType,
    "ratings": ratings,
    "place_name": placeName,
    "datetime": datetime?.toIso8601String(),
    "total_comments": totalComments,
    "total_upvotes": totalUpvotes,
    "latitude": latitude,
    "longitude": longitude,
    "user_saved_post": userSavedPost,
    "blog_is_verified": blogIsVerified,
  };
}

/// Counts have arrived as both numbers and numeric strings. Assigning a
/// String straight to `int?` throws, which failed the entire profile load in
/// the cubit's catch rather than just dropping one field.
int? _toInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

class BloggerProfile {
  final String? bloggerId;
  final String? bloggerName;
  final String? bloggerHandle;
  final String? profilePic;
  final String? bloggerMail;
  final String? bloggerBio;
  final bool? isDeleted;
  final DateTime? createdDatetime;
  final DateTime? updatedDatetime;
  final String? fcmToken;
  final int? posts;
  final int? followers;
  final int? totalPosts;
  final bool? userIsFollow; // ✅ added field
  final bool? blogIsVerified;

  BloggerProfile({
    this.bloggerId,
    this.bloggerName,
    this.bloggerHandle,
    this.profilePic,
    this.bloggerMail,
    this.bloggerBio,
    this.isDeleted,
    this.createdDatetime,
    this.updatedDatetime,
    this.fcmToken,
    this.posts,
    this.followers,
    this.totalPosts,
    this.userIsFollow, // ✅ include in constructor
    this.blogIsVerified,
  });

  factory BloggerProfile.fromJson(Map<String, dynamic> json) => BloggerProfile(
    bloggerId: json["blogger_id"],
    bloggerName: json["blogger_name"],
    bloggerHandle: json["blogger_handle"],
    profilePic: json["profile_pic"],
    bloggerMail: json["blogger_mail"],
    bloggerBio: json["blogger_bio"],
    isDeleted: json["is_deleted"],
    createdDatetime:
        json["created_datetime"] == null
            ? null
            : DateTime.parse(json["created_datetime"]),
    updatedDatetime:
        json["updated_datetime"] == null
            ? null
            : DateTime.parse(json["updated_datetime"]),
    fcmToken: json["fcm_token"],
    posts: _toInt(json["posts"]),
    followers: _toInt(json["followers"]),
    totalPosts: _toInt(json["total_posts"]),
    userIsFollow: json["user_is_follow"], // ✅ parse key
    blogIsVerified: json["blog_is_verified"],
  );

  Map<String, dynamic> toJson() => {
    "blogger_id": bloggerId,
    "blogger_name": bloggerName,
    "blogger_handle": bloggerHandle,
    "profile_pic": profilePic,
    "blogger_mail": bloggerMail,
    "blogger_bio": bloggerBio,
    "is_deleted": isDeleted,
    "created_datetime": createdDatetime?.toIso8601String(),
    "updated_datetime": updatedDatetime?.toIso8601String(),
    "fcm_token": fcmToken,
    "posts": posts,
    "followers": followers,
    "total_posts": totalPosts,
    "user_is_follow": userIsFollow, // ✅ added to JSON output
    "blog_is_verified": blogIsVerified,
  };
}
