class EditUserProfileModel {
  final String? fullName;
  final String? username;
  final String? dob;
  final String? gender;
  final String? profilePic;
  final List<String>? interests;
  final double? latitude;
  final double? longitude;

  EditUserProfileModel({
    this.fullName,
    this.username,
    this.dob,
    this.gender,
    this.profilePic,
    this.interests,
    this.latitude,
    this.longitude,
  });

  factory EditUserProfileModel.fromJson(Map<String, dynamic> json) =>
      EditUserProfileModel(
        fullName: json["full_name"],
        username: json["username"],
        dob: json["dob"], // keeping as String (dd-MM-yyyy)
        gender: json["gender"],
        profilePic: json["profile_pic"],
        interests:
            json["interests"] == null
                ? []
                : List<String>.from(json["interests"]!.map((x) => x)),
        latitude: json["latitude"]?.toDouble(),
        longitude: json["longitude"]?.toDouble(),
      );

  Map<String, dynamic> toJson() => {
    "full_name": fullName,
    "username": username,
    "dob": dob,
    "gender": gender,
    "profile_pic": profilePic,
    "interests":
        interests == null ? [] : List<dynamic>.from(interests!.map((x) => x)),
    "latitude": latitude,
    "longitude": longitude,
  };
}
