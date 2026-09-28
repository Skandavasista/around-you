class PostById {
  final List<Post>? posts;
  final List<Comment>? comments;

  PostById({this.posts, this.comments});

  factory PostById.fromJson(Map<String, dynamic> json) => PostById(
    posts:
        json["posts"] == null
            ? []
            : List<Post>.from(json["posts"]!.map((x) => Post.fromJson(x))),
    comments:
        json["comments"] == null
            ? []
            : List<Comment>.from(
              json["comments"]!.map((x) => Comment.fromJson(x)),
            ),
  );

  Map<String, dynamic> toJson() => {
    "posts":
        posts == null ? [] : List<dynamic>.from(posts!.map((x) => x.toJson())),
    "comments":
        comments == null
            ? []
            : List<dynamic>.from(comments!.map((x) => x.toJson())),
  };
}

class Comment {
  final String? commentId;
  final dynamic parentCommentId;
  final String? commentText;
  final String? language;
  final String? userId;
  final String? entityName;
  final String? entityFullname;
  final String? postId;
  final String? profilePic;
  final DateTime? datetime;
  final int? orderPriority;
  final bool? isEditable;
  final List<dynamic>? replies;

  Comment({
    this.commentId,
    this.parentCommentId,
    this.commentText,
    this.language,
    this.userId,
    this.entityName,
    this.entityFullname,
    this.postId,
    this.profilePic,
    this.datetime,
    this.orderPriority,
    this.isEditable,
    this.replies,
  });

  factory Comment.fromJson(Map<String, dynamic> json) => Comment(
    commentId: json["comment_id"],
    parentCommentId: json["parent_comment_id"],
    commentText: json["comment_text"],
    language: json["language"],
    userId: json["user_id"],
    entityName: json["entity_name"],
    entityFullname: json["entity_fullname"],
    postId: json["post_id"],
    profilePic: json["profile_pic"],
    datetime:
        json["datetime"] == null ? null : DateTime.parse(json["datetime"]),
    orderPriority: json["order_priority"],
    isEditable: json["is_editable"],
    replies:
        json["replies"] == null
            ? []
            : List<dynamic>.from(json["replies"]!.map((x) => x)),
  );

  Map<String, dynamic> toJson() => {
    "comment_id": commentId,
    "parent_comment_id": parentCommentId,
    "comment_text": commentText,
    "language": language,
    "user_id": userId,
    "entity_name": entityName,
    "entity_fullname": entityFullname,
    "post_id": postId,
    "profile_pic": profilePic,
    "datetime": datetime?.toIso8601String(),
    "order_priority": orderPriority,
    "is_editable": isEditable,
    "replies":
        replies == null ? [] : List<dynamic>.from(replies!.map((x) => x)),
  };
}

class Post {
  final String? userId;
  final String? username;
  final String? profilePic;
  final String? fullName;
  final bool? isUserVoted;
  final bool? isUserUpvoted;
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
  final dynamic placeName;
  final DateTime? datetime;
  final int? totalComments;
  final int? totalUpvotes;
  final bool? userSavedPost;
  final bool? isEditable;
  final String? type;
  final bool? blogIsVoted;

  // 🔥 NEW FIELDS (requested)
  final String? organizationId;
  final String? organizationName;
  final String? organizationHandle;
  final bool? orgIsvoted;

  final String? bloggerId;
  final String? bloggerName;
  final String? bloggerHandle;
  final int? ratings;
  final bool? userIsFollow;
  final String? propertyStatus;
  final bool? orgIsVerified;
  final bool? blogIsVerified;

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
    this.type,
    this.organizationId,
    this.organizationName,
    this.organizationHandle,
    this.bloggerId,
    this.bloggerName,
    this.bloggerHandle,
    this.ratings,
    this.blogIsVoted,
    this.userIsFollow,
    this.orgIsvoted,
    this.propertyStatus,
    this.orgIsVerified,
    this.blogIsVerified,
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
    type: json["type"],

    // 🔥 NEW FIELDS
    organizationId: json["organization_id"],
    organizationName: json["organization_name"],
    organizationHandle: json["organization_handle"],
    bloggerId: json["blogger_id"],
    bloggerName: json["blogger_name"],
    bloggerHandle: json["blogger_handle"],
    ratings: json["ratings"],
    blogIsVoted: json["blog_isvoted"],
    userIsFollow: json["user_is_follow"],
    orgIsvoted: json["org_isvoted"],
    propertyStatus: json["property_status"],
    orgIsVerified: json["org_is_verified"],
    blogIsVerified: json["blog_is_verified"],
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
    "type": type,

    // 🔥 NEW FIELDS
    "organization_id": organizationId,
    "organization_name": organizationName,
    "organization_handle": organizationHandle,
    "blogger_id": bloggerId,
    "blogger_name": bloggerName,
    "blogger_handle": bloggerHandle,
    "ratings": ratings,
    "blog_isvoted": blogIsVoted,
    "user_is_follow": userIsFollow,
    "org_isvoted": orgIsvoted,
    "property_status": propertyStatus,
    "org_is_verified": orgIsVerified,
    "blog_is_verified": blogIsVerified,
  };
}
