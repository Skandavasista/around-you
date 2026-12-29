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
  final String? registeredLocation;
  final double? latitude;
  final double? longitude;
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
    this.registeredLocation,
    this.latitude,
    this.longitude,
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
      registeredLocation: _readRegisteredLocation(json),
      latitude: _readCoordinate(json['latitude'], 90),
      longitude: _readCoordinate(json['longitude'], 180),
      organizationType: json['organization_type'] ?? 0,
      phoneNumber: json['phone_number'] ?? '',
      emailAddress: json['email_address'] ?? '',
      organizationBio: json['organization_bio'] ?? '',
      organizationWebsite: json['organization_website'] ?? '',
      name: json['name'] ?? '',
      designation: json['designation'] ?? '',
    );
  }

  // Accept numeric values or numeric strings, but reject invalid coordinates.
  static double? _readCoordinate(dynamic value, double limit) {
    final parsed = value is num
        ? value.toDouble()
        : value is String
            ? double.tryParse(value.trim())
            : null;
    if (parsed == null || !parsed.isFinite || parsed.abs() > limit) {
      return null;
    }
    return parsed;
  }

  // Accept the registered address only, not the device's current location.
  static String? _readRegisteredLocation(Map<String, dynamic> json) {
    for (final key in ['registeredLocation', 'registered_location']) {
      final value = json[key];
      if (value is String && value.trim().isNotEmpty) {
        return value.trim();
      }
    }
    return null;
  }

  Map<String, dynamic> toJson() {
    return {
      'organization_id': organizationId,
      'profile_pic': profilePic,
      'organization_name': organizationName,
      'organization_handle': organizationHandle,
      if (registeredLocation != null) 'registeredLocation': registeredLocation,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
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
