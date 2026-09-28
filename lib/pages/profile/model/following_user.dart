class FollowingBlogger {
  final String bloggerId;
  final String bloggerName;
  final String bloggerHandle;
  final String? profilePic;

  const FollowingBlogger({
    required this.bloggerId,
    required this.bloggerName,
    required this.bloggerHandle,
    this.profilePic,
  });

  FollowingBlogger copyWith({
    String? bloggerId,
    String? bloggerName,
    String? bloggerHandle,
    String? profilePic,
  }) {
    return FollowingBlogger(
      bloggerId: bloggerId ?? this.bloggerId,
      bloggerName: bloggerName ?? this.bloggerName,
      bloggerHandle: bloggerHandle ?? this.bloggerHandle,
      profilePic: profilePic ?? this.profilePic,
    );
  }

  factory FollowingBlogger.fromJson(Map<String, dynamic> json) {
    return FollowingBlogger(
      bloggerId: json['blogger_id'] as String,
      bloggerName: json['blogger_name'] as String,
      bloggerHandle: json['blogger_handle'] as String,
      profilePic: json['profile_pic'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'blogger_id': bloggerId,
      'blogger_name': bloggerName,
      'blogger_handle': bloggerHandle,
      'profile_pic': profilePic,
    };
  }

  @override
  String toString() {
    return 'FollowingBlogger(bloggerId: $bloggerId, bloggerName: $bloggerName, bloggerHandle: $bloggerHandle, profilePic: $profilePic)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FollowingBlogger &&
        other.bloggerId == bloggerId &&
        other.bloggerName == bloggerName &&
        other.bloggerHandle == bloggerHandle &&
        other.profilePic == profilePic;
  }

  @override
  int get hashCode =>
      Object.hash(bloggerId, bloggerName, bloggerHandle, profilePic);
}
