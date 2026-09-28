class UserLeaderShipModel {
  final String userId;
  final String username;
  final String fullName;
  final String profilePic;
  final int memoriesDropped;

  const UserLeaderShipModel({
    required this.userId,
    required this.username,
    required this.fullName,
    required this.profilePic,
    required this.memoriesDropped,
  });

  factory UserLeaderShipModel.fromJson(Map<String, dynamic> json) =>
      UserLeaderShipModel(
        userId: json['user_id'] as String? ?? '',
        username: json['username'] as String? ?? '',
        fullName: json['full_name'] as String? ?? '',
        profilePic: json['profile_pic'] as String? ?? '',
        memoriesDropped: (json['memories_dropped'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toJson() => {
    'user_id': userId,
    'username': username,
    'full_name': fullName,
    'profile_pic': profilePic,
    'memories_dropped': memoriesDropped,
  };

  UserLeaderShipModel copyWith({
    String? userId,
    String? username,
    String? fullName,
    String? profilePic,
    int? memoriesDropped,
  }) {
    return UserLeaderShipModel(
      userId: userId ?? this.userId,
      username: username ?? this.username,
      fullName: fullName ?? this.fullName,
      profilePic: profilePic ?? this.profilePic,
      memoriesDropped: memoriesDropped ?? this.memoriesDropped,
    );
  }
}
