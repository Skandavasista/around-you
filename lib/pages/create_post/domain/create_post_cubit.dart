import 'dart:developer';
import 'dart:io';
import 'package:around_you/constants/constants.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/bottom_navigation/domain/botton_navigation_cubit.dart';
import 'package:around_you/pages/create_post/domain/create_post_state.dart';
import 'package:around_you/pages/create_post/model/generated_preassigned_model.dart';
import 'package:around_you/pages/create_post/repository/create_post_repository.dart';
import 'package:around_you/pages/create_post/screen/create_post.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/onboarding/widget/adult_content_pop.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/widgets/textfield/custom_text_field_with_label.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/utils/snack_bar.dart';
import 'package:around_you/utils/storage_utils.dart';
import 'package:around_you/utils/video_duration.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path_provider/path_provider.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

class CreatePostCubit extends Cubit<CreatePostState> {
  CreatePostCubit() : super(CreatePostState.init());
  final CreatePostRepository createPostRepository = CreatePostRepository();
  String? selectedType;
  List<PlatformFile> pickedFiles = [];

  /// Extensions the picker offers, and the only ones recognised afterwards.
  /// Declared once because the same lists drive the picker filter and the
  /// per-file type check — keeping them apart is how a video reached the
  /// image branch in the first place.
  static const List<String> _imageExtensions = [
    'jpg',
    'jpeg',
    'png',
    'gif',
    'webp',
  ];
  static const List<String> _videoExtensions = ['mp4', 'mov', 'avi', 'mkv'];

  /// "image", "video", or null when the extension is missing or unrecognised.
  String? _mediaTypeOf(String? extension) {
    if (extension == null) return null;
    if (_imageExtensions.contains(extension)) return 'image';
    if (_videoExtensions.contains(extension)) return 'video';
    return null;
  }

  /// Number of media files still uploading. Submit is blocked and media can't
  /// be deleted while this is > 0, so a post is never created with missing
  /// media and a delete can't race an in-flight upload.
  int _pendingUploads = 0;
  bool get isMediaUploading => _pendingUploads > 0;

  /// Upload size caps: 50 MB for video, 30 MB for images.
  static const int _maxVideoBytes = 50 * 1024 * 1024;
  static const int _maxImageBytes = 30 * 1024 * 1024;

  /// Longest video we accept. Enforced here so an over-long clip is rejected
  /// with a length message instead of reaching the backend, which reports it
  /// through the same Adult_Content flag as explicit media and so shows the
  /// wrong "Inappropriate Content Detected" dialog.
  static const Duration _maxVideoDuration = Duration(minutes: 1);
  Future<void> createPost(String path, int index) async {
    emit(state.copyWith(createPostApiStatus: ApiStatus.loading));
    try {
      final extension = getFileExtension(path);
      final response = await createPostRepository.generatePreassignedUrl(
        extension: extension,
      );
      final data = GenratePreAssignedUrlModel.fromJson(response);
      emit(
        state.copyWith(
          genratePreAssignedUrlModel: data,
          prgressIndecator: 0.33,
        ),
      );
      await uploadToS3(
        isUserPost: true,
        path: path,
        index: index,
        uploadUrl: data.uploadUrl ?? "",
        publicUrl: data.publicUrl ?? "",
      );
    } catch (e) {
      emit(state.copyWith(createPostApiStatus: ApiStatus.failed));
      rethrow;
    }
  }

  Future<void> createOrganizationPost(String path, int index) async {
    emit(state.copyWith(createPostApiStatus: ApiStatus.loading));
    try {
      final extension = getFileExtension(path);
      final response = await createPostRepository
          .generateOrganizationPreassignedUrl(
            extension: extension,
            folder: "organization-posts",
          );
      final data = GenratePreAssignedUrlModel.fromJson(response);
      emit(state.copyWith(genratePreAssignedUrlModel: data));
      await uploadToS3(
        isOrgsPost: true,
        path: path,
        index: index,
        uploadUrl: data.uploadUrl ?? "",
        publicUrl: data.publicUrl ?? "",
      );
    } catch (e) {
      emit(state.copyWith(createPostApiStatus: ApiStatus.failed));
      rethrow;
    }
  }

  Future<void> createBloggerPost(String path, int index) async {
    emit(state.copyWith(createPostApiStatus: ApiStatus.loading));
    try {
      final extension = getFileExtension(path);
      final response = await createPostRepository.generateBloggerPreassignedUrl(
        extension: extension,
        folder: "blogger-posts",
      );
      final data = GenratePreAssignedUrlModel.fromJson(response);
      emit(state.copyWith(genratePreAssignedUrlModel: data));
      await uploadToS3(
        isBlogger: true,
        path: path,
        index: index,
        uploadUrl: data.uploadUrl ?? "",
        publicUrl: data.publicUrl ?? "",
      );
    } catch (e) {
      emit(state.copyWith(createPostApiStatus: ApiStatus.failed));
      rethrow;
    }
  }

  // Future<void> pickImage({
  //   bool? isUserPost,
  //   bool? isOrganization,
  //   bool? isBlogger,
  // }) async {
  //   try {
  //     final pickedFile = await _picker.pickImage(source: ImageSource.gallery);

  //     if (pickedFile != null) {
  //       emit(state.copyWith(selectedProfilePicPath: pickedFile.path));
  //       if (isUserPost ?? false) {
  //         createPost();
  //       }
  //       if (isOrganization ?? false) {
  //         createOrganizationPost();
  //       }
  //       if (isBlogger ?? false) {
  //         createBloggerPost();
  //       }
  //     }
  //   } catch (e) {
  //     log(e.getErrorMessage ?? '');
  //   }
  // }

  Future<void> pickFromCamera({
    bool? isUserPost,
    bool? isOrganization,
    bool? isBlogger,
  }) async {
    final ImagePicker picker = ImagePicker();

    final XFile? image = await picker.pickImage(source: ImageSource.camera);

    if (image == null) return;

    // Enforce the same limits against the media already on screen: a post is
    // either up to 5 images OR a single video.
    final int alreadySelected = state.selectedFiles.length;
    if (selectedType == "video") {
      AppSnackBar.show(text: "Only 1 video allowed");
      return;
    }
    if (alreadySelected >= 5) {
      AppSnackBar.show(text: "Max 5 images allowed");
      return;
    }

    final int imageBytes = await image.length();
    if (imageBytes > _maxImageBytes) {
      AppSnackBar.show(text: "Image must be 30 MB or less");
      return;
    }

    selectedType = "image";

    final file = PlatformFile(
      name: image.name,
      path: image.path,
      size: imageBytes,
    );

    // Accumulate onto the existing selection so earlier media stay visible.
    final all = [...state.selectedFiles, file];
    pickedFiles
      ..clear()
      ..addAll(all);

    emit(state.copyWith(selectedFiles: all));

    await _uploadSequentially(
      newFiles: [file],
      baseIndex: alreadySelected,
      isUserPost: isUserPost,
      isOrganization: isOrganization,
      isBlogger: isBlogger,
    );
  }

  Future<void> pickMedia({
    bool? isUserPost,
    bool? isOrganization,
    bool? isBlogger,
  }) async {
    // Use FileType.custom + explicit extensions so BOTH images and videos are
    // reliably shown/selectable across devices. (FileType.media hid videos on
    // some Android devices.) The old video crash was NOT here — it happened
    // after selection when a native video decoder was initialized inline for
    // the preview; that decoder has been removed from the create-post screen.
    FileType fileType;
    List<String>? extensions;

    if (selectedType == null) {
      // First time → allow both images & videos
      fileType = FileType.custom;
      extensions = [..._imageExtensions, ..._videoExtensions];
    } else if (selectedType == "image") {
      fileType = FileType.custom;
      extensions = _imageExtensions;
    } else {
      fileType = FileType.custom;
      extensions = _videoExtensions;
    }

    final result = await FilePicker.platform.pickFiles(
      type: fileType,
      allowMultiple: true,
      allowedExtensions: extensions,
    );

    if (result != null) {
      final newFiles = <PlatformFile>[];

      // Count against the media already ON SCREEN (accumulated selection).
      // Using this keeps the display, the upload index, and removeImage all in
      // sync — and enforces the 5 image / 1 video limits cumulatively.
      final int alreadySelected = state.selectedFiles.length;

      for (var file in result.files) {
        final ext = file.extension?.toLowerCase();

        // This file's OWN type. Falls back to the lock when the extension is
        // missing or unrecognised — Android returns a null extension for some
        // content URIs, and the picker has already filtered by extension, so
        // the lock is the better guess there than rejecting a valid file.
        final mediaType = _mediaTypeOf(ext) ?? selectedType;

        // The first recognised file decides what kind of post this is.
        selectedType ??= mediaType;

        // A post is either up to 5 images OR a single video. This used to
        // branch on `selectedType` alone, which is set from the FIRST file
        // only: multi-selecting an image and a video together sent the video
        // down the image branch, where it was added as an image and skipped
        // the 50 MB, 1-minute and one-video checks entirely. Compare the
        // file's own type so the odd one out is refused, not mislabelled.
        if (mediaType != selectedType) {
          AppSnackBar.show(
            text: "A post can have either photos or one video, not both",
          );
          continue;
        }

        // Rules for images — at most 5 in total, each up to 30 MB.
        if (mediaType == "image") {
          if (file.size > _maxImageBytes) {
            AppSnackBar.show(text: "Image must be 30 MB or less");
          } else if (alreadySelected + newFiles.length < 5) {
            newFiles.add(file);
          } else {
            AppSnackBar.show(text: "Max 5 images allowed");
          }
        }
        // Rules for video — at most 1 in total, up to 50 MB and 1 minute.
        else if (mediaType == "video") {
          if (alreadySelected == 0 && newFiles.isEmpty) {
            final videoPath = file.path;
            if (videoPath == null || videoPath.isEmpty) {
              // Android can hand back a null path for some content URIs —
              // never force-unwrap it (that crashes the app).
              AppSnackBar.show(text: "Couldn't read the selected video");
            } else if (file.size > _maxVideoBytes) {
              AppSnackBar.show(text: "Video must be 50 MB or less");
            } else {
              // Duration is parsed from the container header, not a native
              // decoder — VideoCompress/VideoPlayer crashed natively on some
              // devices. An unreadable header returns null (e.g. avi/mkv), in
              // which case we let it through rather than blocking on a guess.
              final duration = await readVideoDuration(videoPath);
              if (duration != null && duration > _maxVideoDuration) {
                AppSnackBar.show(text: "Video must be 1 minute or less");
              } else {
                newFiles.add(file);
              }
            }
          } else {
            AppSnackBar.show(text: "Only 1 video allowed");
          }
        }
      }

      // Accumulate onto the existing selection so previously-picked media stay
      // visible (previously pickedFiles.clear() dropped them).
      final all = [...state.selectedFiles, ...newFiles];

      // selectedType is set as soon as a file's type is recognised, before the
      // size/duration checks. If every pick was rejected nothing is selected,
      // yet the type lock would still restrict the next picker to that media
      // type — so the user couldn't switch to an image after a rejected video.
      // Release the lock whenever the selection ends up empty.
      if (all.isEmpty) selectedType = null;

      pickedFiles
        ..clear()
        ..addAll(all);

      emit(state.copyWith(selectedFiles: all));
      await _uploadSequentially(
        newFiles: newFiles,
        baseIndex: alreadySelected,
        isUserPost: isUserPost,
        isOrganization: isOrganization,
        isBlogger: isBlogger,
      );
    }
  }

  /// Uploads the given files ONE AT A TIME (not concurrently), so:
  ///  - adultContent/editSelectedPost end up in pick order (matches the UI),
  ///  - progress reflects ALL uploads (submit stays blocked until done),
  ///  - a failed upload is surfaced instead of silently dropping media.
  Future<void> _uploadSequentially({
    required List<PlatformFile> newFiles,
    required int baseIndex,
    bool? isUserPost,
    bool? isOrganization,
    bool? isBlogger,
  }) async {
    if (newFiles.isEmpty) return;

    _pendingUploads += newFiles.length;
    emit(state.copyWith(prgressIndecator: 0.1));

    for (int i = 0; i < newFiles.length; i++) {
      final int globalIndex = baseIndex + i;
      final String rawPath = newFiles[i].path ?? '';
      // Images are compressed; videos are uploaded as-is. (Native video
      // compression crashed the app on some devices — see _getVideoDuration.)
      final String uploadPath =
          selectedType == "video"
              ? rawPath
              : await _compressImage(rawPath);
      try {
        if (isUserPost ?? false) {
          await createPost(uploadPath, globalIndex);
        } else if (isOrganization ?? false) {
          await createOrganizationPost(uploadPath, globalIndex);
        } else if (isBlogger ?? false) {
          await createBloggerPost(uploadPath, globalIndex);
        }
      } catch (e) {
        log('media upload failed: $e');
        AppSnackBar.show(
          text: "Couldn't upload ${newFiles[i].name}. Please try again.",
        );
      } finally {
        if (_pendingUploads > 0) _pendingUploads -= 1;
        // Progress is 1.0 only when EVERY selected file has finished uploading.
        emit(
          state.copyWith(prgressIndecator: _pendingUploads == 0 ? 1.0 : 0.85),
        );
      }
    }
  }

  /// Compress an image before upload to cut S3/network usage. Re-encodes to
  /// JPEG (quality 70) — the result is a normal image the app renders as-is.
  /// Returns the original path on any failure (or for animated GIFs, which we
  /// don't re-encode so animation isn't lost).
  Future<String> _compressImage(String path) async {
    try {
      final ext = path.split('.').last.toLowerCase();
      if (ext == 'gif') return path;
      final dir = await getTemporaryDirectory();
      final target =
          '${dir.path}/ay_img_${DateTime.now().microsecondsSinceEpoch}.jpg';
      final result = await FlutterImageCompress.compressAndGetFile(
        path,
        target,
        quality: 70,
      );
      return result?.path ?? path;
    } catch (e) {
      log('image compress failed: $e');
      return path;
    }
  }

  void resetSelection() {
    selectedType = null;
    pickedFiles.clear();
    _pendingUploads = 0;
    emit(state.copyWith(selectedFiles: []));
  }

  // void resetSelection() {

  //     selectedType = null;
  //     pickedFiles.clear();
  //   });
  // }

  String getFileExtension(String path) {
    return path.split('.').last;
  }

  String _getMimeType(String ext) {
    switch (ext.toLowerCase()) {
      case ".jpg":
      case ".jpeg":
        return "image/jpeg";
      case ".png":
        return "image/png";
      case ".mp4":
        return "video/mp4";
      default:
        return "application/octet-stream";
    }
  }

  Future<void> uploadToS3({
    bool? isUserPost,
    bool? isOrgsPost,
    bool? isBlogger,
    required String path,
    required int index,
    required String uploadUrl,
    required String publicUrl,
  }) async {
    final extension = getFileExtension(path);
    final mimeType = _getMimeType('.$extension'); // e.g., "image/jpeg"
    final imageFile = File(path);

    if (uploadUrl.isEmpty) {
      throw Exception("Upload URL is missing");
    }

    final response = await http.put(
      Uri.parse(uploadUrl),
      headers: {
        'Content-Type': mimeType, // Must match what S3 expects
      },
      body: await imageFile.readAsBytes(),
    );

    if (response.statusCode != 200) {
      throw Exception("Upload failed (${response.statusCode})");
    }

    emit(state.copyWith(prgressIndecator: 0.80));
    if (isUserPost ?? false) {
      await checkTheAdultContent(index, publicUrl);
    }
    if (isOrgsPost ?? false) {
      await checkTheAdultContentOrganization(index, publicUrl);
    }
    if (isBlogger ?? false) {
      await checkTheAdultContentBlogger(index, publicUrl);
    }
  }

  Future<void> checkTheAdultContentOrganization(int index, String publicUrl) async {
    emit(state.copyWith(adultContentApiStatus: ApiStatus.loading));
    try {
      final response = await createPostRepository.checkAdultContentOrganization(
        publicUrl,
      );
      emit(
        state.copyWith(
          adultContentApiStatus: ApiStatus.success,
          containsAdultContent: response['Adult_Content'] ?? false,
          prgressIndecator: 1,
          createPostApiStatus: ApiStatus.success,
        ),
      );
      if (response['Adult_Content'] ?? false) {
        AdultContentPop.show(
          context: navigatorKey.currentContext!,
          isCaption: false,
          isComment: false,
        );
        emit(
          state.copyWith(
            createPostApiStatus: ApiStatus.failed,
            adultIndex: index,
          ),
        );
      }
      List<String> list = List.of(state.editSelectedPost);
      list.add(publicUrl);
      List<Map<String, dynamic>> adultContent = List.of(state.adultContent);
      adultContent.add({"$index": response['Adult_Content'], "url": publicUrl});
      emit(
        state.copyWith(
          editSelectedPost: list.toSet().toList(),
          adultContent: adultContent,
        ),
      );
    } catch (e) {
      emit(state.copyWith(adultContentApiStatus: ApiStatus.failed));
    }
  }

  Future<void> checkTheAdultContentBlogger(int index, String publicUrl) async {
    emit(state.copyWith(adultContentApiStatus: ApiStatus.loading));
    try {
      final response = await createPostRepository.checkAdultContentBlogger(
        publicUrl,
      );
      emit(
        state.copyWith(
          adultContentApiStatus: ApiStatus.success,
          createPostApiStatus: ApiStatus.success,
          containsAdultContent: response['Adult_Content'] ?? false,
          prgressIndecator: 1,
        ),
      );
      if (response['Adult_Content'] ?? false) {
        AdultContentPop.show(
          context: navigatorKey.currentContext!,
          isCaption: false,
          isComment: false,
        );
        emit(
          state.copyWith(
            createPostApiStatus: ApiStatus.failed,
            adultIndex: index,
          ),
        );
      }
      List<String> list = List.of(state.editSelectedPost);
      list.add(publicUrl);
      List<Map<String, dynamic>> adultContent = List.of(state.adultContent);
      adultContent.add({"$index": response['Adult_Content'], "url": publicUrl});
      emit(
        state.copyWith(
          editSelectedPost: list.toSet().toList(),
          adultContent: adultContent,
        ),
      );
    } catch (e) {
      emit(state.copyWith(adultContentApiStatus: ApiStatus.failed));
    }
  }

  Future<void> checkTheAdultContent(int index, String url) async {
    emit(state.copyWith(adultContentApiStatus: ApiStatus.loading));
    try {
      final response = await createPostRepository.checkAdultContent(url);
      if (response['Adult_Content'] is! bool) {
        throw StateError('Invalid media moderation response');
      }

      emit(
        state.copyWith(
          adultContentApiStatus: ApiStatus.success,
          containsAdultContent: state.adultContent.any((item) => item.values.contains(true)) || response['Adult_Content'] == true,
          prgressIndecator: 1,
          createPostApiStatus: ApiStatus.success,
        ),
      );
      if (response['Adult_Content'] ?? false) {
        AdultContentPop.show(
          context: navigatorKey.currentContext!,
          isCaption: false,
          isComment: false,
        );

        emit(
          state.copyWith(
            createPostApiStatus: ApiStatus.failed,
            adultIndex: index,
          ),
        );
      }
      List<String> list = List.of(state.editSelectedPost);
      List<Map<String, dynamic>> adultContent = List.of(state.adultContent);
      adultContent.add({"$index": response['Adult_Content'], "url": url});
      list.add(url);
      emit(
        state.copyWith(
          editSelectedPost: list.toSet().toList(),
          adultContent: adultContent,
        ),
      );
    } catch (e) {
      emit(state.copyWith(adultContentApiStatus: ApiStatus.failed, createPostApiStatus: ApiStatus.failed));
      rethrow;
    }
  }

  void onSelectedIntrestChanged(String value) {
    emit(
      state.copyWith(
        selectedIntrest: state.selectedIntrest.copyWith(value: value),
      ),
    );
  }

  void onShowLocationChanged(bool value) {
    emit(state.copyWith(showLocation: value));
  }

  void onSelectedCategoryChanged(String value, int index) {
    emit(
      state.copyWith(
        selectedCategory: state.selectedCategory.copyWith(value: value),
        selectedCategoryIndex: index,
        selectedSubCategory: FieldState.initial(value: ''),
        selectedTags: [],
      ),
    );
  }

  void onSelectedSubCategoryChanged(String value, int index) {
    emit(
      state.copyWith(
        selectedSubCategory: state.selectedSubCategory.copyWith(value: value),
        selectedSubCategoryIndex: index,
      ),
    );
  }

  /// True when a post must carry at least one tag.
  ///
  /// Not quite "the tags section is visible", as this used to claim: a blogger
  /// who has not picked a category is required to tag but is shown no tags,
  /// because the section renders only once a category is chosen. That case is
  /// handled in [_blockedOnMissingTags], which points at the category instead.
  bool get _isTagsRequired =>
      state.selectedCategory.value.isNotEmpty ||
      state.userType != UserType.user;

  /// Stops a submit when tags are required but none were chosen.
  ///
  /// Returns true when the caller must return without posting.
  ///
  /// Every submit path repeated these four lines, and all they did was set
  /// [CreatePostState.tagsRequiredError]. The inline message that flag drives
  /// sits in the Tags section, low down a long scrolling form, so with it
  /// scrolled out of view tapping Post looked like it did nothing whatsoever.
  /// It now also reports through a snackbar, the way every other validation
  /// failure in this cubit already does.
  bool _blockedOnMissingTags(bool isEdit) {
    if (isEdit || !_isTagsRequired || state.selectedTags.isNotEmpty) {
      emit(state.copyWith(tagsRequiredError: false));
      return false;
    }
    emit(state.copyWith(tagsRequiredError: true));
    // A blogger with no category has no tags on screen to pick, so asking for
    // a tag would be a dead end — name the category that unlocks them instead.
    // Organizations are not in this position: their category is derived from
    // the organization type, so their tags are always listed.
    final needsCategoryFirst =
        state.userType == UserType.blogger &&
        state.selectedCategory.value.isEmpty;
    AppSnackBar.show(
      text:
          needsCategoryFirst
              ? 'Please select a category, then choose at least one tag'
              : 'Please select at least one tag',
    );
    return true;
  }

  bool get regularPostValidation {
    final mediaFile = isMediaUploading;
    final selectedFile =
        state.editSelectedPost.isNotEmpty || state.selectedFiles.isNotEmpty;
    bool hasTrue = state.adultContent.any((map) => map.values.contains(true));
    if (!state.isEdit && selectedFile) {
      if (mediaFile) {
        AppSnackBar.show(
          text: "We are Uploading media file please Wait for sometime",
        );
        return false;
      }
    }
    if (!state.isEdit && state.selectedFiles.asMap().keys.any((index) =>
        !state.adultContent.any((item) => item.containsKey('$index') && item['url'] is String && (item['url'] as String).isNotEmpty))) {
      AppSnackBar.show(text: 'Some media could not be checked. Remove and select it again.');
      return false;
    }
    if (hasTrue) {
      AppSnackBar.show(text: "Please Remove Adult Content");
      return false;
    }

    return true;
  }

  void postUserRegularPost(bool isEdit, String postId) async {
    if (regularPostValidation) {
      if (_blockedOnMissingTags(isEdit)) return;
      if (state.containsAdultContent) {
        AdultContentPop.show(
          context: navigatorKey.currentContext!,
          isCaption: false,
          isComment: false,
        );
      } else {
        emit(state.copyWith(createPostApiStatus: ApiStatus.loading));
        try {
          await createPostRepository.createUserRegularPost(
            media_files:
                state.adultContent
                    .map((item) => item['url'] as String)
                    .toList(),
            caption: state.captionController.value.text.trim(),
            visibility: state.visibility,
            isEdit: isEdit,
            postId: postId,
            aiTags: state.selectedTags.isNotEmpty ? state.selectedTags : null,
          );
          emit(
            state.copyWith(
              createPostApiStatus: ApiStatus.success,
              redirectToHome: true,
              selectedFiles: [],
              editSelectedPost: [],
            ),
          );
          pickedFiles.clear();
          emit(CreatePostState.init());

          AppRoutes.appRouter.pop();
          if (isEdit) {
            AppSnackBar.show(text: "Post has been updated successfully");
          } else {
            AppSnackBar.show(text: "Post has been created successfully");
          }
          final home = navigatorKey.currentContext?.read<HomeCubit>();
          if (home != null && !home.isClosed) {
            if (isEdit) {
              await home.refreshAfterPostEdit();
            } else {
              home.roleBasedAccess(isUserProfileNeedToCall: false);
            }
          }
        } catch (e) {
          log(e.getErrorMessage ?? '');
          if (e.getErrorMessage?.contains('Adult') == true) {
            AdultContentPop.show(
              context: navigatorKey.currentContext!,
              isCaption: true,
              isComment: false,
            );
          }
          emit(state.copyWith(createPostApiStatus: ApiStatus.failed));
        }
      }
    }
  }

  /// New creation-only flow. Existing category submissions remain unchanged.
  Future<void> postWhatsNew({required bool showLocation}) async {
    if (state.isEdit || state.createPostApiStatus == ApiStatus.loading) return;
    if (!regularPostValidation || isMediaUploading) return;
    if (state.selectedTags.isNotEmpty) {
      AppSnackBar.show(text: 'What’s New uses automatic classification. Please clear selected tags first.');
      return;
    }
    final location = state.selectedLocation;
    if (location == null) {
      AppSnackBar.show(text: 'Please Select the location');
      return;
    }
    final caption = state.captionController.value.text.trim();
    final media = state.adultContent.map((item) => item['url']).whereType<String>().where((url) => url.isNotEmpty).toList();
    if (media.length < state.selectedFiles.length) {
      AppSnackBar.show(text: 'Please finish uploading all media');
      return;
    }
    if (caption.isEmpty && media.isEmpty) {
      AppSnackBar.show(text: 'Please add a caption or media');
      return;
    }
    if (state.containsAdultContent) {
      AdultContentPop.show(context: navigatorKey.currentContext!, isCaption: false, isComment: false);
      return;
    }
    emit(state.copyWith(createPostApiStatus: ApiStatus.loading));
    try {
      await createPostRepository.createWhatsNewV2(
        mediaFiles: media,
        caption: caption,
        lat: location.latitude,
        long: location.longitude,
        showLocation: showLocation,
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
      if (e.getErrorMessage?.contains('Adult') == true) {
        AdultContentPop.show(context: navigatorKey.currentContext!, isCaption: true, isComment: false);
      }
      emit(state.copyWith(createPostApiStatus: ApiStatus.failed));
      AppSnackBar.show(text: 'Could not create post. Please check your feed before retrying.');
      return;
    }
    emit(state.copyWith(createPostApiStatus: ApiStatus.success, redirectToHome: true, selectedFiles: [], editSelectedPost: []));
    reset();
    AppRoutes.appRouter.pop();
    AppSnackBar.show(text: 'Post has been created successfully');
    navigatorKey.currentContext?.read<HomeCubit>().roleBasedAccess(isUserProfileNeedToCall: false);
  }

  Future<void> postNeedHelp({required bool showLocation, required int postType, required int status, int? subEmergency}) async {
    if (state.isEdit || state.createPostApiStatus == ApiStatus.loading) return;
    if (!regularPostValidation || isMediaUploading) return;
    if (state.selectedTags.isNotEmpty) {
      AppSnackBar.show(text: 'Need Help V2 does not support manual tags. Please clear selected tags first.');
      return;
    }
    final location = state.selectedLocation;
    if (location == null) {
      AppSnackBar.show(text: 'Please Select the location');
      return;
    }
    final caption = state.captionController.value.text.trim();
    final media = state.adultContent.map((item) => item['url']).whereType<String>().where((url) => url.isNotEmpty).toList();
    if (media.length < state.selectedFiles.length) {
      AppSnackBar.show(text: 'Please finish uploading all media');
      return;
    }
    if (caption.isEmpty && media.isEmpty) {
      AppSnackBar.show(text: 'Please add a caption or media');
      return;
    }
    if (state.containsAdultContent) {
      AdultContentPop.show(context: navigatorKey.currentContext!, isCaption: false, isComment: false);
      return;
    }
    emit(state.copyWith(createPostApiStatus: ApiStatus.loading));
    try {
      await createPostRepository.createNeedHelpV2(
        postType: postType,
        status: status,
        subEmergency: subEmergency,
        mediaFiles: media,
        caption: caption,
        lat: location.latitude,
        long: location.longitude,
        showLocation: showLocation,
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
      if (e.getErrorMessage?.contains('Adult') == true) {
        AdultContentPop.show(context: navigatorKey.currentContext!, isCaption: true, isComment: false);
      }
      emit(state.copyWith(createPostApiStatus: ApiStatus.failed));
      AppSnackBar.show(text: 'Could not create post. Please check your feed before retrying.');
      return;
    }
    emit(state.copyWith(createPostApiStatus: ApiStatus.success, redirectToHome: true, selectedFiles: [], editSelectedPost: []));
    reset();
    AppRoutes.appRouter.pop();
    AppSnackBar.show(text: 'Post has been created successfully');
    navigatorKey.currentContext?.read<HomeCubit>().roleBasedAccess(isUserProfileNeedToCall: false);
  }

  Future<void> postMemoryV2({required bool showLocation, int? emotionalTag}) async {
    if (state.isEdit || state.createPostApiStatus == ApiStatus.loading) return;
    if (!regularPostValidation || isMediaUploading) return;
    if (state.selectedTags.isNotEmpty) {
      AppSnackBar.show(text: 'Memory V2 does not support manual tags. Please clear selected tags first.');
      return;
    }
    final location = state.selectedLocation;
    if (location == null) {
      AppSnackBar.show(text: 'Please Select the location');
      return;
    }
    final caption = state.captionController.value.text.trim();
    final media = state.adultContent.map((item) => item['url']).whereType<String>().where((url) => url.isNotEmpty).toList();
    if (media.length < state.selectedFiles.length) {
      AppSnackBar.show(text: 'Please finish uploading all media');
      return;
    }
    if (caption.isEmpty && media.isEmpty) {
      AppSnackBar.show(text: 'Please add a caption or media');
      return;
    }
    if (state.containsAdultContent) {
      AdultContentPop.show(context: navigatorKey.currentContext!, isCaption: false, isComment: false);
      return;
    }
    emit(state.copyWith(createPostApiStatus: ApiStatus.loading));
    try {
      await createPostRepository.createMemoryV2(
        emotionalTag: emotionalTag,
        mediaFiles: media,
        caption: caption,
        lat: location.latitude,
        long: location.longitude,
        showLocation: showLocation,
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
      if (e.getErrorMessage?.contains('Adult') == true) {
        AdultContentPop.show(context: navigatorKey.currentContext!, isCaption: true, isComment: false);
      }
      emit(state.copyWith(createPostApiStatus: ApiStatus.failed));
      AppSnackBar.show(text: 'Could not create post. Please check your feed before retrying.');
      return;
    }
    emit(state.copyWith(createPostApiStatus: ApiStatus.success, redirectToHome: true, selectedFiles: [], editSelectedPost: []));
    reset();
    AppRoutes.appRouter.pop();
    AppSnackBar.show(text: 'Post has been created successfully');
    navigatorKey.currentContext?.read<HomeCubit>().roleBasedAccess(isUserProfileNeedToCall: false);
  }

  void clear() {
    emit(CreatePostState.init());
  }

  void onIsEditChanged(bool isEdit) {
    emit(state.copyWith(isEdit: isEdit));
  }

  /// Before [dataInit] in edit mode: set [userType] synchronously so the first
  /// frame does not show the user category row (roleBasedAccess is async).
  void seedUserTypeForEdit(ChatScreenParms? parms) {
    if (parms == null) return;
    final normalizedType = parms.userType.toLowerCase();
    if (parms.isOrganization || normalizedType == 'organization') {
      emit(state.copyWith(userType: UserType.organization));
    } else if (parms.isBlogger || normalizedType == 'blogger') {
      emit(state.copyWith(userType: UserType.blogger));
    } else {
      emit(state.copyWith(userType: UserType.user));
    }
  }

  bool get rentalPostValidation {
    final mediaFile = isMediaUploading;
    // final selectedFile = state.editSelectedPost.isNotEmpty;

    final location = state.selectedLocation?.latitude != null;
    final selectedFile =
        state.editSelectedPost.isNotEmpty || state.selectedFiles.isNotEmpty;
    bool hasTrue = state.adultContent.any((map) => map.values.contains(true));

    if (!state.isEdit && selectedFile) {
      if (mediaFile) {
        AppSnackBar.show(
          text: "We are Uploading media file please Wait for sometime",
        );
        return false;
      }
    }
    if (!location) {
      AppSnackBar.show(text: "Please Select the location");
      return false;
    }
    if (hasTrue) {
      AppSnackBar.show(text: "Please Remove Adult Content");
      return false;
    }

    return true;
  }

  void postRentalPost(bool isEdit, String postId) async {
    if (rentalPostValidation) {
      if (_blockedOnMissingTags(isEdit)) return;
      if (state.containsAdultContent) {
        AdultContentPop.show(
          context: navigatorKey.currentContext!,
          isCaption: false,
          isComment: false,
        );
      } else {
        emit(state.copyWith(createPostApiStatus: ApiStatus.loading));
        try {
          await createPostRepository.createRentalPost(
            mediaFiles:
                state.adultContent
                    .map((item) => item['url'] as String)
                    .toList(),
            caption: state.captionController.value.text.trim(),
            lat: state.selectedLocation?.latitude ?? 0.0,
            long: state.selectedLocation?.longitude ?? 0.0,
            isEdit: isEdit,
            postId: postId,
            state: state.deleteAfter30Days ? 1 : 2,
            aiTags: state.selectedTags.isNotEmpty ? state.selectedTags : null,
          );
          emit(
            state.copyWith(
              createPostApiStatus: ApiStatus.success,
              redirectToHome: true,
              selectedFiles: [],
              editSelectedPost: [],
            ),
          );
          emit(CreatePostState.init());
          pickedFiles.clear();
          AppRoutes.appRouter.pop();
          if (isEdit) {
            AppSnackBar.show(text: "Post has been updated successfully");
          } else {
            AppSnackBar.show(text: "Post has been created successfully");
          }
          final home = navigatorKey.currentContext?.read<HomeCubit>();
          if (home != null && !home.isClosed) {
            if (isEdit) {
              await home.refreshAfterPostEdit();
            } else {
              home.roleBasedAccess(isUserProfileNeedToCall: false);
            }
          }
        } catch (e) {
          log(e.getErrorMessage ?? '');
          if (e.getErrorMessage?.contains('Adult') == true) {
            AdultContentPop.show(
              context: navigatorKey.currentContext!,
              isCaption: true,
              isComment: false,
            );
          }
          emit(state.copyWith(createPostApiStatus: ApiStatus.failed));
        }
      }
    }
  }

  bool get emergencyPostValidation {
    final mediaFile = isMediaUploading;
    // final selectedFile = state.editSelectedPost.isNotEmpty;

    final location = state.selectedLocation?.latitude != null;
    final subCategory = state.selectedSubCategory.value.isNotEmpty;
    bool hasTrue = state.adultContent.any((map) => map.values.contains(true));

    // if (!selectedFile) {
    //   AppSnackBar.show(text: "Please Upload a photo/video");
    //   return false;
    // }
    final selectedFile =
        state.editSelectedPost.isNotEmpty || state.selectedFiles.isNotEmpty;

    if (!state.isEdit && selectedFile) {
      if (mediaFile) {
        AppSnackBar.show(
          text: "We are Uploading media file please Wait for sometime",
        );
        return false;
      }
    }
    if (!location) {
      AppSnackBar.show(text: "Please Select the location");
      return false;
    }
    if (!subCategory) {
      AppSnackBar.show(text: "Please select subcategory");
      return false;
    }
    if (hasTrue) {
      AppSnackBar.show(text: "Please Remove Adult Content");
      return false;
    }

    return true;
  }

  void postEmergencyPost(bool isEdit, String postId) async {
    if (emergencyPostValidation) {
      if (_blockedOnMissingTags(isEdit)) return;
      if (state.containsAdultContent) {
        AdultContentPop.show(
          context: navigatorKey.currentContext!,
          isCaption: false,
          isComment: false,
        );
      } else {
        emit(state.copyWith(createPostApiStatus: ApiStatus.loading));
        try {
          await createPostRepository.createEmergencyPost(
            mediaFiles:
                state.adultContent
                    .map((item) => item['url'] as String)
                    .toList(),
            caption: state.captionController.value.text.trim(),
            lat: state.selectedLocation?.latitude ?? 0,
            long: state.selectedLocation?.longitude ?? 0,
            emergencyType: state.selectedSubCategoryIndex,
            isEdit: isEdit,
            postId: postId,
            state: state.deleteAfter30Days ? 1 : 2,
            aiTags: state.selectedTags.isNotEmpty ? state.selectedTags : null,
          );
          emit(
            state.copyWith(
              createPostApiStatus: ApiStatus.success,
              redirectToHome: true,
              selectedFiles: [],
              editSelectedPost: [],
            ),
          );
          emit(CreatePostState.init());
          pickedFiles.clear();
          AppRoutes.appRouter.pop();
          if (isEdit) {
            AppSnackBar.show(text: "Post has been updated successfully");
          } else {
            AppSnackBar.show(text: "Post has been created successfully");
          }
          final home = navigatorKey.currentContext?.read<HomeCubit>();
          if (home != null && !home.isClosed) {
            if (isEdit) {
              await home.refreshAfterPostEdit();
            } else {
              home.roleBasedAccess(isUserProfileNeedToCall: false);
            }
          }
        } catch (e) {
          log(e.getErrorMessage ?? '');
          if (e.getErrorMessage?.contains('Adult') == true) {
            AdultContentPop.show(
              context: navigatorKey.currentContext!,
              isCaption: true,
              isComment: false,
            );
          }
          emit(state.copyWith(createPostApiStatus: ApiStatus.failed));
        }
      }
    }
  }

  bool get lostAndFoundPostValidation {
    final mediaFile = isMediaUploading;
    // final selectedFile = state.editSelectedPost.isNotEmpty;

    final location = state.selectedLocation?.latitude != null;
    bool hasTrue = state.adultContent.any((map) => map.values.contains(true));

    // if (!selectedFile) {
    //   AppSnackBar.show(text: "Please Upload a photo/video");
    //   return false;
    // }
    final selectedFile =
        state.editSelectedPost.isNotEmpty || state.selectedFiles.isNotEmpty;

    if (!state.isEdit && selectedFile) {
      if (mediaFile) {
        AppSnackBar.show(
          text: "We are Uploading media file please Wait for sometime",
        );
        return false;
      }
    }
    if (!location) {
      AppSnackBar.show(text: "Please Select the location");
      return false;
    }
    if (hasTrue) {
      AppSnackBar.show(text: "Please Remove Adult Content");
      return false;
    }

    return true;
  }

  void postLostFoundPost(bool isEdit, String postId) async {
    if (lostAndFoundPostValidation) {
      if (_blockedOnMissingTags(isEdit)) return;
      if (state.containsAdultContent) {
        AdultContentPop.show(
          context: navigatorKey.currentContext!,
          isCaption: false,
          isComment: false,
        );
      } else {
        emit(state.copyWith(createPostApiStatus: ApiStatus.loading));
        try {
          await createPostRepository.createLostFoundPost(
            mediaFiles:
                state.adultContent
                    .map((item) => item['url'] as String)
                    .toList(),
            caption: state.captionController.value.text.trim(),
            lat: state.selectedLocation?.latitude ?? 0,
            long: state.selectedLocation?.longitude ?? 0,
            isEdit: isEdit,
            postId: postId,
            state: state.deleteAfter30Days ? 1 : 2,
            aiTags: state.selectedTags.isNotEmpty ? state.selectedTags : null,
          );
          emit(
            state.copyWith(
              createPostApiStatus: ApiStatus.success,
              redirectToHome: true,
              selectedFiles: [],
              editSelectedPost: [],
            ),
          );
          emit(CreatePostState.init());
          pickedFiles.clear();
          AppRoutes.appRouter.pop();
          if (isEdit) {
            AppSnackBar.show(text: "Post has been updated successfully");
          } else {
            AppSnackBar.show(text: "Post has been created successfully");
          }
          final home = navigatorKey.currentContext?.read<HomeCubit>();
          if (home != null && !home.isClosed) {
            if (isEdit) {
              await home.refreshAfterPostEdit();
            } else {
              home.roleBasedAccess(isUserProfileNeedToCall: false);
            }
          }
        } catch (e) {
          log(e.getErrorMessage ?? '');
          if (e.getErrorMessage?.contains('Adult') == true) {
            AdultContentPop.show(
              context: navigatorKey.currentContext!,
              isCaption: true,
              isComment: false,
            );
          }
          emit(state.copyWith(createPostApiStatus: ApiStatus.failed));
        }
      }
    }
  }

  bool get dropMemoryPostValidation {
    final mediaFile = isMediaUploading;
    // final selectedFile = state.editSelectedPost.isNotEmpty;

    final location = state.selectedLocation?.latitude != null;
    final subCategory = state.selectedSubCategory.value.isNotEmpty;
    bool hasTrue = state.adultContent.any((map) => map.values.contains(true));

    // if (!selectedFile) {
    //   AppSnackBar.show(text: "Please Upload a photo/video");
    //   return false;
    // }
    final selectedFile =
        state.editSelectedPost.isNotEmpty || state.selectedFiles.isNotEmpty;

    if (!state.isEdit && selectedFile) {
      if (mediaFile) {
        AppSnackBar.show(
          text: "We are Uploading media file please Wait for sometime",
        );
        return false;
      }
    }
    if (!location) {
      AppSnackBar.show(text: "Please Select the location");
      return false;
    }
    if (!subCategory) {
      AppSnackBar.show(text: "Please select subcategory");
      return false;
    }

    if (hasTrue) {
      AppSnackBar.show(text: "Please Remove Adult Content");
      return false;
    }

    return true;
  }

  void postDropMemoryPost(bool isEdit, String postId) async {
    if (dropMemoryPostValidation) {
      if (_blockedOnMissingTags(isEdit)) return;
      if (state.containsAdultContent) {
        AdultContentPop.show(
          context: navigatorKey.currentContext!,
          isCaption: false,
          isComment: false,
        );
      } else {
        emit(state.copyWith(createPostApiStatus: ApiStatus.loading));
        try {
          await createPostRepository.createDropMemoryPost(
            mediaFiles:
                state.adultContent
                    .map((item) => item['url'] as String)
                    .toList(),
            caption: state.captionController.value.text.trim(),
            lat: state.selectedLocation?.latitude ?? 0,
            long: state.selectedLocation?.longitude ?? 0,
            placeName: state.placeController.value.text.trim(),
            emotionalTag: state.selectedSubCategoryIndex,
            isEdit: isEdit,
            postId: postId,
            aiTags: state.selectedTags.isNotEmpty ? state.selectedTags : null,
          );
          emit(
            state.copyWith(
              createPostApiStatus: ApiStatus.success,
              redirectToHome: true,
              selectedFiles: [],
              editSelectedPost: [],
            ),
          );
          emit(CreatePostState.init());
          pickedFiles.clear();
          AppRoutes.appRouter.pop();
          if (isEdit) {
            AppSnackBar.show(text: "Post has been updated successfully");
          } else {
            AppSnackBar.show(text: "Post has been created successfully");
          }
          final home = navigatorKey.currentContext?.read<HomeCubit>();
          if (home != null && !home.isClosed) {
            if (isEdit) {
              await home.refreshAfterPostEdit();
            } else {
              home.roleBasedAccess(isUserProfileNeedToCall: false);
            }
          }
        } catch (e) {
          if (e.getErrorMessage?.contains('Adult') == true) {
            AdultContentPop.show(
              context: navigatorKey.currentContext!,
              isCaption: true,
              isComment: false,
            );
          }
          emit(state.copyWith(createPostApiStatus: ApiStatus.failed));
        }
      }
    }
  }

  bool get localEventsPostValidation {
    final mediaFile = isMediaUploading;
    // final selectedFile = state.editSelectedPost.isNotEmpty;

    final location = state.selectedLocation?.latitude != null;

    bool hasTrue = state.adultContent.any((map) => map.values.contains(true));

    // if (!selectedFile) {
    //   AppSnackBar.show(text: "Please Upload a photo/video");
    //   return false;
    // }
    final selectedFile =
        state.editSelectedPost.isNotEmpty || state.selectedFiles.isNotEmpty;

    if (!state.isEdit && selectedFile) {
      if (mediaFile) {
        AppSnackBar.show(
          text: "We are Uploading media file please Wait for sometime",
        );
        return false;
      }
    }
    if (!location) {
      AppSnackBar.show(text: "Please Select the location");
      return false;
    }

    if (hasTrue) {
      AppSnackBar.show(text: "Please Remove Adult Content");
      return false;
    }

    return true;
  }

  void postLocalEventPost(bool isEdit, String postId) async {
    if (localEventsPostValidation) {
      if (_blockedOnMissingTags(isEdit)) return;
      if (state.containsAdultContent) {
        AdultContentPop.show(
          context: navigatorKey.currentContext!,
          isCaption: false,
          isComment: false,
        );
      } else {
        emit(state.copyWith(createPostApiStatus: ApiStatus.loading));
        try {
          await createPostRepository.createLocalEventPost(
            mediaFiles:
                state.adultContent
                    .map((item) => item['url'] as String)
                    .toList(),
            caption: state.captionController.value.text.trim(),
            lat: state.selectedLocation?.latitude ?? 0,
            long: state.selectedLocation?.longitude ?? 0,
            placeName: state.placeController.value.text.trim(),
            emotionalTag: state.selectedSubCategoryIndex,
            isEdit: isEdit,
            postId: postId,
            aiTags: state.selectedTags.isNotEmpty ? state.selectedTags : null,
          );
          emit(
            state.copyWith(
              createPostApiStatus: ApiStatus.success,
              redirectToHome: true,
              selectedFiles: [],
              editSelectedPost: [],
            ),
          );
          emit(CreatePostState.init());
          pickedFiles.clear();
          AppRoutes.appRouter.pop();
          if (isEdit) {
            AppSnackBar.show(text: "Post has been updated successfully");
          } else {
            AppSnackBar.show(text: "Post has been created successfully");
          }
          final home = navigatorKey.currentContext?.read<HomeCubit>();
          if (home != null && !home.isClosed) {
            if (isEdit) {
              await home.refreshAfterPostEdit();
            } else {
              home.roleBasedAccess(isUserProfileNeedToCall: false);
            }
          }
        } catch (e) {
          if (e.getErrorMessage?.contains('Adult') == true) {
            AdultContentPop.show(
              context: navigatorKey.currentContext!,
              isCaption: true,
              isComment: false,
            );
          }
          emit(state.copyWith(createPostApiStatus: ApiStatus.failed));
        }
      }
    }
  }

  void reset() {
    selectedType = null;
    pickedFiles.clear();
    _pendingUploads = 0;
    emit(CreatePostState.init());
  }

  void onStartTimeTapped() async {
    final dob = await showTimePicker(
      context: navigatorKey.currentState!.context,
      initialTime: TimeOfDay.now(),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: Theme.of(context).copyWith(
            timePickerTheme: TimePickerThemeData(
              dialHandColor: AppColors.primary01,
              entryModeIconColor: AppColors.primary01,
            ),
          ),
          child: child!,
        );
      },
    );
    if (dob != null) {
      emit(
        state.copyWith(
          orgsStartTime: state.orgsStartTime.copyWith(
            value: TextEditingController(text: customFormat(dob)),
          ),
        ),
      );
    }
  }

  void onCloseTimeTapped() async {
    final dob = await showTimePicker(
      context: navigatorKey.currentState!.context,
      initialTime: TimeOfDay.now(),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: Theme.of(context).copyWith(
            timePickerTheme: TimePickerThemeData(
              dialHandColor: AppColors.primary01,
              entryModeIconColor: AppColors.primary01,
            ),
          ),
          child: child!,
        );
      },
    );
    if (dob != null) {
      emit(
        state.copyWith(
          orgClosingTime: state.orgClosingTime.copyWith(
            value: TextEditingController(text: customFormat(dob)),
          ),
        ),
      );
    }
  }

  String customFormat(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'A.M' : 'P.M';
    return '$hour:$minute $period';
  }

  bool get organizationPostValidation {
    final mediaFile = state.prgressIndecator == 1.0;
    bool hasTrue = state.adultContent.any((map) => map.values.contains(true));

    final location = state.selectedLocation?.latitude != null;

    // Only Real Estate & PG (organizationType == 6) prompts the user to pick
    // a location on the create-post screen. All other org categories don't
    // show that section, so we must not block them with a location check.
    final orgType =
        navigatorKey.currentContext
            ?.read<HomeCubit>()
            .state
            .organizationProfileModel
            ?.profile
            ?.firstOrNull
            ?.organizationType ??
        0;
    final isLocationRequired = orgType == 6;

    // For create, selected media exists immediately in selectedFiles.
    // Uploaded URLs arrive later into adultContent/editSelectedPost.
    final hasPickedMedia = state.selectedFiles.isNotEmpty;
    if (!state.isEdit && !hasPickedMedia) {
      AppSnackBar.show(text: "Please Upload a photo/video");
      return false;
    }

    if (hasTrue) {
      AppSnackBar.show(text: "Please Remove Adult Content");
      return false;
    }

    if (!state.isEdit && hasPickedMedia) {
      if (!mediaFile) {
        AppSnackBar.show(
          text: "We are Uploading media file please Wait for sometime",
        );
        return false;
      }
    }

    // Even when progress is 1.0, make sure we actually have URLs to send.
    if (!state.isEdit && hasPickedMedia) {
      final uploadedUrls =
          state.adultContent.map((e) => e['url']).whereType<String>().toList();
      if (uploadedUrls.isEmpty) {
        AppSnackBar.show(
          text: "We are Uploading media file please Wait for sometime",
        );
        return false;
      }
    }
    if (isLocationRequired && !location) {
      AppSnackBar.show(text: "Please Select the location");
      return false;
    }

    return true;
  }

  void onOrgShoppingEditOfferTimelineToggle(bool value) {
    emit(state.copyWith(orgShoppingEditIncludeOfferTimeline: value));
  }

  void createOrganizationalPost(bool isEdit, String postId) async {
    if (organizationPostValidation) {
      if (_blockedOnMissingTags(isEdit)) return;
      final orgType =
          navigatorKey.currentContext
              ?.read<HomeCubit>()
              .state
              .organizationProfileModel
              ?.profile
              ?.firstOrNull
              ?.organizationType ??
          0;
      final isRealEstateOrPg = orgType == 6;
      final isShoppingLifestyle = !isRealEstateOrPg;
      final includeOfferTimeline =
          isShoppingLifestyle &&
          (!isEdit || state.orgShoppingEditIncludeOfferTimeline);

      final offer = state.offerController.value.text.trim(); // "Yes" / "No"
      if (isShoppingLifestyle && includeOfferTimeline) {
        // Create OR explicitly editing the offer timeline: require a clear choice.
        if (offer.isEmpty) {
          AppSnackBar.show(
            text: 'Select Yes or No for offers/events available.',
          );
          return;
        }
        // If timeline is applicable and enabled, "Yes" must have BOTH dates.
        if (offer == 'Yes' &&
            (state.startDate.isEmpty || state.endDate.isEmpty)) {
          AppSnackBar.show(
            text: 'Please select both open and close dates for the offer.',
          );
          return;
        }
        // A new offer cannot start before today. The picker now blocks past
        // days, but this also catches a stale date left in state — e.g. the
        // screen was opened yesterday and submitted today.
        //
        // Not applied when editing: an offer that legitimately began last week
        // must stay editable.
        if (offer == 'Yes' && !isEdit && state.startDate.isNotEmpty) {
          final from = DateTime.tryParse(state.startDate)?.toLocal();
          if (from != null) {
            final now = DateTime.now();
            final today = DateTime(now.year, now.month, now.day);
            final fromDay = DateTime(from.year, from.month, from.day);
            if (fromDay.isBefore(today)) {
              AppSnackBar.show(
                text: 'Offer start date cannot be in the past.',
              );
              return;
            }
          }
        }
        // Reject only when the close DATE is on an earlier calendar day than
        // the open DATE. We compare dates only (time is ignored), so a same-day
        // offer like 29th → 29th is valid — it's just a one-day offer.
        if (offer == 'Yes' &&
            state.startDate.isNotEmpty &&
            state.endDate.isNotEmpty) {
          final from = DateTime.tryParse(state.startDate)?.toLocal();
          final to = DateTime.tryParse(state.endDate)?.toLocal();
          if (from != null && to != null) {
            final fromDay = DateTime(from.year, from.month, from.day);
            final toDay = DateTime(to.year, to.month, to.day);
            if (toDay.isBefore(fromDay)) {
              AppSnackBar.show(
                text: 'Close date cannot be before the open date.',
              );
              return;
            }
          }
        }
      }

      // Ensure backend semantics:
      // - Offer "Yes" => send both from/to strings
      // - Offer "No"  => send nulls (via empty strings -> repository maps to null)
      final startTimeToSend =
          (isShoppingLifestyle && includeOfferTimeline && offer == 'Yes')
              ? state.startDate
              : '';
      final closeTimeToSend =
          (isShoppingLifestyle && includeOfferTimeline && offer == 'Yes')
              ? state.endDate
              : '';

      if (state.containsAdultContent) {
        AdultContentPop.show(
          context: navigatorKey.currentContext!,
          isCaption: false,
          isComment: false,
        );
      } else {
        emit(
          state.copyWith(createOrganizationalPostApiStatus: ApiStatus.loading),
        );
        try {
          // extractAndConvertTimeToIso(state.orgsStartTime.value.text);
          await createPostRepository.createOrganizationPost(
            propertyStatus: state.propertyStatus.toLowerCase(),
            caption: state.captionController.value.text.trim(),
            mediaFiles:
                state.adultContent
                    .map((item) => item['url'] as String)
                    .toList(),
            startTime: startTimeToSend,
            closeTime: closeTimeToSend,
            lat: state.selectedLocation?.latitude ?? 0.0,
            long: state.selectedLocation?.longitude ?? 0.0,
            isEdit: isEdit,
            includeOfferTimelineFields: includeOfferTimeline,
            postId: postId,
            aiTags: state.selectedTags.isNotEmpty ? state.selectedTags : null,
          );
          emit(
            state.copyWith(
              createOrganizationalPostApiStatus: ApiStatus.success,
              redirectToHome: true,
              selectedFiles: [],
              editSelectedPost: [],
            ),
          );
          clearBlogger();
          pickedFiles.clear();
          AppRoutes.appRouter.pop();
          if (isEdit) {
            AppSnackBar.show(text: "Post has been updated successfully");
          } else {
            AppSnackBar.show(text: "Post has been created successfully");
          }
          final home = navigatorKey.currentContext?.read<HomeCubit>();
          if (home != null && !home.isClosed) {
            if (isEdit) {
              await home.refreshAfterPostEdit();
            } else {
              home.roleBasedAccess(isUserProfileNeedToCall: false);
            }
          }
        } catch (e) {
          if (e.getErrorMessage?.contains('Adult') == true) {
            AdultContentPop.show(
              context: navigatorKey.currentContext!,
              isCaption: true,
              isComment: false,
            );
          }
          emit(
            state.copyWith(createOrganizationalPostApiStatus: ApiStatus.failed),
          );
        }
      }
    }
  }

  bool get bloggerPostValidation {
    final mediaFile = state.prgressIndecator == 1.0;
    // final selectedFile = state.editSelectedPost.isNotEmpty;

    final location = state.selectedLocation?.latitude != null;

    bool hasTrue = state.adultContent.any((map) => map.values.contains(true));
    // final subCategory = state.selectedSubCategory.value.isNotEmpty;
    final rating = state.rating != 0;

    final hasPickedMedia = state.selectedFiles.isNotEmpty;
    if (!state.isEdit && !hasPickedMedia) {
      AppSnackBar.show(text: "Please Upload a photo/video");
      return false;
    }

    if (!state.isEdit && hasPickedMedia) {
      if (!mediaFile) {
        AppSnackBar.show(
          text: "We are Uploading media file please Wait for sometime",
        );
        return false;
      }
    }
    if (!state.isEdit && hasPickedMedia) {
      final uploadedUrls =
          state.adultContent.map((e) => e['url']).whereType<String>().toList();
      if (uploadedUrls.isEmpty) {
        AppSnackBar.show(
          text: "We are Uploading media file please Wait for sometime",
        );
        return false;
      }
    }
    if (!location) {
      AppSnackBar.show(text: "Please Select the location");
      return false;
    }
    if (hasTrue) {
      AppSnackBar.show(text: "Please Remove Adult Content");
      return false;
    }
    // if (!subCategory) {
    //   AppSnackBar.show(text: "Please select subcategory");
    //   return false;
    // }
    if (!rating) {
      AppSnackBar.show(text: "Please Select Rating");
      return false;
    }

    return true;
  }

  void addBloggerPost(bool isEdit, String postId) async {
    if (bloggerPostValidation) {
      if (_blockedOnMissingTags(isEdit)) return;
      if (state.containsAdultContent) {
        AdultContentPop.show(
          context: navigatorKey.currentContext!,
          isCaption: false,
          isComment: false,
        );
      } else {
        emit(
          state.copyWith(createOrganizationalPostApiStatus: ApiStatus.loading),
        );
        try {
          await createPostRepository.createBloggerPost(
            rating: state.rating,
            caption: state.captionController.value.text.trim(),
            mediaFiles:
                state.adultContent
                    .map((item) => item['url'] as String)
                    .toList(),

            lat: state.selectedLocation?.latitude ?? 0.0,
            long: state.selectedLocation?.longitude ?? 0.0,
            type: state.selectedCategoryIndex,
            placeName: state.placeController.value.text.trim(),
            isEdit: isEdit,
            postId: postId,
            aiTags: state.selectedTags.isNotEmpty ? state.selectedTags : null,
          );
          emit(
            state.copyWith(
              createOrganizationalPostApiStatus: ApiStatus.success,
              redirectToHome: true,
              selectedFiles: [],
              editSelectedPost: [],
            ),
          );
          clearBlogger();
          pickedFiles.clear();
          // emit(CreatePostState.init());
          AppRoutes.appRouter.pop();
          if (isEdit) {
            AppSnackBar.show(text: "Post has been updated successfully");
          } else {
            AppSnackBar.show(text: "Post has been created successfully");
          }
          final home = navigatorKey.currentContext?.read<HomeCubit>();
          if (home != null && !home.isClosed) {
            if (isEdit) {
              await home.refreshAfterPostEdit();
            } else {
              home.roleBasedAccess(isUserProfileNeedToCall: false);
            }
          }
          navigatorKey.currentContext
              ?.read<BottomNavigationCubit>()
              .setAppNavigationBarIndex(0);
        } catch (e) {
          if (e.getErrorMessage?.contains('Adult') == true) {
            AdultContentPop.show(
              context: navigatorKey.currentContext!,
              isCaption: true,
              isComment: false,
            );
          }
          emit(
            state.copyWith(createOrganizationalPostApiStatus: ApiStatus.failed),
          );
        }
      }
    }
  }

  void clearBlogger() {
    emit(
      state.copyWith(
        editSelectedPost: [],
        selectedCategory: FieldState.initial(value: ''),
        selectedSubCategory: FieldState.initial(value: ''),
        selectedCategoryIndex: 0,
        selectedSubCategoryIndex: 0,
        placeController: state.placeController.copyWith(
          value: TextEditingController(text: ''),
        ),
        orgShoppingEditIncludeOfferTimeline: false,
        rating: 0,
        selectedFiles: [],
        prgressIndecator: 0.0,
        offerController: state.offerController.copyWith(
          value: TextEditingController(text: ''),
        ),
        endDate: '',
        startDate: '',
        captionController: state.placeController.copyWith(
          value: TextEditingController(text: ''),
        ),
      ),
    );
  }

  String timeToIsoString(String timeString) {
    try {
      // Clean and normalize the input
      String cleanTime = timeString.trim();

      // Use regex to extract hours, minutes, and AM/PM
      RegExp regex = RegExp(
        r'^(\d{1,2}):(\d{2})\s*(A\.?M\.?|P\.?M\.?)$',
        caseSensitive: false,
      );
      RegExpMatch? match = regex.firstMatch(cleanTime);

      if (match == null) {
        throw FormatException('Invalid time format: $timeString');
      }

      // Extract components
      int hours = int.parse(match.group(1)!);
      int minutes = int.parse(match.group(2)!);
      String period = match.group(3)!.toUpperCase();

      // Validate hours and minutes
      if (hours < 1 || hours > 12) {
        throw FormatException('Hours must be between 1 and 12');
      }
      if (minutes < 0 || minutes > 59) {
        throw FormatException('Minutes must be between 0 and 59');
      }

      // Convert to 24-hour format
      if (period.startsWith('P') && hours != 12) {
        hours += 12;
      } else if (period.startsWith('A') && hours == 12) {
        hours = 0;
      }

      // Get current date
      DateTime now = DateTime.now();

      // Create new DateTime with today's date and specified time
      DateTime dateTime = DateTime(
        now.year,
        now.month,
        now.day,
        hours,
        minutes,
        0, // seconds
        0, // milliseconds
      );

      // Return ISO string
      return dateTime.toLocal().toIso8601String();
    } catch (e) {
      print('Error converting time "$timeString": $e');
      rethrow;
    }
  }

  void roleBasedAccess() async {
    final userType = await SecureStorage.instance.read(AppStrings.userType);
    if (userType == 'user') {
      emit(state.copyWith(userType: UserType.user));
    } else if (userType == 'organization') {
      emit(state.copyWith(userType: UserType.organization));
    } else if (userType == 'blogger') {
      emit(state.copyWith(userType: UserType.blogger));
    } else {
      emit(state.copyWith(userType: UserType.user));
    }
  }

  void saveUserType() {
    final userType =
        navigatorKey.currentContext?.read<HomeCubit>().state.userType;
    emit(state.copyWith(userType: userType));
  }

  void onVisibilityChanged(int value) {
    emit(state.copyWith(visibility: value));
  }

  void onLocationSelected(LatLng selectedLocation) {
    emit(state.copyWith(selectedLocation: selectedLocation));
  }

  void onPlaceControllerChanged(String value) {
    emit(
      state.copyWith(
        placeController: state.placeController.copyWith(
          value: TextEditingController(text: value),
        ),
      ),
    );
  }

  Future<void> getPlaceNameFromCoordinates() async {
    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
    List<Placemark> placemarks = await placemarkFromCoordinates(
      position.latitude,
      position.longitude,
    );

    if (placemarks.isNotEmpty) {
      Placemark place = placemarks.first;
      emit(
        state.copyWith(
          placeController: state.placeController.copyWith(
            value: TextEditingController(
              text:
                  "${place.name}, ${place.locality}, ${place.administrativeArea}, ${place.country}",
            ),
          ),
        ),
      );
    }
  }

  /// Same flow as picking a place on the map: sets [selectedLocation] + search text.
  /// India bounds match create-post search validation.
  Future<void> fillSearchWithCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        AppSnackBar.show(text: 'Please turn on location services.');
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          AppSnackBar.show(text: 'Location permission denied.');
          return;
        }
      }
      if (permission == LocationPermission.deniedForever) {
        AppSnackBar.show(
          text: 'Location permission permanently denied. Enable in settings.',
        );
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      final lat = position.latitude;
      final lon = position.longitude;
      const latMin = 8.0667, latMax = 37.1000;
      const lonMin = 68.1167, lonMax = 97.4167;
      if (lat < latMin || lat > latMax || lon < lonMin || lon > lonMax) {
        AppSnackBar.show(text: 'Please select a location within India.');
        return;
      }
      onLocationSelected(LatLng(lat, lon));
      final placemarks = await placemarkFromCoordinates(lat, lon);
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        final parts = <String>[
          if (place.name != null && place.name!.trim().isNotEmpty)
            place.name!.trim(),
          if (place.locality != null && place.locality!.trim().isNotEmpty)
            place.locality!.trim(),
          if (place.administrativeArea != null &&
              place.administrativeArea!.trim().isNotEmpty)
            place.administrativeArea!.trim(),
          if (place.country != null && place.country!.trim().isNotEmpty)
            place.country!.trim(),
        ];
        final addr = parts.join(', ');
        onPlaceControllerChanged(
          addr.isNotEmpty
              ? addr
              : '${lat.toStringAsFixed(5)}, ${lon.toStringAsFixed(5)}',
        );
      } else {
        onPlaceControllerChanged(
          '${lat.toStringAsFixed(5)}, ${lon.toStringAsFixed(5)}',
        );
      }
    } catch (e, st) {
      log('fillSearchWithCurrentLocation: $e', stackTrace: st);
      AppSnackBar.show(text: 'Could not get current location.');
    }
  }

  void onDeleteAfter30DaysChanged(bool value) {
    emit(state.copyWith(deleteAfter30Days: value));
  }

  void onRatingChanged(int rating) {
    emit(state.copyWith(rating: rating));
  }

  void onStartChanged(String value) {
    emit(
      state.copyWith(
        startDate: value,
        orgsStartTime: state.orgsStartTime.copyWith(
          value: TextEditingController(text: value.toDDMMMYYYY()),
        ),
      ),
    );
  }

  void onEndChanged(String value) {
    emit(
      state.copyWith(
        endDate: value,
        orgClosingTime: state.orgClosingTime.copyWith(
          value: TextEditingController(text: value.toDDMMMYYYY()),
        ),
      ),
    );
  }

  void dataInit(ChatScreenParms? parms) async {
    final emergency = [
      'Medical Emergencies',
      'Blood-Related Emergencies',
      'Fire Accidents',
      'Road Accidents',
      'Road Closures',
      'Natural Disasters',
      'Gas Leaks and Chemical Hazards',
      'Crime or Public Safety Threats',
      'Utility or Infrastructure Failures',
      'Public Health Emergencies',
      'Others',
    ];
    final emotionalTags = ['😀', '😞', '😨', '😡', '🤮', '😯', '🙂'];
    final category = [
      'Regular',
      'Emergency',
      'Lost and Found',
      'Rentals',
      'Drop A Memory',
      'Local Events',
    ];
    final blogger = [
      'Restaurant and Hotel',
      'Fast Food and Street Food',
      'Travel',
      'Fashion and Apparel',
      'Cafe and Parlours',
      'Resorts',
      'Pub',
    ];
    final organization = [
      'Shopping and Lifestyle',
      'Food and Beverage',
      'Health and Beauty',
      'Home and Livings',
      'Education and Training',
      'Real Estate and PG',
      'Automotive',
      'Technology and IT',
      'Travel and Tourism',
      'Sports and Outdoor',
      'Arts and Entertainment',
      'Pet Care and Animal Care',
      'Non - Profit and Community',
      'Events and Exhibitions',
      'Fitness and Recreation',
      'Others',
    ];

    final String editCategoryValue;
    if (parms?.userType == 'user') {
      // Some edit payloads carry inconsistent postType for emotional-tag posts.
      // In that case, trust isEmotionalTag and force Drop A Memory so emoji list shows.
      editCategoryValue =
          (parms?.isEmotionalTag ?? false)
              ? 'Drop A Memory'
              : category[safeIndex(parms?.postType)];
    } else if (parms?.isOrganization ?? false) {
      editCategoryValue = organization[safeIndex(parms?.postType)];
    } else {
      editCategoryValue = blogger[safeIndex(parms?.postType)];
    }

    emit(
      state.copyWith(
        captionController: state.captionController.copyWith(
          value: TextEditingController(text: parms?.caption ?? ''),
        ),
        selectedCategory: state.selectedCategory.copyWith(
          value: editCategoryValue,
        ),
        selectedCategoryIndex:
            (parms?.isEmotionalTag ?? false)
                ? category.indexOf('Drop A Memory')
                : safeIndex(parms?.postType),

        editSelectedPost: parms?.media,
        rating: parms?.rating,
        startDate: parms?.offerFromTime ?? '',
        endDate: parms?.offerToTime ?? '',
        orgsStartTime: state.orgsStartTime.copyWith(
          value: TextEditingController(
            text:
                (parms?.offerFromTime ?? '').isNotEmpty
                    ? (parms?.offerFromTime ?? '').toDDMMMYYYY()
                    : '',
          ),
        ),
        orgClosingTime: state.orgClosingTime.copyWith(
          value: TextEditingController(
            text:
                (parms?.offerToTime ?? '').isNotEmpty
                    ? (parms?.offerToTime ?? '').toDDMMMYYYY()
                    : '',
          ),
        ),
        offerController: state.offerController.copyWith(
          value: TextEditingController(
            text:
                ((parms?.offerFromTime ?? '').isNotEmpty &&
                        (parms?.offerToTime ?? '').isNotEmpty)
                    ? 'Yes'
                    : 'No',
          ),
        ),
        // Edit screen requirement: keep toggle OFF by default.
        orgShoppingEditIncludeOfferTimeline: false,
      ),
    );
    if ((parms?.isEmotionalTag ?? false) || parms?.postType != 1) {
      int normalizeSubTypeIndex(int raw, int length) {
        if (raw >= 0 && raw < length) return raw; // already 0-based
        final oneBased = raw - 1;
        if (oneBased >= 0 && oneBased < length) return oneBased; // 1-based
        return 0;
      }

      final rawSubType = parms?.subPostType;
      final isEmotional = parms?.isEmotionalTag == true;
      final subTypeIndex =
          rawSubType == null
              ? 0
              : isEmotional
              ? normalizeSubTypeIndex(rawSubType, emotionalTags.length)
              : normalizeSubTypeIndex(rawSubType, emergency.length);
      final subTypeValue =
          rawSubType == null
              ? ''
              : isEmotional
              ? emotionalTags[subTypeIndex]
              : emergency[subTypeIndex];

      onLocationSelected(parms?.latlong ?? LatLng(0.0, 0.0));
      emit(
        state.copyWith(
          selectedSubCategory: state.selectedSubCategory.copyWith(
            value: subTypeValue,
          ),
          selectedSubCategoryIndex: subTypeIndex,
          placeController: state.placeController.copyWith(
            value: TextEditingController(
              text: await getPlaceName(
                parms?.latlong.latitude ?? 0.0,
                parms?.latlong.longitude ?? 0.0,
              ),
            ),
          ),
          deleteAfter30Days: parms?.status == 1 ? true : false,
        ),
      );
    }
    if ((parms?.isBlogger ?? false) || (parms?.isOrganization ?? false)) {
      onLocationSelected(parms?.latlong ?? LatLng(0.0, 0.0));
      emit(
        state.copyWith(
          propertyStatus: parms?.propertyStatus.capitalize,
          placeController: state.placeController.copyWith(
            value: TextEditingController(
              text: await getPlaceName(
                parms?.latlong.latitude ?? 0.0,
                parms?.latlong.longitude ?? 0.0,
              ),
            ),
          ),
        ),
      );
    }
  }

  Future<String> getPlaceName(double lat, double lon) async {
    List<Placemark> placemarks = await placemarkFromCoordinates(lat, lon);
    Placemark place = placemarks.first;
    return "${place.street}, ${place.locality}, ${place.country}";
  }

  int safeIndex(int? value) {
    if (value == null) return 0;
    final idx = value - 1;
    return idx < 0 ? 0 : idx;
  }

  void onOfferChanged(String value) {
    emit(
      state.copyWith(
        offerController: state.offerController.copyWith(
          value: TextEditingController(text: value),
        ),
      ),
    );
  }

  void onPropertyStatusChanged(String value) {
    emit(state.copyWith(propertyStatus: value));
  }

  void onTagToggled(String tag) {
    final list = List<String>.from(state.selectedTags);
    if (list.contains(tag)) {
      list.remove(tag);
    } else {
      list.add(tag);
    }
    emit(
      state.copyWith(
        selectedTags: list,
        tagsRequiredError: list.isNotEmpty ? false : state.tagsRequiredError,
      ),
    );
  }

  void removeImage(int index) {
    // Don't allow removal mid-upload: the in-flight upload would finish and
    // re-add the "removed" media to adultContent, so it would get posted.
    if (isMediaUploading) {
      AppSnackBar.show(text: "Please wait for the upload to finish.");
      return;
    }
    final list = List.of(state.selectedFiles);
    final list2 = List.of(state.editSelectedPost);
    if (index >= 0 && index < list.length) {
      list.removeAt(index);
    }
    final removedRecords = state.adultContent.where((map) => map.containsKey('$index'));
    if (!state.isEdit) {
      final removedUrls = removedRecords.map((map) => map['url']).toSet();
      list2.removeWhere(removedUrls.contains);
    } else if (index >= 0 && index < list2.length) {
      list2.removeAt(index);
    }
    if (state.adultIndex == index) {
      emit(state.copyWith(containsAdultContent: false));
    }
    List<Map<String, dynamic>> adultContent = List.of(state.adultContent);
    adultContent.removeWhere((map) => map.containsKey('$index'));

    List<Map<String, dynamic>> updatedAdultContent = [];

    for (int i = 0; i < adultContent.length; i++) {
      final oldMap = adultContent[i];
      final oldValueKey = oldMap.keys.firstWhere(
        (k) => k != 'url',
        orElse: () => '0',
      );
      final value = oldMap[oldValueKey];
      final url = oldMap['url'];

      final oldIndex = int.tryParse(oldValueKey) ?? i;
      final newIndex = oldIndex > index ? oldIndex - 1 : oldIndex;
      updatedAdultContent.add({'$newIndex': value, 'url': url});
    }

    emit(
      state.copyWith(
        selectedFiles: list,
        editSelectedPost: list2,
        containsAdultContent: updatedAdultContent.any((map) => map.values.contains(true)),
        adultIndex: updatedAdultContent.where((map) => map.values.contains(true)).map((map) => int.tryParse(map.keys.firstWhere((key) => key != 'url', orElse: () => '-1')) ?? -1).fold<int>(-1, (previous, current) => previous == -1 ? current : previous),
        adultContent: updatedAdultContent,
      ),
    );

    // Keep the working list in sync with what's on screen, so the next pick
    // accumulates correctly and indices stay aligned.
    pickedFiles
      ..clear()
      ..addAll(list);

    // Release the media-type lock once nothing is selected. Otherwise removing
    // a video leaves selectedType == "video", which restricts the next picker
    // to videos only — so the user "can't upload an image" (and vice versa).
    if (list.isEmpty && list2.isEmpty) {
      selectedType = null;
    }
  }

  void clearHomeCubit() {
    emit(CreatePostState.init());
  }
}
