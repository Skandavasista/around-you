import 'dart:convert';

class SaveUserPostModel {
  final String userId;
  final String username;
  final String profilePic;
  final String fullName;
  final bool isUserVoted;
  final bool? isUserUpvoted;
  final String postId;
  final String caption;
  final String language;
  final List<String> mediaFiles;
  final int postType;
  final double? latitude;
  final double? longitude;
  final int? emergencyType;
  final int? status;
  final int? emotionalTag;
  final String? placeName;
  final DateTime datetime;
  final int totalComments;
  final int totalUpvotes;
  final bool userSavedPost;
  final DateTime? savedAt;

  SaveUserPostModel({
    required this.userId,
    required this.username,
    required this.profilePic,
    required this.fullName,
    required this.isUserVoted,
    required this.isUserUpvoted,
    required this.postId,
    required this.caption,
    required this.language,
    required this.mediaFiles,
    required this.postType,
    this.latitude,
    this.longitude,
    this.emergencyType,
    this.status,
    this.emotionalTag,
    this.placeName,
    required this.datetime,
    required this.totalComments,
    required this.totalUpvotes,
    required this.userSavedPost,
    required this.savedAt,
  });

  factory SaveUserPostModel.fromJson(Map<String, dynamic> json) {
    return SaveUserPostModel(
      userId: json['user_id'] ?? '',
      username: json['username'] ?? '',
      profilePic: json['profile_pic'] ?? '',
      fullName: json['full_name'] ?? '',
      isUserVoted: json['is_user_voted'] ?? false,
      isUserUpvoted: json['is_user_upvoted'],
      postId: json['post_id'] ?? '',
      caption: json['caption'] ?? '',
      language: json['language'] ?? 'en',
      mediaFiles: List<String>.from(json['media_files'] ?? []),
      postType: json['post_type'] ?? 0,
      latitude:
          json['latitude'] != null
              ? (json['latitude'] as num).toDouble()
              : null,
      longitude:
          json['longitude'] != null
              ? (json['longitude'] as num).toDouble()
              : null,
      emergencyType: json['emergency_type'],
      status: json['status'],
      emotionalTag: json['emotional_tag'],
      placeName: json['place_name'],
      datetime: DateTime.tryParse(json['datetime'] ?? '') ?? DateTime.now(),
      totalComments: json['total_comments'] ?? 0,
      totalUpvotes: json['total_upvotes'] ?? 0,
      userSavedPost: json['user_saved_post'] ?? false,
      savedAt:
          json['saved_at'] != null ? DateTime.tryParse(json['saved_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'username': username,
      'profile_pic': profilePic,
      'full_name': fullName,
      'is_user_voted': isUserVoted,
      'is_user_upvoted': isUserUpvoted,
      'post_id': postId,
      'caption': caption,
      'language': language,
      'media_files': mediaFiles,
      'post_type': postType,
      'latitude': latitude,
      'longitude': longitude,
      'emergency_type': emergencyType,
      'status': status,
      'emotional_tag': emotionalTag,
      'place_name': placeName,
      'datetime': datetime.toIso8601String(),
      'total_comments': totalComments,
      'total_upvotes': totalUpvotes,
      'user_saved_post': userSavedPost,
      'saved_at': savedAt?.toIso8601String(),
    };
  }

  static List<SaveUserPostModel> listFromJson(String str) {
    final jsonData = json.decode(str) as List<dynamic>;
    return jsonData.map((e) => SaveUserPostModel.fromJson(e)).toList();
  }
}
