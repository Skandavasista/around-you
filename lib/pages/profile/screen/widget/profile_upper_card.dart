import 'package:around_you/pages/profile/screen/following_users_v2.dart';
import 'package:around_you/pages/profile/screen/followers_users_v2.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProfileUpperCard extends StatelessWidget {
  final bool myProfile;
  final bool isUserPost;
  final bool isBloggerProfile;
  final bool isOrganizationProfile;
  const ProfileUpperCard({
    super.key,
    required this.myProfile,
    required this.isUserPost,
    this.isBloggerProfile = false,
    this.isOrganizationProfile = false,
  });

  // Set to false to restore live statistics.
  static const bool showDemoData = false;
  static const green = Color(0xFF32B526);
  static const panel = Color(0xFF121212);
  static const line = Color(0xFF2B2B2D);

  @override
  Widget build(BuildContext context) => BlocBuilder<ProfileCubit, ProfileState>(
    builder: (context, state) {
      final isUser = !isBloggerProfile && !isOrganizationProfile;
      final header = isUser ? state.v2Header : const <String, dynamic>{};
      String? field(String key) => header[key]?.toString();
      final tags = header['tags'];
      final badge = tags is List ? tags.whereType<String>().where((tag) => tag.trim().isNotEmpty).join(' · ') : '';
      final blogger = state.bloggerProfileModel?.profile?.firstOrNull;
      final org = state.organizationProfileModel?.profile?.firstOrNull;
      final followingStatus = isOrganizationProfile ? org?.isFollowing : header['is_following'];
      final uid = FirebaseAuth.instance.currentUser?.uid;
      final targetId = isOrganizationProfile ? org?.organizationId : header['user_id'];
      final ownProfile = myProfile || (uid != null && uid == targetId);
      final canFollow = !ownProfile && !isBloggerProfile && uid != null &&
          targetId != null && context.watch<HomeCubit>().state.userType == UserType.user;
      final name =
          isBloggerProfile
              ? (blogger?.bloggerName ?? '')
              : isOrganizationProfile
              ? (org?.organizationName ?? '')
              : (field('full_name') ?? '');
      final handle =
          isBloggerProfile
              ? (blogger?.bloggerHandle ?? '')
              : isOrganizationProfile
              ? (org?.organizationHandle ?? '')
              : (field('username') ?? '');
      final pic =
          isBloggerProfile
              ? (blogger?.profilePic ?? '')
              : isOrganizationProfile
              ? (org?.profilePic ?? '')
              : (field('profile_pic') ?? '');
      final display =
          name.trim().isNotEmpty
              ? name.trim()
              : handle.trim().isNotEmpty
              ? handle.trim()
              : 'User';
      final posts =
          isBloggerProfile
              ? (blogger?.totalPosts ?? 0)
              : isOrganizationProfile
              ? org?.totalPosts
              : header['number_of_posts'];
      final following =
          isBloggerProfile
              ? null
              : isOrganizationProfile
              ? null
              : header['following'];
      final followers = isBloggerProfile ? blogger?.followers : isOrganizationProfile ? org?.followers : header['followers'];
      final verified = isOrganizationProfile && org?.orgIsVerified == true;
      return Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF163A1A),
                      border: Border.all(color: green, width: 1.6),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: ImageLoader.profileAvatar(pic, width: 76, height: 76),
                  ),
                  if (badge.isNotEmpty) const Positioned(
                    bottom: -2,
                    right: -2,
                    child: CircleAvatar(
                      radius: 11,
                      backgroundColor: Color(0xFF2477EA),
                      child: Icon(Icons.star, size: 12, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 11),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    display,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (verified || showDemoData)
                  const Padding(
                    padding: EdgeInsets.only(left: 5),
                    child: Icon(Icons.verified, color: green, size: 15),
                  ),
              ],
            ),
            if (handle.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Center(
                  child: Text(
                    '@${handle.replaceFirst(RegExp(r'^@'), '')}',
                    style: const TextStyle(
                      color: Color(0xFF9EA0A5),
                      fontSize: 11,
                    ),
                  ),
                ),
              ),
            if (badge.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(top: 4),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.workspace_premium,
                        color: Color(0xFF3B9BFF),
                        size: 12,
                      ),
                      SizedBox(width: 4),
                      Text(
                        badge,
                        style: TextStyle(
                          color: Color(0xFF3B9BFF),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (isUser && state.v2HeaderStatus == ApiStatus.failed)
              const Center(child: Text('Unable to load profile statistics', style: TextStyle(color: Colors.white70, fontSize: 11))),
            const SizedBox(height: 12),
            if (canFollow) SizedBox(
              height: 34,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      showDemoData ? green : (myProfile ? panel : green),
                  disabledBackgroundColor:
                      showDemoData ? green : (myProfile ? panel : green),
                  foregroundColor:
                      showDemoData
                          ? Colors.black
                          : (myProfile ? Colors.white70 : Colors.black),
                  disabledForegroundColor:
                      showDemoData
                          ? Colors.black
                          : (myProfile ? Colors.white70 : Colors.black),
                  shape: const StadiumBorder(),
                  padding: EdgeInsets.zero,
                ),
                onPressed: followingStatus is bool &&
                    (isOrganizationProfile ? state.apiStatus == ApiStatus.success : state.v2HeaderStatus == ApiStatus.success)
                    ? () {
                        final cubit = context.read<ProfileCubit>();
                        if (isOrganizationProfile) {
                          cubit.toggleOrganizationFollowV2();
                        } else {
                          cubit.toggleProfileFollowV2();
                        }
                      } : null,
                child: Text(
                  showDemoData
                      ? 'Follow'
                      : (myProfile ? 'Your profile' : followingStatus == true ? 'Following' : followingStatus == false ? 'Follow' : '—'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 11),
            Container(
              decoration: BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: line),
              ),
              padding: const EdgeInsets.fromLTRB(8, 13, 8, 10),
              child: Column(
                children: [
                  Row(
                    children: [
                      _Stat('Posts', posts?.toString() ?? '—'),
                      _Stat(
                        'Followers',
                        followers?.toString() ?? '—',
                        onTap: ownProfile && isUser && uid != null &&
                                context.read<HomeCubit>().state.userType == UserType.user
                            ? () async {
                                final cubit = context.read<ProfileCubit>();
                                await Navigator.of(context).push(MaterialPageRoute(
                                  builder: (_) => FollowersUsersV2(ownerUid: uid),
                                ));
                                if (!cubit.isClosed) cubit.loadProfileHeaderV2();
                              }
                            : null,
                      ),
                      if (!isOrganizationProfile) _Stat(
                        'Following',
                        following?.toString() ?? '—',
                        onTap:
                            myProfile && isUser
                                ? () async {
                                    final cubit = context.read<ProfileCubit>();
                                    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const FollowingUsersV2()));
                                    if (!cubit.isClosed) cubit.loadProfileHeaderV2();
                                  }
                                : myProfile && !isUser
                                ? () => AppRoutes.appRouter.push(
                                  Routes.followedBlogger,
                                )
                                : null,
                      ),
                      _Stat(
                        'Maps opens',
                        (isOrganizationProfile ? org?.mapsOpens?.toString() : field('map_opens')) ?? '—',
                        accent: true,
                      ),
                      _Stat('Views earned', (isOrganizationProfile ? org?.views?.toString() : field('views')) ?? '—'),
                    ],
                  ),
                  const SizedBox(height: 11),
                  const Divider(color: line, height: 1),
                  const SizedBox(height: 8),
                  const Text(
                    'Maps opens: people who tapped Directions on these posts. Views earned: times these posts were viewed in the feed.',
                    style: TextStyle(
                      color: Color(0xFFB7B7BE),
                      fontSize: 9,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 11),
            if (myProfile && isUser) Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.campaign_outlined, color: green, size: 17),
                      SizedBox(width: 7),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Promotion invitations',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Coming soon',
                              style: TextStyle(
                                color: Color(0xFF92929A),
                                fontSize: 9,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.lock_outline,
                        color: Color(0xFF92929A),
                        size: 13,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Monthly Amazon vouchers for the Top 3 creators starting January 19, with exclusive brand invitations and collaboration opportunities coming soon!',
                    style: TextStyle(
                      color: Color(0xFFE2E2E5),
                      fontSize: 10,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 9),
                  const _ProfileLiveNotifyButton(),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Uses the authenticated user's notification preference, not profile stats.
class _ProfileLiveNotifyButton extends StatefulWidget {
  const _ProfileLiveNotifyButton();

  @override
  State<_ProfileLiveNotifyButton> createState() => _ProfileLiveNotifyButtonState();
}

class _ProfileLiveNotifyButtonState extends State<_ProfileLiveNotifyButton> {
  bool? _notify;
  bool _busy = false;
  bool _refreshing = false;
  bool _wasCurrent = false;
  bool _reloadPending = false;
  static const _green = Color(0xFF32B526);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final current = ModalRoute.of(context)?.isCurrent ?? true;
    if (current && !_wasCurrent) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _wasCurrent) _loadNotify();
      });
    }
    _wasCurrent = current;
  }

  Future<void> _loadNotify() async {
    if (_busy) { _reloadPending = true; return; }
    final repo = context.read<ProfileCubit>().profileRepository;
    setState(() { _busy = true; _refreshing = true; });
    try {
      final value = await repo.getLiveNotifyV2();
      debugPrint('[LIVE_NOTIFY] profile GET notify=$value');
      if (mounted) setState(() => _notify = value);
    } catch (_) {
      // Preserve the last confirmed preference on a background refresh error.
      debugPrint('[LIVE_NOTIFY] profile refresh failed');
    } finally {
      _finish();
    }
  }

  void _finish() {
    if (!mounted) return;
    setState(() { _busy = false; _refreshing = false; });
    if (_reloadPending) {
      _reloadPending = false;
      if (_wasCurrent) _loadNotify();
    }
  }

  Future<void> _toggle() async {
    if (_busy) return;
    final previous = _notify;
    if (previous == null) { await _loadNotify(); return; }
    final repo = context.read<ProfileCubit>().profileRepository;
    setState(() => _busy = true);
    try {
      final confirmed = await repo.setLiveNotifyV2(!previous);
      debugPrint('[LIVE_NOTIFY] profile PUT requested=${!previous} confirmed=$confirmed');
      if (!mounted) return;
      setState(() => _notify = confirmed);
      if (confirmed == previous) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Notification preference was not changed. Please retry.'),
        ));
      }
    } catch (_) {
      if (mounted) {
        // A failed response may still have reached the server; recheck.
        setState(() => _notify = null);
        _reloadPending = true;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Unable to update notification preference. Please retry.'),
        ));
      }
    } finally {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final registered = _notify == true;
    return Semantics(
      button: true,
      enabled: !_busy,
      hint: registered ? 'Tap to turn off notifications' : null,
      child: InkWell(
        onTap: _busy ? null : _toggle,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 32),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          decoration: BoxDecoration(
            border: Border.all(color: registered ? _green : const Color(0xFF2B2B2D)),
            borderRadius: BorderRadius.circular(8),
            color: registered ? const Color(0xFF173019) : const Color(0xFF1B1B1B),
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (registered) ...[
              const Icon(Icons.check_circle_outline, color: _green, size: 16),
              const SizedBox(width: 6),
            ],
            Flexible(child: Text(
              (_busy && (!_refreshing || _notify == null)) ? 'Please wait…' : registered
                  ? "Thank You! We'll notify you when it's live."
                  : _notify == null ? 'Retry notification preference' : "Notify me when it's Live",
              textAlign: TextAlign.center,
              style: TextStyle(color: registered ? _green : Colors.white,
                fontSize: 10, fontWeight: FontWeight.w700),
            )),
          ]),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value, {this.accent = false, this.onTap});
  final String label, value;
  final bool accent;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            style: TextStyle(
              color: accent ? ProfileUpperCard.green : Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: const TextStyle(
              color: Color(0xFFB8B8C0),
              fontSize: 8,
              height: 1.15,
            ),
          ),
        ],
      ),
    ),
  );
}
