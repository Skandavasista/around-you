import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/create_post/model/generated_preassigned_model.dart';
import 'package:around_you/pages/onboarding/model/suggest_user_model.dart';
import 'package:around_you/shared/widgets/textfield/custom_text_field_with_label.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Availability state of the currently-typed username / handle.
/// Drives the field's check icon + message and gates the Continue button.
enum NameAvailability { idle, checking, available, taken, error }

class OnboardingState extends Equatable {
  final ApiStatus googleLoginApiStatus;
  final ApiStatus appleLoginApiStatus;
  final NameAvailability nameAvailability;
  final int whatBringIndex;
  final FieldState<TextEditingController> nameController;
  final FieldState<TextEditingController> genderController;
  final FieldState<TextEditingController> dobController;
  final FieldState<TextEditingController> usernameController;
  final ApiStatus suggestUserNameApiStatus;
  final ApiStatus assignRoleApiStatus;
  final ApiStatus basicDetailApiStatus;
  final ApiStatus updateUserApiStatus;
  final ApiStatus createPostApiStatus;
  final ApiStatus adultContentApiStatus;
  final SuggestUserNameModel? suggestUserNameModel;
  final List<String> selectedInterse;
  final String selectedProfilePicPath;
  final GenratePreAssignedUrlModel? genratePreAssignedUrlModel;
  final FieldState<TextEditingController> companyName;
  final FieldState<TextEditingController> companyEmail;
  final FieldState<TextEditingController> companyPhoneNumber;
  final FieldState<TextEditingController> companyHandle;
  final FieldState<String> companyType;
  final int companyTypeIndex;
  final FieldState<TextEditingController> companyBio;
  final ApiStatus companyProfileApiStatus;
  final FieldState<TextEditingController> companyWebsiteUrl;
  final FieldState<TextEditingController> companyContactPersonName;
  final FieldState<String> designationType;
  final ApiStatus additionalInfoApiStatus;
  final bool containAdultContent;

  /// True while a newly picked profile photo is still being uploaded or
  /// scanned for adult content.
  ///
  /// Submit buttons stay locked for this whole window. Gating only on
  /// [containAdultContent] was not enough: that flag is false until the scan
  /// answers, so anyone tapping Continue quickly got past an unscanned photo.
  /// It also covers the upload itself — pressing Continue mid-upload saved the
  /// previous URL, which is why a perfectly normal photo change appeared not
  /// to take effect.
  ///
  /// A computed getter, not a field, so copyWith/props/the constructor are
  /// untouched. Both statuses always settle on success or failed, so this can
  /// never latch on.
  bool get profilePhotoScanPending =>
      createPostApiStatus.isLoading || adultContentApiStatus.isLoading;
  final List<String> suggestion;
  final FieldState<TextEditingController> orgPlaceController;
  final LatLng? orgSelectedLocation;
  /// True while resolving a manually typed org address to lat/lng (geocoding).
  final bool manualOrgGeocodeLoading;
  OnboardingState({
    required this.googleLoginApiStatus,
    required this.appleLoginApiStatus,
    this.nameAvailability = NameAvailability.idle,
    required this.whatBringIndex,
    required this.dobController,
    required this.genderController,
    required this.nameController,
    required this.usernameController,
    required this.suggestUserNameApiStatus,
    required this.assignRoleApiStatus,
    required this.basicDetailApiStatus,
    required this.updateUserApiStatus,
    this.suggestUserNameModel,
    required this.selectedInterse,
    required this.createPostApiStatus,
    required this.selectedProfilePicPath,
    this.genratePreAssignedUrlModel,
    required this.adultContentApiStatus,
    required this.companyBio,
    required this.companyEmail,
    required this.companyHandle,
    required this.companyName,
    required this.companyPhoneNumber,
    required this.companyType,
    required this.companyTypeIndex,
    required this.companyProfileApiStatus,
    required this.companyContactPersonName,
    required this.companyWebsiteUrl,
    required this.designationType,
    required this.additionalInfoApiStatus,
    required this.containAdultContent,
    required this.suggestion,
    required this.orgPlaceController,
    this.orgSelectedLocation,
    this.manualOrgGeocodeLoading = false,
  });
  factory OnboardingState.init() {
    return OnboardingState(
      googleLoginApiStatus: ApiStatus.int,
      appleLoginApiStatus: ApiStatus.int,
      nameAvailability: NameAvailability.idle,
      whatBringIndex: -1,
      nameController: FieldState.initial(value: TextEditingController()),
      dobController: FieldState.initial(value: TextEditingController()),
      genderController: FieldState.initial(value: TextEditingController()),
      usernameController: FieldState.initial(value: TextEditingController()),
      suggestUserNameApiStatus: ApiStatus.int,
      assignRoleApiStatus: ApiStatus.int,
      basicDetailApiStatus: ApiStatus.int,
      updateUserApiStatus: ApiStatus.int,
      createPostApiStatus: ApiStatus.int,
      adultContentApiStatus: ApiStatus.int,
      suggestUserNameModel: null,
      selectedInterse: [],
      selectedProfilePicPath: '',
      genratePreAssignedUrlModel: null,
      companyBio: FieldState.initial(value: TextEditingController()),
      companyName: FieldState.initial(value: TextEditingController()),
      companyEmail: FieldState.initial(value: TextEditingController()),
      companyPhoneNumber: FieldState.initial(value: TextEditingController()),
      companyHandle: FieldState.initial(value: TextEditingController()),
      companyType: FieldState.initial(value: ''),
      companyTypeIndex: -1,
      companyProfileApiStatus: ApiStatus.int,
      designationType: FieldState.initial(value: ''),
      companyContactPersonName: FieldState.initial(
        value: TextEditingController(),
      ),
      companyWebsiteUrl: FieldState.initial(value: TextEditingController()),
      additionalInfoApiStatus: ApiStatus.int,
      containAdultContent: false,
      suggestion: [],
      orgPlaceController: FieldState.initial(value: TextEditingController()),
      orgSelectedLocation: null,
      manualOrgGeocodeLoading: false,
    );
  }
  OnboardingState copyWith({
    ApiStatus? googleLoginApiStatus,
    ApiStatus? appleLoginApiStatus,
    NameAvailability? nameAvailability,
    int? whatBringIndex,
    FieldState<TextEditingController>? nameController,
    FieldState<TextEditingController>? genderController,
    FieldState<TextEditingController>? dobController,
    FieldState<TextEditingController>? usernameController,
    ApiStatus? suggestUserNameApiStatus,
    ApiStatus? assignRoleApiStatus,
    ApiStatus? createPostApiStatus,
    ApiStatus? basicDetailApiStatus,
    ApiStatus? updateUserApiStatus,
    ApiStatus? adultContentApiStatus,
    SuggestUserNameModel? suggestUserNameModel,
    List<String>? selectedInterse,
    String? selectedProfilePicPath,
    GenratePreAssignedUrlModel? genratePreAssignedUrlModel,
    bool clearProfilePic = false,
    FieldState<TextEditingController>? companyName,
    FieldState<TextEditingController>? companyEmail,
    FieldState<TextEditingController>? companyPhoneNumber,
    FieldState<TextEditingController>? companyHandle,
    FieldState<String>? companyType,
    FieldState<TextEditingController>? companyBio,
    int? companyTypeIndex,
    ApiStatus? companyProfileApiStatus,
    FieldState<TextEditingController>? companyWebsiteUrl,
    FieldState<TextEditingController>? companyContactPersonName,
    FieldState<String>? designationType,
    ApiStatus? additionalInfoApiStatus,
    bool? containAdultContent,
    List<String>? suggestion,
    FieldState<TextEditingController>? orgPlaceController,
    LatLng? orgSelectedLocation,
    bool? manualOrgGeocodeLoading,
  }) {
    return OnboardingState(
      googleLoginApiStatus: googleLoginApiStatus ?? this.googleLoginApiStatus,
      appleLoginApiStatus: appleLoginApiStatus ?? this.appleLoginApiStatus,
      nameAvailability: nameAvailability ?? this.nameAvailability,
      whatBringIndex: whatBringIndex ?? this.whatBringIndex,
      nameController: nameController ?? this.nameController,
      genderController: genderController ?? this.genderController,
      dobController: dobController ?? this.dobController,
      usernameController: usernameController ?? this.usernameController,
      suggestUserNameApiStatus:
          suggestUserNameApiStatus ?? this.suggestUserNameApiStatus,
      assignRoleApiStatus: assignRoleApiStatus ?? this.assignRoleApiStatus,
      basicDetailApiStatus: basicDetailApiStatus ?? this.basicDetailApiStatus,
      suggestUserNameModel: suggestUserNameModel ?? this.suggestUserNameModel,
      updateUserApiStatus: updateUserApiStatus ?? this.updateUserApiStatus,
      selectedInterse: selectedInterse ?? this.selectedInterse,
      selectedProfilePicPath:
          clearProfilePic
              ? ''
              : (selectedProfilePicPath ?? this.selectedProfilePicPath),
      createPostApiStatus: createPostApiStatus ?? this.createPostApiStatus,
      genratePreAssignedUrlModel:
          clearProfilePic
              ? null
              : (genratePreAssignedUrlModel ??
                  this.genratePreAssignedUrlModel),
      adultContentApiStatus:
          adultContentApiStatus ?? this.adultContentApiStatus,
      companyBio: companyBio ?? this.companyBio,
      companyEmail: companyEmail ?? this.companyEmail,
      companyHandle: companyHandle ?? this.companyHandle,
      companyName: companyName ?? this.companyName,
      companyPhoneNumber: companyPhoneNumber ?? this.companyPhoneNumber,
      companyType: companyType ?? this.companyType,
      companyTypeIndex: companyTypeIndex ?? this.companyTypeIndex,
      companyProfileApiStatus:
          companyProfileApiStatus ?? this.companyProfileApiStatus,
      designationType: designationType ?? this.designationType,
      companyContactPersonName:
          companyContactPersonName ?? this.companyContactPersonName,
      companyWebsiteUrl: companyWebsiteUrl ?? this.companyWebsiteUrl,
      additionalInfoApiStatus:
          additionalInfoApiStatus ?? this.additionalInfoApiStatus,
      containAdultContent: containAdultContent ?? this.containAdultContent,
      suggestion: suggestion ?? this.suggestion,
      orgPlaceController: orgPlaceController ?? this.orgPlaceController,
      orgSelectedLocation: orgSelectedLocation ?? this.orgSelectedLocation,
      manualOrgGeocodeLoading:
          manualOrgGeocodeLoading ?? this.manualOrgGeocodeLoading,
    );
  }

  @override
  List<Object?> get props => [
    googleLoginApiStatus,
    appleLoginApiStatus,
    nameAvailability,
    whatBringIndex,
    usernameController,
    nameController,
    dobController,
    dobController,
    suggestUserNameApiStatus,
    assignRoleApiStatus,
    basicDetailApiStatus,
    suggestUserNameModel,
    updateUserApiStatus,
    selectedInterse,
    selectedProfilePicPath,
    createPostApiStatus,
    genratePreAssignedUrlModel,
    adultContentApiStatus,
    companyBio,
    companyEmail,
    companyHandle,
    companyName,
    companyPhoneNumber,
    companyType,
    companyTypeIndex,
    companyProfileApiStatus,
    designationType,
    companyWebsiteUrl,
    companyContactPersonName,
    additionalInfoApiStatus,
    containAdultContent,
    genderController,
    suggestion,
    orgPlaceController,
    orgSelectedLocation,
    manualOrgGeocodeLoading,
  ];
}
