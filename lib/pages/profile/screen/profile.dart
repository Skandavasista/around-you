import 'package:around_you/constants/image_path.dart';
import 'package:around_you/pages/bottom_navigation/domain/botton_navigation_cubit.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/constants/constants.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/pages/profile/screen/widget/profile_upper_card.dart';
import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/widgets/category_tags_row.dart';
import 'package:around_you/shared/widgets/common_post_widget.dart';
import 'package:around_you/shared/widgets/empty_data_widget.dart';
import 'package:around_you/shared/widgets/loader/gradient_loader.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:around_you/shared/video_s.dart';

class ProfileParms {
  final String? userId;
  final String? bloggerId;
  final String? organizationId;
  final bool? myProfile;

  ProfileParms({
    this.bloggerId,
    this.organizationId,
    this.userId,
    this.myProfile,
  });
}

// Each profile route owns its post list, header and pagination. A nested
// profile opened from a comment must never overwrite the parent route.
class MyProfile extends StatelessWidget {
  final ProfileParms profileParms;
  const MyProfile({super.key, required this.profileParms});

  @override
  Widget build(BuildContext context) {
    final p = profileParms;
    return BlocProvider<ProfileCubit>(
      key: ValueKey((p.userId, p.bloggerId, p.organizationId, p.myProfile)),
      create: (_) => _RouteProfileCubit(),
      child: _ProfilePage(profileParms: p),
    );
  }
}

// Older profile repository methods can finish after the route has closed.
// Ignore those late state updates on the disposed route only.
class _RouteProfileCubit extends ProfileCubit {
  @override
  void emit(ProfileState state) {
    if (!isClosed) super.emit(state);
  }
}

class _ProfilePage extends StatefulWidget {
  final ProfileParms profileParms;
  const _ProfilePage({required this.profileParms});

  @override
  State<_ProfilePage> createState() => _MyProfileState();
}

class _MyProfileState extends State<_ProfilePage> {
  // Preview only: disable to return to real posts.
  static const bool showDemoData = false;
  final ScrollController _scrollController = ScrollController();

  /// The id being viewed, picking the first NON-EMPTY of user/blogger/org.
  /// The unused ids arrive as empty strings (not null), so a `??` chain would
  /// wrongly stop at the first empty value instead of falling through.
  String get _effectiveProfileId {
    final p = widget.profileParms;
    if (p.userId?.isNotEmpty == true) return p.userId!;
    if (p.bloggerId?.isNotEmpty == true) return p.bloggerId!;
    if (p.organizationId?.isNotEmpty == true) return p.organizationId!;
    return '';
  }

  /// 👇 SAME AS HOMESCREEN LOGIC
  bool _postPreviewOpen = false;

  @override
  void initState() {
    super.initState();

    final p = widget.profileParms;
    final cubit = context.read<ProfileCubit>();
    if (p.userId?.isNotEmpty == true) {
      cubit.loadProfileHeaderV2(userId: p.myProfile == true ? null : p.userId);
      cubit.onSelectedCategory(selectedIndex: 0, userId: p.userId!, isUser: true);
    } else if (p.bloggerId?.isNotEmpty == true) {
      cubit.onSelectedCategory(selectedIndex: 0, userId: p.bloggerId!, isBlogger: true);
    } else if (p.organizationId?.isNotEmpty == true) {
      cubit.onSelectedCategory(selectedIndex: 0, userId: p.organizationId!, isOrganization: true);
    } else {
      cubit.loadProfileHeaderV2();
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        cubit.onSelectedCategory(selectedIndex: 0, userId: uid, isUser: true);
      } else {
        cubit.getUserProfile();
      }
    }

    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_postPreviewOpen || !_scrollController.hasClients) return;
    if (_scrollController.position.extentAfter <= 200) _loadMorePosts();
  }

  void _loadMorePosts() {
    if (!mounted) return;
    final cubit = context.read<ProfileCubit>();
    final state = cubit.state;

    if (state.hasMore && !state.isLoadingMore &&
        state.apiStatus != ApiStatus.loading) {
      if (widget.profileParms.userId?.isNotEmpty == true) {
        cubit.getUserProfileById(
          userId: widget.profileParms.userId ?? '',
          isLoadMore: true,
        );
      } else if (widget.profileParms.bloggerId?.isNotEmpty == true) {
        cubit.getBloggerProfile(
          bloggerId: widget.profileParms.bloggerId ?? '',
          isLoadMore: true,
        );
      } else if (widget.profileParms.organizationId?.isNotEmpty == true) {
        cubit.getOrganizationProfile(
          widget.profileParms.organizationId ?? '',
          isLoadMore: true,
        );
      } else {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null) cubit.getUserProfileById(userId: uid, isLoadMore: true);
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkModeOn;
    return Scaffold(
      backgroundColor: const Color(0xFF080808),
      appBar: AppBar(
        backgroundColor: const Color(0xFF080808),
        elevation: 0,
        centerTitle: true,
        title: Text(
          widget.profileParms.organizationId?.isNotEmpty == true ? 'Organization Profile' : 'User Profile',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            size: 18,
            color: Colors.white,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.more_horiz, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, state) {
            if (!showDemoData && state.apiStatus.isLoading) {
              return Center(child: GradientCircularProgressIndicator());
            }

            return SingleChildScrollView(
              controller: _scrollController,
              child: Column(
                children: [
                  ProfileUpperCard(
                    myProfile:
                        widget.profileParms.myProfile ??
                        (widget.profileParms.userId?.isNotEmpty != true &&
                            widget.profileParms.bloggerId?.isNotEmpty != true &&
                            widget.profileParms.organizationId?.isNotEmpty !=
                                true),
                    isUserPost:
                        widget.profileParms.userId?.isNotEmpty == true ||
                        (widget.profileParms.bloggerId?.isNotEmpty != true &&
                            widget.profileParms.organizationId?.isNotEmpty !=
                                true),
                    isBloggerProfile:
                        widget.profileParms.bloggerId?.isNotEmpty == true,
                    isOrganizationProfile:
                        widget.profileParms.organizationId?.isNotEmpty == true,
                  ),

                  const Padding(
                    padding: EdgeInsets.fromLTRB(14, 12, 14, 8),
                    child: Row(
                      children: [
                        Text(
                          'Spots reviewed',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Spacer(),
                        Text(
                          'Newest first',
                          style: TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),
                  if (showDemoData)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: 6,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: 4,
                              mainAxisSpacing: 4,
                              childAspectRatio: 1.05,
                            ),
                        itemBuilder:
                            (context, index) => Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: const Color(0xFF202022),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                index == 1 || index == 5
                                    ? '[Video]'
                                    : '[Photo]',
                                style: const TextStyle(
                                  color: Color(0xFF909099),
                                  fontSize: 10,
                                ),
                              ),
                            ),
                      ),
                    )
                  else if (state.categoryApiStatus.isLoading)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (state.apiStatus == ApiStatus.failed)
                    const Padding(padding: EdgeInsets.all(24), child: Text('Unable to load posts', style: TextStyle(color: Colors.white70)))
                  else if (state.userPostModel.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: Text(
                          'No spots reviewed yet',
                          style: TextStyle(
                            color: Color(0xFF9CA3AF),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: state.userPostModel.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 3,
                              crossAxisSpacing: 4,
                              mainAxisSpacing: 4,
                              childAspectRatio: 1.05,
                            ),
                        itemBuilder: (context, index) {
                          final post = state.userPostModel[index];
                          final media = (post.midea ?? const <String>[])
                              .map((url) => url.trim())
                              .where((url) => url.isNotEmpty)
                              .toList();
                          final caption = post.caption?.trim() ?? '';
                          final captionOnly = media.isEmpty && caption.isNotEmpty;
                          final url = media.isNotEmpty ? media.first : '';
                          final path =
                              Uri.tryParse(url)?.path.toLowerCase() ?? '';
                          final isVideo =
                              path.endsWith('.mp4') ||
                              path.endsWith('.mov') ||
                              path.endsWith('.webm') ||
                              path.endsWith('.mkv') ||
                              path.endsWith('.m4v');
                          return InkWell(
                            onTap: () async {
                              await _openProfilePosts(post);
                            },
                            child: Container(
                              clipBehavior: Clip.antiAlias,
                              decoration: BoxDecoration(
                                color: captionOnly
                                    ? (isDark ? const Color(0xFF111C12) : const Color(0xFFF0F7EF))
                                    : const Color(0xFF1C1C1E),
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(color: captionOnly
                                    ? (isDark ? const Color(0xFF29452A) : const Color(0xFFD0E5CE))
                                    : const Color(0xFF55555A)),
                              ),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (captionOnly)
                                    _CaptionGridPreview(caption: caption, isDark: isDark)
                                  else if (url.isNotEmpty && !isVideo)
                                    Image.network(
                                      url,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (_, __, ___) => const Center(
                                            child: Icon(
                                              Icons.broken_image_outlined,
                                              color: Colors.white38,
                                            ),
                                          ),
                                    )
                                  else if (isVideo && !_postPreviewOpen)
                                    IgnorePointer(
                                      child: MediaPreview(
                                        key: ValueKey('profile-video-${post.postId}-$url'),
                                        url: url,
                                        autoPlay: false,
                                        showController: false,
                                        mutedPreview: true,
                                      ),
                                    )
                                  else
                                    Center(
                                      child: Icon(
                                        isVideo
                                            ? Icons.play_circle_outline
                                            : Icons.image_outlined,
                                        color: Colors.white38,
                                        size: 25,
                                      ),
                                    ),
                                  if (isVideo)
                                    const Positioned(
                                      top: 5,
                                      right: 5,
                                      child: Icon(
                                        Icons.videocam,
                                        color: Colors.white,
                                        size: 15,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  if (!showDemoData && state.isLoadingMore)
                    const Center(child: GradientCircularProgressIndicator()),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _openProfilePosts(CommonPostWidgetDetails selected) async {
    if (_postPreviewOpen) return;
    final cubit = context.read<ProfileCubit>();
    final centerKey = GlobalKey();
    setState(() => _postPreviewOpen = true);
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        enableDrag: false,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        builder: (sheetContext) => SizedBox.expand(
          child: BlocProvider.value(
            value: cubit,
            child: Scaffold(
              backgroundColor: sheetContext.isDarkModeOn
                  ? const Color(0xFF080808) : Colors.white,
              appBar: AppBar(
                backgroundColor: sheetContext.isDarkModeOn
                    ? const Color(0xFF080808) : Colors.white,
                foregroundColor: sheetContext.isDarkModeOn
                    ? Colors.white : const Color(0xFF171717),
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                toolbarHeight: 52,
                centerTitle: true,
                title: const Text('Posts', style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w600,
                )),
                leading: IconButton(
                  tooltip: 'Close posts',
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                  onPressed: () => Navigator.of(sheetContext).pop(),
                ),
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(1),
                  child: Divider(height: 1, thickness: 1,
                    color: sheetContext.isDarkModeOn
                        ? const Color(0xFF242424) : const Color(0xFFE9E9E9)),
                ),
              ),
              body: SafeArea(
                top: false,
                child: BlocBuilder<ProfileCubit, ProfileState>(
                  builder: (feedContext, state) {
                    final posts = state.userPostModel;
                    if (posts.isEmpty) {
                      return const Center(child: Text('No posts available'));
                    }
                    final found = posts.indexWhere((p) =>
                      p.postId == selected.postId && p.userType == selected.userType);
                    final initial = found < 0 ? 0 : found;
                    Widget buildPost(CommonPostWidgetDetails post) {
                      final id = post.postId ?? '';
                      Future<void> like() async {
                        if (!await cubit.togglePreviewLike(id, post.userType) &&
                            feedContext.mounted) {
                          ScaffoldMessenger.of(feedContext).showSnackBar(
                            const SnackBar(content: Text('Could not update like. Please try again.')),
                          );
                        }
                      }
                      Future<void> save() async {
                        if (!await cubit.togglePreviewSave(id, post.userType) &&
                            feedContext.mounted) {
                          ScaffoldMessenger.of(feedContext).showSnackBar(
                            const SnackBar(content: Text('Could not update bookmark. Please try again.')),
                          );
                        }
                      }
                      final home = feedContext.read<HomeCubit>();
                      final author = post.userId ?? '';
                      final userViewer = home.state.userType == UserType.user;
                      final own = home.isMe(author);
                      Future<void> remove(bool block) async {
                        final ok = await cubit.removePreviewPost(id, post.userType, block: block);
                        if (!mounted) return;
                        if (ok && block && userViewer &&
                            home.state.userType == UserType.user &&
                            sheetContext.mounted &&
                            ModalRoute.of(sheetContext)?.isCurrent == true) {
                          final navigation = context.read<BottomNavigationCubit>();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Account blocked')),
                          );
                          navigation.selectedIndex();
                          Navigator.of(sheetContext).pop();
                          AppRoutes.appRouter.go(Routes.bottonNavigation);
                          debugPrint('[POST_ACTION] block confirmed; redirected to Home');
                          return;
                        }
                        if (!feedContext.mounted) return;
                        ScaffoldMessenger.of(feedContext).showSnackBar(SnackBar(content: Text(ok
                          ? (block ? 'Account blocked' : 'Post deleted')
                          : 'Unable to complete action. Please try again.')));
                      }
                      Future<void> follow(bool value) async {
                        if (!await cubit.setPreviewFollow(id, post.userType, value) && feedContext.mounted) {
                          ScaffoldMessenger.of(feedContext).showSnackBar(const SnackBar(content: Text('Unable to update following.')));
                        }
                      }
                      return CommonPostWidget(
                        key: ValueKey('${post.userType}:$id'),
                        commonPostWidgetDetails: post.userType == 'user' && state.v2Header['user_id'] == author && state.v2Header['is_following'] is bool
                            ? post.copyWith(isFollowed: state.v2Header['is_following'] as bool) : post,
                        enableRouting: true,
                        containProfileAvatar: true,
                        hidePostType: true,
                        compactProfilePreview: true,
                        onUpvote: id.isEmpty ? null : like,
                        onSave: id.isEmpty ? null : save,
                        onUnsave: id.isEmpty ? null : save,
                        deletePost: userViewer && own && post.userType == 'user' && id.isNotEmpty ? () => remove(false) : null,
                        onBlock: userViewer && !own && author.isNotEmpty && id.isNotEmpty ? () => remove(true) : null,
                        onFollow: userViewer && !own && author.isNotEmpty && id.isNotEmpty ? () => follow(true) : null,
                        onUnFollow: userViewer && !own && author.isNotEmpty && id.isNotEmpty ? () => follow(false) : null,
                      );
                    }
                    // The tapped post starts at the top. Earlier posts remain
                    // accessible by scrolling upward, later posts downward.
                    return NotificationListener<ScrollNotification>(
                      onNotification: (notification) {
                        if (notification.depth == 0 &&
                            (notification is ScrollUpdateNotification ||
                             notification is OverscrollNotification) &&
                            notification.metrics.extentAfter <= 200) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted && _postPreviewOpen) _loadMorePosts();
                          });
                        }
                        return false;
                      },
                      child: CustomScrollView(
                        center: centerKey,
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          SliverList(delegate: SliverChildBuilderDelegate(
                            (context, index) => buildPost(posts[initial - index - 1]),
                            childCount: initial,
                          )),
                          SliverList(
                            key: centerKey,
                            delegate: SliverChildBuilderDelegate(
                              (context, index) => buildPost(posts[initial + index]),
                              childCount: posts.length - initial,
                            ),
                          ),
                          if (state.isLoadingMore)
                            const SliverToBoxAdapter(child: Center(
                              child: GradientCircularProgressIndicator(),
                            )),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _postPreviewOpen = false);
    }
  }

  List<String> _profileCategoryLabels() {
    if (widget.profileParms.bloggerId?.isNotEmpty == true) {
      return CategoryTagsRow.bloggerLabels;
    }
    // if (widget.profileParms.organizationId?.isNotEmpty == true) {
    //   return CategoryTagsRow.organizationLabels;
    // }
    return CategoryTagsRow.userLabels;
  }

  List<String> _profileCategoryImages() {
    if (widget.profileParms.bloggerId?.isNotEmpty == true) {
      return CategoryTagsRow.bloggerCategoryImages;
    }
    // if (widget.profileParms.organizationId?.isNotEmpty == true) {
    //   return CategoryTagsRow.organizationCategoryImages;
    // }
    return CategoryTagsRow.userCategoryImages;
  }
}


/// Compact text-only tile. The existing grid tap opens the full post.
class _CaptionGridPreview extends StatelessWidget {
  final String caption;
  final bool isDark;

  const _CaptionGridPreview({required this.caption, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final accent = isDark ? const Color(0xFF65BE58) : const Color(0xFF237A20);
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 100;
        final padding = compact ? 5.0 : 8.0;
        return Padding(
          padding: EdgeInsets.all(padding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: Icon(Icons.description_outlined, color: accent, size: 13),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, contentConstraints) {
                    const fontSize = 12.0;
                    const lineHeight = 1.2;
                    final scaledLineHeight = MediaQuery.textScalerOf(context)
                        .scale(fontSize) * lineHeight;
                    final lines = (contentConstraints.maxHeight / scaledLineHeight)
                        .floor().clamp(1, 4).toInt();
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(maxHeight: contentConstraints.maxHeight),
                        decoration: BoxDecoration(
                          border: Border(left: BorderSide(color: accent, width: 3)),
                        ),
                        padding: const EdgeInsets.only(left: 6),
                        child: Text(
                          caption,
                          maxLines: lines,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isDark ? Colors.white : const Color(0xFF18241A),
                            fontSize: fontSize,
                            height: lineHeight,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              if (!compact)
                Text('Text post', maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: accent, fontSize: 9)),
            ],
          ),
        );
      },
    );
  }
}
