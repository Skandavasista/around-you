import 'package:firebase_auth/firebase_auth.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:around_you/pages/profile/screen/profile.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LeadershipBoardParms {
  final String userId;
  final String profile;
  final String userName;
  final String fullName;
  LeadershipBoardParms({
    required this.fullName,
    required this.profile,
    required this.userId,
    required this.userName,
  });
}

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  static const bg = Color(0xFF090909);
  static const panel = Color(0xFF171717);
  static const green = Color(0xFF32B526);
  String _selected = 'monthly';
  int _request = 0;
  bool _loading = true, _failed = false;
  List<Map<String, dynamic>> _users = [];
  Map<String, dynamic> _you = {};
  final Set<String> _pending = {};
  bool? _notify;
  bool _notifyBusy = false;
  bool _wasCurrent = false;
  bool _notifyReloadPending = false;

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

  void _finishNotify() {
    if (!mounted) return;
    setState(() => _notifyBusy = false);
    if (_notifyReloadPending) {
      _notifyReloadPending = false;
      if (_wasCurrent) _loadNotify();
    }
  }

  Future<void> _loadNotify() async {
    if (_notifyBusy) { _notifyReloadPending = true; return; }
    setState(() => _notifyBusy = true);
    try {
      final value = await context.read<ProfileCubit>().profileRepository.getLiveNotifyV2();
      debugPrint('[LIVE_NOTIFY] leaderboard GET notify=$value');
      if (mounted) setState(() => _notify = value);
    } catch (_) {
      if (mounted) setState(() => _notify = null);
    } finally {
      _finishNotify();
    }
  }

  Future<void> _registerNotify() async {
    if (_notifyBusy) return;
    final previous = _notify;
    if (previous == null) { await _loadNotify(); return; }
    final repo = context.read<ProfileCubit>().profileRepository;
    setState(() => _notifyBusy = true);
    try {
      final confirmed = await repo.setLiveNotifyV2(!previous);
      debugPrint('[LIVE_NOTIFY] leaderboard PUT requested=${!previous} confirmed=$confirmed');
      if (!mounted) return;
      setState(() => _notify = confirmed);
      if (confirmed == previous) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Notification preference was not changed. Please retry.')));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _notify = null);
        _notifyReloadPending = true;
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Unable to update notification preference. Please retry.')));
      }
    } finally {
      _finishNotify();
    }
  }

  Future<void> _refresh() async {
    await Future.wait([_load(), _loadNotify()]);
  }


  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final request = ++_request;
    final period = _selected;
    setState(() { _loading = true; _failed = false; _users = []; _you = {}; });
    try {
      final data = await context.read<ProfileCubit>().profileRepository.getReachV2(period);
      final users = (data['creators'] as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final you = Map<String, dynamic>.from(data['you'] as Map);
      if (!mounted || request != _request) return;
      setState(() { _users = users; _you = you; _loading = false; });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(() { _loading = false; _failed = true; });
    }
  }

  Future<void> _follow(Map<String, dynamic> user) async {
    final id = user['user_id'] as String;
    if (_pending.contains(id)) return;
    final profile = context.read<ProfileCubit>();
    final home = context.read<HomeCubit>();
    final next = user['is_following'] != true;
    setState(() => _pending.add(id));
    try {
      await profile.profileRepository.followProfileV2(id, next);
      if (!home.isClosed) home.syncConfirmedFollow(id, 'user', next);
      if (!profile.isClosed) await profile.refreshAfterFeedFollow(id);
      if (mounted) await _load();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unable to update following. Please try again.')));
    } finally {
      if (mounted) setState(() => _pending.remove(id));
    }
  }

  Widget _followButton(Map<String, dynamic> user) {
    final id = user['user_id'];
    if (id is! String || id.isEmpty || id == FirebaseAuth.instance.currentUser?.uid) return const SizedBox.shrink();
    return TextButton(onPressed: _pending.contains(id) ? null : () => _follow(user), child: Text(user['is_following'] == true ? 'Following' : 'Follow', style: const TextStyle(color: green, fontSize: 11)));
  }

  String _name(Map<String, dynamic> u) => (u['full_name'] ?? u['username'] ?? '').toString();
  String _stats(Map<String, dynamic> u) => "${u['followers']} followers · ${u['maps']} maps · ${u['views']} views";
  Widget _at(int rank) {
    final matches = _users.where((u) => u['rank'] == rank);
    return matches.isEmpty ? const SizedBox.shrink() : _podium(matches.first);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: bg,
    appBar: AppBar(backgroundColor: bg, foregroundColor: Colors.white, centerTitle: true, title: const Text('Top creators', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
    bottomNavigationBar: _you.isEmpty ? null : _stickyRanking(),
    body: Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(12,4,12,10), child: Container(padding: const EdgeInsets.all(3), decoration: BoxDecoration(color: panel, borderRadius: BorderRadius.circular(12)), child: Row(children: [_period('Weekly','weekly'), _period('Monthly','monthly'), _period('All time','alltime')]))),
      if (_loading) const Expanded(child: Center(child: CircularProgressIndicator(color: green)))
      else if (_failed) Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(12,0,12,16), children: [_promotionRewards(), Center(child: TextButton(onPressed: _load, child: const Text('Unable to load rankings. Retry', style: TextStyle(color: green))))]))
      else Expanded(child: RefreshIndicator(onRefresh: _refresh, child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(12,0,12,16), children: [
        _promotionRewards(),
        if (_users.isEmpty) const Center(child: Text('No creators found', style: TextStyle(color: Colors.white70)))
        else ...[Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: _at(2)), const SizedBox(width: 6), Expanded(child: _at(1)), const SizedBox(width: 6), Expanded(child: _at(3))]), const SizedBox(height: 14), for (final u in _users.where((u) => (u['rank'] as num) > 3)) _ranking(u)],
      ]))),
    ]),
  );

  Widget _stickyRanking() => SafeArea(top: false, child: Container(margin: const EdgeInsets.all(10), padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: const Color(0xFF102B0E), borderRadius: BorderRadius.circular(12), border: Border.all(color: green)), child: Row(children: [Text(_you['rank'] == null ? 'Unranked' : "#${_you['rank']}", style: const TextStyle(color: green, fontWeight: FontWeight.bold)), const SizedBox(width: 8), Expanded(child: Text("You · ${_you['points_to_move_up']} points to move up", style: const TextStyle(color: Colors.white70, fontSize: 11))), Text('${_you['score']}', style: const TextStyle(color: green, fontWeight: FontWeight.bold))])));

  Widget _promotionRewards() {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: panel,
        border: Border.all(color: Colors.white10),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: const Color(0xFF173019), borderRadius: BorderRadius.circular(9)),
              child: const Icon(Icons.card_giftcard, color: green, size: 18),
            ),
            const SizedBox(width: 10),
            const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Monthly Amazon vouchers for the Top 3 creators starting January 19, with exclusive brand invitations and collaboration opportunities coming soon!', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
              SizedBox(height: 4),
              Text('COMING SOON', style: TextStyle(color: green, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: .6)),
            ])),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            _rewardTile('1st', '₹2,500', const Color(0xFFFFC84B)),
            const SizedBox(width: 6),
            _rewardTile('2nd', '₹1,500', const Color(0xFFBFC4CE)),
            const SizedBox(width: 6),
            _rewardTile('3rd', '₹1,000', const Color(0xFFCB874E)),
          ]),
          const SizedBox(height: 9),
          if (_notify == true)
            Semantics(
              button: true,
              enabled: !_notifyBusy,
              hint: 'Tap to turn off notifications',
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: _notifyBusy ? null : _registerNotify,
                child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
              decoration: BoxDecoration(
                color: const Color(0xFF173019),
                border: Border.all(color: green),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(Icons.check_circle_outline, color: green, size: 18),
                const SizedBox(width: 8),
                Flexible(child: Text(_notifyBusy ? 'Please wait…' : "Thank You! We'll notify you when it's live.", textAlign: TextAlign.center, style: const TextStyle(color: green, fontSize: 12, fontWeight: FontWeight.w700))),
              ]),
            )))
          else
            SizedBox(width: double.infinity, child: OutlinedButton(
              style: OutlinedButton.styleFrom(backgroundColor: const Color(0xFF202020), foregroundColor: Colors.white, side: const BorderSide(color: Colors.white12), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
              onPressed: _notifyBusy ? null : _registerNotify,
              child: Text(_notifyBusy ? 'Please wait…' : _notify == null ? 'Retry notification preference' : "Notify me when it's Live", textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
            )),
        ],
      ),
    );
  }

  Widget _rewardTile(String rank, String amount, Color medal) {
    return Expanded(child: Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 3),
      decoration: BoxDecoration(color: const Color(0xFF1C1C1C), borderRadius: BorderRadius.circular(8)),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.circle, color: medal, size: 6),
          const SizedBox(width: 4),
          Text(rank, style: const TextStyle(color: Colors.white70, fontSize: 10)),
        ]),
        const SizedBox(height: 3),
        Text(amount, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800)),
      ]),
    ));
  }

  Widget _period(String label, String index) {
    final active = index == _selected;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: () {
          if (_selected == index) return;
          setState(() => _selected = index);
          _load();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: active ? green : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: active ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  void _openProfile(String id) {
    AppRoutes.appRouter.push(
      Routes.profile,
      extra: ProfileParms(userId: id, bloggerId: '', organizationId: ''),
    );
  }

  Widget _avatar(String name, String url, double size, Color border) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: border, width: 2),
        color: const Color(0xFF15341A),
      ),
      child: ClipOval(
        child: ImageLoader.profileAvatar(url, width: size, height: size),
      ),
    );
  }

  Widget _podium(Map<String, dynamic> u) {
    final name = _name(u), image = (u['profile_pic'] ?? '').toString(), id = u['user_id'].toString();
    final rank = u['rank'] as int;
    final score = u['score'].toString();
    final medal =
        rank == 1
            ? const Color(0xFFFFCB45)
            : rank == 2
            ? const Color(0xFFC5C9D0)
            : const Color(0xFFCE8649);
    return InkWell(
      onTap: () => _openProfile(id),
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              _avatar(name, image, rank == 1 ? 62 : 54, medal),
              Positioned(
                bottom: -7,
                child: CircleAvatar(
                  radius: 10,
                  backgroundColor: medal,
                  child: Text(
                    '$rank',
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 10,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 3),
            decoration: BoxDecoration(
              color: panel,
              border: Border.all(color: rank == 1 ? green : Colors.white12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  score,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
                const Text(
                  'points',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white54, fontSize: 9),
                ),
                const SizedBox(height: 9),
                Text(_stats(u), textAlign: TextAlign.center, style: const TextStyle(color: Colors.white54, fontSize: 9)),
                _followButton(u),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ranking(Map<String, dynamic> u) {
    final name = _name(u), image = (u['profile_pic'] ?? '').toString(), id = u['user_id'].toString();
    final rank = u['rank'];
    return InkWell(
      onTap: () => _openProfile(id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: panel,
          border: Border.all(color: Colors.white12),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 20,
              child: Text(
                '$rank',
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            _avatar(name, image, 34, Colors.white12),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    _stats(u),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white54, fontSize: 10),
                  ),
                ],
              ),
            ),
            _followButton(u),
            Text('${u['score']}', style: const TextStyle(color: green, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
