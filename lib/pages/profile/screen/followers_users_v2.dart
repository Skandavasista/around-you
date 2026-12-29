import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/profile/screen/profile.dart';
import 'package:around_you/router/api_route.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/utils/image_loader.dart';

/// Own-account followers. The live endpoint contract is not present in the
/// supplied backend snapshot; this uses the existing Following API's assumed
/// offset/limit and list-of-user-objects contract.
class FollowersUsersV2 extends StatefulWidget {
  const FollowersUsersV2({super.key, required this.ownerUid});
  final String ownerUid;
  @override
  State<FollowersUsersV2> createState() => _FollowersUsersV2State();
}

class _FollowersUsersV2State extends State<FollowersUsersV2> {
  static const _limit = 10;
  final _scroll = ScrollController();
  final _users = <Map<String, dynamic>>[];
  int _offset = 0;
  bool _loading = false, _more = true, _error = false;
  bool get _isOwner => FirebaseAuth.instance.currentUser?.uid == widget.ownerUid;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load();
  }

  void _onScroll() {
    if (_scroll.hasClients && _scroll.position.extentAfter < 300 && !_error) {
      _load();
    }
  }

  Future<void> _load() async {
    if (!_isOwner || _loading || !_more) return;
    setState(() { _loading = true; _error = false; });
    try {
      debugPrint('[FOLLOWERS] GET /users/followed_users offset=$_offset limit=$_limit');
      final response = await DioUtil().get(
        '${ApiRoute.baseURL}/users/followed_users',
        queryParams: {'offset': _offset, 'limit': _limit},
      ).timeout(const Duration(seconds: 30));
      if (!mounted) return;
      if (!_isOwner) {
        setState(() { _users.clear(); _loading = false; _more = false; });
        return;
      }
      if (response is! List) throw const FormatException('Expected follower list');
      final page = response.map((item) {
        if (item is! Map || item['user_id'] is! String ||
            (item['user_id'] as String).trim().isEmpty) {
          throw const FormatException('Unexpected follower row');
        }
        return Map<String, dynamic>.from(item);
      }).toList();
      final ids = _users.map((u) => u['user_id']).toSet();
      final added = page.where((u) => ids.add(u['user_id'])).toList();
      if (page.isNotEmpty && added.isEmpty) {
        throw const FormatException('Repeated follower page');
      }
      setState(() {
        _users.addAll(added);
        _offset += page.length;
        _more = page.length == _limit;
        _loading = false;
      });
      debugPrint('[FOLLOWERS] count=${page.length} added=${added.length} has_more=$_more');
    } catch (e) {
      debugPrint('[FOLLOWERS] request failed: ${e.runtimeType}');
      if (mounted) setState(() { _loading = false; _error = true; });
    }
  }

  @override
  void dispose() { _scroll.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Followers')),
    body: !_isOwner ? const Center(child: Text('Followers are available on your own profile only.')) : SafeArea(child: ListView.separated(
      controller: _scroll,
      padding: const EdgeInsets.all(16),
      itemCount: _users.length + 1,
      separatorBuilder: (_, __) => const Divider(),
      itemBuilder: (context, index) {
        if (index == _users.length) {
          if (_loading) return const Center(child: CircularProgressIndicator());
          if (_error) return TextButton(onPressed: _load, child: const Text('Unable to load followers. Retry'));
          if (_more) return TextButton(onPressed: _load, child: const Text('Load more'));
          return _users.isEmpty ? const Center(child: Text('No followers yet')) : const SizedBox.shrink();
        }
        final user = _users[index];
        final id = user['user_id'] as String;
        return ListTile(
          leading: ClipOval(child: ImageLoader.profileAvatar(user['profile_pic']?.toString() ?? '', width: 48, height: 48)),
          title: Text(user['full_name']?.toString() ?? ''),
          subtitle: Text(user['username']?.toString() ?? ''),
          onTap: () async {
            if (!_isOwner) return;
            await AppRoutes.appRouter.push(Routes.profile, extra: ProfileParms(userId: id, myProfile: false));
            if (!mounted || _loading || !_isOwner) return;
            setState(() { _users.clear(); _offset = 0; _more = true; _error = false; });
            _load();
          },
        );
      },
    )),
  );
}
