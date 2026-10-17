import 'dart:developer';
import 'package:around_you/constants/constants.dart';
import 'package:around_you/core/api_client/api_client.dart';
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
import 'package:around_you/pages/home/model/user_profile_model.dart';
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

  void getUserPost({bool loadMore = false}) async {
    if (loadMore && (!state.hasMore || state.isLoadingMore)) return;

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

      final page = normalizeFeedResponse(response);

      if (page.suggestions != null) {
        emit(
          state.copyWith(
            suggestionPostsModel: page.suggestions,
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
                  ? [...state.userPostModel ?? [], ...newPosts] // append
                  : newPosts, // fresh load
          hasMore: page.hasMore,
          nextCursor: page.nextCursor,
          isLoadingMore: false,
          suggestionPostsModel: [],
        ),
      );
    } catch (e) {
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
      if (isPostById ?? false) {
        final updatedPost = state.postById?.copyWith(
          commentCount: (state.postById?.commentCount ?? 0) + 1,
        );
        emit(state.copyWith(postById: updatedPost));
      } else {
        List<CommonPostWidgetDetails>? updatedPosts =
            state.userPostModel?.map((post) {
              if (post.postId == postId) {
                return post.copyWith(
                  commentCount: (post.commentCount ?? 0) + 1,
                );
              }
              return post;
            }).toList();
        emit(state.copyWith(userPostModel: updatedPosts));
        navigatorKey.currentContext?.read<ProfileCubit>().updateCommentCount(
          postId,
        );
      }
      // Marked success outside the branch: the isPostById path used to leave
      // the status at `loading` forever, which kept the spinner up and would
      // otherwise let the in-flight guard below lock the screen permanently.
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
    if (post == null || postId.isEmpty) return;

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
      if (isPostById) {
        final updatedPost = state.postById?.copyWith(
          commentCount: (state.postById?.commentCount ?? 0) + 1,
        );
        emit(state.copyWith(postById: updatedPost));
      } else {
        List<CommonPostWidgetDetails>? updatedPosts =
            state.userPostModel?.map((post) {
              if (post.postId == postId) {
                return post.copyWith(
                  commentCount: (post.commentCount ?? 0) + 1,
                );
              }
              return post;
            }).toList();
        emit(state.copyWith(userPostModel: updatedPosts));
        navigatorKey.currentContext?.read<ProfileCubit>().updateCommentCount(
          postId,
        );
      }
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
    try {
      final response = await homeRespository.getPostComment(
        postId: postId,
        isBlogger: isBlogger,
        isOrg: isOrg,
        isUser: isUser,
      );
      final List<CommentModel> comments = parseComments(response);
      emit(
        state.copyWith(
          postComment: comments,
          commentController: TextEditingController(),
        ),
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void getOrgsComment(String postId) async {
    try {
      final response = await homeRespository.getPostComment(postId: postId);
      final List<CommentModel> comments = parseComments(response);
      emit(
        state.copyWith(
          postComment: comments,
          commentController: TextEditingController(),
        ),
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void getBlogsComment(String postId) async {
    try {
      final response = await homeRespository.getPostComment(postId: postId);
      final List<CommentModel> comments = parseComments(response);
      emit(
        state.copyWith(
          postComment: comments,
          commentController: TextEditingController(),
        ),
      );
    } catch (e) {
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
    emit(
      state.copyWith(
        categoryIndex: index,
        userPostModel: [],
        currentPage: 0,
        propertyStatusIndex: 0,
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

  void getOrgaizationPost({bool loadMore = false}) async {
    if (loadMore && (!state.hasMore || state.isLoadingMore)) return;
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
                fullName: item.organizationName,
                dateTimeAgo: item.datetime?.timeAgo() ?? '',
                postId: item.postId,
                caption: item.caption,
                lat: item.latitude,
                long: item.longitude,
                isUserUpVoted: item.orgIsvoted,
                upVoteCount: item.totalUpvotes,
                midea: item.mediaFiles,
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
                    ? [...state.userPostModel ?? [], ...newPosts] // append
                    : newPosts,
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

  void getBloggerPost({
    bool loadMore = false,
    double? lat,
    double? long,
  }) async {
    if (loadMore && (!state.hasMore || state.isLoadingMore)) return;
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
                    ? [...state.userPostModel ?? [], ...newPosts] // append
                    : newPosts, // fresh load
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
      log(e.getErrorMessage ?? '');
      emit(
        state.copyWith(
          getPostApiStatus: ApiStatus.failed,
          isLoadingMore: false,
        ),
      );
    }
  }

  void resetTheComment() {
    emit(
      state.copyWith(
        postComment: [],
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
    try {
      final response = await homeRespository.getOrgPostComment(postId: postId);
      final List<CommentModel> comments = parseComments(response);
      emit(
        state.copyWith(
          postComment: comments,
          commentController: TextEditingController(),
        ),
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  void getBloggerPostComment(String postId) async {
    try {
      final response = await homeRespository.getBlogsPostComment(
        postId: postId,
      );
      final List<CommentModel> comments = parseComments(response);
      emit(
        state.copyWith(
          postComment: comments,
          commentController: TextEditingController(),
        ),
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
    }
  }

  /// [isPostById] marks a send from the post-detail screen, where the count to
  /// bump lives on `state.postById` rather than in the feed list — matching
  /// postComment. Defaults to false, so feed callers are unaffected.
  void postOrgsComment({required String postId, bool isPostById = false}) async {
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
      if (isPostById) {
        final updatedPost = state.postById?.copyWith(
          commentCount: (state.postById?.commentCount ?? 0) + 1,
        );
        emit(state.copyWith(postById: updatedPost));
      } else {
        List<CommonPostWidgetDetails>? updatedPosts =
            state.userPostModel?.map((post) {
              if (post.postId == postId) {
                return post.copyWith(
                  commentCount: (post.commentCount ?? 0) + 1,
                );
              }
              return post;
            }).toList();
        emit(state.copyWith(userPostModel: updatedPosts));
        navigatorKey.currentContext?.read<ProfileCubit>().updateCommentCount(
          postId,
        );
      }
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

  void roleBasedAccess({
    bool lodeMore = false,
    required bool isUserProfileNeedToCall,
  }) async {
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
    final travelMode = await SecureStorage.instance.readBool(
      AppStrings.travelMode,
    );
    // Deliberately does NOT reset distanceRange. It used to pass
    // `distanceRange: 15` here, which threw away the user's chosen radius on
    // every call — and this runs on feed pagination, after creating a post,
    // after editing a profile, and ~20 other places. Worse than a slider
    // snapping back: the reset landed before the fetches below, so the next
    // page was actually requested at 15 km while the user had asked for 20,
    // quietly dropping posts between the two. The initial 15 comes from
    // HomeState.init(); onTraveledModeOn still clears it on purpose when
    // travel mode is toggled.
    emit(state.copyWith(isTraveledMode: travelMode));
    Future.delayed(Duration(seconds: 2));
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

  void getUserOrganizationPost({bool loadMore = false}) async {
    if (loadMore && (!state.hasMore || state.isLoadingMore)) return;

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

      final page = normalizeFeedResponse(response);

      if (page.suggestions != null) {
        emit(
          state.copyWith(
            suggestionPostsModel: page.suggestions,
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
                  ? [...state.userPostModel ?? [], ...newPosts] // append
                  : newPosts, // fresh load
          hasMore: page.hasMore,
          nextCursor: page.nextCursor,
          isLoadingMore: false,
          suggestionPostsModel: [],
        ),
      );
    } catch (e) {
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
  }) {
    emit(
      state.copyWith(
        secondaryUserType: userType,
        tabIndex: 1,
        categoryIndex: 0,
        backUserType: userType,
      ),
    );
    roleBasedAccess(isUserProfileNeedToCall: isUserProfileNeedToCall);
  }

  void getUserBloggerPost({bool loadMore = false}) async {
    if (loadMore && (!state.hasMore || state.isLoadingMore)) return;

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

      final page = normalizeFeedResponse(response);

      if (page.suggestions != null) {
        emit(
          state.copyWith(
            suggestionPostsModel: page.suggestions,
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
                  ? [...state.userPostModel ?? [], ...newPosts] // append
                  : newPosts, // fresh load
          hasMore: page.hasMore,
          nextCursor: page.nextCursor,
          isLoadingMore: false,
        ),
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(
        state.copyWith(
          getPostApiStatus: ApiStatus.failed,
          isLoadingMore: false,
        ),
      );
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

  void onTraveledModeOn() async {
    emit(
      state.copyWith(
        isTraveledMode: !state.isTraveledMode,
        turnedOnTravelMode: !state.isTraveledMode,
        categoryIndex: 0,
        distanceRange: 15,
        travelNotification: [],
      ),
    );
    await SecureStorage.instance.saveBool(
      AppStrings.travelMode,
      state.isTraveledMode,
    );
    if (!state.isTraveledMode) {
      roleBasedAccess(isUserProfileNeedToCall: false);
      await SecureStorage.instance.delete(AppStrings.lat);
      await SecureStorage.instance.delete(AppStrings.long);
    }
  }

  void getTravelModeBloggerPost({
    double? lat,
    double? long,
    bool loadMore = false,
  }) async {
    if (loadMore && (!state.hasMore || state.isLoadingMore)) return;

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

      final page = normalizeFeedResponse(response);

      if (page.suggestions != null) {
        emit(
          state.copyWith(
            suggestionPostsModel: page.suggestions,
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
                  ? [...state.userPostModel ?? [], ...newPosts] // append
                  : newPosts, // fresh load
          hasMore: page.hasMore,
          nextCursor: page.nextCursor,
          isLoadingMore: false,
          suggestionPostsModel: [],
          turnedOnTravelMode: false,
        ),
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
      emit(
        state.copyWith(
          getPostApiStatus: ApiStatus.failed,
          isLoadingMore: false,
        ),
      );
    }
  }

  void getTravelModeUserPost({bool loadMore = false}) async {
    if (loadMore && (!state.hasMore || state.isLoadingMore)) return;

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

      final page = normalizeFeedResponse(response);

      if (page.suggestions != null) {
        emit(
          state.copyWith(
            suggestionPostsModel: page.suggestions,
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
                  ? [...state.userPostModel ?? [], ...newPosts] // append
                  : newPosts, // fresh load
          hasMore: page.hasMore,
          nextCursor: page.nextCursor,
          isLoadingMore: false,
          suggestionPostsModel: [],
          turnedOnTravelMode: false,
        ),
      );
    } catch (e) {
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

  void getTravelModeOrganizationPost({
    String? selectedDate,
    bool loadMore = false,
  }) async {
    if (loadMore && (!state.hasMore || state.isLoadingMore)) return;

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

      final page = normalizeFeedResponse(response);

      if (page.suggestions != null) {
        emit(
          state.copyWith(
            suggestionPostsModel: page.suggestions,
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
                  ? [...state.userPostModel ?? [], ...newPosts] // append
                  : newPosts, // fresh load
          hasMore: page.hasMore,
          nextCursor: page.nextCursor,
          isLoadingMore: false,
          suggestionPostsModel: [],
          turnedOnTravelMode: false,
        ),
      );
    } catch (e) {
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

  /// Runs the Explore search (works in both normal and travel mode). Call with
  /// [isLoadMore] true from the results list's scroll listener to append the
  /// next page. The backend paginates via offset/limit — previously only
  /// offset 0 was fetched, so matches beyond the first page were never shown.
  void onSearch({bool isLoadMore = false}) async {
    final query = state.searchController.text.trim();
    if (query.isEmpty) return;

    if (isLoadMore) {
      // Nothing more, already loading, or the query changed underneath us.
      if (!state.searchHasMore ||
          state.searchLoadingMore ||
          state.searchQuery != query) {
        return;
      }
      emit(state.copyWith(searchLoadingMore: true));
    } else {
      emit(
        state.copyWith(
          getPostApiStatus: ApiStatus.loading,
          searchPage: 0,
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
        if (state.searchController.text.trim() != query) {
          if (isLoadMore && state.searchLoadingMore) {
            emit(state.copyWith(searchLoadingMore: false));
          }
          return;
        }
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
            getPostApiStatus: ApiStatus.success,
            exploreResult: combined,
            searchPage: page,
            searchHasMore: hasMore,
            searchLoadingMore: false,
          ),
        );
      } catch (e) {
        log(e.getErrorMessage ?? '');
        if (isLoadMore) {
          // Keep the already-loaded results; just stop the footer spinner.
          emit(state.copyWith(searchLoadingMore: false));
        } else {
          emit(
            state.copyWith(
              getPostApiStatus: ApiStatus.failed,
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
    appDeBouncer(() {
      onSearch();
    });
  }

  /// Resets the Explore search field and results so the screen opens fresh
  /// every time (the search text + results otherwise persist in the cubit
  /// across navigation).
  void clearExploreSearch() {
    state.searchController.clear();
    emit(
      state.copyWith(
        exploreResult: [],
        getPostApiStatus: ApiStatus.int,
        searchPage: 0,
        searchHasMore: false,
        searchLoadingMore: false,
        searchQuery: '',
      ),
    );
  }

  void followUser({
    required String bloggerId,
    required bool isFollow,
    required int index,
    required bool fromPostByIdScreen,
  }) async {
    if (fromPostByIdScreen) {
      final updatedPost = state.postById?.copyWith(isFollowed: isFollow);
      emit(state.copyWith(postById: updatedPost));
    } else {
      List<CommonPostWidgetDetails> posts = List.of(state.userPostModel ?? []);

      // Update all posts with the same bloggerId
      posts =
          posts.map((post) {
            if (post.userId == bloggerId) {
              return post.copyWith(isFollowed: isFollow);
            }
            return post;
          }).toList();

      // Emit the updated state immediately
      emit(state.copyWith(userPostModel: posts));
    }

    try {
      await homeRespository.followUser(userId: bloggerId, isFollow: isFollow);
    } catch (e) {
      log(e.getErrorMessage ?? '');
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
        postType: postTypes(),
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
  void reportUser({
    required ReportEntityType entityType,
    required String entityId,
    required String reportingReason,
  }) {
    if (entityId.isEmpty) {
      log('Report skipped: no id for ${entityType.value}');
      return;
    }
    try {
      homeRespository.reportUser(
        entityId: entityId,
        entityType: entityType.value,
        reportingEntity: _reportingEntity,
        reportingEntityId: myEntityId,
        reportingReason: reportingReason,
      );
    } catch (e) {
      log(e.getErrorMessage ?? '');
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

      if (isPostById) {
        final current = state.postById?.commentCount ?? 0;
        final next = current - removed;
        final updatedPost = state.postById?.copyWith(
          commentCount: next < 0 ? 0 : next,
        );
        emit(state.copyWith(postById: updatedPost));
      } else if (targetPostId.isNotEmpty) {
        final updatedPosts =
            state.userPostModel?.map((post) {
              if (post.postId == targetPostId) {
                final next = (post.commentCount ?? 0) - removed;
                return post.copyWith(commentCount: next < 0 ? 0 : next);
              }
              return post;
            }).toList();
        emit(state.copyWith(userPostModel: updatedPosts));
        navigatorKey.currentContext?.read<ProfileCubit>().updateCommentCount(
          targetPostId,
          delta: -removed,
        );
      }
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

  /// GET /orgs/get_verified_status — organization accounts (e.g. home feed banner).
  Future<void> fetchOrgVerifiedStatus() async {
    if (state.userType != UserType.organization) {
      emit(
        state.copyWith(
          orgIsVerified: null,
          orgVerifiedApiStatus: ApiStatus.int,
        ),
      );
      return;
    }
    emit(state.copyWith(orgVerifiedApiStatus: ApiStatus.loading));
    try {
      final response = await homeRespository.getOrgVerifiedStatus();
      final map = response is Map<String, dynamic> ? response : null;
      final verified = map?['is_verified'] == true;
      emit(
        state.copyWith(
          orgIsVerified: verified,
          orgVerifiedApiStatus: ApiStatus.success,
        ),
      );
    } catch (e, st) {
      log('fetchOrgVerifiedStatus: $e', stackTrace: st);
      emit(
        state.copyWith(
          orgIsVerified: null,
          orgVerifiedApiStatus: ApiStatus.failed,
        ),
      );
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
    if (state.commentController.text.isNotEmpty) {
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

  void postDetailsById(String id) async {
    emit(state.copyWith(postByIdApiStatus: ApiStatus.loading));

    try {
      final response = await homeRespository.postDetailsById(
        postId: id,
        apiEndPoint:
            state.userType == UserType.user
                ? ApiRoute.postByUserId
                : state.userType == UserType.blogger
                ? ApiRoute.postByBlogId
                : ApiRoute.postByOrgsId,
      );

      if (response is! Map<String, dynamic>) {
        throw Exception("Invalid API response: Expected a map");
      }

      // Parse full response
      final postById = PostById.fromJson(response);

      // Extract first post
      final post = postById.posts?.firstOrNull;
      if (post == null) throw Exception("Post not found");

      final resolvedPostType = _resolveApiPostType(
        type: post.type,
        bloggerHandle: post.bloggerHandle,
        bloggerId: post.bloggerId,
        organizationHandle: post.organizationHandle,
        organizationId: post.organizationId,
      );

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

        userId: post.userId ?? post.bloggerId ?? post.organizationId ?? '',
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
        isFollowed: post.userIsFollow,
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
              resolvedPostType == 'blogger'
                  ? UserType.blogger
                  : resolvedPostType == 'organization'
                  ? UserType.organization
                  : state.secondaryUserType,
        ),
      );
      loadCommentsForPost(userPostModel);
    } catch (e) {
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
