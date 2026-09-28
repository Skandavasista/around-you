import 'dart:convert';

class SaveOrganizationPostModel {
  final String postId;
  final bool isUserVoted;
  final bool? isUserUpvoted;
  final String organizationId;
  final String organizationName;
  final String organizationHandle;
  final String profilePic;
  final String caption;
  final String language;
  final List<String> mediaFiles;
  final int postType;
  final DateTime datetime;
  final int totalComments;
  final int totalUpvotes;
  final double latitude;
  final double longitude;
  final bool userSavedPost;
  final DateTime? savedAt;
  final String? propertyStatus;
  final bool? orgIsVerified;

  SaveOrganizationPostModel({
    required this.postId,
    required this.isUserVoted,
    required this.isUserUpvoted,
    required this.organizationId,
    required this.organizationName,
    required this.organizationHandle,
    required this.profilePic,
    required this.caption,
    required this.language,
    required this.mediaFiles,
    required this.postType,
    required this.datetime,
    required this.totalComments,
    required this.totalUpvotes,
    required this.latitude,
    required this.longitude,
    required this.userSavedPost,
    required this.savedAt,
    this.propertyStatus,
    this.orgIsVerified,
  });

  factory SaveOrganizationPostModel.fromJson(Map<String, dynamic> json) {
    return SaveOrganizationPostModel(
      postId: json['post_id'] ?? '',
      isUserVoted: json['is_user_voted'] ?? false,
      isUserUpvoted: json['is_user_upvoted'],
      organizationId: json['organization_id'] ?? '',
      organizationName: json['organization_name'] ?? '',
      organizationHandle: json['organization_handle'] ?? '',
      profilePic: json['profile_pic'] ?? '',
      caption: json['caption'] ?? '',
      language: json['language'] ?? 'en',
      mediaFiles: List<String>.from(json['media_files'] ?? []),
      postType: json['post_type'] ?? 0,
      datetime: DateTime.tryParse(json['datetime'] ?? '') ?? DateTime.now(),
      totalComments: json['total_comments'] ?? 0,
      totalUpvotes: json['total_upvotes'] ?? 0,
      latitude: (json['latitude'] ?? 0).toDouble(),
      longitude: (json['longitude'] ?? 0).toDouble(),
      userSavedPost: json['user_saved_post'] ?? false,
      propertyStatus: json['property_status'],
      orgIsVerified: json['org_is_verified'],

      savedAt:
          json['saved_at'] != null ? DateTime.tryParse(json['saved_at']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'post_id': postId,
      'is_user_voted': isUserVoted,
      'is_user_upvoted': isUserUpvoted,
      'organization_id': organizationId,
      'organization_name': organizationName,
      'organization_handle': organizationHandle,
      'profile_pic': profilePic,
      'caption': caption,
      'language': language,
      'media_files': mediaFiles,
      'post_type': postType,
      'datetime': datetime.toIso8601String(),
      'total_comments': totalComments,
      'total_upvotes': totalUpvotes,
      'latitude': latitude,
      'longitude': longitude,
      'user_saved_post': userSavedPost,
      'saved_at': savedAt?.toIso8601String(),
      'property_status': propertyStatus,
      'org_is_verified': orgIsVerified,
    };
  }

  static List<SaveOrganizationPostModel> listFromJson(String str) {
    final jsonData = json.decode(str) as List<dynamic>;
    return jsonData.map((e) => SaveOrganizationPostModel.fromJson(e)).toList();
  }
}
