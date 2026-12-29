import 'package:around_you/pages/create_post/screen/organization_compose_screen.dart';
import 'dart:async';
import 'package:flutter/rendering.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:around_you/pages/home/screen/post_comment.dart';
import 'package:adaptive_theme/adaptive_theme.dart';
import 'package:around_you/constants/image_path.dart';
import 'package:around_you/pages/chat/domain/chat_cubit.dart';
import 'package:around_you/pages/chat/screen/chat_detail_screen.dart';
import 'package:around_you/pages/create_post/screen/create_post.dart';
import 'package:around_you/pages/create_post/screen/rating_widget.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/home/domain/home_state.dart';
import 'package:around_you/pages/home/screen/report.dart';
import 'package:around_you/pages/profile/screen/profile.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';

import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/shared/shared.dart';
import 'package:around_you/shared/video_s.dart';
import 'package:around_you/shared/widgets/app_crousal_with_indicator.dart';

import 'package:around_you/shared/widgets/buttons/app_clickable.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:around_you/utils/snack_bar.dart';
import 'package:carousel_slider/carousel_slider.dart'
    as carousel_slider_controller;

import 'package:flutter/material.dart' hide CarouselController;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:readmore/readmore.dart';
import 'package:url_launcher/url_launcher.dart';

class CommonPostWidgetDetails {
  final bool isV2Feed;
  final bool? organizationPropertyFlag;
  final bool? organizationShowLocation;
  final String? fullName;
  final String? dateTimeAgo;
  final String? caption;
  final double? lat;
  final double? long;
  final List<String>? midea;
  final String? emotionalTag;
  final int? upVoteCount;
  final String? postId;
  final bool? isUserUpVoted;
  final String? profile;
  final bool? isUserPost;
  final bool? isOrganizationPost;
  final bool? isBloggerPost;
  final int? rating;
  final String? userName;
  final String? userId;
  final String userType;
  final int? emergencyType;
  final int? status;
  final int? index;
  final bool? isFollowed;
  final bool? isUserSaved;
  final int? postType;
  final String? placeName;
  final bool? isEdit;
  final int? subType;
  final bool? isEmotionalTag;
  final bool? formActivities;
  final String? googleDistance;
  final int? commentCount;
  final int? views;
  final int? mapCounts;
  final String? propertyStatus;
  final bool? orgIsVerified;
  final bool? blogIsVerified;
  final DateTime? offerFromTime;
  final DateTime? offerToTime;

  CommonPostWidgetDetails({
    this.isV2Feed = false,
    this.organizationPropertyFlag,
    this.organizationShowLocation,
    this.caption,
    this.dateTimeAgo,
    this.emotionalTag,
    this.fullName,
    this.lat,
    this.long,
    this.midea,
    this.upVoteCount,
    this.postId,
    this.isUserUpVoted,
    this.profile,
    this.isOrganizationPost,
    this.isUserPost,
    this.isBloggerPost,
    this.rating,
    this.userName,
    this.userId,
    required this.userType,
    this.emergencyType,
    this.status,
    this.index,
    this.isFollowed,
    this.isUserSaved,
    this.postType,
    this.placeName,
    this.isEdit,
    this.subType,
    this.isEmotionalTag,
    this.formActivities,
    this.googleDistance,
    this.commentCount,
    this.views,
    this.mapCounts,
    this.propertyStatus,
    this.orgIsVerified,
    this.blogIsVerified,
    this.offerFromTime,
    this.offerToTime,
  });

  CommonPostWidgetDetails copyWith({
    bool? isV2Feed,
    bool? organizationPropertyFlag,
    bool? organizationShowLocation,
    String? fullName,
    String? dateTimeAgo,
    String? caption,
    double? lat,
    double? long,
    List<String>? midea,
    String? emotionalTag,
    int? upVoteCount,
    String? postId,
    bool? isUserUpVoted,
    String? profile,
    bool? isUserPost,
    bool? isOrganizationPost,
    bool? isBloggerPost,
    int? rating,
    String? userName,
    String? userId,
    String? userType,
    int? emergencyType,
    int? status,
    int? index,
    bool? isFollowed,
    bool? isUserSaved,
    int? postType,
    String? placeName,
    bool? isEdit,
    int? subType,
    bool? isEmotionalTag,
    bool? formActivities,
    String? googleDistance,
    int? commentCount,
    int? views,
    int? mapCounts,
    String? propertyStatus,
    bool? orgIsVerified,
    bool? blogIsVerified,
    DateTime? offerFromTime,
    DateTime? offerToTime,
  }) {
    return CommonPostWidgetDetails(
      isV2Feed: isV2Feed ?? this.isV2Feed,
      organizationPropertyFlag: organizationPropertyFlag ?? this.organizationPropertyFlag,
      organizationShowLocation: organizationShowLocation ?? this.organizationShowLocation,
      fullName: fullName ?? this.fullName,
      dateTimeAgo: dateTimeAgo ?? this.dateTimeAgo,
      caption: caption ?? this.caption,
      lat: lat ?? this.lat,
      long: long ?? this.long,
      midea: midea ?? this.midea,
      emotionalTag: emotionalTag ?? this.emotionalTag,
      upVoteCount: upVoteCount ?? this.upVoteCount,
      postId: postId ?? this.postId,
      isUserUpVoted: isUserUpVoted ?? this.isUserUpVoted,
      profile: profile ?? this.profile,
      isUserPost: isUserPost ?? this.isUserPost,
      isOrganizationPost: isOrganizationPost ?? this.isOrganizationPost,
      isBloggerPost: isBloggerPost ?? this.isBloggerPost,
      rating: rating ?? this.rating,
      userName: userName ?? this.userName,
      userId: userId ?? this.userId,
      userType: userType ?? this.userType,
      emergencyType: emergencyType ?? this.emergencyType,
      status: status ?? this.status,
      index: index ?? this.index,
      isFollowed: isFollowed ?? this.isFollowed,
      isUserSaved: isUserSaved ?? this.isUserSaved,
      postType: postType ?? this.postType,
      placeName: placeName ?? this.placeName,
      isEdit: isEdit ?? this.isEdit,
      subType: subType ?? this.subType,
      isEmotionalTag: isEmotionalTag ?? this.isEmotionalTag,
      formActivities: formActivities ?? this.formActivities,
      googleDistance: googleDistance ?? this.googleDistance,
      commentCount: commentCount ?? this.commentCount,
      views: views ?? this.views,
      mapCounts: mapCounts ?? this.mapCounts,
      propertyStatus: propertyStatus ?? this.propertyStatus,
      orgIsVerified: orgIsVerified ?? this.orgIsVerified,
      blogIsVerified: blogIsVerified ?? this.blogIsVerified,
      offerFromTime: offerFromTime ?? this.offerFromTime,
      offerToTime: offerToTime ?? this.offerToTime,
    );
  }
}

class _CaptionSubTagStyle {
  const _CaptionSubTagStyle({
    required this.leadingEmoji,
    required this.trailingEmoji,
    required this.prefix,
    required this.accent,
    required this.suffix,
    required this.accentColor,
  });

  final String leadingEmoji;
  final String trailingEmoji;
  final String prefix;
  final String accent;
  final String suffix;
  final Color accentColor;
}

String _propertyStatusBadgeLabel(String value) {
  final lower = value.toLowerCase();
  switch (lower) {
    case 'available':
      return 'Available';
    case 'rented':
      return 'Rented';
    case 'sold':
      return 'Sold';
    default:
      return value;
  }
}

class CommonPostWidget extends StatefulWidget {
  final CommonPostWidgetDetails? commonPostWidgetDetails;
  final bool? enableRouting;
  final Function()? onUpvote;
  final Function()? onFollow;
  final Function()? onUnFollow;
  final Function()? onBlock;
  final Function()? onSave;
  final Function()? onUnsave;
  final Function()? deletePost;
  final bool? isUpvoted;
  final int? upVotedCount;
  final bool? hideOption;
  final bool? isTraveledMode;
  final Function(MediaPreviewController)? videoControllerSetter;
  final bool? hideOptionBlogger;
  final bool? isFromPostByIdScreen;
  final bool trackEngagementView;
  /// True only when this card belongs to the All feed.
  final bool engagementIsAll;
  final bool containProfileAvatar;
  final bool hidePostType;
  /// Compact media and caption layout for the profile post viewer only.
  final bool compactProfilePreview;

  const CommonPostWidget({
    super.key,
    this.commonPostWidgetDetails,
    this.enableRouting,
    this.onUpvote,
    this.isUpvoted,
    this.upVotedCount,
    this.hideOption,
    this.isTraveledMode,

    this.onFollow,
    this.onUnFollow,
    this.onBlock,
    this.onSave,
    this.onUnsave,
    this.deletePost,
    this.videoControllerSetter,
    this.hideOptionBlogger,
    this.isFromPostByIdScreen,
    this.trackEngagementView = true,
    this.engagementIsAll = false,
    this.containProfileAvatar = false,
    this.hidePostType = false,
    this.compactProfilePreview = false,
  });

  @override
  State<CommonPostWidget> createState() => _CommonPostWidgetState();
}

class _CommonPostWidgetState extends State<CommonPostWidget> {
  /// True while the chat button's async work is in flight.
  ///
  /// Opening a chat awaits twice — a check that messaging is allowed, then a
  /// Firestore read/create for the thread. Every tap during those round trips
  /// used to queue its own push, so tapping the button a few times stacked
  /// that many chat screens on top of each other.
  bool _openingChat = false;

  // Organizations may only share individual user posts or open their map.
  // Use the signed-in role, not the viewed profile's role.
  bool get _restrictedUserPost {
    final post = widget.commonPostWidgetDetails;
    return context.read<HomeCubit>().state.userType == UserType.organization &&
        post?.userType == 'user';
  }
  bool _openingMap = false;
  Timer? _viewTimer;
  double _visibleFraction = 0;
  int _visibleTicks = 0;
  bool _viewRecorded = false;

  bool _isActivePost() {
    if (!mounted || WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
        ModalRoute.of(context)?.isCurrent != true) return false;
    RenderObject? child = context.findRenderObject();
    while (child != null) {
      final parent = child.parent;
      if (parent is RenderIndexedStack) {
        RenderBox? active = parent.firstChild;
        for (var i = 0; i < (parent.index ?? -1) && active != null; i++) {
          active = parent.childAfter(active);
        }
        if (parent.index == null || active != child) return false;
      }
      child = parent is RenderObject ? parent : null;
    }
    return true;
  }

  void _onPostVisibility(VisibilityInfo info) {
    if (!mounted || _viewRecorded || !widget.trackEngagementView) return;
    _visibleFraction = info.visibleFraction;
    if (_visibleFraction < .5) {
      _visibleTicks = 0;
      _viewTimer?.cancel();
      _viewTimer = null;
      return;
    }
    _viewTimer ??= Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (!mounted || _visibleFraction < .5 || !_isActivePost() || _openingComments || _openingMap) {
        _visibleTicks = 0; return;
      }
      if (++_visibleTicks < 5) return;
      final post = widget.commonPostWidgetDetails;
      if (post != null) {
        context.read<HomeCubit>().recordEngagement(
          post, isAll: widget.engagementIsAll,
        );
      }
      _viewRecorded = true;
      timer.cancel();
      _viewTimer = null;
    });
  }

  @override
  void didUpdateWidget(covariant CommonPostWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Do not carry partially qualified viewing time into another feed context.
    if (oldWidget.engagementIsAll != widget.engagementIsAll) {
      _visibleTicks = 0;
    }
    if (oldWidget.commonPostWidgetDetails?.postId !=
            widget.commonPostWidgetDetails?.postId ||
        oldWidget.commonPostWidgetDetails?.userType !=
            widget.commonPostWidgetDetails?.userType) {
      _feedCarouselController = carousel_slider_controller.CarouselSliderController();
      videoController = null;
    }
    if (oldWidget.commonPostWidgetDetails?.postId != widget.commonPostWidgetDetails?.postId ||
        oldWidget.trackEngagementView != widget.trackEngagementView) {
      _viewTimer?.cancel(); _viewTimer = null;
      _visibleTicks = 0; _visibleFraction = 0; _viewRecorded = false;
    }
  }

  @override
  void dispose() {
    _viewTimer?.cancel();
    super.dispose();
  }


  String? _offerTimelineLabel(HomeState state) {
    // Show only in ORGANIZATION login.
    if (state.userType != UserType.organization) return null;
    // Only for org posts.
    if (widget.commonPostWidgetDetails?.userType != 'organization') return null;

    // Exclude Real Estate/PG org type (6).
    final orgType =
        state
            .organizationProfileModel
            ?.profile
            ?.firstOrNull
            ?.organizationType ??
        0;
    if (orgType == 6) return null;

    final from = widget.commonPostWidgetDetails?.offerFromTime?.toLocal();
    final to = widget.commonPostWidgetDetails?.offerToTime?.toLocal();
    if (from == null || to == null) return null;

    final fromStr = from.toDDMMMYYYY;
    final toStr = to.toDDMMMYYYY;
    return 'Offer timeline: $fromStr - $toStr';
  }

  MediaPreviewController? videoController;
  var _feedCarouselController = carousel_slider_controller.CarouselSliderController();

  static const _emotionalTagEmojis = ['✨', '😞', '😨', '😡', '🤮', '😯', '🙂'];

  static const _emotionalTagPrefixes = [
    'Feeling ',
    'Feeling ',
    'Feeling ',
    'Feeling ',
    'Feeling ',
    'Feeling ',
    'Feeling ',
  ];

  static const _emotionalTagAccentWords = [
    'happy',
    'a little sad',
    'afraid',
    'angry',
    'uneasy',
    'surprised',
    'neutral',
  ];

  static const _emotionalTagAccentColors = <Color>[
    Color(0xFFFFD54F),
    Color(0xFF64B5F6),
    Color(0xFFB39DDB),
    Color(0xFFEF5350),
    Color(0xFF81C784),
    Color(0xFFFFB74D),
    Color(0xFFB0BEC5),
  ];

  static const _emergencyTagPrefixes = [
    'Reporting a ',
    'Urgent ',
    'Alert: ',
    'Alert: ',
    'Notice: ',
    'Alert: ',
    'Warning: ',
    'Alert: ',
    'Alert: ',
    'Alert: ',
    'Sharing ',
  ];

  static const _emergencyTagAccentWords = [
    'medical emergency',
    'blood emergency',
    'fire accident',
    'road accident',
    'road closure',
    'natural disaster',
    'gas leak',
    'safety threat',
    'utility failure',
    'health emergency',
    'local emergency',
  ];

  static const _emergencyTagSuffixes = [
    ' nearby',
    ' nearby',
    ' nearby',
    ' nearby',
    ' nearby',
    ' nearby',
    ' nearby',
    ' nearby',
    ' nearby',
    ' nearby',
    ' nearby',
  ];

  static const _emergencyTagAccentColors = <Color>[
    Color(0xFFE53935),
    Color(0xFFD32F2F),
    Color(0xFFFF5722),
    Color(0xFFFF7043),
    Color(0xFFFFA726),
    Color(0xFF8D6E63),
    Color(0xFF7E57C2),
    Color(0xFF5C6BC0),
    Color(0xFF78909C),
    Color(0xFF26A69A),
    Color(0xFFEF5350),
  ];

  bool get _hasCaptionSubTag => _resolveCaptionSubTagStyle() != null;

  bool get _hasPlaceNameOnPost =>
      widget.commonPostWidgetDetails?.placeName?.trim().isNotEmpty == true;

  bool get _isDropMemoryPost {
    final details = widget.commonPostWidgetDetails;
    if (details == null) return false;
    if (details.isBloggerPost == true || details.userType == 'blogger') {
      return false;
    }
    if (details.isOrganizationPost == true ||
        details.userType == 'organization') {
      return false;
    }
    if (details.isEmotionalTag == true) return true;
    if (details.isV2Feed) return details.postType == 4;
    if (details.postType == 5) return true;
    final tag = details.emotionalTag;
    return tag != null && tag.isNotEmpty;
  }

  bool get _isEmergencySubTagPost {
    final details = widget.commonPostWidgetDetails;
    if (details == null) return false;
    return details.emergencyType != null;
  }

  bool get _hasStatusBadgeOnImage {
    final details = widget.commonPostWidgetDetails;
    if (details == null) return false;
    if (details.status == null) return false;
    if (!(details.midea?.any((url) => url.trim().isNotEmpty) ?? false)) return false;
    final pt = details.postType;
    return pt == 2 || pt == 3 || pt == 4;
  }

  // Match the existing backend property_status contract for both roles.
  // Empty/unknown status values must not add a property badge.
  String? get _visiblePropertyStatus {
    final status = widget.commonPostWidgetDetails?.propertyStatus
        ?.trim().toLowerCase();
    if (status == 'available' || status == 'rented' || status == 'sold') {
      return status;
    }
    return null;
  }

  Widget _propertyStatusBadge(String status, bool isDark) {
    final Color foreground;
    final Color background;
    switch (status) {
      case 'available':
        foreground = isDark ? const Color(0xFF82DCA3) : const Color(0xFF146C34);
        background = isDark ? const Color(0xFF173522) : const Color(0xFFE6F5E9);
        break;
      case 'rented':
        foreground = isDark ? const Color(0xFFFFD18A) : const Color(0xFF855509);
        background = isDark ? const Color(0xFF3B2C17) : const Color(0xFFFFF2D8);
        break;
      default: // Sold
        foreground = isDark ? const Color(0xFFFFA7A7) : const Color(0xFFB3261E);
        background = isDark ? const Color(0xFF422323) : const Color(0xFFFCE8E6);
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        _propertyStatusBadgeLabel(status),
        style: TextStyle(
          color: foreground,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  // Keep category, property status and time together. Wrap instead of
  // squeezing long category/timestamp text on a narrow device.
  Widget _propertyMetadataRow(bool isDark, String status) {
    final time = widget.commonPostWidgetDetails?.dateTimeAgo?.trim() ?? '';
    final categoryColor = isDark
        ? const Color(0xFF82DCA3)
        : const Color(0xFF237A20);
    return Wrap(
      spacing: 7,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (!widget.hidePostType)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.local_offer_outlined, size: 15, color: categoryColor),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  'Property and Rentals',
                  style: TextStyle(
                    color: categoryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        _propertyStatusBadge(status, isDark),
        if (time.isNotEmpty)
          Text(
            '• $time',
            style: TextStyle(
              color: isDark ? const Color(0xFFB0B0B0) : const Color(0xFF666666),
              fontSize: 10,
            ),
          ),
      ],
    );
  }

  Widget _imageStatusBadge() {
    final st = widget.commonPostWidgetDetails!.status!;
    final String label;
    final Color textColor;
    final Color bgColor;
    final IconData icon;
    if (st == 1) {
      label = 'Open';
      textColor = Colors.white;
      bgColor = const Color(0xCC2E7D32);
      icon = Icons.check_circle_outline;
    } else if (st == 2) {
      label = 'Closed';
      textColor = Colors.white;
      bgColor = const Color(0xCCC62828);
      icon = Icons.cancel_outlined;
    } else {
      label = 'Awaiting Response';
      textColor = Colors.white;
      bgColor = const Color(0xCC5D4037);
      icon = Icons.access_time;
    }
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: 10.widthMultiplier,
        vertical: 6.heightMultiplier,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20.radiusMultiplier),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: textColor),
          6.toHorizontalSizedBox,
          Text(
            label,
            style: CustomTextStyle.body4R(
              color: textColor,
            ).copyWith(fontSize: 9.textMultiplier, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  int _normalizeTagIndex(dynamic raw, int length) {
    final parsed = raw is int ? raw : int.tryParse('$raw') ?? 0;
    if (parsed >= 0 && parsed < length) return parsed;
    final oneBased = parsed - 1;
    if (oneBased >= 0 && oneBased < length) return oneBased;
    return 0;
  }

  _CaptionSubTagStyle? _resolveCaptionSubTagStyle() {
    final details = widget.commonPostWidgetDetails;
    if (details == null) return null;

    if (_isDropMemoryPost) {
      final index = _normalizeTagIndex(
        details.emotionalTag,
        _emotionalTagEmojis.length,
      );
      return _CaptionSubTagStyle(
        leadingEmoji: _emotionalTagEmojis[index],
        trailingEmoji: _emotionalTagEmojis[index],
        prefix: _emotionalTagPrefixes[index],
        accent: _emotionalTagAccentWords[index],
        suffix: '',
        accentColor: _emotionalTagAccentColors[index],
      );
    }

    if (_isEmergencySubTagPost) {
      final index = _normalizeTagIndex(
        details.emergencyType,
        _emergencyTagAccentWords.length,
      );
      return _CaptionSubTagStyle(
        leadingEmoji: '🚨',
        trailingEmoji: '🚨',
        prefix: _emergencyTagPrefixes[index],
        accent: _emergencyTagAccentWords[index],
        suffix: _emergencyTagSuffixes[index],
        accentColor: _emergencyTagAccentColors[index],
      );
    }

    return null;
  }

  Widget _captionSubTagBadge({bool isDark = false}) {
    final style = _resolveCaptionSubTagStyle();
    if (style == null) return const SizedBox.shrink();

    final mutedColor = isDark ? AppColors.neutral08 : AppColors.neutral04;
    final fontSize = 8.textMultiplier;
    final baseStyle = CustomTextStyle.body4R(
      color: mutedColor,
    ).copyWith(fontSize: fontSize, fontWeight: FontWeight.w500);
    final accentStyle = baseStyle.copyWith(
      color: style.accentColor,
      fontWeight: FontWeight.w700,
    );
    TextStyle emojiStyleFor(String emoji) => TextStyle(
      fontSize: 10.textMultiplier,
      height: 1.1,
      color: emoji == '✨' ? style.accentColor : null,
    );

    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: style.leadingEmoji,
            style: emojiStyleFor(style.leadingEmoji),
          ),
          TextSpan(text: ' ', style: baseStyle),
          TextSpan(text: style.prefix, style: baseStyle),
          TextSpan(text: style.accent, style: accentStyle),
          if (style.suffix.isNotEmpty)
            TextSpan(text: style.suffix, style: baseStyle),
          TextSpan(text: ' ', style: baseStyle),
          TextSpan(
            text: style.trailingEmoji,
            style: emojiStyleFor(style.trailingEmoji),
          ),
        ],
      ),
    );
  }

  bool _canShowFollow(HomeState state) {
    final post = widget.commonPostWidgetDetails;
    if (post == null || post.isEdit == true ||
        post.userId?.trim().isNotEmpty != true ||
        widget.hideOption == true || state.userType != UserType.user) {
      return false;
    }
    if (context.read<HomeCubit>().isMe(post.userId) || post.isFollowed == null) return false;
    return post.isFollowed == true
        ? widget.onUnFollow != null
        : widget.onFollow != null;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkModeOn;
    final media = (widget.commonPostWidgetDetails?.midea ?? const <String>[])
        .where((url) => url.trim().isNotEmpty).toList();
    final caption = widget.commonPostWidgetDetails?.caption?.trim() ?? '';
    final captionOnly = media.isEmpty && caption.isNotEmpty;
    final propertyStatus = _visiblePropertyStatus;
    final card = BlocBuilder<HomeCubit, HomeState>(
      buildWhen: (previous, current) =>
          previous.userType != current.userType ||
          previous.secondaryUserType != current.secondaryUserType ||
          previous.deletingPostId != current.deletingPostId ||
          previous.userProfileModel != current.userProfileModel ||
          previous.bloggersProfileModel != current.bloggersProfileModel,
      builder: (context, state) {
        return Container(
          margin: EdgeInsets.only(bottom: 8.heightMultiplier),
          padding: EdgeInsets.symmetric(vertical: 8.heightMultiplier),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF080808) : AppColors.neutral09,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.widthMultiplier),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(child: Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            // if (widget.commonPostWidgetDetails?.userType ==
                            //     'blogger') {
                            //   AppRoutes.appRouter.push(
                            //     Routes.bloggerProfile,
                            //     extra: widget.commonPostWidgetDetails?.userId,
                            //   );
                            // } else if (widget
                            //         .commonPostWidgetDetails
                            //         ?.userType ==
                            //     'organization') {
                            //   AppRoutes.appRouter.push(
                            //     Routes.organizationProfile,
                            //     extra: widget.commonPostWidgetDetails?.userId,
                            //   );
                            // } else
                            if (state.userType == UserType.user) {
                              AppRoutes.appRouter.push(
                                Routes.profile,
                                extra: ProfileParms(
                                  userId:
                                      widget
                                                  .commonPostWidgetDetails
                                                  ?.userType ==
                                              'user'
                                          ? widget
                                              .commonPostWidgetDetails
                                              ?.userId
                                          : '',
                                  bloggerId:
                                      widget
                                                  .commonPostWidgetDetails
                                                  ?.userType ==
                                              'blogger'
                                          ? widget
                                              .commonPostWidgetDetails
                                              ?.userId
                                          : '',
                                  organizationId:
                                      widget
                                                  .commonPostWidgetDetails
                                                  ?.userType ==
                                              'organization'
                                          ? widget
                                              .commonPostWidgetDetails
                                              ?.userId
                                          : '',
                                ),
                              );
                            }
                          },
                          child: Builder(
                            builder: (context) {
                              final details = widget.commonPostWidgetDetails;
                              return Container(
                                width: 36.widthMultiplier,
                                height: 36.heightMultiplier,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isDark ? const Color(0xFF18351A) : const Color(0xFFE8F5E9),
                                  border: Border.all(
                                    color: isDark ? const Color(0xFF456B45) : const Color(0xFFB8DDBA),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: widget.containProfileAvatar
                                    ? Padding(
                                        padding: const EdgeInsets.all(5),
                                        child: ImageLoader.profileAvatar(
                                          details?.profile,
                                          width: 26.widthMultiplier,
                                          height: 26.widthMultiplier,
                                          fit: BoxFit.contain,
                                        ),
                                      )
                                    : ImageLoader.profileAvatar(details?.profile, width: 36.widthMultiplier, height: 36.heightMultiplier),
                              );
                            },
                          ),
                        ),
                        8.toHorizontalSizedBox,
                        Expanded(child: GestureDetector(
                          onTap: () {
                            // if (widget.commonPostWidgetDetails?.userType ==
                            //     'blogger') {
                            //   AppRoutes.appRouter.push(
                            //     Routes.bloggerProfile,
                            //     extra: widget.commonPostWidgetDetails?.userId,
                            //   );
                            // } else if (widget
                            //         .commonPostWidgetDetails
                            //         ?.userType ==
                            //     'organization') {
                            //   AppRoutes.appRouter.push(
                            //     Routes.organizationProfile,
                            //     extra: widget.commonPostWidgetDetails?.userId,
                            //   );
                            // } else
                            if (state.userType == UserType.user) {
                              AppRoutes.appRouter.push(
                                Routes.profile,
                                extra: ProfileParms(
                                  userId:
                                      widget
                                                  .commonPostWidgetDetails
                                                  ?.userType ==
                                              'user'
                                          ? widget
                                              .commonPostWidgetDetails
                                              ?.userId
                                          : '',
                                  bloggerId:
                                      widget
                                                  .commonPostWidgetDetails
                                                  ?.userType ==
                                              'blogger'
                                          ? widget
                                              .commonPostWidgetDetails
                                              ?.userId
                                          : '',
                                  organizationId:
                                      widget
                                                  .commonPostWidgetDetails
                                                  ?.userType ==
                                              'organization'
                                          ? widget
                                              .commonPostWidgetDetails
                                              ?.userId
                                          : '',
                                ),
                              );
                            }
                          },

                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      widget
                                              .commonPostWidgetDetails
                                              ?.fullName
                                              .capitalize ??
                                          '',
                                      style: CustomTextStyle.body4SemiBold(
                                        color:
                                            isDark
                                                ? AppColors.neutral08
                                                : AppColors.neutral01,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (widget
                                              .commonPostWidgetDetails
                                              ?.orgIsVerified ==
                                          true ||
                                      widget
                                              .commonPostWidgetDetails
                                              ?.blogIsVerified ==
                                          true) ...[
                                    4.toHorizontalSizedBox,
                                    ImageLoader.asset(
                                      ImagePath.approved,
                                      width: 14.widthMultiplier,
                                      height: 14.widthMultiplier,
                                    ),
                                  ],
                                  if (_canShowFollow(state)) ...[
                                    const SizedBox(width: 4),
                                    const Text('·', style: TextStyle(color: Color(0xFF888888))),
                                    const SizedBox(width: 4),
                                    GestureDetector(
                                      onTap: () {
                                        widget
                                                    .commonPostWidgetDetails
                                                    ?.isFollowed ??
                                                false
                                            ? widget.onUnFollow?.call()
                                            : widget.onFollow?.call();
                                      },
                                      child: Text(
                                        widget
                                                    .commonPostWidgetDetails
                                                    ?.isFollowed ??
                                                false
                                            ? 'Following'
                                            : 'Follow',
                                        style: const TextStyle(
                                          color: Color(0xFF32B526),
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              Text(
                                '@${widget.commonPostWidgetDetails?.userName ?? ''}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.textMultiplier,
                                  color:
                                      isDark
                                          ? const Color(0xFFB7BCC4)
                                          : AppColors.neutral02,
                                ),
                              ),
                            ],
                          ),
                        )),
                      ],
                    )),
                    Row(
                      children: [
                        8.toHorizontalSizedBox,
                        if (widget.commonPostWidgetDetails?.userType ==
                                'organization' &&
                            state.userType == UserType.user)
                          GestureDetector(
                            onTap: () async {
                              if (_openingChat) return;
                              final post = widget.commonPostWidgetDetails;
                              final otherUserId = post?.userId?.trim() ?? '';
                              if (otherUserId.isEmpty || post?.userType != 'organization') return;
                              _openingChat = true;
                              try {
                                debugPrint('[CHAT] opening organization route');
                                await AppRoutes.appRouter.push(
                                  Routes.chatDetailsScreen,
                                  extra: ChatDetailsScreenParms(
                                    chatId: '',
                                    otherUserId: otherUserId,
                                    otherUserName: post?.fullName ?? '',
                                    otherUserPhoto: post?.profile ?? '',
                                    deferredPeerType: 'organization',
                                  ),
                                );
                              } catch (e) {
                                if (mounted) {
                                  AppSnackBar.show(text: 'Unable to open chat. Please try again.');
                                }
                              } finally {
                                _openingChat = false;
                              }
                            },
                            child: ImageLoader.assetSvg(ImagePath.chat),
                          ),
                        4.toHorizontalSizedBox,

                        // --- OLD direction/distance chip (now on image overlay) ---
                        // if (widget.commonPostWidgetDetails?.lat != null &&
                        //     widget.commonPostWidgetDetails?.userType !=
                        //         'blogger')
                        //   GestureDetector(
                        //     onTap: () {
                        //       openGoogleMaps(
                        //         widget.commonPostWidgetDetails?.lat ?? 0.0,
                        //         widget.commonPostWidgetDetails?.long ?? 0.0,
                        //       );
                        //     },
                        //     child: Container(
                        //       padding: EdgeInsets.symmetric(
                        //         horizontal: 4.widthMultiplier,
                        //         vertical: 6.heightMultiplier,
                        //       ),
                        //       decoration: BoxDecoration(
                        //         border: Border.all(
                        //           width: 0.5.widthMultiplier,
                        //           color:
                        //               isDark
                        //                   ? AppColors.neutral08
                        //                   : AppColors.neutral03,
                        //         ),
                        //         borderRadius: BorderRadius.circular(
                        //           12.radiusMultiplier,
                        //         ),
                        //       ),
                        //       child: Row(
                        //         mainAxisAlignment:
                        //             MainAxisAlignment.spaceBetween,
                        //         children: [
                        //           if (widget
                        //                   .commonPostWidgetDetails
                        //                   ?.userType ==
                        //               'user') ...[
                        //             Text(
                        //               "Directions",
                        //               style: CustomTextStyle.body4R(
                        //                 fontSize: 9.textMultiplier,
                        //                 color:
                        //                     isDark
                        //                         ? AppColors.neutral09
                        //                         : AppColors.neutral10,
                        //               ),
                        //             ),
                        //             2.toHorizontalSizedBox,
                        //           ] else ...[
                        //             ImageLoader.asset(
                        //               ImagePath.locationPost,
                        //               width: 12.widthMultiplier,
                        //               height: 12.heightMultiplier,
                        //             ),
                        //             4.toHorizontalSizedBox,
                        //           ],
                        //           if (widget
                        //                       .commonPostWidgetDetails
                        //                       ?.googleDistance !=
                        //                   null ||
                        //               widget
                        //                       .commonPostWidgetDetails
                        //                       ?.googleDistance
                        //                       ?.isNotEmpty ==
                        //                   true) ...[
                        //             Text(
                        //               '${widget.commonPostWidgetDetails?.googleDistance ?? ""} Km',
                        //               style: CustomTextStyle.body4R(
                        //                 fontSize: 9.textMultiplier,
                        //                 color:
                        //                     isDark
                        //                         ? AppColors.neutral09
                        //                         : AppColors.neutral10,
                        //               ),
                        //             ),
                        //           ],
                        //           if (widget
                        //                   .commonPostWidgetDetails
                        //                   ?.userType ==
                        //               'user') ...[
                        //             ImageLoader.asset(
                        //               ImagePath.locationPost,
                        //               width: 12.widthMultiplier,
                        //               height: 12.heightMultiplier,
                        //             ),
                        //             4.toHorizontalSizedBox,
                        //           ],
                        //         ],
                        //       ),
                        //     ),
                        //   ),
                        // --- END OLD direction/distance chip ---
                        if (!_restrictedUserPost) AppClickable(
                          onPressed: () {},
                          child:
                              (state.deletingPostId != null &&
                                      state.deletingPostId ==
                                          widget
                                              .commonPostWidgetDetails
                                              ?.postId)
                                  ? SizedBox(
                                    width: 20.imageSizeMultiplier,
                                    height: 20.imageSizeMultiplier,
                                    child: Center(
                                      child: SizedBox(
                                        width: 16.imageSizeMultiplier,
                                        height: 16.imageSizeMultiplier,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: AppColors.primary01,
                                        ),
                                      ),
                                    ),
                                  )
                                  : _PremiumPostPopupMenu(
                                    callback: (dynamic value) async {
                                      if (_restrictedUserPost) return;
                                      if (state.userType == UserType.user && (value == 'Block Account' || value == 'Delete Post')) {
                                        final confirmed = await showDialog<bool>(context: context, builder: (dialogContext) => AlertDialog(
                                          title: Text(value == 'Delete Post' ? 'Delete post?' : 'Block account?'),
                                          content: Text(value == 'Delete Post' ? 'This will permanently delete your post.' : 'You will no longer see posts from this account.'),
                                          actions: [
                                            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
                                            TextButton(onPressed: () => Navigator.pop(dialogContext, true), child: Text(value == 'Delete Post' ? 'Delete' : 'Block')),
                                          ],
                                        ));
                                        if (!mounted || confirmed != true) return;
                                      }
                                      if (value == 'UnFollow') {
                                        widget.onUnFollow?.call();
                                      }
                                      if (value == 'Block Account') {
                                        widget.onBlock?.call();
                                      }
                                      if (value == "Edit") {
                                        if (state.userType == UserType.organization &&
                                            widget.commonPostWidgetDetails?.userType == 'organization') {
                                          _editOrganizationPost();
                                          return;
                                        }
                                        final detailCubit = context.read<HomeCubit>();
                                        final detailId = widget.commonPostWidgetDetails?.postId;
                                        await AppRoutes.appRouter.push(
                                          Routes.createPost,
                                          extra: ChatScreenParms(
                                            propertyStatus:
                                                widget
                                                    .commonPostWidgetDetails
                                                    ?.propertyStatus ??
                                                '',
                                            isOrganization:
                                                widget
                                                    .commonPostWidgetDetails
                                                    ?.isOrganizationPost ??
                                                false,
                                            isBlogger:
                                                widget
                                                    .commonPostWidgetDetails
                                                    ?.isBloggerPost ??
                                                false,
                                            rating:
                                                widget
                                                    .commonPostWidgetDetails
                                                    ?.rating ??
                                                0,
                                            userType:
                                                widget
                                                    .commonPostWidgetDetails
                                                    ?.userType ??
                                                '',
                                            caption:
                                                widget
                                                    .commonPostWidgetDetails
                                                    ?.caption ??
                                                '',
                                            latlong: LatLng(
                                              widget
                                                      .commonPostWidgetDetails
                                                      ?.lat ??
                                                  0.0,
                                              widget
                                                      .commonPostWidgetDetails
                                                      ?.long ??
                                                  0.0,
                                            ),
                                            media:
                                                widget
                                                    .commonPostWidgetDetails
                                                    ?.midea ??
                                                [],
                                            postType:
                                                widget
                                                    .commonPostWidgetDetails
                                                    ?.postType ??
                                                0,
                                            subPostType:
                                                widget
                                                    .commonPostWidgetDetails
                                                    ?.subType ??
                                                widget
                                                    .commonPostWidgetDetails
                                                    ?.emergencyType ??
                                                int.tryParse(
                                                  widget
                                                          .commonPostWidgetDetails
                                                          ?.emotionalTag ??
                                                      '0',
                                                ) ??
                                                0,
                                            isEdit: true,
                                            isEmotionalTag:
                                                (widget
                                                        .commonPostWidgetDetails
                                                        ?.isEmotionalTag ??
                                                    false) ||
                                                ((widget
                                                            .commonPostWidgetDetails
                                                            ?.emotionalTag ??
                                                        '')
                                                    .isNotEmpty),
                                            posrId:
                                                widget
                                                    .commonPostWidgetDetails
                                                    ?.postId ??
                                                '',
                                            userId:
                                                widget
                                                    .commonPostWidgetDetails
                                                    ?.userId ??
                                                '',
                                            status:
                                                widget
                                                    .commonPostWidgetDetails
                                                    ?.status ??
                                                0,
                                            offerFromTime:
                                                widget
                                                    .commonPostWidgetDetails
                                                    ?.offerFromTime
                                                    ?.toIso8601String() ??
                                                '',
                                            offerToTime:
                                                widget
                                                    .commonPostWidgetDetails
                                                    ?.offerToTime
                                                    ?.toIso8601String() ??
                                                '',
                                          ),
                                        );
                                        if (mounted && widget.isFromPostByIdScreen == true &&
                                            !detailCubit.isClosed && detailId != null &&
                                            detailCubit.state.postById?.postId == detailId) {
                                          detailCubit.postDetailsById(detailId);
                                        }
                                      }
                                      if (value == 'Report') {
                                        final reportCubit = context.read<HomeCubit>();
                                        showModalBottomSheet(
                                          context: context,
                                          isScrollControlled: true,
                                          useSafeArea: true,
                                          clipBehavior: Clip.antiAlias,
                                          backgroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF242424) : Colors.white,
                                          shape: const RoundedRectangleBorder(
                                            borderRadius: BorderRadius.vertical(
                                              top: Radius.circular(20),
                                            ),
                                          ),
                                          builder: (context) {
                                            return BlocProvider.value(
                                              value: reportCubit,
                                              child: ReportOptions(
                                              entityId:
                                                  widget
                                                      .commonPostWidgetDetails
                                                      ?.postId ??
                                                  '',
                                              entityType: ReportEntityType.post,
                                            ));
                                          },
                                        );
                                      }
                                      if (value == 'Delete Post') {
                                        widget.deletePost?.call();
                                      }
                                    },
                                    list: [
                                      // if (commonPostWidgetDetails?.userType ==
                                      //     'blogger')
                                      if (showOption(
                                        isBlock: true,
                                        isBlogger:
                                            widget
                                                .commonPostWidgetDetails
                                                ?.isBloggerPost ??
                                            false,
                                        isDelete: false,
                                        isEdit: false,
                                        isOrganization:
                                            widget
                                                .commonPostWidgetDetails
                                                ?.isOrganizationPost ??
                                            false,
                                        isReport: false,
                                        isUser:
                                            widget
                                                .commonPostWidgetDetails
                                                ?.isUserPost ??
                                            false,
                                        state: state,
                                      ))
                                        "Block Account",
                                      if (showOption(
                                        isBlock: false,
                                        isBlogger:
                                            widget
                                                .commonPostWidgetDetails
                                                ?.isBloggerPost ??
                                            false,
                                        isDelete: false,
                                        isEdit: false,
                                        isOrganization:
                                            widget
                                                .commonPostWidgetDetails
                                                ?.isOrganizationPost ??
                                            false,
                                        isReport: true,
                                        isUser:
                                            widget
                                                .commonPostWidgetDetails
                                                ?.isUserPost ??
                                            false,
                                        state: state,
                                      ))
                                        'Report',
                                      if (showOption(
                                        isBlock: false,
                                        isBlogger:
                                            widget
                                                .commonPostWidgetDetails
                                                ?.isBloggerPost ??
                                            false,
                                        isDelete: false,
                                        isEdit: true,
                                        isOrganization:
                                            widget
                                                .commonPostWidgetDetails
                                                ?.isOrganizationPost ??
                                            false,
                                        isReport: false,
                                        isUser:
                                            widget
                                                .commonPostWidgetDetails
                                                ?.isUserPost ??
                                            false,
                                        state: state,
                                      ))
                                        'Edit',
                                      if (showOption(
                                        isBlock: false,
                                        isBlogger:
                                            widget
                                                .commonPostWidgetDetails
                                                ?.isBloggerPost ??
                                            false,
                                        isDelete: true,
                                        isEdit: false,
                                        isOrganization:
                                            widget
                                                .commonPostWidgetDetails
                                                ?.isOrganizationPost ??
                                            false,
                                        isReport: false,
                                        isUser:
                                            widget
                                                .commonPostWidgetDetails
                                                ?.isUserPost ??
                                            false,
                                        state: state,
                                      ))
                                        'Delete Post',
                                    ],
                                    child: Icon(
                                      Icons.more_vert_rounded,
                                      size: 20.imageSizeMultiplier,
                                      color:
                                          isDark
                                              ? AppColors.neutral08
                                              : AppColors.neutral04,
                                    ),
                                  ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (captionOnly)
                Container(
                  width: double.infinity,
                  margin: EdgeInsets.fromLTRB(12.widthMultiplier,
                      12.heightMultiplier, 12.widthMultiplier, 0),
                  padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
                  decoration: BoxDecoration(
                    border: Border(
                      left: BorderSide(
                        color: isDark ? const Color(0xFF32B526) : const Color(0xFF237A20),
                        width: 3,
                      ),
                    ),
                  ),
                  child: ReadMoreText(
                    caption,
                    trimMode: TrimMode.Line,
                    trimLines: 6,
                    trimCollapsedText: ' Show more',
                    trimExpandedText: '\nShow less',
                    style: TextStyle(fontSize: 16, height: 1.45,
                        color: isDark ? AppColors.neutral09 : AppColors.neutral01),
                    moreStyle: TextStyle(fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isDark ? const Color(0xFF32B526) : const Color(0xFF237A20)),
                    lessStyle: TextStyle(fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: isDark ? const Color(0xFF32B526) : const Color(0xFF237A20)),
                  ),
                ),
              if (media.isNotEmpty) ...[
                8.toVerticalSizedBox,
                Padding(
                  padding: EdgeInsets.zero,
                  child: ClipRRect(
                    borderRadius: BorderRadius.zero,
                    child: Stack(
                      children: [
                        AppCrouselWithIndicator(
                          key: ValueKey((widget.commonPostWidgetDetails?.userType,
                              widget.commonPostWidgetDetails?.postId)),
                          padding: EdgeInsets.zero,
                          hide:
                              media.length > 1,

                          itemList: [
                            // 🔹 Backend media
                            if (media.isNotEmpty) ...[
                              ...media.map(
                                (url) => MediaPreview(
                                  key: ValueKey(url),
                                  url: url,
                                  height: null,
                                  autoPlay: false,
                                  showController: false,
                                  onControllerReady: (ctrl) {
                                    videoController = ctrl;
                                    widget.videoControllerSetter?.call(ctrl);
                                  },
                                ),
                              ),
                            ],

                            // // 🔹 Newly selected local files
                            // ...state.commonPostWidgetDetails!.midea.map(
                            //   (file) => MediaPreview(url: file.path!, isLocal: true),
                            // ),
                          ],
                          // Carousel viewport height — this is what the media
                          // actually gets on screen; the MediaPreview heights
                          // above are constrained by it. Raised from 370 to
                          // give posts a little more room.
                          height: MediaQuery.sizeOf(context).width *
                              (widget.compactProfilePreview ? 1.08 : 1.25),
                          carouselController: _feedCarouselController,
                          autoPlay: false,
                        ),
                        if (widget.commonPostWidgetDetails?.emergencyType !=
                            null)
                          Positioned(
                            top: 10.widthMultiplier,
                            left: 10.widthMultiplier,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.widthMultiplier,
                                vertical: 6.heightMultiplier,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xCC8B2020),
                                borderRadius: BorderRadius.circular(
                                  24.radiusMultiplier,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.warning_rounded,
                                    size: 10,
                                    color: AppColors.neutral09,
                                  ),
                                  8.toHorizontalSizedBox,
                                  Text(
                                    emergencyType(
                                      widget
                                              .commonPostWidgetDetails
                                              ?.emergencyType ??
                                          0,
                                    ),
                                    style: CustomTextStyle.body3M(
                                      color: AppColors.neutral09,
                                    ).copyWith(fontSize: 8.textMultiplier),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (_hasStatusBadgeOnImage)
                          Positioned(
                            top: 10.widthMultiplier,
                            right: 10.widthMultiplier,
                            child: _imageStatusBadge(),
                          ),
                      ],
                    ),
                  ),
                ),
              ],

              if (!(widget.hideOption ?? false)) ...[
                12.toVerticalSizedBox,
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.widthMultiplier),
                  child: _postInteractionBar(isDark),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12.widthMultiplier),
                  child: _engagementCounts(isDark),
                ),
              ],
              8.toVerticalSizedBox,
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.widthMultiplier),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (!captionOnly && caption.isNotEmpty)
                      Expanded(
                        child: ReadMoreText(
                          widget.commonPostWidgetDetails?.caption ?? '',
                          trimMode: TrimMode.Line,
                          trimLines: 2,
                          colorClickableText:
                              isDark
                                  ? AppColors.neutral09
                                  : AppColors.neutral01,
                          trimCollapsedText: widget.compactProfilePreview
                              ? '\nShow more' : 'Show more',
                          trimExpandedText: '\nShow less',
                          style: TextStyle(
                            fontSize: widget.compactProfilePreview ? 14 : 12,
                            height: widget.compactProfilePreview ? 1.4 : null,
                            color:
                                isDark
                                    ? AppColors.neutral09
                                    : AppColors.neutral01, // 👈 main text color
                          ),

                          moreStyle: widget.compactProfilePreview
                              ? TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                                  color: isDark ? const Color(0xFF32B526) : const Color(0xFF237A20))
                              : isDark
                                  ? TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.neutral09,
                                  )
                                  : TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                          lessStyle: widget.compactProfilePreview
                              ? TextStyle(fontSize: 13, fontWeight: FontWeight.w600,
                                  color: isDark ? const Color(0xFF32B526) : const Color(0xFF237A20))
                              : isDark
                                  ? TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.neutral09,
                                  )
                                  : TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                      ),
                    if (widget.commonPostWidgetDetails?.status != null &&
                        !_hasStatusBadgeOnImage)
                      Builder(
                        builder: (context) {
                          final st = widget.commonPostWidgetDetails!.status!;
                          final String label;
                          final Color textColor;
                          final Color bgColor;
                          final IconData icon;
                          if (st == 1) {
                            label = 'Open';
                            textColor = AppColors.semantic02;
                            bgColor = AppColors.semantic02.withValues(
                              alpha: 0.15,
                            );
                            icon = Icons.check_circle_outline;
                          } else if (st == 2) {
                            label = 'Closed';
                            textColor = AppColors.semantic01;
                            bgColor = AppColors.semantic01.withValues(
                              alpha: 0.15,
                            );
                            icon = Icons.cancel_outlined;
                          } else {
                            label = 'Awaiting Response';
                            textColor = isDark ? const Color(0xFFD4A843) : const Color(0xFF795500);
                            bgColor = isDark ? const Color(0xFF2A2A2A) : const Color(0xFFFFF4D9);
                            icon = Icons.access_time;
                          }
                          return Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10.widthMultiplier,
                              vertical: 5.heightMultiplier,
                            ),
                            margin: EdgeInsets.only(bottom: 4.widthMultiplier),
                            decoration: BoxDecoration(
                              color: bgColor,
                              borderRadius: BorderRadius.circular(
                                20.radiusMultiplier,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(icon, size: 10, color: textColor),
                                6.toHorizontalSizedBox,
                                Text(
                                  label,
                                  style: CustomTextStyle.body4R(
                                    color: textColor,
                                  ).copyWith(
                                    fontSize: 8.textMultiplier,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ),
              if (_hasPlaceNameOnPost) ...[
                4.toVerticalSizedBox,
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12.widthMultiplier),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 15, color: Color(0xFF32B526)),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          widget.commonPostWidgetDetails!.placeName!.trim(),
                          style: const TextStyle(
                            color: Color(0xFF32B526),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (propertyStatus != null) ...[
                4.toVerticalSizedBox,
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12.widthMultiplier),
                  child: _propertyMetadataRow(isDark, propertyStatus),
                ),
              ] else if (!widget.hidePostType &&
                  _resolvePostTypeHashtag(widget.commonPostWidgetDetails) != null) ...[
                4.toVerticalSizedBox,
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12.widthMultiplier),
                  child: _postTypeHashtagRow(
                    isDark,
                    _resolvePostTypeHashtag(widget.commonPostWidgetDetails)!,
                  ),
                ),
              ],
              if (!_restrictedUserPost && !(widget.hideOption ?? false) &&
                  (widget.commonPostWidgetDetails?.commentCount ?? 0) > 0) ...[
                4.toVerticalSizedBox,
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12.widthMultiplier),
                  child: GestureDetector(
                    onTap: _openPostComments,
                    child: Text(
                      (widget.commonPostWidgetDetails?.commentCount ?? 0) == 1
                          ? 'View 1 comment'
                          : 'View all ${widget.commonPostWidgetDetails?.commentCount ?? 0} comments',
                      style: const TextStyle(
                        color: Color(0xFF888888),
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              ],
              if (propertyStatus == null) ...[
                4.toVerticalSizedBox,
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12.widthMultiplier),
                  child: Text(
                    widget.commonPostWidgetDetails?.dateTimeAgo ?? '',
                    style: const TextStyle(
                      color: Color(0xFF777777),
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
              if (_hasCaptionSubTag) ...[
                6.toVerticalSizedBox,
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16.widthMultiplier),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: _captionSubTagBadge(isDark: isDark),
                  ),
                ),
              ],
              BlocBuilder<HomeCubit, HomeState>(
                buildWhen: (previous, current) =>
                    previous.userType != current.userType ||
                    previous.organizationProfileModel != current.organizationProfileModel,
                builder: (context, state) {
                  final label = _offerTimelineLabel(state);
                  if (label == null) return const SizedBox.shrink();
                  final isDark = context.isDarkModeOn;
                  return Padding(
                    padding: EdgeInsets.only(
                      top: 6.heightMultiplier,
                      left: 16.widthMultiplier,
                      right: 16.widthMultiplier,
                    ),
                    child: Text(
                      label,
                      style: CustomTextStyle.body4R(
                        color:
                            isDark ? AppColors.neutral06 : AppColors.neutral05,
                      ),
                    ),
                  );
                },
              ),
              8.toHorizontalSizedBox,
              if (widget.commonPostWidgetDetails?.rating != null)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(left: 8.0),
                      child: StarRating(
                        currentRating:
                            widget.commonPostWidgetDetails?.rating ?? 0,
                        selectedColor: AppColors.primary02,
                        unselectedColor: AppColors.neutral05,
                        starSize: 16.widthMultiplier,
                      ),
                    ),
                    // --- OLD star-row direction chip (now on image overlay) ---
                    // if (!(widget.isFromPostByIdScreen ?? false))
                    //   Padding(
                    //     padding: EdgeInsets.only(right: 8.0),
                    //     child: GestureDetector(
                    //       onTap: () {
                    //         openGoogleMaps(
                    //           widget.commonPostWidgetDetails?.lat ?? 0.0,
                    //           widget.commonPostWidgetDetails?.long ?? 0.0,
                    //         );
                    //       },
                    //       child: Container(
                    //         padding: EdgeInsets.symmetric(
                    //           horizontal: 12.widthMultiplier,
                    //           vertical: 4.heightMultiplier,
                    //         ),
                    //         decoration: BoxDecoration(
                    //           border: Border.all(
                    //             width: 0.5.widthMultiplier,
                    //             color:
                    //                 isDark
                    //                     ? AppColors.neutral08
                    //                     : AppColors.neutral03,
                    //           ),
                    //           borderRadius: BorderRadius.circular(
                    //             12.radiusMultiplier,
                    //           ),
                    //         ),
                    //         child: Row(
                    //           mainAxisAlignment:
                    //               MainAxisAlignment.spaceBetween,
                    //           children: [
                    //             ImageLoader.asset(
                    //               ImagePath.locationPost,
                    //               width: 12.widthMultiplier,
                    //               height: 12.heightMultiplier,
                    //             ),
                    //             4.toHorizontalSizedBox,
                    //             if ((widget
                    //                         .commonPostWidgetDetails
                    //                         ?.googleDistance !=
                    //                     null ||
                    //                 widget
                    //                         .commonPostWidgetDetails
                    //                         ?.googleDistance
                    //                         ?.isNotEmpty ==
                    //                     true)) ...[
                    //               Text(
                    //                 '${widget.commonPostWidgetDetails?.googleDistance ?? ""} Km',
                    //                 style: CustomTextStyle.body4R(
                    //                   color:
                    //                       isDark
                    //                           ? AppColors.neutral09
                    //                           : AppColors.neutral10,
                    //                 ),
                    //               ),
                    //             ],
                    //           ],
                    //         ),
                    //       ),
                    //     ),
                    //   ),
                    // --- END OLD star-row direction chip ---
                  ],
                ),
              // --- OLD emergency badge (moved to image overlay top-right) ---
              // if (widget.commonPostWidgetDetails?.emergencyType != null) ...[
              //   Container(
              //     padding: EdgeInsets.symmetric(
              //       horizontal: 12.widthMultiplier,
              //       vertical: 4.heightMultiplier,
              //     ),
              //     margin: EdgeInsets.only(left: 16.widthMultiplier),
              //     decoration: BoxDecoration(
              //       color: AppColors.semantic01,
              //       borderRadius: BorderRadius.circular(24.radiusMultiplier),
              //     ),
              //     child: Row(
              //       mainAxisSize: MainAxisSize.min,
              //       children: [
              //         Text(
              //           emergencyType(
              //             widget.commonPostWidgetDetails?.emergencyType ?? 0,
              //           ),
              //           style: CustomTextStyle.body3M(
              //             color: AppColors.neutral01,
              //           ),
              //         ),
              //         8.toHorizontalSizedBox,
              //         ImageLoader.asset(
              //           ImagePath.carAccident,
              //           width: 16.widthMultiplier,
              //           height: 16.heightMultiplier,
              //         ),
              //       ],
              //     ),
              //   ),
              //   8.toVerticalSizedBox,
              // ],
              // --- END OLD emergency badge ---
            ],
          ),
        );
      },
    );
    if (!widget.trackEngagementView) return card;
    return VisibilityDetector(
      key: ObjectKey(this), onVisibilityChanged: _onPostVisibility, child: card);
  }

  Future<void> _openPostComments() async {
    final post = widget.commonPostWidgetDetails;
    if (_restrictedUserPost || widget.enableRouting != true || post == null || _openingComments) return;
    _openingComments = true;
    final cubit = context.read<HomeCubit>();
    final previousProfile = cubit.commentProfileCubit;
    ProfileCubit? profile;
    try {
      profile = context.read<ProfileCubit>();
    } catch (_) {
      // Home and standalone post routes need not provide a ProfileCubit.
    }
    cubit.commentProfileCubit = profile;
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        backgroundColor: Colors.transparent,
        builder: (sheetContext) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.65,
            minChildSize: 0.25,
            maxChildSize: 0.96,
            builder: (context, controller) => ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
              child: BlocProvider.value(
                value: cubit,
                child: PostCommentScreen(postCommentParms: post, sheetScrollController: controller, isPostById: widget.isFromPostByIdScreen == true),
              ),
            ),
          ),
        ),
      );
    } finally {
      if (identical(cubit.commentProfileCubit, profile)) {
        cubit.commentProfileCubit = previousProfile;
      }
      _openingComments = false;
    }
  }

  bool _openingComments = false;

  Widget _postActionIcon(String assetPath, {Color? color, double size = 22}) {
    return ImageLoader.assetSvg(
      assetPath,
      width: size.widthMultiplier,
      height: size.widthMultiplier,
      color: color,
      fit: BoxFit.contain,
    );
  }

  /// Like / comment / share on the left; bookmark pinned right for user posts.
  /// Matches existing callbacks and [sharePost] behavior.
  Widget _engagementCounts(bool isDark) {
    final post = widget.commonPostWidgetDetails;
    if (post == null) return const SizedBox.shrink();
    final muted = isDark ? const Color(0xFFAAAAAA) : const Color(0xFF666666);
    final green = isDark ? const Color(0xFF32B526) : const Color(0xFF25851C);
    final showMaps = _showMapAction &&
        (post.mapCounts != null || widget.containProfileAvatar);
    if (post.views == null && !showMaps && !widget.containProfileAvatar) {
      return const SizedBox.shrink();
    }

    Widget metric(IconData icon, String label, Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 11, color: color)),
      ],
    );

    return Wrap(
      spacing: 10,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (post.views != null || widget.containProfileAvatar)
          metric(Icons.visibility_outlined, '${post.views ?? '—'} views', muted),
        if (showMaps)
          metric(Icons.near_me_outlined, '${post.mapCounts ?? '—'} maps opens', green),
      ],
    );
  }

  Widget _postInteractionBar(bool isDark) {
    final actionIconColor = isDark ? AppColors.neutral09 : AppColors.neutral01;
    final liked = widget.isUpvoted ?? (widget.commonPostWidgetDetails?.isUserUpVoted == true);
    final saved = widget.commonPostWidgetDetails?.isUserSaved == true;

    final likes = widget.upVotedCount ?? widget.commonPostWidgetDetails?.upVoteCount ?? 0;
    final comments = widget.commonPostWidgetDetails?.commentCount ?? 0;
    final likeColor = liked ? const Color(0xFFFF4059) : actionIconColor;

    Widget countText(int count, Color color) => Text(
      '$count',
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
    );

    Widget likeAction() => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _restrictedUserPost ? null : widget.onUpvote,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
            child: _postActionIcon(
              liked ? ImagePath.heartFilled : ImagePath.heartOutline,
              color: liked ? null : actionIconColor,
              size: 22,
            ),
          ),
        ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => showModalBottomSheet<void>(
            context: context,
            builder: (context) => SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('$likes ${likes == 1 ? 'like' : 'likes'}',
                  style: Theme.of(context).textTheme.titleMedium),
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 3),
            child: countText(likes, likeColor),
          ),
        ),
      ],
    );

    Widget commentAction() => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _openPostComments,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _postActionIcon(ImagePath.chatBox, color: actionIconColor, size: 20),
            const SizedBox(width: 4),
            countText(comments, actionIconColor),
          ],
        ),
      ),
    );

    Widget shareAction() => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        try {
          await sharePost(
            caption: widget.commonPostWidgetDetails?.caption ?? '',
            mediaUrl: null,
            mediaUrls: widget.commonPostWidgetDetails?.midea ?? const <String>[],
            appLink:
                'https://play.google.com/store/apps/details?id=com.arounds.you',
          );
        } catch (_) {
          if (mounted) {
            AppSnackBar.show(text: 'Unable to share post. Please try again.');
          }
        }
      },
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 4.widthMultiplier,
          vertical: 6.heightMultiplier,
        ),
        child: _postActionIcon(
          ImagePath.send,
          color: actionIconColor,
          size: 20,
        ),
      ),
    );

    Widget bookmarkAction() => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (_restrictedUserPost) return;
        if (saved) {
          widget.onUnsave?.call();
        } else {
          widget.onSave?.call();
        }
      },
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 4.widthMultiplier,
          vertical: 6.heightMultiplier,
        ),
        child: Icon(
          saved ? Icons.bookmark : Icons.bookmark_border,
          color: actionIconColor,
          size: 18.widthMultiplier,
        ),
      ),
    );

    if (_restrictedUserPost || (widget.hideOptionBlogger ?? true)) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (!_restrictedUserPost) ...[
            likeAction(),
            const SizedBox(width: 5),
            commentAction(),
            const SizedBox(width: 5),
          ],
          shareAction(),
          if (_showMapAction) ...[
            const Spacer(),
            GestureDetector(
              onTap: () => openGoogleMaps(
                widget.commonPostWidgetDetails?.lat,
                widget.commonPostWidgetDetails?.long,
              ),
              behavior: HitTestBehavior.opaque,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 7),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.location_on_outlined,
                        size: 14, color: Color(0xFF32B526)),
                    SizedBox(width: 4),
                    Text(
                      'Open in Maps',
                      style: TextStyle(
                        color: Color(0xFF32B526),
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: 3),
                    Icon(Icons.chevron_right,
                        size: 14, color: Color(0xFF32B526)),
                  ],
                ),
              ),
            ),
          ],
          if (!_restrictedUserPost && (widget.commonPostWidgetDetails?.isUserPost ?? false)) ...[
            if (!_showMapAction) const Spacer(),
            bookmarkAction(),
          ],
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        likeAction(),
        16.toHorizontalSizedBox,
        commentAction(),
        const Spacer(),
        shareAction(),
      ],
    );
  }

  static const _userPostTypeLabels = [
    'Regular',
    'Emergency',
    'Lost and Found',
    'Rentals',
    'Drop A Memory',
    'Local Events',
  ];

  static const _bloggerPostTypeLabels = [
    'Restaurant and Hotel',
    'Fast Food and Street Food',
    'Travel',
    'Fashion and Apparel',
    'Cafe and Parlours',
    'Resorts',
    'Pub',
  ];

  static const _organizationPostTypeLabels = [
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

  String? _resolvePostTypeHashtag(CommonPostWidgetDetails? details) {
    if (details == null) return null;

    final label = _resolvePostTypeLabel(details);
    if (label == null || label.isEmpty) return null;
    return label;
  }

  String? _resolvePostTypeLabel(CommonPostWidgetDetails details) {
    final raw = details.postType;
    if (raw == null || raw <= 0) return null;

    if (details.isV2Feed && details.userType == 'user') {
      return const {1: 'Regular', 2: 'Emergency', 3: 'Lost and Found',
        4: 'Drop A Memory', 5: "What's New"}[raw];
    }
    final idx = raw - 1;
    List<String> labels;
    if (details.isBloggerPost == true || details.userType == 'blogger') {
      labels = _bloggerPostTypeLabels;
    } else if (details.isOrganizationPost == true ||
        details.userType == 'organization') {
      labels = _organizationPostTypeLabels;
    } else {
      if (details.isEmotionalTag == true) {
        return 'Drop A Memory';
      }
      labels = _userPostTypeLabels;
    }

    if (idx < 0 || idx >= labels.length) return null;
    return labels[idx];
  }

  String _toPostTypeHashtag(String label) {
    final cleaned = label.replaceAll(RegExp(r'[^a-zA-Z0-9\s]'), '');
    final parts = cleaned
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty);
    if (parts.isEmpty) return '';
    final joined =
        parts
            .map(
              (word) => word[0].toUpperCase() + word.substring(1).toLowerCase(),
            )
            .join();
    return '#$joined';
  }

  Widget _postTypeHashtagRow(bool isDark, String label) {
    const displayLabels = <String, String>{
      'Rentals': 'Property and Rentals',
      'Real Estate and PG': 'Property and Rentals',
      'Drop A Memory': 'Memories',
      'Local Events': 'Events and Activities',
      'Events and Exhibitions': 'Events and Activities',
      'Home and Livings': 'Home and Living',
      'Sports and Outdoor': 'Sports and Outdoors',
      'Non - Profit and Community': 'Non-Profit and Community',
    };
    return Row(
      children: [
        const Icon(Icons.local_offer_outlined,
            size: 15, color: Color(0xFF3DB532)),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            displayLabels[label] ?? label,
            style: const TextStyle(
              color: Color(0xFF3DB532),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _nearbyResponsesRow(bool isDark) {
    final details = widget.commonPostWidgetDetails;
    final count = details?.commentCount ?? 0;
    final responseLabel =
        count == 1 ? '1 nearby response' : '$count nearby responses';
    // final mutedColor = isDark ? AppColors.neutral06 : AppColors.neutral04;

    // Posts with media already show "Open in Maps" as an overlay on the media.
    // For posts WITHOUT media but with a location, surface it here beside "View".
    final bool hasMedia = details?.midea?.any((url) => url.trim().isNotEmpty) ?? false;
    final bool hasLatLong = _showMapAction;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _openPostComments,
      child: Row(
        children: [
          Icon(Icons.groups_outlined, size: 18, color: AppColors.neutral05),
          8.toHorizontalSizedBox,
          Expanded(
            child: Text(
              responseLabel,
              style: CustomTextStyle.body3R(
                color: AppColors.neutral05,
              ).copyWith(fontSize: 10.textMultiplier),
            ),
          ),
          if (!hasMedia && hasLatLong) ...[
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                openGoogleMaps(details?.lat, details?.long);
              },
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.location_on, size: 14, color: AppColors.primary01),
                  4.toHorizontalSizedBox,
                  Text(
                    'Open in Maps',
                    style: CustomTextStyle.body3R(
                      color: Color.fromARGB(255, 24, 183, 53),
                    ).copyWith(
                      fontSize: 10.textMultiplier,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            12.toHorizontalSizedBox,
          ],
          Text(
            'View',
            style: CustomTextStyle.body3R(
              color: Color.fromARGB(255, 24, 183, 53),
            ).copyWith(
              fontSize: 10.textMultiplier,
              fontWeight: FontWeight.w500,
            ),
          ),
          Icon(Icons.chevron_right, size: 18, color: AppColors.primary01),
        ],
      ),
    );
  }

  Widget tags({required List<String> tags, required bool isDark}) {
    return ListView.builder(
      itemBuilder: (context, index) {
        return Container(
          margin: EdgeInsets.only(
            left: 8.widthMultiplier,
            bottom: 8.heightMultiplier,
          ),
          padding: EdgeInsets.symmetric(
            horizontal: 12.widthMultiplier,
            vertical: 2.heightMultiplier,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16.radiusMultiplier),
            border: Border.all(
              color: isDark ? AppColors.neutral09 : AppColors.neutral05,
            ),
          ),
          child: Center(
            child: Text(
              tags[index],
              style: CustomTextStyle.body3R(color: AppColors.neutral04),
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      },
      itemCount: tags.length,
      scrollDirection: Axis.horizontal,
    );
  }

  String emergencyType(int index) {
    final list = [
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
    return list[index];
  }

  bool _validMapCoordinates(double? lat, double? lng) =>
      lat != null && lng != null && lat.isFinite && lng.isFinite &&
      lat >= -90 && lat <= 90 && lng >= -180 && lng <= 180 &&
      !(lat == 0 && lng == 0);

  // Only display the Maps action when the post exposes valid coordinates.
  bool get _showMapAction {
    final post = widget.commonPostWidgetDetails;
    return post?.organizationShowLocation != false &&
        _validMapCoordinates(post?.lat, post?.long);
  }

  Future<void> openGoogleMaps(double? lat, double? lng) async {
    if (_openingMap) return;
    _openingMap = true;
    final cubit = context.read<HomeCubit>();
    final post = widget.commonPostWidgetDetails;
    try {
      if (!mounted || widget.commonPostWidgetDetails?.postId != post?.postId) return;
      if (post?.organizationShowLocation == false || !_validMapCoordinates(lat, lng)) return;
      final uri = Uri.https('www.google.com', '/maps/search/', {
        'api': '1', 'query': '$lat,$lng',
      });
      // Launch directly; canLaunchUrl can return false on Android when
      // package visibility declarations do not include the map handler.
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        if (post != null && !cubit.isClosed) {
          cubit.recordEngagement(post, maps: true);
        }
      } else if (mounted) {
        AppSnackBar.show(text: 'Could not open the map.');
      }
    } catch (_) {
      if (mounted) AppSnackBar.show(text: 'Could not load or open the map. Please try again.');
    } finally {
      _openingMap = false;
    }
  }

  Future<void> _editOrganizationPost() async {
    final post = widget.commonPostWidgetDetails;
    if (post == null || post.postId?.isNotEmpty != true ||
        post.organizationPropertyFlag == null) {
      AppSnackBar.show(text: 'Open the post from the Organization Home dashboard with complete edit details.');
      return;
    }
    final cubit = context.read<HomeCubit>();
    final owner = cubit.state.organizationProfileModel?.profile?.firstOrNull?.organizationId;
    if (cubit.state.userType != UserType.organization || owner == null || owner != post.userId) return;
    final pin = _validMapCoordinates(post.lat, post.long) ? LatLng(post.lat!, post.long!) : null;
    
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) =>
      OrganizationComposeScreen(name: post.fullName ?? 'Organization', photo: post.profile,
        edit: OrganizationComposeEdit(postId: post.postId!,
          isPropertyPost: post.organizationPropertyFlag!, caption: post.caption ?? '',
          showLocation: post.organizationShowLocation, media: post.midea ?? const [],
          propertyStatus: post.propertyStatus, location: pin,
          fromTime: post.offerFromTime, toTime: post.offerToTime))));
    if (saved == true && !cubit.isClosed) await cubit.refreshAfterPostEdit();
  }

  bool showOption({
    required bool isUser,
    required bool isBlogger,
    required bool isOrganization,
    required HomeState state,

    required bool isEdit,
    required bool isDelete,
    required bool isReport,
    required bool isBlock,
  }) {
    if (state.userType == UserType.user) {
      final post = widget.commonPostWidgetDetails;
      if (post == null || post.postId?.isNotEmpty != true || post.userId?.isNotEmpty != true) return false;
      final own = context.read<HomeCubit>().isMe(post.userId);
      if (isEdit) return own && post.userType == 'user';
      if (isDelete) return own && post.userType == 'user' && widget.deletePost != null;
      if (isBlock) return !own && widget.onBlock != null;
      if (isReport) return !own;
      return false;
    }
    if (isUser) {
      if (isEdit) {
        return widget.commonPostWidgetDetails?.isEdit == true ||
            widget.commonPostWidgetDetails?.userId ==
                state.userProfileModel?.profile?.firstOrNull?.userId;
      } else if (isDelete) {
        return widget.commonPostWidgetDetails?.isEdit == true ||
            widget.commonPostWidgetDetails?.userId ==
                state.userProfileModel?.profile?.firstOrNull?.userId;
      } else if (isReport) {
        return widget.commonPostWidgetDetails?.isEdit != true &&
            widget.commonPostWidgetDetails?.userId !=
                state.userProfileModel?.profile?.firstOrNull?.userId;
      } else if (isBlock) {
        return widget.commonPostWidgetDetails?.isEdit != true &&
            widget.commonPostWidgetDetails?.userId !=
                state.userProfileModel?.profile?.firstOrNull?.userId;
      }
    } else if (isBlogger) {
      if (isEdit) {
        return widget.commonPostWidgetDetails?.isEdit == true ||
            widget.commonPostWidgetDetails?.userId ==
                state.bloggersProfileModel?.profile.firstOrNull?.bloggerId;
      } else if (isDelete) {
        return widget.commonPostWidgetDetails?.isEdit == true ||
            widget.commonPostWidgetDetails?.userId ==
                state.bloggersProfileModel?.profile.firstOrNull?.bloggerId;
      } else if (isReport) {
        return widget.commonPostWidgetDetails?.isEdit != true &&
            widget.commonPostWidgetDetails?.userId !=
                state.bloggersProfileModel?.profile.firstOrNull?.bloggerId;
      } else if (isBlock) {
        return widget.commonPostWidgetDetails?.isEdit != true &&
            widget.commonPostWidgetDetails?.userId !=
                state.bloggersProfileModel?.profile.firstOrNull?.bloggerId;
      }
    } else if (isOrganization) {
      if (isEdit) {
        return widget.commonPostWidgetDetails?.isEdit == true ||
            widget.commonPostWidgetDetails?.userId ==
                state
                    .organizationProfileModel
                    ?.profile
                    ?.firstOrNull
                    ?.organizationId;
      } else if (isDelete) {
        return widget.commonPostWidgetDetails?.isEdit == true ||
            widget.commonPostWidgetDetails?.userId ==
                state
                    .organizationProfileModel
                    ?.profile
                    ?.firstOrNull
                    ?.organizationId;
      } else if (isReport) {
        return widget.commonPostWidgetDetails?.isEdit != true &&
            widget.commonPostWidgetDetails?.userId !=
                state
                    .organizationProfileModel
                    ?.profile
                    ?.firstOrNull
                    ?.organizationId;
      } else if (isBlock) {
        return widget.commonPostWidgetDetails?.isEdit != true &&
            widget.commonPostWidgetDetails?.userId !=
                state
                    .organizationProfileModel
                    ?.profile
                    ?.firstOrNull
                    ?.organizationId;
      }
    }
    return false;
  }
}

extension ThemeModeExtension on BuildContext {
  bool get isDarkModeOn {
    // 1. First get system brightness safely
    final systemDark =
        MediaQuery.of(this).platformBrightness == Brightness.dark;

    // 2. Try reading AdaptiveTheme
    final theme = AdaptiveTheme.of(this);

    // 3. If AdaptiveTheme not built yet → fallback to system
    if (theme == null) return systemDark;

    // 4. Handle all theme modes correctly
    switch (theme.mode) {
      case AdaptiveThemeMode.dark:
        return true;

      case AdaptiveThemeMode.light:
        return false;

      case AdaptiveThemeMode.system:
        return systemDark;
    }
  }
}


/// Presentation-only menu for posts. Action values stay unchanged so the
/// existing ownership checks, confirmations and API callbacks are preserved.
class _PremiumPostPopupMenu extends StatelessWidget {
  const _PremiumPostPopupMenu({
    required this.child,
    required this.list,
    required this.callback,
  });

  final Widget child;
  final List<String> list;
  final ValueChanged<String> callback;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark ? const Color(0xFF1C1C1C) : Colors.white;
    final border = isDark ? const Color(0xFF383838) : const Color(0xFFE0E3E0);
    final foreground = isDark ? const Color(0xFFF4F4F4) : const Color(0xFF202420);
    final muted = isDark ? const Color(0xFF909090) : const Color(0xFF737A73);
    final green = isDark ? const Color(0xFF32B526) : const Color(0xFF237A20);
    final red = isDark ? const Color(0xFFFF5959) : const Color(0xFFB3261E);
    final amber = isDark ? const Color(0xFFEAB54C) : const Color(0xFF926200);

    // Display Report before Block, while preserving every supplied action.
    final actions = <String>[
      ...list.where((action) => action != 'Block Account'),
      ...list.where((action) => action == 'Block Account'),
    ];

    PopupMenuItem<String> buildItem(String action) {
      final IconData icon;
      final Color iconColor;
      final String label;
      switch (action) {
        case 'Edit':
          icon = Icons.edit_outlined;
          iconColor = green;
          label = 'Edit post';
          break;
        case 'Delete Post':
          icon = Icons.delete_outline_rounded;
          iconColor = red;
          label = 'Delete post';
          break;
        case 'Report':
          icon = Icons.flag_outlined;
          iconColor = amber;
          label = 'Report post';
          break;
        case 'Block Account':
          icon = Icons.block_rounded;
          iconColor = red;
          label = 'Block account';
          break;
        default:
          icon = Icons.more_horiz_rounded;
          iconColor = muted;
          label = action;
      }
      final destructive = action == 'Delete Post' || action == 'Block Account';
      return PopupMenuItem<String>(
        value: action,
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            Icon(icon, size: 22, color: iconColor),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: destructive ? red : foreground,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (action == 'Edit')
              Icon(Icons.chevron_right_rounded, size: 18, color: muted),
          ],
        ),
      );
    }

    return PopupMenuButton<String>(
      enabled: actions.isNotEmpty,
      tooltip: 'Post options',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 4),
      constraints: const BoxConstraints(minWidth: 210, maxWidth: 230),
      color: background,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.black.withOpacity(isDark ? 0.6 : 0.18),
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: border),
      ),
      itemBuilder: (context) => <PopupMenuEntry<String>>[
        for (var i = 0; i < actions.length; i++) ...[
          if (i > 0) const PopupMenuDivider(height: 1),
          buildItem(actions[i]),
        ],
      ],
      onSelected: callback,
      child: AbsorbPointer(child: child),
    );
  }
}
