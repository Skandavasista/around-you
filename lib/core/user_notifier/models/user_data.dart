class UserData {
  final String? id;
  final String? firstName;
  final String? lastName;
  final String? userType;
  final String? bliveId;
  final DateTime? dob;
  final String? phoneNumber;
  final String? countryCode;
  final String? profileUrl;
  final DateTime? createdAt;
  final String? currentState;
  final String? status;
  final Token? token;
  final String? email;
  final String? organisationEmployeed;
  final String? fleetOrgName;
  final String? organizationId;
  final String? type;
  final UserData? reportingManager;
  UserData({
    this.id,
    this.fleetOrgName,
    this.firstName,
    this.lastName,
    this.userType,
    this.bliveId,
    this.dob,
    this.phoneNumber,
    this.countryCode,
    this.profileUrl,
    this.createdAt,
    this.currentState,
    this.status,
    this.token,
    this.organisationEmployeed,
    this.organizationId,
    this.email,
    this.type,
    this.reportingManager,
  });

  factory UserData.fromJson(Map<String, dynamic> json) => UserData(
        organisationEmployeed: json['orgEmployeeId'],
        fleetOrgName: json['fleetOrgName'],
        id: json["id"],
        firstName: json["firstName"],
        lastName: json["lastName"],
        userType: json["userType"],
        bliveId: json["bliveId"],
        dob: json["dob"] == null ? null : DateTime.parse(json["dob"]),
        phoneNumber: json["phoneNumber"],
        countryCode: json["countryCode"],
        profileUrl: json["profileUrl"],
        createdAt: json["createdAt"] == null
            ? null
            : DateTime.parse(json["createdAt"]),
        currentState: json["currentState"],
        status: json["status"],
        email: json["email"],
        token: json["token"] == null ? null : Token.fromJson(json["token"]),
        organizationId: json["organizationId"],
        type: json["type"],
        reportingManager: json["reportingManager"] == null
            ? null
            : UserData.fromJson(json["reportingManager"]),
      );

  Map<String, dynamic> toJson() => {
        'orgEmployeeId': organisationEmployeed,
        "id": id,
        "fleetOrgName": fleetOrgName,
        "firstName": firstName,
        "lastName": lastName,
        "userType": userType,
        "bliveId": bliveId,
        "dob": dob,
        "phoneNumber": phoneNumber,
        "countryCode": countryCode,
        "profileUrl": profileUrl,
        "createdAt": createdAt?.toIso8601String(),
        "currentState": currentState,
        "status": status,
        "token": token?.toJson(),
        "organizationId": organizationId,
        "email": email,
        "type": type,
        "reportingManager": reportingManager?.toJson(),
      };
}

class Token {
  final String? accessToken;
  final String? refreshToken;

  Token({
    this.accessToken,
    this.refreshToken,
  });

  factory Token.fromJson(Map<String, dynamic> json) => Token(
        accessToken: json["accessToken"],
        refreshToken: json["refreshToken"],
      );

  Map<String, dynamic> toJson() => {
        "accessToken": accessToken,
        "refreshToken": refreshToken,
      };
}
