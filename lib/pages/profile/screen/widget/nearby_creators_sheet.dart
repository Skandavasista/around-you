import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_cubit.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:around_you/pages/home/repository/home_respository.dart';
import 'package:around_you/pages/profile/screen/profile.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/utils/image_loader.dart';

class NearbyCreatorsSheet extends StatefulWidget {
  const NearbyCreatorsSheet({super.key, required this.repository, this.travelPin});
  final HomeRespository repository;
  final LatLng? travelPin;

  @override
  State<NearbyCreatorsSheet> createState() => _NearbyCreatorsSheetState();
}

class _NearbyCreatorsSheetState extends State<NearbyCreatorsSheet> {
  static const green = Color(0xFF32B526);
  int _distance = 20;
  Future<Map<String, dynamic>>? _request;
  final Set<String> _pending = {};
  bool get _showResults => _request != null;

  Future<Map<String, dynamic>> _fetch() => widget.repository.getLocalReachV2(
    distance: _distance,
    latitude: widget.travelPin?.latitude,
    longitude: widget.travelPin?.longitude,
  );

  void _reload([int? distance]) {
    setState(() {
      if (distance != null) _distance = distance;
      _request = _fetch();
    });
  }

  String _name(Map row) {
    final name = row['full_name']?.toString().trim() ?? '';
    return name.isNotEmpty ? name : row['username']?.toString() ?? 'Creator';
  }

  void _open(Map row) {
    final id = row['user_id'];
    if (id is! String || id.isEmpty) return;
    Navigator.of(context).pop();
    AppRoutes.appRouter.push(Routes.profile,
      extra: ProfileParms(userId: id, bloggerId: '', organizationId: ''));
  }

  Future<void> _follow(Map row) async {
    final id = row['user_id'] as String;
    final home = context.read<HomeCubit>();
    final profile = context.read<ProfileCubit>();
    final next = row['is_following'] != true;
    setState(() => _pending.add(id));
    try {
      await profile.profileRepository.followProfileV2(id, next);
      if (!home.isClosed) home.syncConfirmedFollow(id, 'user', next);
      if (!profile.isClosed) await profile.refreshAfterFeedFollow(id);
      if (mounted) _reload();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unable to update following. Retry.')));
    } finally {
      if (mounted) setState(() => _pending.remove(id));
    }
  }

  Widget _creator(Map row, Color panel, {bool own = false}) {
    final tags = row['tags'];
    final id = row['user_id'];
    final canFollow = !own && id is String && id.isNotEmpty && id != FirebaseAuth.instance.currentUser?.uid;
    return Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(children: [
      SizedBox(width: 25, child: Text('${row['rank'] ?? '—'}', style: TextStyle(color: own ? green : null, fontSize: 12))),
      GestureDetector(onTap: own ? null : () => _open(row), child: ClipOval(child: ImageLoader.profileAvatar(row['profile_pic']?.toString() ?? '', width: 36, height: 36))),
      const SizedBox(width: 8),
      Expanded(child: GestureDetector(onTap: own ? null : () => _open(row), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(own ? 'You' : _name(row), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
        Text(own ? (row['points_to_top_5'] == null ? 'Your local ranking' : "${row['points_to_top_5']} points to enter the top 5") : "${tags is List && tags.isNotEmpty ? '${tags.map((t) => t.toString().replaceAll('_', ' ')).join(' · ')} · ' : ''}${row['maps'] ?? '—'} maps · ${row['views'] ?? '—'} views", style: const TextStyle(fontSize: 11), maxLines: 2, overflow: TextOverflow.ellipsis),
      ]))),
      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text('${row['score'] ?? '—'}', style: const TextStyle(color: green, fontWeight: FontWeight.bold)),
        if (canFollow) InkWell(onTap: _pending.contains(id) ? null : () => _follow(row), borderRadius: BorderRadius.circular(20), child: Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: row['is_following'] == true ? panel : green, borderRadius: BorderRadius.circular(20)), child: Text(_pending.contains(id) ? '…' : row['is_following'] == true ? 'Following' : 'Follow', style: TextStyle(fontSize: 10, color: row['is_following'] == true ? green : Colors.black)))),
      ]),
    ]));
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final panel = dark ? const Color(0xFF242424) : const Color(0xFFF4F4F4);
    return Container(
      height: _showResults ? MediaQuery.sizeOf(context).height * .76 : null,
      decoration: BoxDecoration(color: dark ? const Color(0xFF171717) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18))),
      child: SafeArea(top: false, child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(mainAxisSize: _showResults ? MainAxisSize.max : MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 32, height: 3, color: Colors.grey)),
          Row(children: [
            const Expanded(child: Text('Nearby creators', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
          ]),
          Text(_showResults ? 'Ranked by maps opens × 10 + views, this month.' : 'Top 5 creators ${widget.travelPin == null ? 'posting around you' : 'around your destination'}. Pick how far to look.', style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 10),
          Wrap(spacing: 6, children: [for (final km in [20, 30, 40, 50])
            ChoiceChip(label: Text('$km km'), selected: _distance == km,
              selectedColor: green.withValues(alpha: .25),
              onSelected: (_) { if (km != _distance) { if (_showResults) { _reload(km); } else { setState(() => _distance = km); } } }),
          ]),
          const SizedBox(height: 8),
          if (!_showResults) SizedBox(width: double.infinity, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: green, foregroundColor: Colors.black), onPressed: () => _reload(), child: const Text('Show top 5')))
          else Expanded(child: FutureBuilder<Map<String, dynamic>>(
            future: _request,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator(color: green));
              }
              if (snapshot.hasError || !snapshot.hasData) {
                return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('Unable to load nearby creators. Check your saved location or connection.', textAlign: TextAlign.center),
                  TextButton(onPressed: () => _reload(), child: const Text('Retry')),
                ]));
              }
              final data = snapshot.data!;
              final creators = (data['creators'] as List).whereType<Map>().take(5).toList();
              final you = data['you'] as Map;
              return Column(children: [
                Expanded(child: RefreshIndicator(onRefresh: () async { _reload(); try { await _request; } catch (_) {} },
                  child: ListView(physics: const AlwaysScrollableScrollPhysics(), children: [
                    if (creators.isEmpty) const Padding(padding: EdgeInsets.all(24), child: Text('No ranked creators in this area', textAlign: TextAlign.center)),
                    for (final row in creators) _creator(row, panel, own: row['user_id'] == FirebaseAuth.instance.currentUser?.uid),
                  ]))),
                const Divider(),
                _creator(you, panel, own: true),
                SizedBox(width: double.infinity, child: OutlinedButton(onPressed: () { Navigator.of(context).pop(); AppRoutes.appRouter.push(Routes.leaderBoard); }, child: const Text('See the full leaderboard', style: TextStyle(color: green)))),
              ]);
            },
          )),
        ]),
      )),
    );
  }
}
