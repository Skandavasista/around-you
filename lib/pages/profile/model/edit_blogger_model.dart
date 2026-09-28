class EditBlogger {
  final String bloggerId;
  final String bloggerName;
  final String bloggerHandle;
  final String profilePic;
  final String bloggerMail;
  final String bloggerBio;
  final bool? blogIsVerified;

  EditBlogger({
    required this.bloggerId,
    required this.bloggerName,
    required this.bloggerHandle,
    required this.profilePic,
    required this.bloggerMail,
    required this.bloggerBio,
    this.blogIsVerified,
  });

  factory EditBlogger.fromJson(Map<String, dynamic> json) {
    return EditBlogger(
      bloggerId: json['blogger_id'] ?? '',
      bloggerName: json['blogger_name'] ?? '',
      bloggerHandle: json['blogger_handle'] ?? '',
      profilePic: json['profile_pic'] ?? '',
      bloggerMail: json['blogger_mail'] ?? '',
      bloggerBio: json['blogger_bio'] ?? '',
      blogIsVerified: json['blog_is_verified'],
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
      'blog_is_verified': blogIsVerified,
    };
  }
}

class EditBloggerResponse {
  final List<EditBlogger> profile;

  EditBloggerResponse({required this.profile});

  factory EditBloggerResponse.fromJson(Map<String, dynamic> json) {
    var list = json['profile'] as List<dynamic>? ?? [];
    List<EditBlogger> bloggers =
        list.map((e) => EditBlogger.fromJson(e)).toList();
    return EditBloggerResponse(profile: bloggers);
  }

  Map<String, dynamic> toJson() {
    return {'profile': profile.map((e) => e.toJson()).toList()};
  }
}
