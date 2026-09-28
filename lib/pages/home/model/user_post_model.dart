/// Abstract class for handling mixed types in one list
abstract class FeedItem {}

/// ----------------------
/// UserPostModel Model
/// ----------------------
class UserPostModel extends FeedItem {
  final String? userId;
  final String? username;
  final String? profilePic;
  final String? fullName;
  final bool? isUserVoted;
  final bool? isUserUpvoted;
  final String? postId;
  final String? caption;
  final String? language;
  final List<String> mediaFiles;
  final int? postType;
  final double? latitude;
  final double? longitude;
  final int? emergencyType;
  final int? status;
  final String? emotionalTag;
  final String? placeName;
  final DateTime? datetime;
  final int? totalComments;
  final int? totalUpvotes;
  final bool? userSavedPost;

  UserPostModel({
    this.userId,
    this.username,
    this.profilePic,
    this.fullName,
    this.isUserVoted,
    this.isUserUpvoted,
    this.postId,
    this.caption,
    this.language,
    this.mediaFiles = const [],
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
  });

  factory UserPostModel.fromJson(Map<String, dynamic> json) {
    return UserPostModel(
      userId: json['user_id'],
      username: json['username'],
      profilePic: json['profile_pic'],
      fullName: json['full_name'],
      isUserVoted: json['is_user_voted'],
      isUserUpvoted: json['is_user_upvoted'],
      postId: json['post_id'],
      caption: json['caption'],
      language: json['language'],
      mediaFiles: List<String>.from(json['media_files'] ?? []),
      postType: json['post_type'],
      latitude: json['latitude']?.toDouble(),
      longitude: json['longitude']?.toDouble(),
      emergencyType: json['emergency_type'],
      status: json['status'],
      emotionalTag: json['emotional_tag']?.toString(),
      placeName: json['place_name'],
      datetime:
          json['datetime'] != null ? DateTime.parse(json['datetime']) : null,
      totalComments: json['total_comments'],
      totalUpvotes: json['total_upvotes'],
      userSavedPost: json['user_saved_post'],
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
      'datetime': datetime?.toIso8601String(),
      'total_comments': totalComments,
      'total_upvotes': totalUpvotes,
      'user_saved_post': userSavedPost,
    };
  }
}

/// ----------------------
/// LocationData Model
/// ----------------------
class LocationData extends FeedItem {
  final double latitude;
  final double longitude;
  final String placeName;

  LocationData({
    required this.latitude,
    required this.longitude,
    required this.placeName,
  });

  factory LocationData.fromJson(Map<String, dynamic> json) {
    return LocationData(
      latitude: json['latitude']?.toDouble() ?? 0.0,
      longitude: json['longitude']?.toDouble() ?? 0.0,
      placeName: json['place_name'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'latitude': latitude,
      'longitude': longitude,
      'place_name': placeName,
    };
  }
}
