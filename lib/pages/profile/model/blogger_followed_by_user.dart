class BloggerFollowedByUser {
  final String userId;
  final String fullName;
  final String username;
  final String profilePic;

  BloggerFollowedByUser({
    required this.userId,
    required this.fullName,
    required this.username,
    required this.profilePic,
  });

  factory BloggerFollowedByUser.fromJson(Map<String, dynamic> json) {
    return BloggerFollowedByUser(
      userId: json['user_id'] ?? '',
      fullName: json['full_name'] ?? '',
      username: json['username'] ?? '',
      profilePic: json['profile_pic'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'full_name': fullName,
      'username': username,
      'profile_pic': profilePic,
    };
  }
}
