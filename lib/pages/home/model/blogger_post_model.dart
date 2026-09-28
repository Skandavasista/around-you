class BloggerPostModel {
  final String? postId;
  final String? organizationId;
  final bool? orgIsVoted;
  final String? organizationName;
  final String? organizationHandle;
  final String? profilePic;
  final String? caption;
  final String? language;
  final List<String>? mediaFiles;
  final int? postType;
  final DateTime? dateTime;
  final int? totalComments;
  final int? totalUpvotes;
  final int? ratings;
  final String? bloggerName;
  final String? bloggerPostHandle;
  final bool? blogIsVoted;
  final bool? userSavedPost;
  final String? placeName;
  final bool? blogIsVerified;

  const BloggerPostModel({
    this.postId,
    this.organizationId,
    this.orgIsVoted,
    this.organizationName,
    this.organizationHandle,
    this.profilePic,
    this.caption,
    this.language,
    this.mediaFiles,
    this.postType,
    this.dateTime,
    this.totalComments,
    this.totalUpvotes,
    this.ratings,
    this.bloggerName,
    this.bloggerPostHandle,
    this.blogIsVoted,
    this.userSavedPost,
    this.placeName,
    this.blogIsVerified,
  });

  BloggerPostModel copyWith({
    String? postId,
    String? organizationId,
    bool? orgIsVoted,
    String? organizationName,
    String? organizationHandle,
    String? profilePic,
    String? caption,
    String? language,
    List<String>? mediaFiles,
    int? postType,
    DateTime? dateTime,
    int? totalComments,
    int? totalUpvotes,
    int? ratings,
    String? bloggerName,
    String? bloggerPostHandle,
    bool? blogIsVoted,
    bool? userSavedPost,
    String? placeName,
    bool? blogIsVerified,
  }) {
    return BloggerPostModel(
      postId: postId ?? this.postId,
      organizationId: organizationId ?? this.organizationId,
      orgIsVoted: orgIsVoted ?? this.orgIsVoted,
      organizationName: organizationName ?? this.organizationName,
      organizationHandle: organizationHandle ?? this.organizationHandle,
      profilePic: profilePic ?? this.profilePic,
      caption: caption ?? this.caption,
      language: language ?? this.language,
      mediaFiles: mediaFiles ?? this.mediaFiles,
      postType: postType ?? this.postType,
      dateTime: dateTime ?? this.dateTime,
      totalComments: totalComments ?? this.totalComments,
      totalUpvotes: totalUpvotes ?? this.totalUpvotes,
      ratings: ratings ?? this.ratings,
      bloggerName: bloggerName ?? this.bloggerName,
      bloggerPostHandle: bloggerPostHandle ?? this.bloggerPostHandle,
      blogIsVoted: blogIsVoted ?? this.blogIsVoted,
      userSavedPost: userSavedPost ?? this.userSavedPost,
      placeName: placeName ?? this.placeName,
      blogIsVerified: blogIsVerified ?? this.blogIsVerified,
    );
  }

  factory BloggerPostModel.fromJson(Map<String, dynamic> json) {
    return BloggerPostModel(
      postId: json["post_id"] as String?,
      organizationId: json["organization_id"] as String?,
      orgIsVoted: json["org_isvoted"] as bool?,
      organizationName: json["organization_name"] as String?,
      organizationHandle: json["organization_handle"] as String?,
      profilePic: json["profile_pic"] as String?,
      caption: json["caption"] as String?,
      language: json["language"] as String?,
      mediaFiles:
          (json["media_files"] as List<dynamic>?)
              ?.map((x) => x.toString())
              .toList(),
      postType: json["post_type"] as int?,
      dateTime:
          json["datetime"] != null
              ? DateTime.tryParse(json["datetime"].toString())
              : null,
      totalComments: json["total_comments"] as int?,
      totalUpvotes: json["total_upvotes"] as int?,
      ratings: json["ratings"] as int?,
      bloggerName: json["blogger_name"] as String?,
      bloggerPostHandle: json["blogger_handle"] as String?,
      blogIsVoted: json["blog_isvoted"] as bool?,
      userSavedPost: json["user_saved_post"] as bool?,
      placeName: json["place_name"] as String?,
      blogIsVerified: json["blog_is_verified"] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "post_id": postId,
      "organization_id": organizationId,
      "org_isvoted": orgIsVoted,
      "organization_name": organizationName,
      "organization_handle": organizationHandle,
      "profile_pic": profilePic,
      "caption": caption,
      "language": language,
      "media_files": mediaFiles,
      "post_type": postType,
      "datetime": dateTime?.toIso8601String(),
      "total_comments": totalComments,
      "total_upvotes": totalUpvotes,
      "ratings": ratings,
      "blogger_name": bloggerName,
      "blogger_handle": bloggerPostHandle,
      "blog_isvoted": blogIsVoted,
      "user_saved_post": userSavedPost,
      "place_name": placeName,
      "blog_is_verified": blogIsVerified,
    };
  }
}
