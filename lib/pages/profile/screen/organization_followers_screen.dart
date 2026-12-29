import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/profile/screen/organization_user_profile.dart';
import 'package:around_you/router/api_route.dart';
import 'package:around_you/utils/image_loader.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// Cursor-based organization followers using the observed data/pagination schema.
class OrganizationFollowersScreen extends StatefulWidget {
  const OrganizationFollowersScreen({super.key, required this.ownerUid});
  final String ownerUid;

  @override
  State<OrganizationFollowersScreen> createState() => _OrganizationFollowersScreenState();
}

class _OrganizationFollowersScreenState extends State<OrganizationFollowersScreen> {
  static const _green = Color(0xFF32B526);
  final _scroll = ScrollController();
  final _dio = DioUtil();
  final _rows = <Map<String, dynamic>>[];
  final _blocked = <String>{};
  final _usedCursors = <String>{};
  String _cursor = '';
  bool _loading = false, _more = true, _error = false;
  String? _blocking;
  int _generation = 0;
  bool get _owner => FirebaseAuth.instance.currentUser?.uid == widget.ownerUid;
  bool _current(int generation) => mounted && _owner && generation == _generation;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _load();
  }

  void _onScroll() {
    if (_scroll.hasClients && _scroll.position.extentAfter < 250 && !_error) {
      _load();
    }
  }

  Future<void> _refresh() async {
    if (!_owner || _blocking != null) return;
    setState(() {
      _generation++;
      _rows.clear();
      _usedCursors.clear();
      _cursor = '';
      _more = true;
      _error = false;
      _loading = false;
    });
    await _load();
  }

  Future<void> _load() async {
    if (!_owner || _loading || !_more || _blocking != null) return;
    final generation = _generation;
    final requestedCursor = _cursor;
    setState(() { _loading = true; _error = false; });
    try {
      debugPrint('[ORG_FOLLOWERS] GET /orgs/followers limit=10 cursor=${requestedCursor.isEmpty ? "first" : "next"}');
      final response = await _dio.get('${ApiRoute.baseURL}/orgs/followers',
        queryParams: {'limit': 10, 'cursor': requestedCursor},
      ).timeout(const Duration(seconds: 30));
      if (!_current(generation)) return;
      if (response is! Map) throw const FormatException('Expected cursor response object');
      debugPrint('[ORG_FOLLOWERS] response keys=${response.keys.join(",")}');
      final data = response['followers'] ?? response['data'];
      final rawRows = data is Map ? data['followers'] : data;
      final pagination = response['pagination'] ?? response;
      debugPrint('[ORG_FOLLOWERS] data type=${data.runtimeType} '
          'data keys=${data is Map ? data.keys.join(",") : "-"}');
      debugPrint('[ORG_FOLLOWERS] pagination type=${pagination.runtimeType} '
          'keys=${pagination is Map ? pagination.keys.join(",") : "-"}');
      if (rawRows is List) {
        debugPrint('[ORG_FOLLOWERS] raw count=${rawRows.length}');
        if (rawRows.isNotEmpty && rawRows.first is Map) {
          final first = rawRows.first as Map;
          debugPrint('[ORG_FOLLOWERS] raw row keys=${first.keys.join(",")} '
              'field types=${first.entries.map((e) => "${e.key}:${e.value.runtimeType}").join(",")}');
        }
      }
      if (rawRows is! List) {
        throw const FormatException('Expected data list or data.followers list');
      }
      if (pagination is! Map) {
        throw const FormatException('Expected pagination object');
      }
      final hasMore = pagination['has_more'];
      final next = pagination['next_cursor'];
      debugPrint('[ORG_FOLLOWERS] has_more type=${hasMore.runtimeType} '
          'next_cursor type=${next.runtimeType}');
      if (hasMore is! bool) {
        throw const FormatException('Expected boolean pagination.has_more');
      }
      final more = hasMore;
      if (more && (next is! String || next.trim().isEmpty || next == requestedCursor || _usedCursors.contains(next))) {
        throw const FormatException('Missing or repeated next cursor');
      }
      final page = <Map<String, dynamic>>[];
      for (final raw in rawRows) {
        if (raw is! Map) throw const FormatException('Invalid follower row');
        final id = raw['entity_id'] ?? raw['user_id'] ?? raw['follower_id'];
        if (id is! String || id.trim().isEmpty) {
          throw const FormatException('Missing follower user ID');
        }
        page.add({...Map<String, dynamic>.from(raw), 'user_id': id});
      }
      if (page.isNotEmpty) debugPrint('[ORG_FOLLOWERS] row keys=${page.first.keys.join(",")}');
      final ids = _rows.map((row) => row['user_id']).toSet();
      final added = page.where((row) => !_blocked.contains(row['user_id']) && ids.add(row['user_id'])).toList();
      setState(() {
        _rows.addAll(added);
        _usedCursors.add(requestedCursor);
        _more = more;
        if (more) _cursor = next as String;
        _loading = false;
      });
      debugPrint('[ORG_FOLLOWERS] count=${page.length} added=${added.length} has_more=$more');
    } catch (e) {
      debugPrint('[ORG_FOLLOWERS] failed: ${e.runtimeType}');
      if (e is FormatException) debugPrint('[ORG_FOLLOWERS] parser reason: ${e.message}');
      if (_current(generation)) setState(() { _loading = false; _error = true; });
    }
  }

  Future<void> _block(String id, String name) async {
    if (!_owner || _blocking != null || _loading) return;
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Block user?'),
      content: Text('Do you want to block $name?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Block', style: TextStyle(color: Colors.red))),
      ],
    ));
    if (!mounted || !_owner || confirmed != true || _blocking != null || _loading) return;
    setState(() => _blocking = id);
    try {
      final result = await _dio.post(ApiRoute.blockOrgsUser, body: {'blocked_user_id': id}).timeout(const Duration(seconds: 30));
      if (!mounted || !_owner) return;
      if (result is! Map || result['message'] != 'User Blocked') throw const FormatException('Block not confirmed');
      setState(() {
        _blocked.add(id);
        _rows.removeWhere((row) => row['user_id'] == id);
      });
      debugPrint('[ORG_FOLLOWERS] block confirmed');
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('User blocked')));
    } catch (e) {
      if (mounted && _owner) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unable to block user. Please try again.')));
    } finally {
      if (mounted) setState(() => _blocking = null);
    }
  }

  @override
  void dispose() {
    _generation++;
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Followers')),
    body: !_owner ? const Center(child: Text('Followers are available on your own account only.')) : SafeArea(
      child: RefreshIndicator(
        color: _green,
        onRefresh: _refresh,
        child: ListView.separated(
          controller: _scroll,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          itemCount: _rows.length + 1,
          separatorBuilder: (_, __) => const Divider(height: 1),
          itemBuilder: (context, index) {
            if (index == _rows.length) {
              if (_loading) return const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(color: _green)));
              if (_error) return TextButton(onPressed: _load, child: const Text('Unable to load followers. Retry'));
              if (_more) return TextButton(onPressed: _load, child: const Text('Load more'));
              return _rows.isEmpty ? const Padding(padding: EdgeInsets.all(32), child: Center(child: Text('No followers yet'))) : const SizedBox(height: 16);
            }
            final row = _rows[index];
            final id = row['user_id'] as String;
            final handle = (row['entity_name'] ?? row['username'] ?? row['user_handle'] ?? '').toString();
            final isUser = row['entity_type']?.toString().trim().toLowerCase() == 'user';
            final name = (row['entity_fullname'] ?? row['full_name'] ?? row['name'] ?? (handle.isEmpty ? 'User' : handle)).toString();
            return ListTile(
              contentPadding: const EdgeInsets.symmetric(vertical: 6),
              leading: ClipOval(child: ImageLoader.profileAvatar(row['profile_pic']?.toString(), width: 46, height: 46)),
              title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: handle.isEmpty ? null : Text(handle.startsWith('@') ? handle : '@$handle', maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: !isUser ? null : OutlinedButton(
                onPressed: _loading || _blocking != null ? null : () => _block(id, name),
                child: _blocking == id ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Block', style: TextStyle(color: Colors.red)),
              ),
              onTap: !isUser ? null : () async {
                if (!_owner || _blocking != null) return;
                await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => OrganizationUserProfile(id: id)));
                if (mounted && _owner) await _refresh();
              },
            );
          },
        ),
      ),
    ),
  );
}
