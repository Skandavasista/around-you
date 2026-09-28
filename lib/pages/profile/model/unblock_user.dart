 

class UnblockUserModel {
  final String? userId;
  final String? username;
  final String? fullname;
  final String? profilePic;
  final String? userType;

  UnblockUserModel({
    this.userId,
    this.username,
    this.fullname,
    this.profilePic,
    this.userType,
  });

  UnblockUserModel copyWith({
    String? userId,
    String? username,
    String? fullname,
    String? profilePic,
    String? userType,
  }) => UnblockUserModel(
    userId: userId ?? this.userId,
    username: username ?? this.username,
    fullname: fullname ?? this.fullname,
    profilePic: profilePic ?? this.profilePic,
    userType: userType ?? this.userType,
  );

  factory UnblockUserModel.fromJson(Map<String, dynamic> json) =>
      UnblockUserModel(
        userId: json["entity_id"],
        username: json["entity_name"],
        fullname: json["entity_fullname"],
        profilePic: json["profile_pic"],
        userType: json["entity_type"],
      );

  Map<String, dynamic> toJson() => {
    "entity_id": userId,
    "entity_name": username,
    "entity_fullname": fullname,
    "profile_pic": profilePic,
    "entity_type": userType,
  };
}
