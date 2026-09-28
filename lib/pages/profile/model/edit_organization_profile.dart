class OrganizationEditModel {
  final List<Profile> profile;

  OrganizationEditModel({required this.profile});

  factory OrganizationEditModel.fromJson(Map<String, dynamic> json) {
    return OrganizationEditModel(
      profile:
          (json['profile'] as List)
              .map((item) => Profile.fromJson(item))
              .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {'profile': profile.map((item) => item.toJson()).toList()};
  }
}

class Profile {
  final String organizationId;
  final String profilePic;
  final String organizationName;
  final String organizationHandle;
  final int organizationType;
  final String phoneNumber;
  final String emailAddress;
  final String organizationBio;
  final String organizationWebsite;
  final String name;
  final String designation;

  Profile({
    required this.organizationId,
    required this.profilePic,
    required this.organizationName,
    required this.organizationHandle,
    required this.organizationType,
    required this.phoneNumber,
    required this.emailAddress,
    required this.organizationBio,
    required this.organizationWebsite,
    required this.name,
    required this.designation,
  });

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      organizationId: json['organization_id'] ?? '',
      profilePic: json['profile_pic'] ?? '',
      organizationName: json['organization_name'] ?? '',
      organizationHandle: json['organization_handle'] ?? '',
      organizationType: json['organization_type'] ?? 0,
      phoneNumber: json['phone_number'] ?? '',
      emailAddress: json['email_address'] ?? '',
      organizationBio: json['organization_bio'] ?? '',
      organizationWebsite: json['organization_website'] ?? '',
      name: json['name'] ?? '',
      designation: json['designation'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'organization_id': organizationId,
      'profile_pic': profilePic,
      'organization_name': organizationName,
      'organization_handle': organizationHandle,
      'organization_type': organizationType,
      'phone_number': phoneNumber,
      'email_address': emailAddress,
      'organization_bio': organizationBio,
      'organization_website': organizationWebsite,
      'name': name,
      'designation': designation,
    };
  }
}
