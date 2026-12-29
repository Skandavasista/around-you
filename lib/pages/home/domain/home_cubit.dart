import 'dart:async';
import 'dart:math' show Random;
import 'dart:developer';
import 'package:around_you/constants/constants.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/core/api_client/api_exception.dart';
import 'package:around_you/pages/home/domain/home_state.dart';
import 'package:around_you/pages/home/model/blogger_profile.dart';
import 'package:around_you/pages/home/model/comment_model.dart';
import 'package:around_you/pages/home/model/explore_mode.dart';
import 'package:around_you/pages/home/model/location_model.dart';
import 'package:around_you/pages/home/model/most_blogged_model.dart';
import 'package:around_you/pages/home/model/organization_post_model.dart';
import 'package:around_you/pages/home/model/organization_profile.dart';
import 'package:around_you/pages/home/model/post_by_id.dart';
import 'package:around_you/pages/home/model/travel_mode_model.dart';
import 'package:around_you/pages/home/model/travel_organization_model.dart';
import 'package:around_you/pages/home/model/user_blogger_model.dart';
import 'package:around_you/pages/home/model/user_organization_post_model.dart';
import 'package:around_you/pages/home/model/user_post_model.dart';
import 'package:around_you/pages/home/model/user_profile_model.dart' hide Post;
import 'package:around_you/pages/home/repository/home_respository.dart';
import 'package:around_you/pages/home/screen/explore.dart';
import 'package:around_you/pages/home/screen/widget/blogger_pops.dart';
import 'package:around_you/pages/notification/model/notification_model.dart';
import 'package:around_you/pages/onboarding/widget/adult_content_pop.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/router/api_route.dart';

import 'package:around_you/router/app_routes.dart';
import 'package:around_you/shared/extensions/date_extensions.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/utils/app_debouncer.dart';
import 'package:around_you/utils/snack_bar.dart';
import 'package:around_you/utils/storage_utils.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

enum UserType { user, organization, blogger }

/// What a report is filed against. The backend's EntityType also has user,
/// organization and blogger, but only posts and comments are reportable from
/// the app, so those are the only two spellings it can produce.
enum ReportEntityType {
  post('post'),
  comment('comment');

  const ReportEntityType(this.value);

  /// The exact string the API expects.
  final String value;
}

class HomeCubit extends Cubit<HomeState> {
  HomeCubit() : super(HomeState.init()) {
    appDeBouncer = AppDeBouncer(delay: const Duration(milliseconds: 800));
  }

  // The post sheet is opened above a route-local ProfileCubit. Capture that
  // instance rather than looking it up on the root navigator after a request.
  ProfileCubit? commentProfileCubit;

  void _syncConfirmedCommentCount(String postId, int delta, ProfileCubit? profile) {
    if (isClosed || postId.isEmpty || delta == 0) return;
    CommonPostWidgetDetails update(CommonPostWidgetDetails post) {
      if (post.postId != postId) return post;
      final next = (post.commentCount ?? 0) + delta;
      return post.copyWith(commentCount: next < 0 ? 0 : next);
    }
    for (final cached in _feedCache.values) {
      for (var i = 0; i < cached.length; i++) {
        cached[i] = update(cached[i]);
      }
    }
    final detail = state.postById;
    emit(state.copyWith(
      userPostModel: state.userPostModel?.map(update).toList(),
      postById: detail == null ? null : update(detail),
    ));
    if (profile != null && !profile.isClosed) {
      profile.updateCommentCount(postId, delta: delta);
    }
    debugPrint('[POST_COMMENT_COUNT] confirmed delta=$delta profile=${profile != null && !profile.isClosed}');
  }

  String? _engagementActor;
  String? _engagementSession;
  final _engagementSeen = <String>{};
  final _engagementQueue = <Map<String, dynamic>>[];
  Timer? _engagementTimer;
  bool _engagementSending = false;
  int _engagementGeneration = 0;

  // Authors are eligible for the same engagement events as other viewers.
  void recordEngagement(CommonPostWidgetDetails post, {bool maps = false, bool isAll = false}) {
    final actor = FirebaseAuth.instance.currentUser?.uid;
    final id = post.postId;
    if (isClosed || actor == null || state.userType != UserType.user ||
        id == null ||
        !RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$').hasMatch(id) ||
        !['user', 'organization'].contains(post.userType)) return;
    if (_engagementActor != actor) {
      _resetEngagement();
      _engagementActor = actor;
      _engagementSession = _newFeedSession();
    }
    final source = post.userType == 'user' ? 'users' : 'organization';
    final kind = maps ? 'maps_open' : 'view';
    if (_engagementQueue.length >= 200 || !_engagementSeen.add('$kind:$source:$id')) return;
    _engagementQueue.add({'client_event_id': _newFeedSession(),
      'post_source': source, 'post_id': id, 'event_type': kind,
      if (!maps) 'is_all': isAll,
      'qualified_at': DateTime.now().toUtc().toIso8601String()});
    final ownPost = post.isEdit == true || post.userId == actor;
    debugPrint('[ENGAGEMENT] queued $kind source=$source post_id=$id own_post=$ownPost'
        '${maps ? "" : " is_all=$isAll"}');
    _scheduleEngagement();
  }

  void _scheduleEngagement([int seconds = 3]) {
    if (isClosed || _engagementQueue.isEmpty || _engagementTimer?.isActive == true) return;
    _engagementTimer = Timer(Duration(seconds: seconds), _flushEngagement);
  }

  Future<void> _flushEngagement() async {
    if (isClosed || _engagementSending || _engagementQueue.isEmpty) return;
    if (FirebaseAuth.instance.currentUser?.uid != _engagementActor) {
      _resetEngagement(); return;
    }
    final generation = _engagementGeneration;
    final kind = _engagementQueue.first['event_type'];
    final batch = _engagementQueue.where((e) => e['event_type'] == kind).take(20).toList();
    _engagementSending = true;
    var delay = 3;
    try {
      await homeRespository.sendEngagement(sessionId: _engagementSession!,
        maps: kind == 'maps_open', events: batch).timeout(const Duration(seconds: 20));
      if (generation == _engagementGeneration) {
        _engagementQueue.removeWhere(batch.contains);
      }
    } catch (_) {
      delay = 30;
      debugPrint('[ENGAGEMENT] send failed; retry pending');
    } finally {
      _engagementSending = false;
      _scheduleEngagement(delay);
    }
  }

  void _resetEngagement() {
    ++_engagementGeneration;
    _engagementTimer?.cancel();
    _engagementQueue.clear();
    _engagementSeen.clear();
    _engagementActor = null;
    _engagementSession = null;
  }

  @override
  Future<void> close() {
    _resetEngagement();
    cancelExploreSearch();
    return super.close();
  }

  int _feedRequestGeneration = 0;
  // In-memory, account/category/filter/destination scoped fallback only.
  final _feedCache = <String, List<CommonPostWidgetDetails>>{};
  String _feedCacheKey(int? type, bool within, int? distance, String? time, String? property, int foodPlaceTypeIndex) {
    final pin = state.isTraveledMode ? state.travelModeLatLong : null;
    return [FirebaseAuth.instance.currentUser?.uid, state.isTraveledMode,
      pin?.latitude, pin?.longitude, type, within, distance, time, property, foodPlaceTypeIndex].join('|');
  }
  void _rememberFeed(String key, List<CommonPostWidgetDetails> posts) {
    _feedCache.remove(key);
    if (posts.isNotEmpty) _feedCache[key] = List.of(posts);
    if (_feedCache.length > 12) _feedCache.remove(_feedCache.keys.first);
  }
  static const _feedTimeout = Duration(seconds: 90);
  bool _paginationDispatchPending = false;
  late AppDeBouncer appDeBouncer;
  final HomeRespository homeRespository = HomeRespository();

  /// Whether the travel-mode coach mark has already been shown this login
  /// session.
  ///
  /// Deliberately a plain field rather than part of [HomeState]: it records a
  /// one-off UI event, so emitting a new state for it would rebuild the whole
  /// feed to no purpose. It is not persisted either — "once per login session"
  /// means a fresh launch shows the hint again.
  bool _travelHintShown = false;

  /// True the first time travel mode is switched on in this login session,
  /// false every time after.
  ///
  /// The hint used to appear on every single switch-on, because the FAB called
  /// showTutorial() unconditionally. Reading it flips the flag, so the caller
  /// must use the result rather than calling this to peek.
  bool shouldShowTravelHint() {
    if (_travelHintShown) return false;
    _travelHintShown = true;
    return true;
  }

  int postType() {
    switch (state.tabIndex) {
      case 0:
        return 1;
      case 1:
        return 3;
      case 2:
        return 2;
      default:
        return 0;
    }
  }

  bool _v2RangeApplied = false;
  bool _v2Within10km = false;
  bool get _normalV2Feed => state.userType == UserType.user && !state.isTraveledMode;

  int? _v2Category() {
    if (state.categoryIndex == 0) return null;
    if (state.secondaryUserType == UserType.user) {
      return const {1: 1, 2: 2, 3: 3, 5: 4}[state.categoryIndex];
    }
    return const {1: 5, 2: 6, 3: 7, 4: 8, 5: 9, 6: 10,
      7: 11, 8: 12, 9: 13, 10: 14, 11: 15, 12: 16, 13: 17,
      14: 18, 15: 19, 16: 20}[state.categoryIndex];
  }

  // The filter UI selects a calendar day, not a time of day.
  String? _offerDateTime(String date) {
    final parsed = DateTime.tryParse(date);
    if (parsed == null) return null;
    final day = parsed.toIso8601String().substring(0, 10);
    return '${day}T00:00:00+05:30';
  }

  void setV2NearbyFilter(bool enabled) {
    _v2Within10km = enabled;
    if (_normalV2Feed) getUserPost();
    else if (state.userType == UserType.user && state.isTraveledMode && state.secondaryUserType == UserType.user) getTravelModeUserPost();
  }

  String? _stage1Session;
  bool _stage1Done = false;
  int _stage2Seen = 0;

  String _newFeedSession() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 15) | 64;
    bytes[8] = (bytes[8] & 63) | 128;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  int? _readFeedCount(Object? value) {
    if (value is int) return value >= 0 ? value : null;
    if (value is String) {
      final count = int.tryParse(value);
      return count != null && count >= 0 ? count : null;
    }
    return null;
  }

  CommonPostWidgetDetails _stage1Card(Map<String, dynamic> row) {
    final source = row['source'];
    if (source != 'users' && source != 'organization') {
      throw const FormatException('Unknown feed source');
    }
    final org = source == 'organization';
    final item = Post.fromJson(row);
    if (item.postId == null || item.postId!.isEmpty) {
      throw const FormatException('Missing post ID');
    }
    return CommonPostWidgetDetails(
      fullName: org ? item.organizationName : item.fullName,
      userName: org ? item.organizationHandle : item.username,
      userId: org ? item.organizationId : item.userId,
      userType: org ? 'organization' : 'user',
      isUserPost: true,
      isOrganizationPost: org,
      postId: item.postId,
      caption: item.caption,
      dateTimeAgo: item.datetime?.timeAgo() ?? '',
      lat: item.latitude, long: item.longitude,
      profile: item.profilePic, midea: item.mediaFiles,
      isUserUpVoted: item.isUserVoted,
      upVoteCount: item.totalUpvotes,
      views: _readFeedCount(row['views']),
      mapCounts: _readFeedCount(row['map_counts']),
      isUserSaved: item.userSavedPost,
      isFollowed: item.userIsFollow,
      isEdit: item.isEditable,
      postType: item.postType,
      isEmotionalTag: !org && item.postType == 4,
      emotionalTag: item.emotionalTag?.toString(),
      emergencyType: item.emergencyType?.abs(),
      status: item.status,
      placeName: item.placeName?.toString().extractPlace(),
      commentCount: item.totalComments,
      propertyStatus: item.propertyStatus,
      orgIsVerified: item.orgIsVerified,
      offerFromTime: DateTime.tryParse(row['from_time']?.toString() ?? ''),
      offerToTime: DateTime.tryParse(row['to_time']?.toString() ?? ''),
      isV2Feed: true,
    );
  }

  Future<void> _getHomeStage1({required bool loadMore, bool preserveCurrent = false}) async {
    if (loadMore && (!state.hasMore || state.isLoadingMore ||
        state.getPostApiStatus == ApiStatus.loading)) return;
    final generation = ++_feedRequestGeneration;
    if (!loadMore || _stage1Session == null) {
      _stage1Session = _newFeedSession();
      _stage1Done = false;
      _stage2Seen = 0;
    }
    final session = _stage1Session!;
    final type = _v2Category();
    final within = type != null && type <= 4 && _v2Within10km;
    final distance = type != null && type >= 5 && _v2RangeApplied
        ? state.distanceRange.clamp(1, 20).toInt() : null;
    final filtered = type != null && (within || distance != null);
    debugPrint("[FEED] start generation=$generation type=$type filtered=$filtered loadMore=$loadMore");
    final date = state.selectedDateRange ?? '';
    final time = distance != null && type != 10 && date.isNotEmpty
        ? _offerDateTime(date) : null;
    final property = type == 10 && distance != null && getPropertyStatus().isNotEmpty
        ? getPropertyStatus() : null;
    final foodPlace = type == 6 && distance != null ? state.foodPlaceTypeIndex : 0;
    final cacheKey = _feedCacheKey(type, within, distance, time, property, foodPlace);
    final cached = List<CommonPostWidgetDetails>.of(preserveCurrent
        ? (state.userPostModel ?? _feedCache[cacheKey] ?? [])
        : (_feedCache[cacheKey] ?? []));
    if (preserveCurrent && cached.isNotEmpty) _rememberFeed(cacheKey, cached);
    var stage1Done = _stage1Done;
    var seen = _stage2Seen;
    var next = loadMore ? state.nextCursor : '';
    emit(state.copyWith(
      getPostApiStatus: loadMore ? state.getPostApiStatus : ApiStatus.loading,
      isLoadingMore: loadMore,
      userPostModel: loadMore ? state.userPostModel : _applyConfirmedFollows(cached),
      suggestionPostsModel: [],
    ));
    try {
      final posts = <CommonPostWidgetDetails>[
        if (loadMore) ...state.userPostModel ?? [],
      ];
      final ids = posts.map((p) => '${p.userType}:${p.postId}').toSet();
      int append(List rows) {
        final before = posts.length;
        for (final row in rows) {
          final card = _stage1Card(Map<String, dynamic>.from(row as Map));
          if (ids.add('${card.userType}:${card.postId}')) posts.add(card);
        }
        return posts.length - before;
      }
      var more = true;
      if (!stage1Done) {
        try {
          final response = await homeRespository.getHomeStage1(
            sessionId: session, cursor: next, postType: type,
            within10km: within, distanceKm: distance, userTime: time, propertyStatus: property,
            foodPlaceTypeIndex: foodPlace,
          ).timeout(_feedTimeout);
          if (isClosed || generation != _feedRequestGeneration) {
            debugPrint("[FEED] discarded stale Stage 1 generation=$generation current=$_feedRequestGeneration");
            return;
          }
          final cursor = response['next_cursor']?.toString() ?? '';
          more = response['has_more'] == true;
          if (more && (cursor.isEmpty || cursor == next)) {
            throw const FormatException('Stage 1 cursor did not advance');
          }
          next = cursor;
          append(response['posts'] as List);
          stage1Done = !more;
          if (posts.isNotEmpty) {
            _rememberFeed(cacheKey, posts);
            emit(state.copyWith(userPostModel: _applyConfirmedFollows(posts),
              getPostApiStatus: ApiStatus.success, suggestionPostsModel: [],
              isLoadingMore: true, hasMore: more,
              nextCursor: next));
          }
        } on TimeoutException {
          rethrow;
        }
      }
      debugPrint("[FEED] stage1Done=$stage1Done filtered=$filtered type=$type");
      if (stage1Done && !filtered) {
        try {
          final response = await homeRespository.getHomeStage2(
            sessionId: session, seen: seen, postType: type,
          ).timeout(_feedTimeout);
          if (isClosed || generation != _feedRequestGeneration) return;
          final rows = response['posts'] as List;
          final nextSeen = response['seen'] as int;
          final added = append(rows);
          // The server can cycle through its completed catalog. Stop when
          // a page adds no unique cards rather than repeating indefinitely.
          more = nextSeen > seen && added > 0;
          seen = nextSeen;
          next = '';
          debugPrint('[FEED] stage2 added=$added seen=$seen has_more=$more');
        } catch (e) {
          if (isClosed || generation != _feedRequestGeneration) return;
          // Keep successfully loaded cards, and show an explicit retry state.
          debugPrint('[FEED] Stage 2 failed; keeping loaded posts: ${e.runtimeType}');
          rethrow;
        }
      }
      if (posts.isEmpty && more) throw const FormatException('Feed pagination incomplete');
      _rememberFeed(cacheKey, posts);
      _stage1Done = stage1Done;
      _stage2Seen = seen;
      emit(state.copyWith(
        userPostModel: _applyConfirmedFollows(posts),
        getPostApiStatus: ApiStatus.success,
        suggestionPostsModel: [],
        nextCursor: next, hasMore: more, isLoadingMore: false,
      ));
    } catch (e) {
      debugPrint("[FEED] _getHomeStage1 failed: ${e.runtimeType}${e is FormatException ? ": ${e.message}" : ""}");
      if (isClosed || generation != _feedRequestGeneration) return;
      log('Stage 1 feed: $e');
      final fallback = _feedCache[cacheKey] ?? cached;
      emit(state.copyWith(userPostModel: _applyConfirmedFollows(List.of(fallback)),
        suggestionPostsModel: [], getPostApiStatus: ApiStatus.failed,
        hasMore: false, isLoadingMore: false));
    }
  }

  String? _travelSession;
  bool _travelStage1Done = false;
  int _travelSeen = 0;

  Future<void> _getTravelV2({required bool loadMore, bool preserveCurrent = false}) async {
    if (loadMore && (!state.hasMore || state.isLoadingMore ||
        state.getPostApiStatus == ApiStatus.loading)) return;
    final generation = ++_feedRequestGeneration;
    if (!loadMore || _travelSession == null) {
      _travelSession = _newFeedSession();
      _travelStage1Done = false;
      _travelSeen = 0;
    }
    final session = _travelSession!;
    final type = _v2Category();
    final within = type != null && type <= 4 && _v2Within10km;
    final distance = type != null && type >= 5 && _v2RangeApplied
        ? state.distanceRange.clamp(1, 20).toInt() : null;
    final filtered = type != null && (within || distance != null);
    debugPrint("[TRAVEL] start generation=$generation type=$type filtered=$filtered loadMore=$loadMore");
    final date = state.selectedDateRange ?? '';
    final time = distance != null && type != 10 && date.isNotEmpty
        ? _offerDateTime(date) : null;
    final property = type == 10 && distance != null && getPropertyStatus().isNotEmpty
        ? getPropertyStatus() : null;
    final foodPlace = type == 6 && distance != null ? state.foodPlaceTypeIndex : 0;
    final cacheKey = _feedCacheKey(type, within, distance, time, property, foodPlace);
    final cached = List<CommonPostWidgetDetails>.of(preserveCurrent
        ? (state.userPostModel ?? _feedCache[cacheKey] ?? [])
        : (_feedCache[cacheKey] ?? []));
    if (preserveCurrent && cached.isNotEmpty) _rememberFeed(cacheKey, cached);
    var stage1Done = _travelStage1Done;
    var seen = _travelSeen;
    var next = loadMore ? state.nextCursor : '';
    emit(state.copyWith(
      getPostApiStatus: loadMore ? state.getPostApiStatus : ApiStatus.loading,
      isLoadingMore: loadMore,
      userPostModel: loadMore ? state.userPostModel : _applyConfirmedFollows(cached),
      suggestionPostsModel: [],
    ));
    try {
      final pin = state.travelModeLatLong;
      if (!_validTravelPin(pin)) {
        throw const FormatException('Travel location unavailable');
      }
      final confirmedPin = pin!;
      final latitude = confirmedPin.latitude;
      final longitude = confirmedPin.longitude;
      if (isClosed || generation != _feedRequestGeneration || !state.isTraveledMode) return;
      final posts = <CommonPostWidgetDetails>[
        if (loadMore) ...state.userPostModel ?? [],
      ];
      final ids = posts.map((p) => '${p.userType}:${p.postId}').toSet();
      int append(List rows) {
        final before = posts.length;
        for (final row in rows) {
          final card = _stage1Card(Map<String, dynamic>.from(row as Map));
          if (ids.add('${card.userType}:${card.postId}')) posts.add(card);
        }
        return posts.length - before;
      }
      var more = true;
      if (!stage1Done) {
        try {
          final response = await homeRespository.getTravelStage1(
            latitude: latitude, longitude: longitude,
            sessionId: session, cursor: next, postType: type,
            within10km: within, distanceKm: distance, userTime: time, propertyStatus: property,
            foodPlaceTypeIndex: foodPlace,
          ).timeout(_feedTimeout);
          if (isClosed || generation != _feedRequestGeneration || !state.isTraveledMode) {
            debugPrint("[TRAVEL] discarded stale Stage 1 generation=$generation current=$_feedRequestGeneration");
            return;
          }
          final cursor = response['next_cursor']?.toString() ?? '';
          more = response['has_more'] == true;
          if (more && (cursor.isEmpty || cursor == next)) {
            throw const FormatException('Stage 1 cursor did not advance');
          }
          next = cursor;
          append(response['posts'] as List);
          stage1Done = !more;
          if (posts.isNotEmpty) {
            _rememberFeed(cacheKey, posts);
            emit(state.copyWith(userPostModel: _applyConfirmedFollows(posts),
              getPostApiStatus: ApiStatus.success, suggestionPostsModel: [],
              isLoadingMore: true, hasMore: more,
              nextCursor: next, turnedOnTravelMode: false));
          }
        } on TimeoutException {
          rethrow;
        }
      }
      debugPrint("[TRAVEL] stage1Done=$stage1Done filtered=$filtered type=$type");
      if (stage1Done && !filtered) {
        try {
          final response = await homeRespository.getTravelStage2(
            latitude: latitude, longitude: longitude,
            sessionId: session, seen: seen, postType: type,
          ).timeout(_feedTimeout);
          if (isClosed || generation != _feedRequestGeneration || !state.isTraveledMode) return;
          final rows = response['posts'] as List;
          final nextSeen = response['seen'] as int;
          final added = append(rows);
          // The server can cycle through its completed catalog. Stop when
          // a page adds no unique cards rather than repeating indefinitely.
          more = nextSeen > seen && added > 0;
          seen = nextSeen;
          next = '';
          debugPrint('[TRAVEL] stage2 added=$added seen=$seen has_more=$more');
        } catch (e) {
          if (isClosed || generation != _feedRequestGeneration || !state.isTraveledMode) return;
          // Keep successfully loaded cards, and show an explicit retry state.
          debugPrint('[TRAVEL] Stage 2 failed; keeping loaded posts: ${e.runtimeType}');
          rethrow;
        }
      }
      if (posts.isEmpty && more) throw const FormatException('Feed pagination incomplete');
      _rememberFeed(cacheKey, posts);
      _travelStage1Done = stage1Done;
      _travelSeen = seen;
      emit(state.copyWith(
        userPostModel: _applyConfirmedFollows(posts),
        getPostApiStatus: ApiStatus.success,
        turnedOnTravelMode: false,
        suggestionPostsModel: [],
        nextCursor: next, hasMore: more, isLoadingMore: false,
      ));
    } catch (e) {
      debugPrint("[TRAVEL] _getTravelV2 failed: ${e.runtimeType}${e is FormatException ? ": ${e.message}" : ""}");
      if (isClosed || generation != _feedRequestGeneration || !state.isTraveledMode) return;
      log('Stage 1 feed: $e');
      final fallback = _feedCache[cacheKey] ?? cached;
      emit(state.copyWith(userPostModel: _applyConfirmedFollows(List.of(fallback)),
        suggestionPostsModel: [], getPostApiStatus: ApiStatus.failed,
        hasMore: false, isLoadingMore: false, turnedOnTravelMode: false));
    }
  }

  Future<void> getUserPost({bool loadMore = false}) async {
    if (state.userType == UserType.user && !state.isTraveledMode &&
        state.secondaryUserType == UserType.user) {
      await _getHomeStage1(loadMore: loadMore);
      return;
    }
    if (loadMore && (!state.hasMore || state.isLoadingMore || state.getPostApiStatus == ApiStatus.loading)) return;
    final requestGeneration = ++_feedRequestGeneration;

    emit(
      state.copyWith(
        getPostApiStatus: loadMore ? state.getPostApiStatus : ApiStatus.loading,
        isLoadingMore: loadMore,
      ),
    );

    try {
      final response = await homeRespository.getUserPost(
        tabIndex: postType(),
        filterType: state.categoryIndex == 0 ? null : state.categoryIndex,
        cursor: loadMore ? state.nextCursor : null,
      );
      if (isClosed || requestGeneration != _feedRequestGeneration) return;

      final page = normalizeFeedResponse(response);

      if (page.suggestions != null) {
        emit(
          state.copyWith(
            suggestionPostsModel: page.suggestions,
            userPostModel: [],
            isLoadingMore: false,
            hasMore: false,
            nextCursor: '',
            getPostApiStatus: ApiStatus.success,
          ),
        );
        return;
      }

      final List<FeedItem> feedItems = parseFeedItems(page.data);
      final List<CommonPostWidgetDetails> newPosts = [];

      for (final item in feedItems) {
        if (item is UserPostModel) {
          newPosts.add(
            CommonPostWidgetDetails(
              fullName: item.fullName,
              dateTimeAgo: item.datetime?.timeAgo() ?? '',
              lat: item.latitude,
              long: item.longitude,
              postId: item.postId,
              caption: item.caption,
              emotionalTag: item.emotionalTag,
              isUserUpVoted: item.isUserVoted,
              upVoteCount: item.totalUpvotes,
              midea: item.mediaFiles,
              isUserPost: true,
              userName: item.username,
              userId: item.userId,
              userType: 'user',
              emergencyType: item.emergencyType?.abs(),
              profile: item.profilePic,
              status: item.status,
              postType: item.postType,
              isUserSaved: item.userSavedPost,
              placeName: item.placeName?.extractPlace(),
              commentCount: item.totalComments,
            ),
          );
        }
      }

      emit(
        state.copyWith(
          getPostApiStatus: ApiStatus.success,
          userPostModel:
              loadMore
                  ? [...state.userPostModel ?? [], ..._applyConfirmedFollows(newPosts)] // append
                  : _applyConfirmedFollows(newPosts), // fresh load
          hasMore: page.hasMore,
          nextCursor: page.nextCursor,
          isLoadingMore: false,
          suggestionPostsModel: [],
        ),
      );
    } catch (e) {
      debugPrint("[FEED] getUserPost failed: ${e.runtimeType}${e is FormatException ? ": ${e.message}" : ""}");
      if (isClosed || requestGeneration != _feedRequestGeneration) return;
      log(e.getErrorMessage ?? '');
      emit(
        state.copyWith(
          getPostApiStatus: ApiStatus.failed,
          isLoadingMore: false,
        ),
      );
    }
  }

  /// Normalizes a feed response for the cursor-paginated endpoints into a
  /// single shape. Handles all three shapes the backend can return:
  ///  - NEW cursor mode:   { "data": [...], "pagination": { has_more, next_cursor } }
  ///  - suggestion posts:  { "suggestion_posts": [...] }  (shown when nothing nearby)
  ///  - LEGACY offset mode: a bare list [...]  (kept as a safety net; hasMore is
  ///    inferred from the page being full, matching the old behavior)
  ///
  /// `hasMore` comes straight from the backend in cursor mode — do NOT infer it
  /// from the item count there. A full page (== limit) with more data returns
  /// has_more=true and one extra empty page confirms the end.
  ({
    List<dynamic> data,
    bool hasMore,
    String nextCursor,
    List<SuggestionPost>? suggestions,
  })
  normalizeFeedResponse(dynamic response) {
    if (response is Map<String, dynamic>) {
      if (response["suggestion_posts"] != null) {
        final model = SuggestionPostsModel.fromJson(response);
        return (
          data: const <dynamic>[],
          hasMore: false,
          nextCursor: '',
          suggestions: model.suggestionPosts,
        );
      }
      if (response["data"] is List) {
        final pagination = response["pagination"];
        bool hasMore = false;
        String nextCursor = '';
        if (pagination is Map<String, dynamic>) {
          hasMore = pagination["has_more"] == true;
          final nc = pagination["next_cursor"];
          nextCursor = nc is String ? nc : '';
        }
        return (
          data: response["data"] as List<dynamic>,
          hasMore: hasMore,
          nextCursor: nextCursor,
          suggestions: null,
        );
      }
      return (
        data: const <dynamic>[],
        hasMore: false,
        nextCursor: '',
        suggestions: null,
      );
    }
    if (response is List<dynamic>) {
      // Legacy bare-list shape (no pagination object). We no longer send
      // `offset`, so there is no cursor to advance — stop after this page
      // rather than risk re-requesting page 1 forever and duplicating items.
      return (
        data: response,
        hasMore: false,
        nextCursor: '',
        suggestions: null,
      );
    }
    return (
      data: const <dynamic>[],
      hasMore: false,
      nextCursor: '',
      suggestions: null,
    );
  }

  List<FeedItem> parseFeedItems(List<dynamic> jsonList) {
    return jsonList.map<FeedItem>((item) {
      final map = item as Map<String, dynamic>;

      if (map.containsKey('post_id')) {
        return UserPostModel.fromJson(map);
      } else if (map.containsKey('place_name') &&
          map.containsKey('latitude') &&
          map.containsKey('longitude')) {
        return LocationData.fromJson(map);
      } else {
        throw Exception("Unknown item type: $map");
      }
    }).toList();
  }

  void postComment({
    required String postId,
    bool? isUser,
    bool? isOrg,
    bool? isBlogger,
    bool? isPostById,
  }) async {
    final commentProfile = commentProfileCubit;
    // Take the text out of the controller before anything awaits.
    //
    // The in-flight guard alone was not enough: the moment the request
    // returned, the status flipped to success while the send button was still
    // painted (BlocBuilder rebuilds a frame later) and the controller was
    // still holding the text, because it is only cleared when the reload
    // lands. A tap queued in that window passed the guard and posted the same
    // text again. With the text removed up front there is nothing left for a
    // duplicate tap to send, and the empty check below turns it into a no-op.
    final commentText = state.commentController.text.trim();
    if (commentText.isEmpty) return;
    if (state.postCommentApiStatus == ApiStatus.loading) return;
    state.commentController.clear();
    emit(
      state.copyWith(
        postCommentApiStatus: ApiStatus.loading,
        showSendButton: false,
      ),
    );
    try {
      await homeRespository.postComment(
        postId: postId,
        commentText: commentText,
        isVisible: state.isVisible,
        parentComment: state.commentId.isEmpty ? null : state.commentId,
        isBlogger: isBlogger,
        isOrg: isOrg,
        isUser: isUser,
      );
      emit(
        state.copyWith(
          commentId: '',
          commentHint: 'Add a comment...',
          showSendButton: false,
        ),
      );
      AppSnackBar.show(text: "Comment added successfully");

      getComment(
        postId: postId,
        isBlogger: isBlogger,
        isOrg: isOrg,
        isUser: isUser,
      );
      _syncConfirmedCommentCount(postId, 1, commentProfile);
      emit(state.copyWith(postCommentApiStatus: ApiStatus.success));
    } catch (e) {
      // Put the text back: it was cleared up front to close the duplicate-tap
      // window, and a failed send must not lose what the user typed.
      state.commentController.text = commentText;
      if (e.getErrorMessage?.contains('Adult') == true) {
        AdultContentPop.show(
          context: navigatorKey.currentContext!,
          isCaption: false,
          isComment: true,
        );
        emit(state.copyWith(showSendButton: false));
      } else {
        emit(state.copyWith(showSendButton: true));
      }
      log(e.getErrorMessage ?? '');
      emit(state.copyWith(postCommentApiStatus: ApiStatus.failed));
    }
  }

  /// The type of a post returned by the single-post endpoint.
  ///
  /// `GET /users/post` has an untyped response schema in the API spec, so its
  /// `type` field cannot be relied on. When it is missing or spelled
  /// unexpectedly the identity fields settle it: only a blogger post carries a
  /// blogger handle/id, only an organization post an organization one.
  ///
  /// This drives more than routing — the follow button only renders for a post
  /// whose userType is 'blogger', so an unresolved type hid it entirely on the
  /// post-detail screen.
  String _resolveApiPostType({
    String? type,
    String? bloggerHandle,
    String? bloggerId,
    String? organizationHandle,
    String? organizationId,
  }) {
    switch (type) {
      case 'blogger':
        return 'blogger';
      case 'organization':
        return 'organization';
      case 'user':
      case 'users':
        return 'user';
    }
    if (bloggerHandle != null || bloggerId != null) return 'blogger';
    if (organizationHandle != null || organizationId != null) {
      return 'organization';
    }
    return 'user';
  }

  /// The post's own type: 'user', 'blogger' or 'organization'.
  ///
  /// Feed posts carry an explicit userType. A post fetched by id maps it from
  /// the payload's `type`, which the API spec does not document — so when that
  /// is missing or spelled unexpectedly, fall back to the shape of the payload
  /// (a blogger handle / an organization name), which is unambiguous. Getting
  /// this wrong sends comment reads, writes and deletes to another entity's
  /// endpoint family, which answers 404.
  String _resolvePostType(CommonPostWidgetDetails post) {
    switch (post.userType) {
      case 'blogger':
        return 'blogger';
      case 'organization':
        return 'organization';
      case 'user':
      case 'users':
        return 'user';
    }
    if (post.isBloggerPost == true) return 'blogger';
    if (post.isOrganizationPost == true) return 'organization';
    return 'user';
  }

  bool _isOrgTypePost(CommonPostWidgetDetails post) =>
      _resolvePostType(post) == 'organization';

  bool _isBloggerTypePost(CommonPostWidgetDetails post) =>
      _resolvePostType(post) == 'blogger';

  /// Chooses the comment API family for the signed-in account.
  ///
  /// The two families are role-scoped, not post-scoped: an organization
  /// comments through /orgs/comments and a blogger through /blogs/comments,
  /// while a user comments through /users/* with the endpoint keyed by the
  /// POST's type.
  ///
  /// Call sites used to branch on CommonPostWidgetDetails' isUserPost /
  /// isOrganizationPost / isBloggerPost, but on a post built by getPostById
  /// those three don't mean the same kind of thing — isUserPost is "the
  /// signed-in account is a user" while the other two are "the post belongs to
  /// an org/blogger". Some combinations therefore matched no branch at all,
  /// and an unmatched branch did nothing: no request, no error, no feedback.
  /// Deciding on the role first removes both the ambiguity and the silent path.
  ///
  /// An unrecognised post type resolves to the user endpoint rather than
  /// falling through. The repository's own fallback is the blogger endpoint,
  /// so a post whose `type` is missing or unexpected would otherwise have its
  /// comment posted to /users/blog_comments whatever it actually was.
  void loadCommentsForPost(CommonPostWidgetDetails? post) {
    final postId = post?.postId ?? '';
    if (post == null || postId.isEmpty) {
      emit(state.copyWith(getCommentsApiStatus: ApiStatus.failed));
      return;
    }

    final role = state.userType;
    if (role == UserType.organization) {
      getOrgPostComment(postId);
    } else if (role == UserType.blogger) {
      getBloggerPostComment(postId);
    } else {
      // Signed in as a user. A null role is transient (splash resolves it and
      // defaults to user) and is treated the same way here.
      final isOrg = _isOrgTypePost(post);
      final isBlogger = _isBloggerTypePost(post);
      getComment(
        postId: postId,
        isOrg: isOrg,
        isBlogger: isBlogger,
        isUser: !isOrg && !isBlogger,
      );
    }
  }

  /// Submits the composed comment on [post], using the same rule as
  /// [loadCommentsForPost] so the read and write paths can never disagree.
  void submitCommentForPost(
    CommonPostWidgetDetails? post, {
    bool isPostById = false,
  }) {
    final postId = post?.postId ?? '';
    if (post == null || postId.isEmpty) return;

    final role = state.userType;
    if (role == UserType.organization) {
      postOrgsComment(postId: postId, isPostById: isPostById);
    } else if (role == UserType.blogger) {
      postBloggerComment(postId: postId, isPostById: isPostById);
    } else {
      final isOrg = _isOrgTypePost(post);
      final isBlogger = _isBloggerTypePost(post);
      postComment(
        postId: postId,
        isOrg: isOrg,
        isBlogger: isBlogger,
        isUser: !isOrg && !isBlogger,
        isPostById: isPostById,
      );
    }
  }

  /// [isPostById] marks a send from the post-detail screen, where the count to
  /// bump lives on `state.postById` rather than in the feed list — matching
  /// postComment. Defaults to false, so feed callers are unaffected.
  void postBloggerComment({
    required String postId,
    bool isPostById = false,
  }) async {
    final commentProfile = commentProfileCubit;
    // Take the text out of the controller before anything awaits.
    //
    // The in-flight guard alone was not enough: the moment the request
    // returned, the status flipped to success while the send button was still
    // painted (BlocBuilder rebuilds a frame later) and the controller was
    // still holding the text, because it is only cleared when the reload
    // lands. A tap queued in that window passed the guard and posted the same
    // text again. With the text removed up front there is nothing left for a
    // duplicate tap to send, and the empty check below turns it into a no-op.
    final commentText = state.commentController.text.trim();
    if (commentText.isEmpty) return;
    if (state.postCommentApiStatus == ApiStatus.loading) return;
    state.commentController.clear();
    emit(
      state.copyWith(
        postCommentApiStatus: ApiStatus.loading,
        showSendButton: false,
      ),
    );
    try {
      await homeRespository.postBloggerComment(
        postId: postId,
        commentText: commentText,
        isVisible: state.isVisible,
        parentComment: state.commentId.isEmpty ? null : state.commentId,
      );
      // showSendButton was left set here, unlike postComment, so the send icon
      // stayed on screen after a successful post.
      emit(
        state.copyWith(
          commentId: '',
          commentHint: 'Add a comment...',
          showSendButton: false,
        ),
      );
      AppSnackBar.show(text: "Comment added successfully");
      getBloggerPostComment(postId);
      _syncConfirmedCommentCount(postId, 1, commentProfile);
      emit(state.copyWith(postCommentApiStatus: ApiStatus.success));
    } catch (e) {
      // Put the text back: it was cleared up front to close the duplicate-tap
      // window, and a failed send must not lose what the user typed.
      state.commentController.text = commentText;
      if (e.getErrorMessage?.contains('Adult') == true) {
        AdultContentPop.show(
          context: navigatorKey.currentContext!,
          isCaption: false,
          isComment: true,
        );
        emit(state.copyWith(showSendButton: false));
      } else {
        emit(state.copyWith(showSendButton: true));
      }
      log(e.getErrorMessage ?? '');
      emit(state.copyWith(postCommentApiStatus: ApiStatus.failed));
    }
  }

  void onVisibilityChanged(bool value) {
    emit(state.copyWith(isVisible: value));
  }

  void getComment({
    required String postId,
    bool? isUser,
    bool? isOrg,
    bool? isBlogger,
  }) async {
    if (isBlogger != true && (isUser == true || isOrg == true || _commentPostId == postId)) {
      await _loadCommentsV2(postId, organizationPost: isOrg ?? (isUser == true ? false : _commentOrgPost));
      return;
    }
    _commentPostId = null;
    final requestId = ++_commentsRequestId;
    emit(state.copyWith(getCommentsApiStatus: ApiStatus.loading, commentsNextCursor: '', hasMoreComments: false, isLoadingMoreComments: false, replyNextCursors: const {}, replyHasMore: const {}, loadingReplyIds: const {},));
    try {
      final response = await homeRespository.getPostComment(
        postId: postId,
        isBlogger: isBlogger,
        isOrg: isOrg,
        isUser: isUser,
      ).timeout(const Duration(seconds: 20));
      final List<CommentModel> comments = parseComments(response);
      if (isClosed || requestId != _commentsRequestId) return;
      emit(
        state.copyWith(
          postComment: comments,
          getCommentsApiStatus: ApiStatus.success,
        ),
      );
    } catch (e) {
      if (isClosed || requestId != _commentsRequestId) return;
      emit(state.copyWith(getCommentsApiStatus: ApiStatus.failed));
      log(e.getErrorMessage ?? '');
    }
  }

  void getOrgsComment(String postId) async {
    _commentPostId = null;
    final requestId = ++_commentsRequestId;
    emit(state.copyWith(getCommentsApiStatus: ApiStatus.loading, commentsNextCursor: '', hasMoreComments: false, isLoadingMoreComments: false, replyNextCursors: const {}, replyHasMore: const {}, loadingReplyIds: const {},));
    try {
      final response = await homeRespository.getPostComment(postId: postId).timeout(const Duration(seconds: 20));
      final List<CommentModel> comments = parseComments(response);
      if (isClosed || requestId != _commentsRequestId) return;
      emit(
        state.copyWith(
          postComment: comments,
          getCommentsApiStatus: ApiStatus.success,
        ),
      );
    } catch (e) {
      if (isClosed || requestId != _commentsRequestId) return;
      emit(state.copyWith(getCommentsApiStatus: ApiStatus.failed));
      log(e.getErrorMessage ?? '');
    }
  }

  void getBlogsComment(String postId) async {
    _commentPostId = null;
    final requestId = ++_commentsRequestId;
    emit(state.copyWith(getCommentsApiStatus: ApiStatus.loading, commentsNextCursor: '', hasMoreComments: false, isLoadingMoreComments: false, replyNextCursors: const {}, replyHasMore: const {}, loadingReplyIds: const {},));
    try {
      final response = await homeRespository.getPostComment(postId: postId).timeout(const Duration(seconds: 20));
      final List<CommentModel> comments = parseComments(response);
      if (isClosed || requestId != _commentsRequestId) return;
      emit(
        state.copyWith(
          postComment: comments,
          getCommentsApiStatus: ApiStatus.success,
        ),
      );
    } catch (e) {
      if (isClosed || requestId != _commentsRequestId) return;
      emit(state.copyWith(getCommentsApiStatus: ApiStatus.failed));
      log(e.getErrorMessage ?? '');
    }
  }

  List<CommentModel> parseComments(List<dynamic> jsonList) {
    return jsonList.map((json) => CommentModel.fromJson(json)).toList();
  }

  void onReply(String value, String name) {
    emit(state.copyWith(commentId: value, commentHint: "Reply to $name"));
  }

  /// Leaves reply mode and goes back to posting a normal comment.
  ///
  /// Tapping Reply set `commentId`, and the only things that ever cleared it
  /// were a successful post and a fresh app start. So once you tapped Reply
  /// there was no way back — every comment you wrote became a reply to that
  /// one, with no affordance to cancel.
  void cancelReply() {
    emit(state.copyWith(commentId: '', commentHint: 'Add a comment...'));
  }

  void onTabIndex(int index) {
    emit(state.copyWith(tabIndex: index));
    if (state.userType == UserType.user) {
      if (state.secondaryUserType == UserType.organization) {
        if (state.isTraveledMode) {
          getTravelModeOrganizationPost();
        } else {
          getUserOrganizationPost();
        }
      } else if (state.secondaryUserType == UserType.blogger) {
        if (state.isTraveledMode) {
          getTravelModeBloggerPost();
        } else {
          getUserBloggerPost();
        }
      } else {
        if (state.isTraveledMode) {
          getTravelModeUserPost();
        } else {
          getUserPost();
        }
      }
    } else if (state.userType == UserType.organization) {
      getOrgaizationPost();
    } else if (state.userType == UserType.blogger) {
      getBloggerPost();
    }
    // getOrgaizationPost();
  }

  onPostUpvoted(int value, bool isVoted) {
    if (state.isPostUpvoted == true) {
      emit(state.copyWith(isPostUpvoted: false, postTotalUpvoted: value - 1));
    } else {
      emit(state.copyWith(isPostUpvoted: isVoted, postTotalUpvoted: value));
    }
  }

  void upVotedUserPost(String postId, bool isLiked, {bool? isUserById}) async {
    if (isUserById ?? false) {
      final updatedPost = state.postById?.copyWith(
        isUserUpVoted: isLiked,
        upVoteCount:
            isLiked
                ? (state.postById?.upVoteCount ?? 0) + 1
                : (state.postById?.upVoteCount ?? 0) - 1,
      );
      emit(state.copyWith(postById: updatedPost));
    }
    try {
      await homeRespository.upVotedUserPost(postId, isLiked, isLiked);
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void upVotedUserBlogsPostPostId(
    String postId,
    bool isLiked, {
    bool? isUserById,
  }) async {
    if (isUserById ?? false) {
      final updatedPost = state.postById?.copyWith(
        isUserUpVoted: isLiked,
        upVoteCount:
            isLiked
                ? (state.postById?.upVoteCount ?? 0) + 1
                : (state.postById?.upVoteCount ?? 0) - 1,
      );
      emit(state.copyWith(postById: updatedPost));
    }
    try {
      await homeRespository.upVotedUserBloggerPost(postId, isLiked);
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void upVotedUserOrgsPostId(
    String postId,
    bool isLiked, {
    bool? isUserById,
  }) async {
    if (isUserById ?? false) {
      final updatedPost = state.postById?.copyWith(
        isUserUpVoted: isLiked,
        upVoteCount:
            isLiked
                ? (state.postById?.upVoteCount ?? 0) + 1
                : (state.postById?.upVoteCount ?? 0) - 1,
      );
      emit(state.copyWith(postById: updatedPost));
    }
    try {
      await homeRespository.upVotedUserOrgsPost(postId, isLiked);
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void onPropertyStatusChanged(int index) {
    emit(
      state.copyWith(
        propertyStatusIndex: index,
        userPostModel: [],
        currentPage: 0,
        nextCursor: '',
      ),
    );
    if (state.secondaryUserType == UserType.organization ||
        state.userType == UserType.organization) {
      if (state.userType == UserType.organization) {
        getOrgaizationPost();
      } else {
        if (state.isTraveledMode) {
          getTravelModeOrganizationPost();
        } else {
          getUserOrganizationPost();
        }
      }
    }
  }

  void onCategoryChanged(int index) {
    ++_feedRequestGeneration;
    _stage1Session = null;
    _stage1Done = false;
    _stage2Seen = 0;
    _v2RangeApplied = false;
    _v2Within10km = false;
    debugPrint("[FEED] category=$index role=${state.secondaryUserType} travel=${state.isTraveledMode}");
    emit(
      state.copyWith(
        categoryIndex: index,
        getPostApiStatus: ApiStatus.loading,
        isLoadingMore: false,
        hasMore: true,
        userPostModel: [],
        currentPage: 0,
        propertyStatusIndex: 0,
        foodPlaceTypeIndex: 0,
        selectedDateRange: '',
        nextCursor: '',
      ),
    );
    if (state.secondaryUserType == UserType.organization ||
        state.userType == UserType.organization) {
      if (state.userType == UserType.organization) {
        getOrgaizationPost();
      } else {
        if (state.isTraveledMode) {
          getTravelModeOrganizationPost();
        } else {
          getUserOrganizationPost();
        }
      }
    } else if (state.secondaryUserType == UserType.blogger ||
        state.userType == UserType.blogger) {
      if (state.userType == UserType.blogger) {
        getBloggerPost();
      } else {
        if (state.isTraveledMode) {
          getTravelModeBloggerPost();
        } else {
          getUserBloggerPost();
        }
      }
    } else if (state.secondaryUserType == UserType.user) {
      if (state.isTraveledMode) {
        getTravelModeUserPost();
      } else {
        getUserPost();
      }
    }
  }

  Future<void> getOrgaizationPost({bool loadMore = false}) async {
    if (loadMore && (!state.hasMore || state.isLoadingMore || state.getPostApiStatus == ApiStatus.loading)) return;
    final requestGeneration = ++_feedRequestGeneration;
    emit(
      state.copyWith(
        getPostApiStatus: loadMore ? state.getPostApiStatus : ApiStatus.loading,
        isLoadingMore: loadMore,
      ),
    );
    try {
      final response = await homeRespository.getOrganizationPost(
        tabIndex: postType(),
        offset: loadMore ? state.currentPage + 1 : 0,
      );
      if (isClosed || requestGeneration != _feedRequestGeneration) return;
      final List<dynamic> jsonList = response;
      if (jsonList.isNotEmpty) {
        final List<CommonPostWidgetDetails> newPosts = jsonList.map((raw) {
              final row = Map<String, dynamic>.from(raw as Map);
              final item = OrganizationPostModel.fromJson(row);
              return CommonPostWidgetDetails(
                organizationPropertyFlag: row['is_property_post'] is bool ? row['is_property_post'] as bool : null,
                organizationShowLocation: row['show_location'] is bool ? row['show_location'] as bool : null,
                isEdit: true,
                fullName: item.organizationName,
                dateTimeAgo: item.datetime?.timeAgo() ?? '',
                postId: item.postId,
                caption: item.caption,
                lat: item.latitude,
                long: item.longitude,
                isUserUpVoted: item.orgIsvoted,
                upVoteCount: item.totalUpvotes,
                views: _readFeedCount(row['views']),
                mapCounts: _readFeedCount(row['map_counts']),
                midea: item.mediaFiles?.where((url) => url.trim().isNotEmpty).toList(),
                profile: item.profilePic,
                isOrganizationPost: true,
                userId: item.organizationId,
                userName: item.organizationHandle,
                userType: 'organization',
                postType: item.postType,
                isUserSaved: item.userSavedPost,
                commentCount: item.totalComments,
                propertyStatus: item.propertyStatus,
                orgIsVerified: item.orgIsVerified,
                offerFromTime: item.fromTime,
                offerToTime: item.toTime,
              );
            }).toList();
        emit(
          state.copyWith(
            getPostApiStatus: ApiStatus.success,
            userPostModel:
                loadMore
                    ? [...state.userPostModel ?? [], ..._applyConfirmedFollows(newPosts)] // append
                    : _applyConfirmedFollows(newPosts),
            currentPage: loadMore ? state.currentPage + 1 : 0,
            hasMore: newPosts.length >= 5, //
            suggestionPostsModel: [],
            isLoadingMore: false,
          ),
        );
      } else if (response is Map<String, dynamic> &&
          response["suggestion_posts"] != null) {
        final locationData = SuggestionPostsModel.fromJson(response);
        emit(
          state.copyWith(
            suggestionPostsModel: locationData.suggestionPosts,
            getPostApiStatus: ApiStatus.success,
            isLoadingMore: false,
          ),
        );
      } else if (response is List<dynamic> && response.isEmpty) {
        emit(
          state.copyWith(
            getPostApiStatus: ApiStatus.success,
            userPostModel: loadMore ? state.userPostModel : [],
            hasMore: false,
            isLoadingMore: false,
          ),
        );
        return;
      } else {
        emit(
          state.copyWith(
            suggestionPostsModel: [],
            getPostApiStatus: ApiStatus.success,
            userPostModel: [],
            hasMore: false,
            isLoadingMore: false,
          ),
        );
      }
    } catch (e) {
      if (isClosed || requestGeneration != _feedRequestGeneration) return;
      log(e.getErrorMessage ?? '');
      emit(
        state.copyWith(
          getPostApiStatus: ApiStatus.failed,
          isLoadingMore: false,
        ),
      );
    }
  }

  Future<String> getAddressFromLatLng(double latitude, double longitude) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        latitude,
        longitude,
      );

      if (placemarks.isNotEmpty) {
        final place = placemarks.first;

        return "${place.name}, ${place.street}, ${place.locality}, "
            "${place.administrativeArea}, ${place.postalCode}, ${place.country}";
      }
      return "No address found";
    } catch (e) {
      return "Error: $e";
    }
  }

  Future<void> getBloggerPost({
    bool loadMore = false,
    double? lat,
    double? long,
  }) async {
    if (loadMore && (!state.hasMore || state.isLoadingMore || state.getPostApiStatus == ApiStatus.loading)) return;
    final requestGeneration = ++_feedRequestGeneration;
    emit(
      state.copyWith(
        getPostApiStatus: loadMore ? state.getPostApiStatus : ApiStatus.loading,
        isLoadingMore: loadMore,
      ),
    );
    try {
      final response = await homeRespository.getBlogsPost(
        tabIndex: postType(),
        postType: state.categoryIndex == 0 ? null : state.categoryIndex,
        offset: loadMore ? state.currentPage + 1 : 0,
      );
      if (isClosed || requestGeneration != _feedRequestGeneration) return;
      final List<dynamic> jsonList = response;
      if (jsonList.isNotEmpty) {
        final List<OrganizationPostModel> posts =
            jsonList
                .map(
                  (item) => OrganizationPostModel.fromJson(
                    item as Map<String, dynamic>,
                  ),
                )
                .toList();

        final List<CommonPostWidgetDetails> newPosts =
            posts.map((item) {
              return CommonPostWidgetDetails(
                fullName: item.bloggerName,
                dateTimeAgo: item.datetime?.toLocal().timeAgo() ?? '',
                postId: item.postId,
                caption: item.caption,
                isUserUpVoted: item.blogIsVoted,
                upVoteCount: item.totalUpvotes,
                midea: item.mediaFiles,
                profile: item.profilePic,
                isBloggerPost: true,
                rating: item.ratings,
                lat: item.latitude,
                long: item.longitude,
                userId: item.bloggerId,
                userName: item.bloggerHandel,
                postType: item.postType,
                userType: 'blogger',
                isUserSaved: item.userSavedPost,
                placeName: item.placeName?.extractPlace(),
                commentCount: item.totalComments,
                blogIsVerified: item.blogIsVerified,
              );
            }).toList();
        emit(
          state.copyWith(
            getPostApiStatus: ApiStatus.success,
            userPostModel:
                loadMore
                    ? [...state.userPostModel ?? [], ..._applyConfirmedFollows(newPosts)] // append
                    : _applyConfirmedFollows(newPosts), // fresh load
            currentPage: loadMore ? state.currentPage + 1 : 0,
            hasMore: newPosts.length >= 5,
            isLoadingMore: false,
            suggestionPostsModel: [],
          ),
        );
      } else if (response is Map<String, dynamic> &&
          response["suggestion_posts"] != null) {
        final locationData = SuggestionPostsModel.fromJson(response);
        emit(
          state.copyWith(
            suggestionPostsModel: locationData.suggestionPosts,
            getPostApiStatus: ApiStatus.success,
          ),
        );
      } else if (response is List<dynamic> && response.isEmpty) {
        emit(
          state.copyWith(
            getPostApiStatus: ApiStatus.success,
            userPostModel: loadMore ? state.userPostModel : [],
            hasMore: false,
            isLoadingMore: false,
          ),
        );
        return;
      } else {
        emit(
          state.copyWith(
            suggestionPostsModel: [],
            getPostApiStatus: ApiStatus.success,
            userPostModel: [],
            hasMore: false,
            isLoadingMore: false,
          ),
        );
      }
    } catch (e) {
      if (isClosed || requestGeneration != _feedRequestGeneration) return;
      log(e.getErrorMessage ?? '');
      emit(
        state.copyWith(
          getPostApiStatus: ApiStatus.failed,
          isLoadingMore: false,
        ),
      );
    }
  }

  int _commentsRequestId = 0;
  String? _commentPostId;
  bool _commentOrgPost = false;
  bool _commentOrgViewer = false;

  List<CommentModel> _mergeCommentPage(List<CommentModel> old, List<CommentModel> incoming) {
    final ids = old.map((c) => c.commentId).toSet();
    return [...old, ...incoming.where((c) => c.commentId != null && ids.add(c.commentId))];
  }

  Future<void> _loadCommentsV2(String postId, {required bool organizationPost,
      bool organizationViewer = false, bool loadMore = false}) async {
    if (isClosed || postId.isEmpty) return;
    if (loadMore && (_commentPostId != postId || !state.hasMoreComments ||
        state.isLoadingMoreComments || state.getCommentsApiStatus == ApiStatus.loading)) return;
    if (!loadMore) {
      ++_commentsRequestId;
      _commentPostId = postId;
      _commentOrgPost = organizationPost;
      _commentOrgViewer = organizationViewer;
      emit(state.copyWith(getCommentsApiStatus: ApiStatus.loading, postComment: [], commentsNextCursor: '', hasMoreComments: false, isLoadingMoreComments: false, replyNextCursors: const {}, replyHasMore: const {}, loadingReplyIds: const {},));
    } else {
      emit(state.copyWith(isLoadingMoreComments: true));
    }
    final generation = _commentsRequestId;
    final cursor = loadMore ? state.commentsNextCursor : '';
    try {
      final response = await homeRespository.getCommentsV2(postId: postId,
        organizationPost: organizationPost, organizationViewer: organizationViewer,
        cursor: cursor).timeout(const Duration(seconds: 20));
      if (isClosed || generation != _commentsRequestId) return;
      final page = response['pagination'] as Map;
      final next = page['next_cursor']?.toString() ?? '';
      final more = page['has_more'] == true;
      if (more && (next.isEmpty || next == cursor)) throw const FormatException('Comment cursor did not advance');
      final rows = parseComments(response['data'] as List<dynamic>);
      emit(state.copyWith(postComment: _mergeCommentPage(loadMore ? state.postComment : [], rows),
        commentsNextCursor: next, hasMoreComments: more, isLoadingMoreComments: false,
        getCommentsApiStatus: ApiStatus.success));
    } catch (e) {
      if (isClosed || generation != _commentsRequestId) return;
      debugPrint('[COMMENTS] page failed: ${e.runtimeType}');
      emit(state.copyWith(isLoadingMoreComments: false,
        getCommentsApiStatus: loadMore ? ApiStatus.success : ApiStatus.failed));
    }
  }

  Future<void> loadMoreComments() async {
    final id = _commentPostId;
    if (id == null) return;
    await _loadCommentsV2(id, organizationPost: _commentOrgPost,
      organizationViewer: _commentOrgViewer, loadMore: true);
  }

  Future<void> loadCommentReplies(String commentId) async {
    final postId = _commentPostId;
    if (isClosed || postId == null || commentId.isEmpty ||
        state.loadingReplyIds.contains(commentId) || state.replyHasMore[commentId] == false ||
        !state.postComment.any((c) => c.commentId == commentId)) return;
    final generation = _commentsRequestId;
    final cursor = state.replyNextCursors[commentId] ?? '';
    emit(state.copyWith(loadingReplyIds: {...state.loadingReplyIds, commentId}));
    try {
      final response = await homeRespository.getCommentRepliesV2(postId: postId,
        commentId: commentId, organizationPost: _commentOrgPost,
        organizationViewer: _commentOrgViewer, cursor: cursor).timeout(const Duration(seconds: 20));
      if (isClosed || generation != _commentsRequestId) return;
      final page = response['pagination'] as Map;
      final next = page['next_cursor']?.toString() ?? '';
      final more = page['has_more'] == true;
      if (more && (next.isEmpty || next == cursor)) throw const FormatException('Reply cursor did not advance');
      final data = Map<String, dynamic>.from(response['data'] as Map);
      final parent = CommentModel.fromJson(data);
      final rows = state.postComment.map((c) => c.commentId == commentId
        ? c.copyWith(replies: _mergeCommentPage(c.replies ?? [], parent.replies ?? []),
          replyCount: parent.replyCount) : c).toList();
      emit(state.copyWith(postComment: rows,
        replyNextCursors: {...state.replyNextCursors, commentId: next},
        replyHasMore: {...state.replyHasMore, commentId: more}));
    } catch (e) {
      if (!isClosed && generation == _commentsRequestId) debugPrint('[COMMENTS] replies failed: ${e.runtimeType}');
    } finally {
      if (!isClosed && generation == _commentsRequestId) {
        emit(state.copyWith(loadingReplyIds: {...state.loadingReplyIds}..remove(commentId)));
      }
    }
  }


  void resetTheComment() {
    _commentPostId = null;
    _commentsRequestId++;
    state.commentController.clear();
    emit(
      state.copyWith(
        postComment: [],
        commentsNextCursor: '', hasMoreComments: false, isLoadingMoreComments: false, replyNextCursors: const {}, replyHasMore: const {}, loadingReplyIds: const {},
        getCommentsApiStatus: ApiStatus.loading,
        showSendButton: false,
        postCommentApiStatus: ApiStatus.int,
        // Reply mode used to survive leaving the screen: commentId stayed set,
        // so opening a DIFFERENT post's comments still had you replying to a
        // comment on the previous post, and the new comment was posted as a
        // child of it.
        commentId: '',
        commentHint: 'Add a comment...',
      ),
    );
  }

  void getOrgPostComment(String postId) async {
    await _loadCommentsV2(postId, organizationPost: true, organizationViewer: true);
  }

  void getBloggerPostComment(String postId) async {
    _commentPostId = null;
    final requestId = ++_commentsRequestId;
    emit(state.copyWith(getCommentsApiStatus: ApiStatus.loading, commentsNextCursor: '', hasMoreComments: false, isLoadingMoreComments: false, replyNextCursors: const {}, replyHasMore: const {}, loadingReplyIds: const {},));
    try {
      final response = await homeRespository.getBlogsPostComment(
        postId: postId,
      ).timeout(const Duration(seconds: 20));
      final List<CommentModel> comments = parseComments(response);
      if (isClosed || requestId != _commentsRequestId) return;
      emit(
        state.copyWith(
          postComment: comments,
          getCommentsApiStatus: ApiStatus.success,
        ),
      );
    } catch (e) {
      if (isClosed || requestId != _commentsRequestId) return;
      emit(state.copyWith(getCommentsApiStatus: ApiStatus.failed));
      log(e.getErrorMessage ?? '');
    }
  }

  /// [isPostById] marks a send from the post-detail screen, where the count to
  /// bump lives on `state.postById` rather than in the feed list — matching
  /// postComment. Defaults to false, so feed callers are unaffected.
  void postOrgsComment({required String postId, bool isPostById = false}) async {
    final commentProfile = commentProfileCubit;
    // Take the text out of the controller before anything awaits.
    //
    // The in-flight guard alone was not enough: the moment the request
    // returned, the status flipped to success while the send button was still
    // painted (BlocBuilder rebuilds a frame later) and the controller was
    // still holding the text, because it is only cleared when the reload
    // lands. A tap queued in that window passed the guard and posted the same
    // text again. With the text removed up front there is nothing left for a
    // duplicate tap to send, and the empty check below turns it into a no-op.
    final commentText = state.commentController.text.trim();
    if (commentText.isEmpty) return;
    if (state.postCommentApiStatus == ApiStatus.loading) return;
    state.commentController.clear();
    emit(
      state.copyWith(
        postCommentApiStatus: ApiStatus.loading,
        showSendButton: false,
      ),
    );
    try {
      await homeRespository.postOrgsComment(
        postId: postId,
        commentText: commentText,
        isVisible: state.isVisible,
        parentComment: state.commentId.isEmpty ? null : state.commentId,
      );
      // showSendButton was left set here, unlike postComment, so the send icon
      // stayed on screen after a successful post.
      emit(
        state.copyWith(
          commentId: '',
          commentHint: 'Add a comment...',
          showSendButton: false,
        ),
      );
      AppSnackBar.show(text: "Comment added successfully");
      getOrgPostComment(postId);
      _syncConfirmedCommentCount(postId, 1, commentProfile);
      emit(state.copyWith(postCommentApiStatus: ApiStatus.success));
    } catch (e) {
      // Put the text back: it was cleared up front to close the duplicate-tap
      // window, and a failed send must not lose what the user typed.
      state.commentController.text = commentText;
      if (e.getErrorMessage?.contains('Adult') == true) {
        AdultContentPop.show(
          context: navigatorKey.currentContext!,
          isCaption: false,
          isComment: true,
        );
        emit(state.copyWith(showSendButton: false));
      } else {
        emit(state.copyWith(showSendButton: true));
      }
      log(e.getErrorMessage ?? '');
      emit(state.copyWith(postCommentApiStatus: ApiStatus.failed));
    }
  }

  void upVotedOrgsPost(String postId, bool isLiked, {bool? isUserById}) async {
    if (isUserById ?? false) {
      final updatedPost = state.postById?.copyWith(
        isUserUpVoted: isLiked,
        upVoteCount:
            isLiked
                ? (state.postById?.upVoteCount ?? 0) + 1
                : (state.postById?.upVoteCount ?? 0) - 1,
      );
      emit(state.copyWith(postById: updatedPost));
    }
    try {
      await homeRespository.upVotedOrgsPost(postId, isLiked);
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void upVotedBlogsPost(String postId, bool isLiked, {bool? isUserById}) async {
    if (isUserById ?? false) {
      final updatedPost = state.postById?.copyWith(
        isUserUpVoted: isLiked,
        upVoteCount:
            isLiked
                ? (state.postById?.upVoteCount ?? 0) + 1
                : (state.postById?.upVoteCount ?? 0) - 1,
      );
      emit(state.copyWith(postById: updatedPost));
    }
    try {
      await homeRespository.upVotedBloggerPost(postId, isLiked);
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void upVotedUserOrgsPost(String postId, bool isLiked) async {
    try {
      await homeRespository.upVotedUserOrgsPost(postId, isLiked);
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void upVotedUserBlogsPost(String postId, bool isLiked) async {
    try {
      await homeRespository.upVotedUserBloggerPost(postId, isLiked);
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  bool _manualFeedRefresh = false;
  int _manualRefreshTicket = 0;

  /// A confirmed edit must reload the active query, even during pagination.
  Future<void> refreshAfterPostEdit() => refreshCurrentFeed(afterEdit: true);

  /// Refresh the active category without resetting the selected filters.
  Future<void> refreshCurrentFeed({bool afterEdit = false}) async {
    if (isClosed || state.userType == null || _switchingTravelMode) return;
    if (!afterEdit && (_manualFeedRefresh || _paginationDispatchPending ||
        state.isLoadingMore || state.getPostApiStatus == ApiStatus.loading)) return;
    final ticket = ++_manualRefreshTicket;
    _manualFeedRefresh = true;
    try {
      debugPrint('[FEED] ${afterEdit ? "post-edit refresh" : "manual pull-to-refresh"} '
          'category=${state.categoryIndex} travel=${state.isTraveledMode} '
          'distance=${state.distanceRange} rangeApplied=$_v2RangeApplied '
          'within10km=$_v2Within10km offer=${state.selectedDateRange} '
          'foodPlace=${state.foodPlaceTypeIndex} property=${getPropertyStatus()}');
      if (state.userType == UserType.user) {
        final secondary = state.secondaryUserType;
        if (secondary == UserType.user ||
            (secondary == UserType.organization && _v2Category() != null)) {
          if (state.isTraveledMode) {
            await _getTravelV2(loadMore: false, preserveCurrent: true);
          } else {
            await _getHomeStage1(loadMore: false, preserveCurrent: true);
          }
        } else if (secondary == UserType.organization) {
          if (state.isTraveledMode) {
            await getTravelModeOrganizationPost();
          } else {
            await getUserOrganizationPost();
          }
        } else if (secondary == UserType.blogger) {
          if (state.isTraveledMode) {
            await getTravelModeBloggerPost();
          } else {
            await getUserBloggerPost();
          }
        }
      } else if (state.userType == UserType.organization) {
        await getOrgaizationPost();
      } else if (state.userType == UserType.blogger) {
        await getBloggerPost();
      }
    } finally {
      if (ticket == _manualRefreshTicket) _manualFeedRefresh = false;
    }
  }

  void roleBasedAccess({
    bool lodeMore = false,
    required bool isUserProfileNeedToCall,
  }) async {
    if (_switchingTravelMode) return;
    if (lodeMore && (_manualFeedRefresh || _paginationDispatchPending || state.isLoadingMore || !state.hasMore || state.getPostApiStatus == ApiStatus.loading)) return;
    final dispatchGeneration = lodeMore ? _feedRequestGeneration : ++_feedRequestGeneration;
    if (lodeMore) _paginationDispatchPending = true;

    // Claim the loading state BEFORE the first await, not after.
    //
    // Every tab in the bottom navigation renders the same userPostModel out of
    // an IndexedStack, so switching tab swaps which page is visible while the
    // previous tab's posts are still in state. The SecureStorage read below
    // yields to the event loop, so a frame used to be painted in that gap —
    // new page visible, old posts still listed, status still `success` from
    // the previous load — which is the flash of the previous tab's posts.
    // Emitting first makes that gap unrenderable: the first frame after a
    // switch already says loading, so the shimmer shows instead.
    //
    // Guarded on !lodeMore because the feed paginates through this same method
    // (home_screen's scroll listener). Clearing unconditionally would wipe the
    // feed every time the user reached the bottom.
    if (!lodeMore) {
      emit(
        state.copyWith(
          getPostApiStatus: ApiStatus.loading,
          userPostModel: [],
          currentPage: 0,
          nextCursor: '',
        ),
      );
    }
    bool travelMode;
    LatLng? restoredPin;
    try {
      final storage = SecureStorage.instance;
      travelMode = await storage.readBool(AppStrings.travelMode);
      if (travelMode && state.userType == UserType.user) {
        restoredPin = state.travelModeLatLong;
        if (!_validTravelPin(restoredPin)) {
          final lat = double.tryParse(await storage.read(AppStrings.lat) ?? '');
          final lng = double.tryParse(await storage.read(AppStrings.long) ?? '');
          if (lat != null && lng != null && lat.isFinite && lng.isFinite &&
              lat.abs() <= 90 && lng.abs() <= 180) {
            restoredPin = LatLng(lat, lng);
          }
        }
        if (isClosed || dispatchGeneration != _feedRequestGeneration || _switchingTravelMode) return;
        if (!_validTravelPin(restoredPin)) {
          debugPrint('[TRAVEL] saved destination unavailable; returning to Normal Mode');
          travelMode = false;
          // Recover the current screen without persisting a racing change.
        }
      } else {
        travelMode = false;
      }
    } catch (e) {
      if (!isClosed && dispatchGeneration == _feedRequestGeneration && !lodeMore) {
        emit(state.copyWith(getPostApiStatus: ApiStatus.failed, isLoadingMore: false));
      }
      return;
    } finally {
      if (lodeMore) _paginationDispatchPending = false;
    }
    if (isClosed || dispatchGeneration != _feedRequestGeneration || _switchingTravelMode) return;
    // Deliberately does NOT reset distanceRange. It used to pass
    // `distanceRange: 15` here, which threw away the user's chosen radius on
    // every call — and this runs on feed pagination, after creating a post,
    // after editing a profile, and ~20 other places. Worse than a slider
    // snapping back: the reset landed before the fetches below, so the next
    // page was actually requested at 15 km while the user had asked for 20,
    // quietly dropping posts between the two. The initial 15 comes from
    // HomeState.init(); mode switching also preserves the selected radius.
    emit(state.copyWith(
      isTraveledMode: travelMode,
      travelModeLatLong: restoredPin,
      clearTravelModeLatLong: !travelMode,
      turnedOnTravelMode: travelMode ? state.turnedOnTravelMode : false,
    ));
    if (state.userType == UserType.user) {
      emit(state.copyWith(userType: UserType.user));

      if (state.secondaryUserType == UserType.user) {
        if (travelMode == true) {
          getTravelModeUserPost(loadMore: lodeMore);
        } else {
          getUserPost(loadMore: lodeMore);
        }
      }

      if (state.secondaryUserType == UserType.organization) {
        if (travelMode == true) {
          getTravelModeOrganizationPost(loadMore: lodeMore);
        } else {
          getUserOrganizationPost(loadMore: lodeMore);
        }
      }
      if (state.secondaryUserType == UserType.blogger) {
        if (travelMode == true) {
          getTravelModeBloggerPost(loadMore: lodeMore);
        } else {
          getUserBloggerPost(loadMore: lodeMore);
        }
      }
    } else if (state.userType == UserType.organization) {
      emit(state.copyWith(userType: UserType.organization));

      getOrgaizationPost(loadMore: lodeMore);
      fetchLoggedInEntityTotalPosts();
    } else if (state.userType == UserType.blogger) {
      emit(state.copyWith(userType: UserType.blogger));

      getBloggerPost(loadMore: lodeMore);
      fetchLoggedInEntityTotalPosts();
    } else {
      emit(state.copyWith(userType: UserType.user));
    }
    if (isUserProfileNeedToCall) {
      if ((state.userType == UserType.blogger && lodeMore == false ||
          state.secondaryUserType == UserType.blogger)) {
        getBloggerProfile();
      } else if (state.userType == UserType.organization && lodeMore == false) {
        getOrganizationProfile();
      } else if ((state.userType == UserType.user &&
          lodeMore == false &&
          state.secondaryUserType == UserType.user)) {
        getUserProfile();
      }
    }
    if (state.isTraveledMode) {
      getTravelNotification();
    }
  }

  void getUserProfile() async {
    try {
      final response = await homeRespository.getUserProfile();
      final data = UserProfileModel.fromJson(response);
      emit(state.copyWith(userProfileModel: data));
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void getOrganizationProfile() async {
    try {
      final response = await homeRespository.getOrganizationProfile();
      final data = OrganizationProfileModel.fromJson(response);
      emit(state.copyWith(organizationProfileModel: data));
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void getBloggerProfile() async {
    try {
      final response = await homeRespository.getBloggerProfile();
      final data = BloggersProfileResponse.fromJson(response);
      emit(state.copyWith(bloggersProfileModel: data));
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void onSelectedDate(String? value) {
    emit(state.copyWith(selectedDateRange: value));
    if (state.isTraveledMode) {
      getTravelModeOrganizationPost();
    } else {
      getUserOrganizationPost();
    }
  }

  Future<void> getUserOrganizationPost({bool loadMore = false}) async {
    if (_normalV2Feed && state.secondaryUserType == UserType.organization && _v2Category() != null) {
      await _getHomeStage1(loadMore: loadMore);
      return;
    }
    if (loadMore && (!state.hasMore || state.isLoadingMore || state.getPostApiStatus == ApiStatus.loading)) return;
    final requestGeneration = ++_feedRequestGeneration;

    emit(
      state.copyWith(
        getPostApiStatus: loadMore ? state.getPostApiStatus : ApiStatus.loading,
        isLoadingMore: loadMore,
      ),
    );

    try {
      final response = await homeRespository.getUserOrganizationPost(
        tabIndex: postType(),
        filterType: postType(),
        distance: state.distanceRange,
        category: state.categoryIndex == 0 ? null : state.categoryIndex,
        cursor: loadMore ? state.nextCursor : null,
        userTime:
            state.selectedDateRange != null ||
                    state.selectedDateRange?.isNotEmpty == true
                ? state.selectedDateRange
                : '',
        propertyStatus: state.categoryIndex == 6 ? getPropertyStatus() : null,
      );
      if (isClosed || requestGeneration != _feedRequestGeneration) return;

      final page = normalizeFeedResponse(response);

      if (page.suggestions != null) {
        emit(
          state.copyWith(
            suggestionPostsModel: page.suggestions,
            userPostModel: [],
            isLoadingMore: false,
            hasMore: false,
            nextCursor: '',
            getPostApiStatus: ApiStatus.success,
          ),
        );
        return;
      }

      final List<UserOrganizationModel> posts =
          page.data
              .map(
                (item) => UserOrganizationModel.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList();

      final List<CommonPostWidgetDetails> newPosts =
          posts.map((item) {
            return CommonPostWidgetDetails(
              fullName: item.organizationName,
              dateTimeAgo: item.datetime?.timeAgo() ?? '',
              postId: item.postId,
              caption: item.caption,
              isUserUpVoted: item.isUserVoted,
              upVoteCount: item.totalUpvotes,
              midea: item.mediaFiles,
              profile: item.profilePic,
              userName: item.organizationHandle,
              isOrganizationPost: true,
              lat: item.latitude,
              long: item.longitude,
              isUserPost: true,
              userId: item.organizationId,
              userType: 'organization',
              postType: item.postType,
              isUserSaved: item.userSavedPost,
              commentCount: item.totalComments,
              googleDistance:
                  item.googleDistanceKm != null
                      ? item.googleDistanceKm?.toStringAsFixed(2)
                      : '0',
              propertyStatus: item.propertyStatus,
              orgIsVerified: item.orgIsVerified,
              offerFromTime: item.fromTime,
              offerToTime: item.toTime,
            );
          }).toList();

      emit(
        state.copyWith(
          getPostApiStatus: ApiStatus.success,
          userPostModel:
              loadMore
                  ? [...state.userPostModel ?? [], ..._applyConfirmedFollows(newPosts)] // append
                  : _applyConfirmedFollows(newPosts), // fresh load
          hasMore: page.hasMore,
          nextCursor: page.nextCursor,
          isLoadingMore: false,
          suggestionPostsModel: [],
        ),
      );
    } catch (e) {
      debugPrint("[FEED] getUserOrganizationPost failed: ${e.runtimeType}${e is FormatException ? ": ${e.message}" : ""}");
      if (isClosed || requestGeneration != _feedRequestGeneration) return;
      log(e.getErrorMessage ?? '');
      emit(
        state.copyWith(
          getPostApiStatus: ApiStatus.failed,
          isLoadingMore: false,
        ),
      );
    }
  }

  void onChangeSecondaryUserType({
    required UserType userType,
    required bool isUserProfileNeedToCall,
    bool fetchFeed = true,
  }) {
    emit(
      state.copyWith(
        secondaryUserType: userType,
        tabIndex: 1,
        categoryIndex: 0,
        backUserType: userType,
      ),
    );
    if (fetchFeed) roleBasedAccess(isUserProfileNeedToCall: isUserProfileNeedToCall);
  }

  Future<void> getUserBloggerPost({bool loadMore = false}) async {
    if (loadMore && (!state.hasMore || state.isLoadingMore || state.getPostApiStatus == ApiStatus.loading)) return;
    final requestGeneration = ++_feedRequestGeneration;

    emit(
      state.copyWith(
        getPostApiStatus: loadMore ? state.getPostApiStatus : ApiStatus.loading,
        isLoadingMore: loadMore,
      ),
    );
    try {
      final response = await homeRespository.getUserBloggerPost(
        tabIndex: state.tabIndex,
        filterType: postType(),
        isFollowed: state.onlyFollowedBlogger,
        distance: state.distanceRange,
        category: state.categoryIndex == 0 ? null : state.categoryIndex,
        cursor: loadMore ? state.nextCursor : null,
      );
      if (isClosed || requestGeneration != _feedRequestGeneration) return;

      final page = normalizeFeedResponse(response);

      if (page.suggestions != null) {
        emit(
          state.copyWith(
            suggestionPostsModel: page.suggestions,
            userPostModel: [],
            isLoadingMore: false,
            hasMore: false,
            nextCursor: '',
            getPostApiStatus: ApiStatus.success,
          ),
        );
        return;
      }

      final List<UserBloggerModel> posts =
          page.data
              .map(
                (item) =>
                    UserBloggerModel.fromJson(item as Map<String, dynamic>),
              )
              .toList();

      final List<CommonPostWidgetDetails> newPosts =
          posts.map((item) {
            return CommonPostWidgetDetails(
              fullName: item.bloggerName,
              dateTimeAgo: item.datetime?.timeAgo() ?? '',
              postId: item.postId,
              caption: item.caption,
              isUserUpVoted: item.isUserVoted,
              upVoteCount: item.totalUpvotes,
              midea: item.mediaFiles,
              profile: item.profilePic,
              isBloggerPost: true,
              lat: item.latitude,
              long: item.longitude,
              isUserPost: true,
              rating: item.ratings,
              userId: item.bloggerId,
              userType: 'blogger',
              isFollowed: item.userIsFollow,
              isUserSaved: item.userSavedPost,
              postType: item.postType,
              userName: item.bloggerHandle,
              placeName: item.placeName?.extractPlace(),
              commentCount: item.totalComments,
              googleDistance:
                  item.googleDistanceKm != null
                      ? item.googleDistanceKm?.toStringAsFixed(2)
                      : '0',
              blogIsVerified: item.blogIsVerified,
            );
          }).toList();

      emit(
        state.copyWith(
          getPostApiStatus: ApiStatus.success,
          suggestionPostsModel: [],
          userPostModel:
              loadMore
                  ? [...state.userPostModel ?? [], ..._applyConfirmedFollows(newPosts)] // append
                  : _applyConfirmedFollows(newPosts), // fresh load
          hasMore: page.hasMore,
          nextCursor: page.nextCursor,
          isLoadingMore: false,
        ),
      );
    } catch (e) {
      if (isClosed || requestGeneration != _feedRequestGeneration) return;
      log(e.getErrorMessage ?? '');
      emit(
        state.copyWith(
          getPostApiStatus: ApiStatus.failed,
          isLoadingMore: false,
        ),
      );
    }
  }

  /// Apply category filters in one state update and one feed request.
  void applyCategoryFilters({
    required int distance,
    required String date,
    required int propertyStatus,
    int foodPlaceTypeIndex = 0,
    bool rangeApplied = true,
  }) {
    _v2RangeApplied = rangeApplied;
    emit(state.copyWith(
      distanceRange: distance,
      selectedDateRange: date,
      propertyStatusIndex: propertyStatus,
      foodPlaceTypeIndex: rangeApplied ? foodPlaceTypeIndex : 0,
      userPostModel: [],
      currentPage: 0,
      nextCursor: '',
      hasMore: true,
    ));
    if (state.secondaryUserType == UserType.organization) {
      if (state.isTraveledMode) {
        getTravelModeOrganizationPost();
      } else {
        getUserOrganizationPost();
      }
    } else if (state.secondaryUserType == UserType.blogger) {
      if (state.isTraveledMode) {
        getTravelModeBloggerPost();
      } else {
        getUserBloggerPost();
      }
    }
  }

  void onDistanceRangeChanged(int value) {
    emit(state.copyWith(distanceRange: value));
    appDeBouncer(() {
      if (state.secondaryUserType == UserType.organization) {
        if (state.isTraveledMode) {
          getTravelModeOrganizationPost();
        } else {
          getUserOrganizationPost();
        }
      } else if (state.secondaryUserType == UserType.blogger) {
        if (state.isTraveledMode) {
          getTravelModeBloggerPost();
        } else {
          getUserBloggerPost();
        }
      }
    });
  }

  void onFollowedBloggerChanged(bool value) {
    emit(state.copyWith(onlyFollowedBlogger: value));
    if (state.secondaryUserType == UserType.blogger) {
      getUserBloggerPost();
    }
  }

  void onMostVloggedSpotChanged(bool value) {
    emit(state.copyWith(mostVloggedSpot: value));
  }

  void onLiked(int index, String postid, bool isLiked) {
    List<CommonPostWidgetDetails> posts = List.of(state.userPostModel ?? []);

    if (index != -1) {
      final updatedPost = state.userPostModel?[index].copyWith(
        upVoteCount:
            isLiked
                ? posts[index].upVoteCount! + 1
                : posts[index].upVoteCount! - 1,
        isUserUpVoted: isLiked,
      );

      posts[index] = updatedPost!;

      emit(state.copyWith(userPostModel: posts));
    }
  }

  bool _switchingTravelMode = false;

  bool _validTravelPin(LatLng? pin) => pin != null &&
      pin.latitude.isFinite && pin.longitude.isFinite &&
      pin.latitude.abs() <= 90 && pin.longitude.abs() <= 180 &&
      !(pin.latitude == 0 && pin.longitude == 0);

  Future<void> onTraveledModeOn({LatLng? destination}) async {
    if (_switchingTravelMode || isClosed || state.userType != UserType.user) return;
    final enabling = !state.isTraveledMode;
    if (enabling && !_validTravelPin(destination)) return;
    _switchingTravelMode = true;
    try {
      // Persist the coordinates BEFORE the active flag, then publish the new
      // state. No feed request may see active Travel Mode without a pin.
      final storage = SecureStorage.instance;
      if (enabling) {
        final pin = destination!;
        await storage.write(AppStrings.lat, pin.latitude.toString());
        await storage.write(AppStrings.long, pin.longitude.toString());
        await storage.saveBool(AppStrings.travelMode, true);
      } else {
        await storage.saveBool(AppStrings.travelMode, false);
        await storage.delete(AppStrings.lat);
        await storage.delete(AppStrings.long);
      }
      if (isClosed) return;
      ++_feedRequestGeneration;
      _travelSession = null;
      _travelStage1Done = false;
      _travelSeen = 0;
      _stage1Session = null;
      _stage1Done = false;
      _stage2Seen = 0;
      // Category and filter selections are shared across both modes.
      // Reset pagination only; never reset the selected feed role or filters.
      emit(state.copyWith(
        isTraveledMode: enabling,
        turnedOnTravelMode: enabling,
        travelModeLatLong: destination,
        clearTravelModeLatLong: !enabling,
        currentPage: 0,
        travelNotification: [],
        userPostModel: [],
        suggestionPostsModel: [],
        getPostApiStatus: ApiStatus.loading,
        nextCursor: '',
        hasMore: true,
        isLoadingMore: false,
      ));
      debugPrint('[TRAVEL] mode=${enabling ? "active, destination confirmed" : "normal"} '
          'category=${state.categoryIndex} type=${_v2Category()} '
          'role=${state.secondaryUserType} rangeApplied=$_v2RangeApplied '
          'within10km=$_v2Within10km distance=${state.distanceRange} '
          'date=${state.selectedDateRange} propertyStatus=${state.propertyStatusIndex}');
    } finally {
      _switchingTravelMode = false;
    }
    if (!isClosed) roleBasedAccess(isUserProfileNeedToCall: false);
  }

  Future<void> getTravelModeBloggerPost({
    double? lat,
    double? long,
    bool loadMore = false,
  }) async {
    if (loadMore && (!state.hasMore || state.isLoadingMore || state.getPostApiStatus == ApiStatus.loading)) return;
    final requestGeneration = ++_feedRequestGeneration;

    emit(
      state.copyWith(
        getPostApiStatus: loadMore ? state.getPostApiStatus : ApiStatus.loading,
        isLoadingMore: loadMore,
      ),
    );
    try {
      final lat = await SecureStorage.instance.read(AppStrings.lat);
      final long = await SecureStorage.instance.read(AppStrings.long);
      // Position position = await Geolocator.getCurrentPosition();
      final response = await homeRespository.getTravelModeBloggerPost(
        tabIndex: state.tabIndex,
        filterType: postType(),
        distance: state.distanceRange,
        category: state.categoryIndex == 0 ? null : state.categoryIndex,

        latitude:
            lat != null && lat != '0.0'
                ? double.tryParse(lat)
                : state.travelModeLatLong?.latitude,
        longitude:
            long != null && lat != '0.0'
                ? double.tryParse(long)
                : state.travelModeLatLong?.longitude,
        isFollowed: state.onlyFollowedBlogger,
        cursor: loadMore ? state.nextCursor : null,
      );
      if (isClosed || requestGeneration != _feedRequestGeneration) return;

      final page = normalizeFeedResponse(response);

      if (page.suggestions != null) {
        emit(
          state.copyWith(
            suggestionPostsModel: page.suggestions,
            userPostModel: [],
            isLoadingMore: false,
            hasMore: false,
            nextCursor: '',
            getPostApiStatus: ApiStatus.success,
            turnedOnTravelMode: false,
          ),
        );
        return;
      }

      final List<TravelModeModel> posts =
          page.data
              .map(
                (item) =>
                    TravelModeModel.fromJson(item as Map<String, dynamic>),
              )
              .toList();

      final List<CommonPostWidgetDetails> newPosts =
          posts.map((item) {
            return CommonPostWidgetDetails(
              userName: item.bloggerHandle,
              fullName: item.bloggerName,
              dateTimeAgo: item.datetime?.timeAgo() ?? '',
              postId: item.postId,
              caption: item.caption,
              isUserUpVoted: item.isUserVoted,
              upVoteCount: item.totalUpvotes,
              midea: item.mediaFiles,
              profile: item.profilePic,
              isBloggerPost: true,
              lat: item.latitude,
              long: item.longitude,
              isUserPost: true,
              userId: item.bloggerId,
              placeName: item.placeName,
              rating: item.ratings,
              userType: 'blogger',
              postType: item.postType,
              isUserSaved: item.userSavedPost,
              isFollowed: item.userIsFollow,
              commentCount: item.totalComments,
              googleDistance:
                  item.googleDistanceKm != null
                      ? item.googleDistanceKm?.toStringAsFixed(2)
                      : '0',
              blogIsVerified: item.blogIsVerified,
            );
          }).toList();

      emit(
        state.copyWith(
          getPostApiStatus: ApiStatus.success,
          userPostModel:
              loadMore
                  ? [...state.userPostModel ?? [], ..._applyConfirmedFollows(newPosts)] // append
                  : _applyConfirmedFollows(newPosts), // fresh load
          hasMore: page.hasMore,
          nextCursor: page.nextCursor,
          isLoadingMore: false,
          suggestionPostsModel: [],
          turnedOnTravelMode: false,
        ),
      );
    } catch (e) {
      if (isClosed || requestGeneration != _feedRequestGeneration) return;
      log(e.getErrorMessage ?? '');
      emit(
        state.copyWith(
          getPostApiStatus: ApiStatus.failed,
          isLoadingMore: false,
        ),
      );
    }
  }

  Future<void> getTravelModeUserPost({bool loadMore = false}) async {
    if (state.userType == UserType.user && state.isTraveledMode &&
        state.secondaryUserType == UserType.user) {
      await _getTravelV2(loadMore: loadMore);
      return;
    }
    if (loadMore && (!state.hasMore || state.isLoadingMore || state.getPostApiStatus == ApiStatus.loading)) return;
    final requestGeneration = ++_feedRequestGeneration;

    emit(
      state.copyWith(
        getPostApiStatus: loadMore ? state.getPostApiStatus : ApiStatus.loading,
        isLoadingMore: loadMore,
      ),
    );

    try {
      // Position position = await Geolocator.getCurrentPosition();
      final lat = await SecureStorage.instance.read(AppStrings.lat);
      final long = await SecureStorage.instance.read(AppStrings.long);
      final response = await homeRespository.getTravelModeUserPost(
        tabIndex: postType(),
        filterType: postType(),
        distance: state.distanceRange,
        category: state.categoryIndex == 0 ? null : state.categoryIndex,
        latitude:
            lat != null && lat != '0.0'
                ? double.tryParse(lat)
                : state.travelModeLatLong?.latitude,
        longitude:
            long != null && lat != '0.0'
                ? double.tryParse(long)
                : state.travelModeLatLong?.longitude,
        cursor: loadMore ? state.nextCursor : null,
      );
      if (isClosed || requestGeneration != _feedRequestGeneration) return;

      final page = normalizeFeedResponse(response);

      if (page.suggestions != null) {
        emit(
          state.copyWith(
            suggestionPostsModel: page.suggestions,
            userPostModel: [],
            isLoadingMore: false,
            hasMore: false,
            nextCursor: '',
            getPostApiStatus: ApiStatus.success,
            turnedOnTravelMode: false,
          ),
        );
        return;
      }

      final List<UserPostModel> posts =
          page.data
              .map(
                (item) => UserPostModel.fromJson(item as Map<String, dynamic>),
              )
              .toList();

      final List<CommonPostWidgetDetails> newPosts =
          posts.map((item) {
            return CommonPostWidgetDetails(
              fullName: item.fullName,
              dateTimeAgo: item.datetime?.timeAgo() ?? '',
              lat: item.latitude,
              long: item.longitude,
              postId: item.postId,
              caption: item.caption,
              emotionalTag: item.emotionalTag,
              isUserUpVoted: item.isUserVoted,
              upVoteCount: item.totalUpvotes,
              midea: item.mediaFiles,
              isUserPost: true,
              userName: item.username,
              userId: item.userId,
              userType: 'user',
              emergencyType: item.emergencyType?.abs(),
              profile: item.profilePic,
              status: item.status,
              postType: item.postType,
              isUserSaved: item.userSavedPost,
              commentCount: item.totalComments,
              placeName: item.placeName?.extractPlace(),
            );
          }).toList();

      emit(
        state.copyWith(
          getPostApiStatus: ApiStatus.success,
          userPostModel:
              loadMore
                  ? [...state.userPostModel ?? [], ..._applyConfirmedFollows(newPosts)] // append
                  : _applyConfirmedFollows(newPosts), // fresh load
          hasMore: page.hasMore,
          nextCursor: page.nextCursor,
          isLoadingMore: false,
          suggestionPostsModel: [],
          turnedOnTravelMode: false,
        ),
      );
    } catch (e) {
      if (isClosed || requestGeneration != _feedRequestGeneration) return;
      log(e.getErrorMessage ?? '');
      emit(
        state.copyWith(
          getPostApiStatus: ApiStatus.failed,
          isLoadingMore: false,
          turnedOnTravelMode: false,
        ),
      );
    }
  }

  String getPropertyStatus() {
    switch (state.propertyStatusIndex) {
      case 0:
        return '';
      case 1:
        return 'available';
      case 2:
        return 'rented';
      case 3:
        return 'sold';
      default:
        return '';
    }
  }

  Future<void> getTravelModeOrganizationPost({
    String? selectedDate,
    bool loadMore = false,
  }) async {
    if (state.userType == UserType.user && state.isTraveledMode &&
        state.secondaryUserType == UserType.organization && _v2Category() != null) {
      await _getTravelV2(loadMore: loadMore);
      return;
    }
    if (loadMore && (!state.hasMore || state.isLoadingMore || state.getPostApiStatus == ApiStatus.loading)) return;
    final requestGeneration = ++_feedRequestGeneration;

    emit(
      state.copyWith(
        getPostApiStatus: loadMore ? state.getPostApiStatus : ApiStatus.loading,
        isLoadingMore: loadMore,
      ),
    );

    try {
      // Position position = await Geolocator.getCurrentPosition();
      final lat = await SecureStorage.instance.read(AppStrings.lat);
      final long = await SecureStorage.instance.read(AppStrings.long);
      final response = await homeRespository.getTravelModeOrganizationPost(
        tabIndex: postType(),
        filterType: postType(),
        distance: state.distanceRange,
        category: state.categoryIndex == 0 ? null : state.categoryIndex,
        latitude:
            lat != null && lat != '0.0'
                ? double.tryParse(lat)
                : state.travelModeLatLong?.latitude,
        longitude:
            long != null && lat != '0.0'
                ? double.tryParse(long)
                : state.travelModeLatLong?.longitude,
        userTime:
            state.selectedDateRange != null ||
                    state.selectedDateRange?.isNotEmpty == true
                ? state.selectedDateRange
                : '',
        cursor: loadMore ? state.nextCursor : null,
        propertyStatus: state.categoryIndex == 6 ? getPropertyStatus() : null,
      );
      if (isClosed || requestGeneration != _feedRequestGeneration) return;

      final page = normalizeFeedResponse(response);

      if (page.suggestions != null) {
        emit(
          state.copyWith(
            suggestionPostsModel: page.suggestions,
            userPostModel: [],
            isLoadingMore: false,
            hasMore: false,
            nextCursor: '',
            getPostApiStatus: ApiStatus.success,
          ),
        );
        return;
      }

      final List<TravelOrganizationModel> posts =
          page.data
              .map(
                (item) => TravelOrganizationModel.fromJson(
                  item as Map<String, dynamic>,
                ),
              )
              .toList();

      final List<CommonPostWidgetDetails> newPosts =
          posts.map((item) {
            return CommonPostWidgetDetails(
              fullName: item.organizationName,
              dateTimeAgo: item.datetime?.timeAgo() ?? '',
              postId: item.postId,
              caption: item.caption,
              isUserUpVoted: item.isUserVoted,
              userName: item.organizationHandle,
              upVoteCount: item.totalUpvotes,
              midea: item.mediaFiles,
              profile: item.profilePic,
              isOrganizationPost: true,
              lat: item.latitude,
              long: item.longitude,
              isUserPost: true,
              userId: item.organizationId,
              userType: 'organization',
              postType: item.postType,
              isUserSaved: item.userSavedPost,
              commentCount: item.totalComments,
              googleDistance:
                  item.googleDistanceKm != null
                      ? item.googleDistanceKm?.toStringAsFixed(2)
                      : '0',
              propertyStatus: item.propertyStatus,
              orgIsVerified: item.orgIsVerified,
            );
          }).toList();

      emit(
        state.copyWith(
          getPostApiStatus: ApiStatus.success,
          userPostModel:
              loadMore
                  ? [...state.userPostModel ?? [], ..._applyConfirmedFollows(newPosts)] // append
                  : _applyConfirmedFollows(newPosts), // fresh load
          hasMore: page.hasMore,
          nextCursor: page.nextCursor,
          isLoadingMore: false,
          suggestionPostsModel: [],
          turnedOnTravelMode: false,
        ),
      );
    } catch (e) {
      if (isClosed || requestGeneration != _feedRequestGeneration) return;
      log(e.getErrorMessage ?? '');
      emit(
        state.copyWith(
          getPostApiStatus: ApiStatus.failed,
          isLoadingMore: false,
          turnedOnTravelMode: false,
        ),
      );
    }
  }

  void onMostBloggedSpotChanged(bool value) {
    emit(state.copyWith(mostBloggedSpot: value));
  }

  void getNearByBloggerPopUp() async {
    emit(state.copyWith(nearByBloggerApiStatus: ApiStatus.loading));
    // Position position = await Geolocator.getCurrentPosition();
    final lat = await SecureStorage.instance.read(AppStrings.lat);
    final long = await SecureStorage.instance.read(AppStrings.long);
    try {
      final response = await homeRespository.getMostBloggedSpot(
        isFollowed: state.onlyFollowedBlogger,
        distance: state.distanceRange,
        category: state.categoryIndex == 0 ? null : state.categoryIndex,
        lat:
            state.isTraveledMode
                ? lat != null && lat != '0.0'
                    ? double.tryParse(lat)
                    : state.travelModeLatLong?.latitude
                : null,
        long:
            state.isTraveledMode
                ? long != null && lat != '0.0'
                    ? double.tryParse(long)
                    : state.travelModeLatLong?.longitude
                : null,
      );

      final List<dynamic> jsonList = response as List<dynamic>;

      final List<PlaceModel> posts =
          jsonList
              .map((item) => PlaceModel.fromJson(item as Map<String, dynamic>))
              .toList();
      final List<NearByBloggerPopUpModel> userPostmodel =
          posts.map((item) {
            return NearByBloggerPopUpModel(
              name: item.placeName?.extractPlace() ?? '',
              imagePath: item.mediaFiles ?? '',
              placeName: item.placeName ?? '',
              totalBlogger: item.totalBloggers ?? 0,
              review: item.weightedAverageRating ?? 0,
              lat: item.latitude ?? 0.0,
              lng: item.longitude ?? 0.0,
              googleDistance:
                  item.googleDistanceKm != null
                      ? item.googleDistanceKm?.toStringAsFixed(2) ?? '0'
                      : '0',
            );
          }).toList();
      emit(
        state.copyWith(
          nearByBloggerPopUpModel: userPostmodel,
          nearByBloggerApiStatus: ApiStatus.success,
        ),
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(state.copyWith(nearByBloggerApiStatus: ApiStatus.failed));
    }
  }

  void onlyFollowedBlogger(bool value) {
    emit(state.copyWith(onlyFollowedBlogger: value));
    if (state.isTraveledMode) {
      getTravelModeBloggerPost();
    } else {
      getUserBloggerPost();
    }
  }

  /// Explore search page size.
  static const int _searchLimit = 10;
  int _exploreGeneration = 0;
  Timer? _exploreDebounce;

  void cancelExploreSearch() {
    _exploreDebounce?.cancel();
    ++_exploreGeneration;
  }

  /// Runs the Explore search (works in both normal and travel mode). Call with
  /// [isLoadMore] true from the results list's scroll listener to append the
  /// next page. The backend paginates via offset/limit — previously only
  /// offset 0 was fetched, so matches beyond the first page were never shown.
  void onSearch({bool isLoadMore = false}) async {
    final query = state.searchController.text.trim();
    if (query.isEmpty || isClosed) return;
    if (!isLoadMore) _exploreDebounce?.cancel();
    final generation = isLoadMore ? _exploreGeneration : ++_exploreGeneration;

    if (isLoadMore) {
      // Nothing more, already loading, or the query changed underneath us.
      if (!state.searchHasMore ||
          state.searchLoadingMore ||
          state.exploreApiStatus == ApiStatus.loading ||
          state.searchQuery != query) {
        return;
      }
      emit(state.copyWith(searchLoadingMore: true));
    } else {
      emit(
        state.copyWith(
          exploreApiStatus: ApiStatus.loading,
          exploreResult: [],
          searchPage: 0,
          searchLoadingMore: false,
          searchHasMore: true,
          searchQuery: query,
        ),
      );
    }

    {
      try {
        final page = isLoadMore ? state.searchPage + 1 : 0;
        final lat = await SecureStorage.instance.read(AppStrings.lat);
        final long = await SecureStorage.instance.read(AppStrings.long);
        if (isClosed || generation != _exploreGeneration ||
            state.searchController.text.trim() != query) return;
        final response = await homeRespository.getExplore(
          name: query,
          offset: page * _searchLimit,
          limit: _searchLimit,
          lat:
              state.isTraveledMode
                  ? lat != null && lat != '0.0'
                      ? double.tryParse(lat)
                      : state.travelModeLatLong?.latitude
                  : null,
          long:
              state.isTraveledMode
                  ? long != null && lat != '0.0'
                      ? double.tryParse(long)
                      : state.travelModeLatLong?.longitude
                  : null,
        );

        // Stale-response guard: while this request was in flight the user may
        // have typed a different query (debounced live search fires
        // overlapping requests). If so, drop this result so it can't overwrite
        // or append onto the newer query's results. Clear the load-more spinner
        // flag on the way out so it can't get stuck (a fresh search governs the
        // rest of the state).
        if (isClosed || generation != _exploreGeneration ||
            state.searchController.text.trim() != query) return;
        // The search API may return an empty result in different shapes
        // (a bare `[]`, a `{ "data": [] }` wrapper, a message object, or null).
        // Normalize to a list so an empty/no-match response never crashes the
        // cast below and never leaves stale results on screen.
        final List<dynamic> jsonList =
            response is List
                ? response
                : (response is Map<String, dynamic> && response["data"] is List
                    ? response["data"] as List<dynamic>
                    : const <dynamic>[]);

        final List<ExplorePage> userPostmodel =
            jsonList
                .whereType<Map<String, dynamic>>()
                // Skip the backend "no results" sentinel, which comes back as a
                // one-element list: [{ "message": "No Names Found in Your Area" }].
                // Keep only items that actually carry an entity identity.
                .where(
                  (item) =>
                      item["entity_id"] != null ||
                      item["entity_username"] != null ||
                      item["entity_fullname"] != null,
                )
                .map((item) => ExploreUserModel.fromJson(item))
                .map(
                  (item) => ExplorePage(
                    fullName: item.entityFullname,
                    userName: item.entityUsername,
                    id: item.entityId,
                    userProfile: item.profilePic,
                    userType: item.entityType.capitalize,
                  ),
                )
                // Safety net: drop anything still lacking a displayable name so
                // we show the empty state instead of blank rows.
                .where(
                  (e) =>
                      (e.fullName?.trim().isNotEmpty ?? false) ||
                      (e.userName?.trim().isNotEmpty ?? false),
                )
                .toList();

        final existing = isLoadMore ? state.exploreResult : const <ExplorePage>[];

        // De-dupe by entity id (fall back to a name-based key when id is null)
        // so an overlapping page can't produce duplicate rows.
        final seen = <String>{};
        final combined = <ExplorePage>[];
        for (final e in [...existing, ...userPostmodel]) {
          final key =
              (e.id != null && e.id!.isNotEmpty)
                  ? e.id!
                  : '${e.userType}:${e.userName}:${e.fullName}';
          if (seen.add(key)) combined.add(e);
        }

        // Stop paging when a short page came back, or a load-more added no NEW
        // rows (guards an endpoint that ignores offset from looping forever).
        final grew = combined.length > existing.length;
        final hasMore =
            userPostmodel.length >= _searchLimit && (!isLoadMore || grew);

        emit(
          state.copyWith(
            exploreApiStatus: ApiStatus.success,
            exploreResult: combined,
            searchPage: page,
            searchHasMore: hasMore,
            searchLoadingMore: false,
          ),
        );
      } catch (e) {
        if (isClosed || generation != _exploreGeneration ||
            state.searchController.text.trim() != query) return;
        log(e.getErrorMessage ?? '');
        if (isLoadMore) {
          // Keep the already-loaded results; just stop the footer spinner.
          emit(state.copyWith(searchLoadingMore: false));
        } else {
          emit(
            state.copyWith(
              exploreApiStatus: ApiStatus.failed,
              // Clear results so the empty state shows rather than leaving the
              // previous search's rows visible after a failed/no-result search.
              exploreResult: [],
              searchLoadingMore: false,
            ),
          );
        }
      }
    }
  }

  void onSearchChanged() {
    if (isClosed) return;
    final query = state.searchController.text.trim();
    if (query.isEmpty) {
      clearExploreSearch();
      return;
    }
    cancelExploreSearch();
    final generation = _exploreGeneration;
    emit(state.copyWith(
      exploreResult: [],
      exploreApiStatus: ApiStatus.loading,
      searchQuery: query,
      searchPage: 0,
      searchLoadingMore: false,
      searchHasMore: false,
    ));
    _exploreDebounce = Timer(const Duration(milliseconds: 400), () {
      if (!isClosed && generation == _exploreGeneration &&
          state.searchController.text.trim() == query) onSearch();
    });
  }

  /// Resets the Explore search field and results so the screen opens fresh
  /// every time (the search text + results otherwise persist in the cubit
  /// across navigation).
  void clearExploreSearch() {
    cancelExploreSearch();
    if (isClosed) return;
    state.searchController.clear();
    emit(
      state.copyWith(
        exploreResult: [],
        exploreApiStatus: ApiStatus.int,
        searchPage: 0,
        searchHasMore: false,
        searchLoadingMore: false,
        searchQuery: '',
      ),
    );
  }

  final Set<String> _followPending = {};
  final Map<String, bool> _confirmedFollows = {};

  String _followKey(String type, String id) => '$type:$id';

  List<CommonPostWidgetDetails> _applyConfirmedFollows(
    List<CommonPostWidgetDetails> posts,
  ) => posts.map((post) {
    final value = _confirmedFollows[_followKey(post.userType, post.userId ?? '')];
    return value == null ? post : post.copyWith(isFollowed: value);
  }).toList();

  void syncConfirmedFollow(String id, String type, bool following) {
    if (isClosed) return;
    _confirmedFollows[_followKey(type, id)] = following;
    final detail = state.postById;
    emit(state.copyWith(
      userPostModel: _applyConfirmedFollows(state.userPostModel ?? []),
      postById: detail?.userId == id && detail?.userType == type
          ? detail?.copyWith(isFollowed: following) : detail,
    ));
  }

  Future<void> followUser({
    required String bloggerId,
    required bool isFollow,
    required int index,
    required bool fromPostByIdScreen,
  }) async {
    if (bloggerId.isEmpty || bloggerId == FirebaseAuth.instance.currentUser?.uid) return;
    final posts = state.userPostModel ?? [];
    final author = fromPostByIdScreen ? state.postById :
        (index >= 0 && index < posts.length && posts[index].userId == bloggerId
            ? posts[index] : posts.where((p) => p.userId == bloggerId).firstOrNull);
    if (author == null || author.userId != bloggerId) return;
    final type = author.userType;
    final key = _followKey(type, bloggerId);
    if (!_followPending.add(key)) return;
    final previous = _confirmedFollows[key] ?? author.isFollowed ?? !isFollow;
    final viewer = FirebaseAuth.instance.currentUser?.uid;
    syncConfirmedFollow(bloggerId, type, isFollow);
    try {
      await homeRespository.followFeedAuthor(
        userId: bloggerId, isFollow: isFollow, authorType: type,
      );
      if (isClosed || viewer != FirebaseAuth.instance.currentUser?.uid) return;
      if (type == 'user') {
        ProfileCubit? profile;
        try { profile = navigatorKey.currentContext?.read<ProfileCubit>(); } catch (_) {}
        if (profile != null && !profile.isClosed) {
          unawaited(profile.refreshAfterFeedFollow(bloggerId).catchError((Object error) {
            debugPrint('[FOLLOW] Profile refresh failed: $error');
          }));
        }
      }
    } catch (e) {
      log('Follow request failed: ${e.getErrorMessage ?? e}');
      if (!isClosed && viewer == FirebaseAuth.instance.currentUser?.uid) {
        syncConfirmedFollow(bloggerId, type, previous);
        AppSnackBar.show(text: 'Unable to update following. Please try again.');
      }
    } finally {
      _followPending.remove(key);
    }
  }

  List<CommentModel> removeCommentsByUserId(
    List<CommentModel> comments,
    String consumerId,
  ) {
    return comments
        .where(
          (comment) => comment.userId != consumerId,
        ) // remove matching user
        .map((comment) {
          final updatedReplies =
              comment.replies != null
                  ? removeCommentsByUserId(comment.replies!, consumerId)
                  : null;

          return comment.copyWith(replies: updatedReplies);
        })
        .toList();
  }

  void onBlockUser({
    required String bloggerId,
    required int index,
    String? commentId,
    String? commentUserId,
    String? postId,
  }) async {
    List<CommonPostWidgetDetails> posts = List.of(state.userPostModel ?? []);

    try {
      await homeRespository.blockUser(
        userId: commentId != null ? commentUserId ?? '' : bloggerId,
        apiRoutes:
            state.userType == UserType.user
                ? ApiRoute.blockUser
                : state.userType == UserType.blogger
                ? ApiRoute.blockBlogUser
                : ApiRoute.blockOrgsUser,
      );
      if (commentId != null) {
        List<CommentModel> removeCommentRecursively(
          List<CommentModel> comments,
        ) {
          return comments
              .where((comment) => comment.userId != commentUserId)
              .map((comment) {
                final updatedReplies =
                    comment.replies != null
                        ? removeCommentsByUserId(
                          comment.replies!,
                          commentUserId ?? '',
                        )
                        : null;

                return comment.copyWith(replies: updatedReplies);
              })
              .toList();
        }

        final updatedList = removeCommentRecursively(
          List.of(state.postComment),
        );
        emit(state.copyWith(postComment: updatedList));
      } else {
        final updatedPosts =
            posts.where((post) => post.userId != bloggerId).toList();
        emit(state.copyWith(userPostModel: updatedPosts));
      }
      if (state.userType == UserType.user) {
        getComment(postId: postId ?? '');
      } else if (state.userType == UserType.blogger) {
        getBloggerPostComment(postId ?? '');
      } else if (state.userType == UserType.organization) {
        getOrgPostComment(postId ?? '');
      }
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void onSaveUserPost({
    required String postId,
    required String postType,

    required int index,
    bool? isPostById,
  }) async {
    if (isPostById ?? false) {
      final updatedPost = state.postById?.copyWith(isUserSaved: true);
      emit(state.copyWith(postById: updatedPost));
    } else {
      List<CommonPostWidgetDetails> posts = List.of(state.userPostModel ?? []);

      if (index != -1) {
        final updatedPost = state.userPostModel?[index].copyWith(
          isUserSaved: true,
        );

        posts[index] = updatedPost!;
        emit(state.copyWith(userPostModel: posts));
      }
    }
    try {
      await homeRespository.onSaveUserPost(
        postId: postId,
        postType: isPostById == true && state.userType == UserType.user
            ? (state.postById?.userType == 'organization' ? 'organization' : state.postById?.userType == 'blogger' ? 'bloggers' : 'users')
            : (isPostById != true && index >= 0 && index < (state.userPostModel?.length ?? 0) && state.userPostModel![index].isV2Feed)
            ? (state.userPostModel?[index].userType == 'organization' ? 'organization' : 'users')
            : postTypes(),
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  String postTypes() {
    if (state.userType == UserType.user) {
      switch (state.secondaryUserType) {
        case UserType.user:
          return "users";
        case UserType.organization:
          return "organization";
        case UserType.blogger:
          return "bloggers";
      }
    } else {
      switch (state.secondaryUserType) {
        case UserType.user:
          return "users";
        case UserType.organization:
          return "organization";
        case UserType.blogger:
          return "blogger";
      }
    }
  }

  void onUnsaveUserPost({
    required String postId,
    required int index,
    bool? isPostById,
  }) async {
    if (isPostById ?? false) {
      final updatedPost = state.postById?.copyWith(isUserSaved: false);
      emit(state.copyWith(postById: updatedPost));
    } else {
      List<CommonPostWidgetDetails> posts = List.of(state.userPostModel ?? []);

      if (index != -1) {
        final updatedPost = state.userPostModel?[index].copyWith(
          isUserSaved: false,
        );

        posts[index] = updatedPost!;
        emit(state.copyWith(userPostModel: posts));
      }
    }
    try {
      await homeRespository.onUnSaveUserPost(postId: postId);
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  /// Which account is filing the report — 'user', 'blogger' or 'organization'.
  ///
  /// Every call site used to pass the reported POST's userType here, so a user
  /// reporting a blogger's post filed it as `reporting_entity: 'blogger'`.
  /// It describes who is reporting, not what is being reported, so it can only
  /// come from the signed-in account.
  String get _reportingEntity {
    switch (state.userType) {
      case UserType.blogger:
        return 'blogger';
      case UserType.organization:
        return 'organization';
      default:
        return 'user';
    }
  }

  /// The signed-in account's own id, for `reporting_entity_id`.
  ///
  /// Prefers the Firebase uid, which is the backend entity id for users,
  /// bloggers and organizations alike, and falls back to whichever profile is
  /// cached — see [myEntityIds].
  String get myEntityId {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null && uid.isNotEmpty) return uid;
    final ids = myEntityIds;
    return ids.isEmpty ? '' : ids.first;
  }

  /// Reports a post or a comment.
  ///
  /// [entityType] is an enum rather than a string because both comment report
  /// sites used to hard-code `'post'` and pass the POST's id, so reporting a
  /// comment filed a report against the post it sat under. The type now cannot
  /// disagree with the id, and who is reporting is derived here instead of
  /// being passed in from the UI.
  Future<bool> reportUser({
    required ReportEntityType entityType,
    required String entityId,
    required String reportingReason,
  }) async {
    if (entityId.isEmpty || myEntityId.isEmpty) return false;
    try {
      await homeRespository.reportUser(
        entityId: entityId,
        entityType: entityType.value,
        reportingEntity: _reportingEntity,
        reportingEntityId: myEntityId,
        reportingReason: reportingReason,
      );
      debugPrint('[POST_ACTION] report confirmed');
      return true;
    } catch (e) {
      debugPrint('[POST_ACTION] report failed: ${e.runtimeType}');
      return false;
    }
  }

  /// Every id that identifies the signed-in account.
  ///
  /// Comment/post ownership used to be decided by reading whichever profile
  /// model happened to be cached in state, via a `??` chain. That broke in two
  /// ways: `userProfileModel` is only ever loaded by the user feed
  /// (`roleBasedAccess(isUserProfileNeedToCall: true)`), so arriving at a
  /// blogger or organization post by any other route left it null and the id
  /// empty — hiding Delete on your own comment and offering Report/Block
  /// instead; and when it was null the chain fell through to a *different*
  /// account's blogger/organization id, comparing "me" against someone else.
  ///
  /// The Firebase uid is the account's identity regardless of which feed was
  /// visited, and backend entity ids are Firebase uids (the same ids are used
  /// as Firestore chat participants), so it resolves users, bloggers and
  /// organizations alike. The cached profile ids are still consulted so that
  /// anything working today keeps working if the uid is briefly unavailable.
  Set<String> get myEntityIds {
    final ids = <String?>{
      FirebaseAuth.instance.currentUser?.uid,
      state.userProfileModel?.profile?.firstOrNull?.userId,
      if (state.userType == UserType.blogger)
        state.bloggersProfileModel?.profile.firstOrNull?.bloggerId,
      if (state.userType == UserType.organization)
        state.organizationProfileModel?.profile?.firstOrNull?.organizationId,
    };
    return ids.whereType<String>().where((id) => id.isNotEmpty).toSet();
  }

  /// Whether [entityId] is the signed-in account, i.e. whether an item authored
  /// by it may be deleted rather than reported or blocked. An empty id is never
  /// "mine" — otherwise an unidentified comment would match an unresolved
  /// identity and offer Delete on someone else's comment.
  bool isMe(String? entityId) =>
      entityId != null && entityId.isNotEmpty && myEntityIds.contains(entityId);

  /// The endpoint that owns this comment.
  ///
  /// Picking by role alone sent every one of a user's comments to
  /// /users/comment, which only knows about comments on user posts — deleting
  /// a comment left on a blogger post answered 404 "Comment not found". A
  /// user's comments are stored alongside the post they were made on, exactly
  /// as the posting endpoints are split (/users/comments,
  /// /users/blog_comments, /users/org_comments), so the delete has to be split
  /// the same way. Blogger and organization accounts have a single endpoint
  /// each and stay role-scoped.
  String _deleteCommentRoute({String? postType}) {
    if (state.userType == UserType.blogger) return ApiRoute.deleteBlogComment;
    if (state.userType == UserType.organization) {
      return ApiRoute.deleteOrgsComment;
    }
    switch (postType) {
      case 'blogger':
        return ApiRoute.deleteUserBlogComment;
      case 'organization':
        return ApiRoute.deleteUserOrgsComment;
      default:
        return ApiRoute.deleteComment;
    }
  }

  /// Total comments in [comments], counting nested replies. Posting a reply
  /// bumps the count by one just like a top-level comment, so removing a
  /// parent has to account for the whole subtree that goes with it.
  int _countComments(List<CommentModel> comments) => comments.fold(
    0,
    (total, comment) =>
        total + 1 + _countComments(comment.replies ?? const []),
  );

  /// Deletes a comment and brings the post's comment count down with it.
  ///
  /// The count used to only ever go up: adding decremented nothing here, so a
  /// deleted comment left the number it had incremented behind. [postId] and
  /// [isPostById] mirror the add path exactly — the detail screen updates
  /// `postById` and the feed updates `userPostModel` — so the two directions
  /// stay symmetric and can't drift apart.
  void deleteComment(
    String commentId, {
    CommonPostWidgetDetails? post,
    bool isPostById = false,
  }) async {
    final commentProfile = commentProfileCubit;
    try {
      await homeRespository.deleteComment(
        commentId: commentId,
        apiEndpoint: _deleteCommentRoute(
          postType: post == null ? null : _resolvePostType(post),
        ),
      );

      List<CommentModel> removeCommentRecursively(List<CommentModel> comments) {
        return comments
            .where((comment) {
              // Keep the comment only if its ID is NOT equal to the commentId to delete
              return comment.commentId != commentId;
            })
            .map((comment) {
              // Recursively update replies
              final updatedReplies =
                  comment.replies != null
                      ? removeCommentRecursively(comment.replies!)
                      : null;
              return comment.copyWith(replies: updatedReplies);
            })
            .toList();
      }

      final before = _countComments(state.postComment);
      final updatedList = removeCommentRecursively(List.of(state.postComment));
      final removed = before - _countComments(updatedList);
      emit(state.copyWith(postComment: updatedList));

      // Nothing matched locally (already gone, or a different post's comment):
      // leave every count alone rather than guess at a delta.
      if (removed <= 0) return;

      final targetPostId =
          post?.postId?.isNotEmpty == true
              ? post!.postId!
              : (isPostById ? state.postById?.postId ?? '' : '');

      _syncConfirmedCommentCount(targetPostId, -removed, commentProfile);
    } catch (e) {
      print("Error deleting comment: $e");
    }
  }

  void onUserType(String userType) {
    // ⚠️ Never fall back to blogger for an empty/unknown value. Doing so let a
    // returning user with an empty stored userType be treated as a blogger (and
    // wrongly triggered assign-role / blogger post flow). Default to the
    // least-privileged `user` instead; blogger/organization require an explicit
    // match against the authoritative token role.
    final UserType ut =
        userType == 'blogger'
            ? UserType.blogger
            : userType == 'organization'
            ? UserType.organization
            : UserType.user;
    emit(state.copyWith(userType: ut));
    if (ut == UserType.organization) {
      fetchOrgVerifiedStatus();
      fetchLoggedInEntityTotalPosts();
      getOrganizationProfile();
    } else if (ut == UserType.blogger) {
      fetchBlogVerifiedStatus();
      fetchLoggedInEntityTotalPosts();
      // Supplies the name/handle/email the verification dialog prefills; the
      // banner itself is gated on fetchBlogVerifiedStatus above.
      getBloggerProfile();
    } else {
      emit(
        state.copyWith(
          orgIsVerified: null,
          orgVerifiedApiStatus: ApiStatus.int,
          blogIsVerified: null,
          blogVerifiedApiStatus: ApiStatus.int,
          totalPostsCount: null,
          totalPostsCountApiStatus: ApiStatus.int,
        ),
      );
    }
  }

  int _orgVerificationGeneration = 0;

  /// GET /orgs/get_verified_status — organization accounts (e.g. home feed banner).
  Future<void> fetchOrgVerifiedStatus() async {
    if (isClosed) return;
    final generation = ++_orgVerificationGeneration;
    if (state.userType != UserType.organization) {
      emit(
        state.copyWith(
          orgIsVerified: null,
          orgVerifiedApiStatus: ApiStatus.int,
        ),
      );
      return;
    }
    final actor = FirebaseAuth.instance.currentUser?.uid;
    if (actor == null) return;
    bool current() => !isClosed &&
        generation == _orgVerificationGeneration &&
        state.userType == UserType.organization &&
        FirebaseAuth.instance.currentUser?.uid == actor;
    emit(state.copyWith(orgVerifiedApiStatus: ApiStatus.loading));
    try {
      debugPrint('[ORG_VERIFY] GET /orgs/get_verified_status');
      final response = await homeRespository.getOrgVerifiedStatus();
      if (!current()) return;
      if (response is! Map || response['is_verified'] is! bool) {
        throw const FormatException('Expected boolean is_verified');
      }
      final verified = response['is_verified'] as bool;
      emit(state.copyWith(
        orgIsVerified: verified,
        orgVerifiedApiStatus: ApiStatus.success,
      ));
      debugPrint('[ORG_VERIFY] is_verified=$verified');
    } catch (e, st) {
      if (!current()) return;
      log('fetchOrgVerifiedStatus: $e', stackTrace: st);
      emit(state.copyWith(orgVerifiedApiStatus: ApiStatus.failed));
    }
  }

  /// GET /blogs/get_verified_status — blogger accounts (home feed banner,
  /// edit profile banner). Mirrors [fetchOrgVerifiedStatus].
  Future<void> fetchBlogVerifiedStatus() async {
    if (state.userType != UserType.blogger) {
      emit(
        state.copyWith(
          blogIsVerified: null,
          blogVerifiedApiStatus: ApiStatus.int,
        ),
      );
      return;
    }
    emit(state.copyWith(blogVerifiedApiStatus: ApiStatus.loading));
    try {
      final response = await homeRespository.getBlogVerifiedStatus();
      final map = response is Map<String, dynamic> ? response : null;
      final verified = map?['is_verified'] == true;
      emit(
        state.copyWith(
          blogIsVerified: verified,
          blogVerifiedApiStatus: ApiStatus.success,
        ),
      );
    } catch (e, st) {
      log('fetchBlogVerifiedStatus: $e', stackTrace: st);
      emit(
        state.copyWith(
          blogIsVerified: null,
          blogVerifiedApiStatus: ApiStatus.failed,
        ),
      );
    }
  }

  /// GET /orgs/get_total_posts or /blogs/get_total_posts for logged-in entities.
  Future<void> fetchLoggedInEntityTotalPosts() async {
    if (state.userType != UserType.organization &&
        state.userType != UserType.blogger) {
      emit(
        state.copyWith(
          totalPostsCount: null,
          totalPostsCountApiStatus: ApiStatus.int,
        ),
      );
      return;
    }

    emit(state.copyWith(totalPostsCountApiStatus: ApiStatus.loading));
    try {
      final response =
          state.userType == UserType.organization
              ? await homeRespository.getOrganizationTotalPosts()
              : await homeRespository.getBloggerTotalPosts();

      int? count;
      if (response is Map<String, dynamic>) {
        final explicit = response['total_posts'];
        if (explicit is num) {
          count = explicit.toInt();
        } else {
          for (final value in response.values) {
            if (value is num) {
              count = value.toInt();
              break;
            }
          }
        }
      }

      emit(
        state.copyWith(
          totalPostsCount: count ?? 0,
          totalPostsCountApiStatus: ApiStatus.success,
        ),
      );
    } catch (e, st) {
      log('fetchLoggedInEntityTotalPosts: $e', stackTrace: st);
      emit(
        state.copyWith(
          totalPostsCount: null,
          totalPostsCountApiStatus: ApiStatus.failed,
        ),
      );
    }
  }

  void userTypeStatus(ApiStatus status) {
    emit(state.copyWith(getUserType: status));
  }

  void travelModelLatLong({LatLng? latLong}) async {
    ++_feedRequestGeneration;
    _travelSession = null;
    _travelStage1Done = false;
    _travelSeen = 0;
    await SecureStorage.instance.write(
      AppStrings.lat,
      latLong?.latitude.toString() ?? '',
    );
    await SecureStorage.instance.write(
      AppStrings.long,
      latLong?.longitude.toString() ?? '',
    );
    emit(state.copyWith(travelModeLatLong: latLong, userPostModel: []));
  }

  void clearPost() {
    emit(state.copyWith(userPostModel: []));
  }

  /// Deletes a post and drops it from the feed.
  ///
  /// Removal is by [postId], not by list position. The position is captured
  /// when the row is built, but the list can change during the network call
  /// below — a page appending, a refresh replacing it — after which the old
  /// index points at a different post and the wrong one disappears.
  void deletePost({required String postId}) async {
    // Guard: ignore taps while a delete is already in flight.
    if (state.deletingPostId != null) return;
    emit(state.copyWith(deletingPostId: postId));
    try {
      await homeRespository.deletePost(
        postId: postId,
        apiEndpoint:
            state.userType == UserType.user
                ? ApiRoute.deletePost
                : state.userType == UserType.blogger
                ? ApiRoute.deleteBlogsPost
                : ApiRoute.deleteOrgsPost,
      );
      for (final cached in _feedCache.values) {
        cached.removeWhere((post) => post.postId == postId);
      }
      final updatedPosts =
          List<CommonPostWidgetDetails>.of(
            state.userPostModel ?? [],
          )..removeWhere((post) => post.postId == postId);

      emit(
        state.copyWith(
          userPostModel: updatedPosts,
          clearDeletingPostId: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(clearDeletingPostId: true));
    }
  }

  void showSendButton() {
    if (state.commentController.text.trim().isNotEmpty) {
      emit(state.copyWith(showSendButton: true));
    } else {
      emit(state.copyWith(showSendButton: false));
    }
  }

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// How many notifications to pull per page.
  static const int _notificationPageSize = 20;

  /// Cursor to the last notification document of the currently-loaded page.
  /// Used with `startAfterDocument` to fetch the next page. Reset to null on a
  /// fresh (first-page) load, so pagination always restarts cleanly.
  DocumentSnapshot? _lastNotificationDoc;

  /// Firestore reference to the current user's notification items collection,
  /// ordered newest-first. Returns null when there is no logged-in user.
  Query<Map<String, dynamic>>? _notificationsQuery() {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return null;
    return _db
        .collection('notifications')
        .doc(userId)
        .collection('items')
        .orderBy('timestamp', descending: true);
  }

  /// Count of unread notifications across the WHOLE collection (not just the
  /// pages currently loaded), so the app-bar badge stays accurate under
  /// pagination. Uses a Firestore aggregate count() query, which is cheap and
  /// does not read every document.
  Future<int> _fetchUnreadNotificationCount(String userId) async {
    try {
      final agg =
          await _db
              .collection('notifications')
              .doc(userId)
              .collection('items')
              .where('read', isEqualTo: false)
              .count()
              .get();
      return agg.count ?? 0;
    } catch (_) {
      // If the count query fails, fall back to what's loaded so the badge is
      // at least not wildly wrong.
      return state.notifications.where((n) => n.read == false).length;
    }
  }

  /// Loads the FIRST page of notifications (also used as the refresh entry
  /// point). Resets the pagination cursor so subsequent `loadMoreNotifications`
  /// calls page from the top.
  Future<void> loadNotifications() async {
    emit(state.copyWith(notificationApiStatus: ApiStatus.loading));

    try {
      // 🔥 Get current logged-in user ID from Firebase
      final userId = FirebaseAuth.instance.currentUser?.uid;

      if (userId == null) {
        emit(state.copyWith(notificationApiStatus: ApiStatus.failed));
        return;
      }

      final baseQuery = _notificationsQuery();
      if (baseQuery == null) {
        emit(state.copyWith(notificationApiStatus: ApiStatus.failed));
        return;
      }

      final snapshot = await baseQuery.limit(_notificationPageSize).get();
      debugPrint('[NOTIFICATIONS] first page count=${snapshot.docs.length} cache=${snapshot.metadata.isFromCache}');

      final notifications =
          snapshot.docs.map((doc) => NotificationModel.fromDoc(doc)).toList();

      // Remember the last doc as the cursor, and whether a full page came back
      // (a short page means we've reached the end).
      _lastNotificationDoc =
          snapshot.docs.isNotEmpty ? snapshot.docs.last : null;
      final bool hasMore = snapshot.docs.length == _notificationPageSize;

      final int unreadCount = await _fetchUnreadNotificationCount(userId);
      final bool allRead = unreadCount == 0;

      emit(
        state.copyWith(
          notificationApiStatus: ApiStatus.success,
          notifications: notifications,
          allRead: allRead,
          unreadNotificationCount: unreadCount,
          hasMoreNotifications: hasMore,
          isLoadingMoreNotifications: false,
        ),
      );
    } catch (e) {
      debugPrint('[NOTIFICATIONS] refresh failed: ${e.runtimeType}: $e');
      emit(state.copyWith(notificationApiStatus: ApiStatus.failed));
    }
  }

  /// Loads the NEXT page of notifications and appends it to the list. Guards
  /// against re-entrancy and against paging past the end.
  Future<void> loadMoreNotifications() async {
    // Nothing more to load, already loading, or no cursor yet.
    if (!state.hasMoreNotifications ||
        state.isLoadingMoreNotifications ||
        _lastNotificationDoc == null) {
      return;
    }

    emit(state.copyWith(isLoadingMoreNotifications: true));

    try {
      final baseQuery = _notificationsQuery();
      if (baseQuery == null) {
        emit(state.copyWith(isLoadingMoreNotifications: false));
        return;
      }

      final snapshot =
          await baseQuery
              .startAfterDocument(_lastNotificationDoc!)
              .limit(_notificationPageSize)
              .get();

      final newItems =
          snapshot.docs.map((doc) => NotificationModel.fromDoc(doc)).toList();

      if (snapshot.docs.isNotEmpty) {
        _lastNotificationDoc = snapshot.docs.last;
      }
      final bool hasMore = snapshot.docs.length == _notificationPageSize;

      emit(
        state.copyWith(
          notifications: [...state.notifications, ...newItems],
          hasMoreNotifications: hasMore,
          isLoadingMoreNotifications: false,
        ),
      );
    } catch (e) {
      debugPrint('[NOTIFICATIONS] pagination failed: ${e.runtimeType}: $e');
      // Keep the already-loaded list; just stop the spinner so the user can
      // retry by scrolling again.
      emit(state.copyWith(isLoadingMoreNotifications: false));
    }
  }

  Future<void> markNotificationAsRead(String notificationId) async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) return;

      // 🔥 Update Firestore
      await _db
          .collection('notifications')
          .doc(userId)
          .collection('items')
          .doc(notificationId)
          .update({"read": true});

      // Was this notification unread before we flipped it? Only then does the
      // badge count go down. (Guards against double-tap decrementing twice.)
      final wasUnread = state.notifications.any(
        (n) => n.id == notificationId && n.read == false,
      );

      // 🔥 Update local state
      final updatedList =
          state.notifications.map((n) {
            if (n.id == notificationId) {
              return n.copyWith(read: true);
            }
            return n;
          }).toList();

      // Decrement the total unread count rather than recomputing from the
      // loaded list — under pagination that list is only a partial view, so a
      // recompute would wrongly drop unread items from not-yet-loaded pages.
      final unreadCount =
          wasUnread
              ? (state.unreadNotificationCount - 1).clamp(0, 1 << 30)
              : state.unreadNotificationCount;

      final allRead = unreadCount == 0;

      emit(
        state.copyWith(
          notifications: updatedList,
          allRead: allRead,
          unreadNotificationCount: unreadCount,
        ),
      );
    } catch (e) {
      print("Error marking notification read: $e");
    }
  }

  int _detailRequest = 0;

  final Set<String> _detailActionsPending = <String>{};

  void _updateSinglePost(CommonPostWidgetDetails post,
      CommonPostWidgetDetails Function(CommonPostWidgetDetails) update) {
    if (isClosed) return;
    bool matches(CommonPostWidgetDetails item) =>
        item.postId == post.postId && item.userType == post.userType;
    for (final cached in _feedCache.values) {
      for (var i = 0; i < cached.length; i++) {
        if (matches(cached[i])) cached[i] = update(cached[i]);
      }
    }
    final detail = state.postById;
    emit(state.copyWith(
      userPostModel: (state.userPostModel ?? <CommonPostWidgetDetails>[])
          .map((item) => matches(item) ? update(item) : item).toList(),
      postById: detail != null && matches(detail) ? update(detail) : detail,
    ));
  }

  void syncProfilePostAction(CommonPostWidgetDetails post,
      {bool like = false, bool save = false}) {
    _updateSinglePost(post, (item) => item.copyWith(
      isUserUpVoted: like ? post.isUserUpVoted : item.isUserUpVoted,
      upVoteCount: like ? post.upVoteCount : item.upVoteCount,
      isUserSaved: save ? post.isUserSaved : item.isUserSaved,
    ));
  }

  void removeConfirmedProfilePost(CommonPostWidgetDetails post, {required bool block}) {
    if (isClosed) return;
    bool remove(CommonPostWidgetDetails item) => block
        ? item.userId == post.userId
        : item.postId == post.postId && item.userType == post.userType;
    for (final cached in _feedCache.values) { cached.removeWhere(remove); }
    final detail = state.postById;
    emit(state.copyWith(
      userPostModel: (state.userPostModel ?? <CommonPostWidgetDetails>[])
          .where((item) => !remove(item)).toList(),
      postByIdApiStatus: detail != null && remove(detail)
          ? ApiStatus.failed : state.postByIdApiStatus,
    ));
  }

  Future<void> toggleSinglePostLike(String id) async {
    final post = state.postById;
    if (post == null || post.postId != id || id.isEmpty) return;
    final role = state.userType;
    final type = post.userType;
    if (!(role == UserType.user && ['user', 'organization', 'blogger'].contains(type)) &&
        !(role == UserType.organization && type == 'organization') &&
        !(role == UserType.blogger && type == 'blogger')) return;
    final key = 'like:$type:$id';
    if (!_detailActionsPending.add(key)) return;
    final liked = post.isUserUpVoted != true;
    final count = post.upVoteCount ?? 0;
    final next = liked ? count + 1 : (count > 0 ? count - 1 : 0);
    _updateSinglePost(post, (item) => item.copyWith(isUserUpVoted: liked, upVoteCount: next));
    try {
      if (role == UserType.organization) {
        await homeRespository.upVotedOrgsPost(id, liked);
      } else if (role == UserType.blogger) {
        await homeRespository.upVotedBloggerPost(id, liked);
      } else if (type == 'organization') {
        await homeRespository.upVotedUserOrgsPost(id, liked);
      } else if (type == 'blogger') {
        await homeRespository.upVotedUserBloggerPost(id, liked);
      } else {
        await homeRespository.upVotedUserPost(id, liked, liked);
      }
    } catch (_) {
      _updateSinglePost(post, (item) => item.copyWith(isUserUpVoted: !liked, upVoteCount: count));
      if (!isClosed) AppSnackBar.show(text: 'Unable to update like. Please try again.');
    } finally {
      _detailActionsPending.remove(key);
    }
  }

  Future<void> toggleSinglePostSave(String id) async {
    final post = state.postById;
    if (post == null || post.postId != id || id.isEmpty) return;
    if (state.userType != UserType.user) return;
    final key = 'save:${post.userType}:$id';
    if (!_detailActionsPending.add(key)) return;
    final saved = post.isUserSaved != true;
    _updateSinglePost(post, (item) => item.copyWith(isUserSaved: saved));
    try {
      if (saved) {
        final source = post.userType == 'organization' ? 'organization' :
            post.userType == 'blogger' ? 'bloggers' : 'users';
        await homeRespository.onSaveUserPost(postId: id, postType: source);
      } else {
        await homeRespository.onUnSaveUserPost(postId: id);
      }
    } catch (_) {
      _updateSinglePost(post, (item) => item.copyWith(isUserSaved: !saved));
      if (!isClosed) AppSnackBar.show(text: 'Unable to update saved post. Please try again.');
    } finally {
      _detailActionsPending.remove(key);
    }
  }

  // A notification can outlive an account block. Never treat a failed POST
  // as success unless the authenticated blocked-users list confirms the target.
  Future<bool> _verifyNotificationBlock(String author, String? type, String viewer) async {
    try {
      const limit = 10;
      // Bounded fallback for the documented offset-capable blocked-users API.
      for (var page = 0; page < 5; page++) {
        if (isClosed || FirebaseAuth.instance.currentUser?.uid != viewer) return false;
        final response = await HomeRespository.dio.get(ApiRoute.blockedUser,
          queryParams: {'offset': page * limit, 'limit': limit},
        ).timeout(const Duration(seconds: 8));
        if (isClosed || FirebaseAuth.instance.currentUser?.uid != viewer) return false;
        if (response is! List) {
          debugPrint('[NOTIFICATION_POST] block verification unknown response shape');
          return false;
        }
        final found = response.any((row) => row is Map &&
            row['entity_id'] == author && row['entity_type'] == type);
        debugPrint('[NOTIFICATION_POST] block verification page=$page count=${response.length} found=$found');
        if (found) return true;
        if (response.length < limit) return false;
      }
      debugPrint('[NOTIFICATION_POST] block verification page limit reached');
    } catch (error) {
      debugPrint('[NOTIFICATION_POST] block verification unavailable type=${error.runtimeType}');
    }
    return false;
  }

  Future<bool> removeSinglePost(String id, {required bool block}) async {
    final post = state.postById;
    if (post == null || post.postId != id || id.isEmpty) {
      debugPrint('[NOTIFICATION_POST] action skipped: missing or stale post');
      return false;
    }
    final author = post.userId ?? '';
    if (block ? (author.isEmpty || isMe(author)) : !isMe(author)) {
      debugPrint('[NOTIFICATION_POST] action skipped: invalid author or ownership');
      return false;
    }
    final viewer = FirebaseAuth.instance.currentUser?.uid;
    if (viewer == null || state.userType == null) return false;
    if (block) {
      final matching = <CommonPostWidgetDetails>[
        ...?state.userPostModel,
        for (final cached in _feedCache.values) ...cached,
      ].where((item) => item.postId == id && item.userType == post.userType &&
          (item.userId ?? '').trim().isNotEmpty).toList();
      final mismatch = matching.any((item) => item.userId?.trim() != author.trim());
      debugPrint('[NOTIFICATION_POST] author comparison feed_matches=${matching.length} mismatch=$mismatch');
      if (mismatch) {
        AppSnackBar.show(text: 'Post author could not be verified. Refresh the post and try again.');
        return false;
      }
    }
    final key = 'remove:$id';
    if (!_detailActionsPending.add(key)) return false;
    try {
      if (block) {
        final endpoint = state.userType == UserType.user ? ApiRoute.blockUser :
            state.userType == UserType.blogger ? ApiRoute.blockBlogUser : ApiRoute.blockOrgsUser;
        debugPrint('[NOTIFICATION_POST] block request role=${state.userType?.name} target_type=${post.userType} endpoint=${Uri.parse(endpoint).path}');
        final response = await homeRespository.blockUser(userId: author, apiRoutes: endpoint);
        debugPrint('[NOTIFICATION_POST] block response received type=${response.runtimeType}');
      } else {
        await homeRespository.deletePost(postId: id, apiEndpoint:
            state.userType == UserType.user ? ApiRoute.deletePost :
            state.userType == UserType.blogger ? ApiRoute.deleteBlogsPost : ApiRoute.deleteOrgsPost);
      }
      if (isClosed || FirebaseAuth.instance.currentUser?.uid != viewer) return false;
      removeConfirmedProfilePost(post, block: block);
      debugPrint('[NOTIFICATION_POST] ${block ? 'block' : 'delete'} confirmed type=${post.userType}');
      return true;
    } catch (error) {
      final action = block ? 'block' : 'delete';
      if (error is ApiException) {
        if (block && state.userType == UserType.user &&
            FirebaseAuth.instance.currentUser?.uid == viewer &&
            (error.statusCode == 500 || error.statusCode == 409)) {
          final confirmed = await _verifyNotificationBlock(author, post.userType, viewer);
          if (isClosed || FirebaseAuth.instance.currentUser?.uid != viewer) return false;
          if (confirmed) {
            removeConfirmedProfilePost(post, block: true);
            debugPrint('[NOTIFICATION_POST] block confirmed by blocked-users list type=${post.userType}');
            return true;
          }
        }
        final message = error.errorMessage ?? '';
        final knownMessage = ['Some Error in Blocking', 'You cannot Block Yourself', 'User already blocked', 'Already blocked'].contains(message) ? message : 'See server response';
        debugPrint('[NOTIFICATION_POST] $action failed status=${error.statusCode} reason=$knownMessage');
        if (!isClosed) AppSnackBar.show(text: block ? 'Unable to block account (${error.statusCode ?? 0}). Please try again.' : 'Unable to delete post. Please try again.');
      } else {
        debugPrint('[NOTIFICATION_POST] $action failed type=${error.runtimeType}');
        if (!isClosed) AppSnackBar.show(text: 'Unable to complete action. Please try again.');
      }
      return false;
    } finally {
      _detailActionsPending.remove(key);
    }
  }

  void postDetailsById(String id) async {
    final request = ++_detailRequest;
    emit(state.copyWith(postByIdApiStatus: ApiStatus.loading));

    try {
      final useV2 = state.userType == UserType.user;
      dynamic response;
      if (useV2) {
        response = await homeRespository.getPostDetailsV2(id).timeout(const Duration(seconds: 20));
      }
      // The v2 endpoint excludes legacy blogger posts and returns null for a missing post.
      final legacy = !useV2 || response == null;
      if (legacy) response = await homeRespository.postDetailsById(
        postId: id,
        apiEndPoint:
            state.userType == UserType.user
                ? ApiRoute.postByUserId
                : state.userType == UserType.blogger
                ? ApiRoute.postByBlogId
                : ApiRoute.postByOrgsId,
      ).timeout(const Duration(seconds: 20));
      if (isClosed || request != _detailRequest) return;

      if (response is! Map<String, dynamic>) {
        throw Exception("Invalid API response: Expected a map");
      }

      // Parse full response
      final postById = PostById.fromJson(response);

      // Extract first post
      final post = postById.posts?.firstOrNull;
      if (post == null || post.postId != id) throw Exception("Post not found");

      final resolvedPostType = _resolveApiPostType(
        type: post.type,
        bloggerHandle: post.bloggerHandle,
        bloggerId: post.bloggerId,
        organizationHandle: post.organizationHandle,
        organizationId: post.organizationId,
      );

      if (useV2 && legacy && resolvedPostType != 'blogger') {
        throw const FormatException('Post unavailable through v2');
      }
      // Select the author ID by the resolved source, never another entity's ID.
      final authorId = (resolvedPostType == 'organization' ? post.organizationId :
          resolvedPostType == 'blogger' ? post.bloggerId : post.userId)?.trim() ?? '';
      debugPrint('[NOTIFICATION_POST] author mapped type=$resolvedPostType present=${authorId.isNotEmpty}');
      bool? following = post.userIsFollow;
      if (useV2 && !legacy && following == null) {
        for (final card in state.userPostModel ?? <CommonPostWidgetDetails>[]) {
          if (card.userId == authorId && card.userType == resolvedPostType && card.isFollowed != null) {
            following = card.isFollowed;
            break;
          }
        }
        if (resolvedPostType == 'user' && authorId.isNotEmpty && authorId != FirebaseAuth.instance.currentUser?.uid) {
          try {
            following = await homeRespository.getDetailUserFollow(authorId).timeout(const Duration(seconds: 8)) ?? following;
          } catch (_) { debugPrint('[DETAIL] Follow status unavailable'); }
        }
      }
      if (isClosed || request != _detailRequest) return;
      following = _confirmedFollows[_followKey(resolvedPostType, authorId)] ?? following;
      final CommonPostWidgetDetails userPostModel = CommonPostWidgetDetails(
        fullName: post.fullName ?? post.bloggerName ?? post.organizationName,
        dateTimeAgo: post.datetime?.timeAgo() ?? '',
        postId: post.postId,
        caption: post.caption,
        isUserUpVoted:
            post.organizationHandle != null
                ? post.orgIsvoted ?? post.isUserVoted
                : post.type == 'users' || post.type == 'organization'
                ? post.isUserVoted
                : post.isUserVoted ?? post.blogIsVoted,
        userName:
            post.username ?? post.bloggerHandle ?? post.organizationHandle,
        upVoteCount: post.totalUpvotes,
        midea: post.mediaFiles,
        profile: post.profilePic,
        isOrganizationPost: post.organizationName != null,
        lat: post.latitude,
        long: post.longitude,

        userId: authorId,
        isBloggerPost: post.bloggerHandle != null,
        userType: resolvedPostType,
        postType: post.postType,
        isUserSaved: post.userSavedPost,
        commentCount: post.totalComments,
        rating: post.ratings,
        placeName: post.placeName,
        emergencyType: post.emergencyType,
        isEmotionalTag: post.emotionalTag != null,
        emotionalTag:
            post.emotionalTag != null ? '${post.emotionalTag}' : null,
        isFollowed: following,
        isEdit: post.isEditable,
        status: post.status,
        isUserPost: state.userType == UserType.user,
        propertyStatus: post.propertyStatus,
        orgIsVerified: post.orgIsVerified,
        blogIsVerified: post.blogIsVerified,
      );

      emit(
        state.copyWith(
          postByIdApiStatus: ApiStatus.success,
          postById: userPostModel,
          // The follow button renders only when this agrees with the post's
          // userType, so it has to come from the same resolution. A 'user'
          // post leaves it untouched, as before.
          secondaryUserType:
              useV2 ? state.secondaryUserType : resolvedPostType == 'blogger'
                  ? UserType.blogger
                  : resolvedPostType == 'organization'
                  ? UserType.organization
                  : state.secondaryUserType,
        ),
      );
      // PostCommentScreen loads its own comments when opened. Do not race it
      // with an eager request from the standalone viewer.
      debugPrint('[NOTIFICATION_POST] detail loaded type=$resolvedPostType');
    } catch (e) {
      if (isClosed || request != _detailRequest) return;
      debugPrint("[DETAIL] failed: ${e.runtimeType}");
      emit(state.copyWith(postByIdApiStatus: ApiStatus.failed));
    }
  }

  void getTravelNotification() async {
    emit(state.copyWith(postByIdApiStatus: ApiStatus.loading));
    try {
      final lat = await SecureStorage.instance.read(AppStrings.lat);
      final long = await SecureStorage.instance.read(AppStrings.long);
      final response = await homeRespository.getTravelNotification(
        lat:
            state.isTraveledMode
                ? lat != null && lat != '0.0'
                    ? double.tryParse(lat)
                    : state.travelModeLatLong?.latitude
                : null,
        long:
            state.isTraveledMode
                ? long != null && long != '0.0'
                    ? double.tryParse(long)
                    : state.travelModeLatLong?.longitude
                : null,
      );
      final notifications = parseTravelNotifications(response);

      emit(
        state.copyWith(
          postByIdApiStatus: ApiStatus.success,
          travelNotification: notifications,
        ),
      );
    } catch (e) {
      emit(state.copyWith(postByIdApiStatus: ApiStatus.failed));
    }
  }

  void clearHomeCubit() {
    _feedCache.clear();
    _confirmedFollows.clear();
    ++_commentsRequestId;
    _commentPostId = null;
    _travelSession = null;
    _travelStage1Done = false;
    _travelSeen = 0;
    _resetEngagement();
    ++_detailRequest;
    ++_feedRequestGeneration;
    _v2RangeApplied = false;
    _v2Within10km = false;
    _stage1Session = null;
    // The next account is a new login session, so it sees the hint again.
    _travelHintShown = false;
    emit(HomeState.init());
  }
}

List<TravelNotification> parseTravelNotifications(List<dynamic> list) {
  return list.map((e) => TravelNotification.fromString(e.toString())).toList();
}

class TravelNotification {
  final String
  type; // EMERGENCY ALERT, LOST ALERT, RENTAL ALERT, INTEREST MATCH
  final String message;
  final String postId;

  TravelNotification({
    required this.type,
    required this.message,
    required this.postId,
  });

  factory TravelNotification.fromString(String raw) {
    final parts = raw.split("- Post ID:");
    final left = parts[0].trim();
    final postId = parts[1].trim();

    final typeSplit = left.split(":");
    final type = typeSplit[0].trim();
    final message = typeSplit.sublist(1).join(":").trim();

    return TravelNotification(type: type, message: message, postId: postId);
  }
}
