import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/create_post/model/generated_preassigned_model.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/shared/widgets/textfield/custom_text_field_with_label.dart';
import 'package:equatable/equatable.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class CreatePostState extends Equatable {
  final ApiStatus createPostApiStatus;
  final String selectedProfilePicPath;
  final GenratePreAssignedUrlModel? genratePreAssignedUrlModel;
  final ApiStatus adultContentApiStatus;
  final List<String> selectedImageForPost;
  final FieldState<String> selectedIntrest;
  final FieldState<String> selectedCategory;
  final int selectedCategoryIndex;
  final FieldState<String> selectedSubCategory;
  final int selectedSubCategoryIndex;
  final FieldState<TextEditingController> captionController;
  final FieldState<TextEditingController> offerController;
  final FieldState<TextEditingController> placeController;
  final FieldState<TextEditingController> orgsStartTime;
  final FieldState<TextEditingController> orgClosingTime;
  final ApiStatus createOrganizationalPostApiStatus;
  final UserType userType;
  final bool containsAdultContent;
  final int visibility;
  final bool showLocation;
  final LatLng? selectedLocation;
  final double prgressIndecator;
  final bool deleteAfter30Days;
  final int rating;
  final String startDate;
  final String endDate;
  final List<PlatformFile> selectedFiles;
  final List<String> editSelectedPost;
  final bool redirectToHome;
  final bool isEdit;
  final int adultIndex;
  final List<Map<String, dynamic>> adultContent;

  /// Property status for "Real Estate and PG" category: "Available", "Rented", or "Sold".
  final String propertyStatus;

  /// Selected tags for the post (e.g. #help, #pg). Stored without #.
  final List<String> selectedTags;

  /// When true, show "Please select at least one tag" in the tags section.
  final bool tagsRequiredError;

  /// Shopping org post **edit** only: when true, PUT includes offer timeline (from_time/to_time).
  final bool orgShoppingEditIncludeOfferTimeline;
  CreatePostState({
    required this.createPostApiStatus,
    required this.selectedProfilePicPath,
    this.genratePreAssignedUrlModel,
    required this.adultContentApiStatus,
    required this.selectedImageForPost,
    required this.selectedCategory,
    required this.selectedIntrest,
    required this.captionController,
    required this.selectedCategoryIndex,
    required this.selectedSubCategory,
    required this.selectedSubCategoryIndex,
    required this.placeController,
    required this.orgClosingTime,
    required this.orgsStartTime,
    required this.createOrganizationalPostApiStatus,
    required this.userType,
    required this.containsAdultContent,
    required this.visibility,
    this.showLocation = false,
    this.selectedLocation,
    required this.prgressIndecator,
    required this.deleteAfter30Days,
    required this.rating,
    required this.endDate,
    required this.startDate,
    required this.offerController,
    required this.selectedFiles,
    required this.editSelectedPost,
    required this.redirectToHome,
    required this.isEdit,
    required this.adultIndex,
    required this.adultContent,
    this.propertyStatus = '',
    this.selectedTags = const [],
    this.tagsRequiredError = false,
    this.orgShoppingEditIncludeOfferTimeline = false,
  });
  factory CreatePostState.init() {
    return CreatePostState(
      createPostApiStatus: ApiStatus.int,
      selectedProfilePicPath: '',
      genratePreAssignedUrlModel: null,
      adultContentApiStatus: ApiStatus.int,
      selectedCategory: FieldState.initial(value: ''),
      selectedImageForPost: [],
      selectedIntrest: FieldState.initial(value: ''),
      captionController: FieldState.initial(value: TextEditingController()),
      placeController: FieldState.initial(value: TextEditingController()),
      orgClosingTime: FieldState.initial(value: TextEditingController()),
      orgsStartTime: FieldState.initial(value: TextEditingController()),
      offerController: FieldState.initial(value: TextEditingController()),
      selectedCategoryIndex: -1,
      selectedSubCategory: FieldState.initial(value: ''),
      selectedSubCategoryIndex: 0,
      createOrganizationalPostApiStatus: ApiStatus.int,
      userType: UserType.user,
      containsAdultContent: false,
      visibility: 1,
      showLocation: false,
      selectedLocation: null,
      prgressIndecator: 0.0,
      deleteAfter30Days: false,
      rating: 0,
      endDate: '',
      startDate: '',
      selectedFiles: [],
      editSelectedPost: [],
      redirectToHome: false,
      isEdit: false,
      adultIndex: -1,
      adultContent: [],
      propertyStatus: '',
      selectedTags: [],
      tagsRequiredError: false,
      orgShoppingEditIncludeOfferTimeline: false,
    );
  }
  CreatePostState copyWith({
    ApiStatus? createPostApiStatus,
    String? selectedProfilePicPath,
    GenratePreAssignedUrlModel? genratePreAssignedUrlModel,
    ApiStatus? adultContentApiStatus,
    List<String>? selectedImageForPost,
    FieldState<String>? selectedIntrest,
    FieldState<String>? selectedCategory,
    FieldState<String>? selectedSubCategory,
    int? selectedCategoryIndex,
    int? selectedSubCategoryIndex,
    FieldState<TextEditingController>? captionController,
    FieldState<TextEditingController>? placeController,
    FieldState<TextEditingController>? orgsStartTime,
    FieldState<TextEditingController>? orgClosingTime,
    FieldState<TextEditingController>? offerController,
    ApiStatus? createOrganizationalPostApiStatus,
    UserType? userType,
    bool? containsAdultContent,
    int? visibility,
    bool? showLocation,
    LatLng? selectedLocation,
    double? prgressIndecator,
    bool? deleteAfter30Days,
    int? rating,
    String? endDate,
    String? startDate,
    List<PlatformFile>? selectedFiles,
    List<String>? editSelectedPost,
    bool? redirectToHome,
    bool? isEdit,
    int? adultIndex,
    List<Map<String, dynamic>>? adultContent,
    String? propertyStatus,
    List<String>? selectedTags,
    bool? tagsRequiredError,
    bool? orgShoppingEditIncludeOfferTimeline,
  }) {
    return CreatePostState(
      createPostApiStatus: createPostApiStatus ?? this.createPostApiStatus,
      selectedProfilePicPath:
          selectedProfilePicPath ?? this.selectedProfilePicPath,
      genratePreAssignedUrlModel:
          genratePreAssignedUrlModel ?? this.genratePreAssignedUrlModel,
      adultContentApiStatus:
          adultContentApiStatus ?? this.adultContentApiStatus,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      selectedImageForPost: selectedImageForPost ?? this.selectedImageForPost,
      selectedIntrest: selectedIntrest ?? this.selectedIntrest,
      captionController: captionController ?? this.captionController,
      selectedCategoryIndex:
          selectedCategoryIndex ?? this.selectedCategoryIndex,
      selectedSubCategoryIndex:
          selectedSubCategoryIndex ?? this.selectedSubCategoryIndex,
      selectedSubCategory: selectedSubCategory ?? this.selectedSubCategory,
      placeController: placeController ?? this.placeController,
      orgClosingTime: orgClosingTime ?? this.orgClosingTime,
      orgsStartTime: orgsStartTime ?? this.orgsStartTime,
      createOrganizationalPostApiStatus:
          createOrganizationalPostApiStatus ??
          this.createOrganizationalPostApiStatus,
      userType: userType ?? this.userType,
      containsAdultContent: containsAdultContent ?? this.containsAdultContent,
      visibility: visibility ?? this.visibility,
      showLocation: showLocation ?? this.showLocation,
      selectedLocation: selectedLocation ?? this.selectedLocation,
      prgressIndecator: prgressIndecator ?? this.prgressIndecator,
      deleteAfter30Days: deleteAfter30Days ?? this.deleteAfter30Days,
      rating: rating ?? this.rating,
      endDate: endDate ?? this.endDate,
      startDate: startDate ?? this.startDate,
      offerController: offerController ?? this.offerController,
      selectedFiles: selectedFiles ?? this.selectedFiles,
      editSelectedPost: editSelectedPost ?? this.editSelectedPost,
      redirectToHome: redirectToHome ?? this.redirectToHome,
      isEdit: isEdit ?? this.isEdit,
      adultIndex: adultIndex ?? this.adultIndex,
      adultContent: adultContent ?? this.adultContent,
      propertyStatus: propertyStatus ?? this.propertyStatus,
      selectedTags: selectedTags ?? this.selectedTags,
      tagsRequiredError: tagsRequiredError ?? this.tagsRequiredError,
      orgShoppingEditIncludeOfferTimeline:
          orgShoppingEditIncludeOfferTimeline ??
          this.orgShoppingEditIncludeOfferTimeline,
    );
  }

  @override
  List<Object?> get props => [
    createPostApiStatus,
    selectedProfilePicPath,
    genratePreAssignedUrlModel,
    selectedCategory,
    selectedImageForPost,
    selectedIntrest,
    captionController,
    selectedCategoryIndex,
    selectedSubCategory,
    selectedSubCategoryIndex,
    placeController,
    orgClosingTime,
    orgsStartTime,
    createOrganizationalPostApiStatus,
    adultContentApiStatus,
    userType,
    containsAdultContent,
    visibility,
    showLocation,
    selectedLocation,
    prgressIndecator,
    deleteAfter30Days,
    rating,
    endDate,
    startDate,
    offerController,
    selectedFiles,
    editSelectedPost,
    redirectToHome,
    isEdit,
    adultIndex,
    adultContent,
    propertyStatus,
    selectedTags,
    tagsRequiredError,
    orgShoppingEditIncludeOfferTimeline,
  ];
}
