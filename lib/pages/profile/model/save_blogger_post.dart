import 'dart:convert';

class SaveBloggerModel {
  final String postId;
  final String bloggerId;
  final String bloggerName;
  final String bloggerHandle;
  final String profilePic;
  final bool isUserVoted;
  final bool? isUserUpvoted;
  final String caption;
  final String language;
  final List<String> mediaFiles;
  final int postType;
  final String placeName;
  final DateTime datetime;
  final int totalComments;
  final int totalUpvotes;
  final double latitude;
  final double longitude;
  final int ratings;
  final bool userIsFollow;
  final bool userSavedPost;
  final DateTime? savedAt;
  final bool? blogIsVerified;

  SaveBloggerModel({
    required this.postId,
    required this.bloggerId,
    required this.bloggerName,
    required this.bloggerHandle,
    required this.profilePic,
    required this.isUserVoted,
    required this.isUserUpvoted,
    required this.caption,
    required this.language,
    required this.mediaFiles,
    required this.postType,
    required this.placeName,
    required this.datetime,
    required this.totalComments,
    required this.totalUpvotes,
    required this.latitude,
    required this.longitude,
    required this.ratings,
    required this.userIsFollow,
    required this.userSavedPost,
    required this.savedAt,
    this.blogIsVerified,
  });

  factory SaveBloggerModel.fromJson(Map<String, dynamic> json) {
    return SaveBloggerModel(
      postId: json['post_id'] ?? '',
      bloggerId: json['blogger_id'] ?? '',
      bloggerName: json['blogger_name'] ?? '',
      bloggerHandle: json['blogger_handle'] ?? '',
      profilePic: json['profile_pic'] ?? '',
      isUserVoted: json['is_user_voted'] ?? false,
      isUserUpvoted: json['is_user_upvoted'],
      caption: json['caption'] ?? '',
      language: json['language'] ?? 'en',
      mediaFiles: List<String>.from(json['media_files'] ?? []),
      postType: json['post_type'] ?? 0,
      placeName: json['place_name'] ?? '',
      datetime: DateTime.tryParse(json['datetime'] ?? '') ?? DateTime.now(),
      totalComments: json['total_comments'] ?? 0,
      totalUpvotes: json['total_upvotes'] ?? 0,
      latitude: (json['latitude'] ?? 0).toDouble(),
      longitude: (json['longitude'] ?? 0).toDouble(),
      ratings: json['ratings'] ?? 0,
      userIsFollow: json['user_is_follow'] ?? false,
      userSavedPost: json['user_saved_post'] ?? false,
      savedAt:
          json['saved_at'] != null ? DateTime.tryParse(json['saved_at']) : null,
      blogIsVerified: json['blog_is_verified'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'post_id': postId,
      'blogger_id': bloggerId,
      'blogger_name': bloggerName,
      'blogger_handle': bloggerHandle,
      'profile_pic': profilePic,
      'is_user_voted': isUserVoted,
      'is_user_upvoted': isUserUpvoted,
      'caption': caption,
      'language': language,
      'media_files': mediaFiles,
      'post_type': postType,
      'place_name': placeName,
      'datetime': datetime.toIso8601String(),
      'total_comments': totalComments,
      'total_upvotes': totalUpvotes,
      'latitude': latitude,
      'longitude': longitude,
      'ratings': ratings,
      'user_is_follow': userIsFollow,
      'user_saved_post': userSavedPost,
      'saved_at': savedAt?.toIso8601String(),
      'blog_is_verified': blogIsVerified,
    };
  }

  static List<SaveBloggerModel> listFromJson(String str) {
    final jsonData = json.decode(str) as List<dynamic>;
    return jsonData.map((e) => SaveBloggerModel.fromJson(e)).toList();
  }
}
