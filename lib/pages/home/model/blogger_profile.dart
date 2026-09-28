class BloggersProfileResponse {
  final List<BloggersProfileModel> profile;

  const BloggersProfileResponse({required this.profile});

  factory BloggersProfileResponse.fromJson(Map<String, dynamic> json) {
    return BloggersProfileResponse(
      profile:
          (json['profile'] as List<dynamic>)
              .map(
                (e) => BloggersProfileModel.fromJson(e as Map<String, dynamic>),
              )
              .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {'profile': profile.map((e) => e.toJson()).toList()};
  }
}

class BloggersProfileModel {
  final String bloggerId;
  final String bloggerName;
  final String bloggerHandle;
  final String? profilePic;
  final String? bloggerMail;
  final String? bloggerBio;
  final int totalPosts;
  final int followers;
  final bool? blogIsVerified;

  const BloggersProfileModel({
    required this.bloggerId,
    required this.bloggerName,
    required this.bloggerHandle,
    this.profilePic,
    this.bloggerMail,
    this.bloggerBio,
    this.totalPosts = 0,
    this.followers = 0,
    this.blogIsVerified,
  });

  factory BloggersProfileModel.fromJson(Map<String, dynamic> json) {
    return BloggersProfileModel(
      bloggerId: json['blogger_id'] as String,
      bloggerName: json['blogger_name'] as String,
      bloggerHandle: json['blogger_handle'] as String,
      profilePic: json['profile_pic'] as String?,
      bloggerMail: json['blogger_mail'] as String?,
      bloggerBio: json['blogger_bio'] as String?,
      totalPosts: (json['total_posts'] ?? 0) as int,
      followers: (json['followers'] ?? 0) as int,
      blogIsVerified: json['blog_is_verified'] as bool?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'blogger_id': bloggerId,
      'blogger_name': bloggerName,
      'blogger_handle': bloggerHandle,
      'profile_pic': profilePic,
      'blogger_mail': bloggerMail,
      'blogger_bio': bloggerBio,
      'total_posts': totalPosts,
      'followers': followers,
      'blog_is_verified': blogIsVerified,
    };
  }
}
