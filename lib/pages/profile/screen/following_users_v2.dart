import 'package:flutter/material.dart';
import 'package:around_you/pages/profile/repository/profile_repository.dart';
import 'package:around_you/pages/profile/screen/profile.dart';
import 'package:around_you/router/app_routes.dart';
import 'package:around_you/router/routes.dart';
import 'package:around_you/utils/image_loader.dart';

class FollowingUsersV2 extends StatefulWidget {
  const FollowingUsersV2({super.key});
  @override
  State<FollowingUsersV2> createState() => _FollowingUsersV2State();
}
class _FollowingUsersV2State extends State<FollowingUsersV2> {
  final _repository = ProfileRepository();
  final _scroll = ScrollController();
  final _users = <Map<String, dynamic>>[];
  int _offset = 0;
  bool _loading = false, _more = true, _error = false;
  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load();
  }
  void _onScroll() {
    if (_scroll.hasClients && _scroll.position.extentAfter < 300 && !_error) _load();
  }
  Future<void> _load() async {
    if (_loading || !_more) return;
    setState(() { _loading = true; _error = false; });
    try {
      final page = await _repository.getFollowingV2(_offset);
      if (!mounted) return;
      setState(() {
        final ids = _users.map((u) => u['user_id']).toSet();
        _users.addAll(page.where((u) => ids.add(u['user_id'])));
        _offset += 10;
        _more = page.length == 10;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() { _loading = false; _error = true; });
    }
  }
  @override
  void dispose() { _scroll.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Following')),
    body: SafeArea(child: ListView.separated(
      controller: _scroll,
      padding: const EdgeInsets.all(16),
      itemCount: _users.length + 1,
      separatorBuilder: (_, __) => const Divider(),
      itemBuilder: (context, index) {
        if (index == _users.length) {
          if (_loading) return const Center(child: CircularProgressIndicator());
          if (_error) return TextButton(onPressed: _load, child: const Text('Unable to load. Retry'));
          if (_more) return TextButton(onPressed: _load, child: const Text('Load more'));
          return _users.isEmpty ? const Center(child: Text('No followed users found')) : const SizedBox.shrink();
        }
        final user = _users[index];
        final id = user['user_id']?.toString() ?? '';
        return ListTile(
          leading: ClipOval(child: ImageLoader.profileAvatar(user['profile_pic']?.toString() ?? '', width: 48, height: 48)),
          title: Text(user['full_name']?.toString() ?? ''),
          subtitle: Text(user['username']?.toString() ?? ''),
          onTap: id.isEmpty ? null : () async {
            await AppRoutes.appRouter.push(Routes.profile, extra: ProfileParms(userId: id, myProfile: false));
            if (!mounted || _loading) return;
            setState(() { _users.clear(); _offset = 0; _more = true; });
            _load();
          },
        );
      },
    )),
  );
}
