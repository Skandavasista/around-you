class UserProfileModel {
  final List<Profile>? profile;
  final List<UserPost>? posts;

  UserProfileModel({this.profile, this.posts});

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      profile:
          (json['profile'] as List<dynamic>?)
              ?.map((e) => Profile.fromJson(e))
              .toList(),
      posts:
          (json['posts'] as List<dynamic>?)
              ?.map((e) => UserPost.fromJson(e))
              .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
    'profile': profile?.map((e) => e.toJson()).toList(),
    'posts': posts?.map((e) => e.toJson()).toList(),
  };

  UserProfileModel copyWith({List<Profile>? profile, List<UserPost>? posts}) {
    return UserProfileModel(
      profile: profile ?? this.profile,
      posts: posts ?? this.posts,
    );
  }
}

class Profile {
  final String? userId;
  final String? username;
  final String? fullName;
  final String? profilePic;
  final int? numberOfPosts;
  final int? myFollowedBloggers;

  Profile({
    this.userId,
    this.username,
    this.fullName,
    this.profilePic,
    this.numberOfPosts,
    this.myFollowedBloggers,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      userId: json['user_id'],
      username: json['username'],
      fullName: json['full_name'],
      profilePic: json['profile_pic'],
      numberOfPosts: json['number_of_posts'],
      myFollowedBloggers: json['my_followed_bloggers'],
    );
  }

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'username': username,
    'full_name': fullName,
    'profile_pic': profilePic,
    'number_of_posts': numberOfPosts,
    'my_followed_bloggers': myFollowedBloggers,
  };

  Profile copyWith({
    String? userId,
    String? username,
    String? fullName,
    String? profilePic,
    int? numberOfPosts,
    int? myFollowedBloggers,
  }) {
    return Profile(
      userId: userId ?? this.userId,
      username: username ?? this.username,
      fullName: fullName ?? this.fullName,
      profilePic: profilePic ?? this.profilePic,
      numberOfPosts: numberOfPosts ?? this.numberOfPosts,
      myFollowedBloggers: myFollowedBloggers ?? this.myFollowedBloggers,
    );
  }
}

class UserPost {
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
  final dynamic emergencyType;
  final int? status;
  final dynamic emotionalTag;
  final String? placeName;
  final DateTime? datetime;
  final int? totalComments;
  final int? totalUpvotes;
  final bool? userSavedPost;
  final bool? isEditable;

  UserPost({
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

  factory UserPost.fromJson(Map<String, dynamic> json) {
    return UserPost(
      userId: json['user_id'],
      username: json['username'],
      profilePic: json['profile_pic'],
      fullName: json['full_name'],
      isUserVoted: json['is_user_voted'],
      isUserUpvoted: json['is_user_upvoted'],
      postId: json['post_id'],
      caption: json['caption'],
      language: json['language'],
      mediaFiles:
          (json['media_files'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList(),
      postType: json['post_type'],
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      emergencyType: json['emergency_type'],
      status: json['status'],
      emotionalTag: json['emotional_tag'],
      placeName: json['place_name'],
      datetime:
          json['datetime'] != null ? DateTime.tryParse(json['datetime']) : null,
      totalComments: json['total_comments'],
      totalUpvotes: json['total_upvotes'],
      userSavedPost: json['user_saved_post'],
      isEditable: json['is_editable'],
    );
  }

  Map<String, dynamic> toJson() => {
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
    'datetime': datetime,
    'total_comments': totalComments,
    'total_upvotes': totalUpvotes,
    'user_saved_post': userSavedPost,
    'is_editable': isEditable,
  };

  UserPost copyWith({
    String? userId,
    String? username,
    String? profilePic,
    String? fullName,
    bool? isUserVoted,
    bool? isUserUpvoted,
    String? postId,
    String? caption,
    String? language,
    List<String>? mediaFiles,
    int? postType,
    double? latitude,
    double? longitude,
    dynamic emergencyType,
    dynamic status,
    dynamic emotionalTag,
    String? placeName,
    DateTime? datetime,
    int? totalComments,
    int? totalUpvotes,
    bool? userSavedPost,
    bool? isEditable,
  }) {
    return UserPost(
      userId: userId ?? this.userId,
      username: username ?? this.username,
      profilePic: profilePic ?? this.profilePic,
      fullName: fullName ?? this.fullName,
      isUserVoted: isUserVoted ?? this.isUserVoted,
      isUserUpvoted: isUserUpvoted ?? this.isUserUpvoted,
      postId: postId ?? this.postId,
      caption: caption ?? this.caption,
      language: language ?? this.language,
      mediaFiles: mediaFiles ?? this.mediaFiles,
      postType: postType ?? this.postType,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      emergencyType: emergencyType ?? this.emergencyType,
      status: status ?? this.status,
      emotionalTag: emotionalTag ?? this.emotionalTag,
      placeName: placeName ?? this.placeName,
      datetime: datetime ?? this.datetime,
      totalComments: totalComments ?? this.totalComments,
      totalUpvotes: totalUpvotes ?? this.totalUpvotes,
      userSavedPost: userSavedPost ?? this.userSavedPost,
      isEditable: isEditable ?? this.isEditable,
    );
  }
}
