import 'package:around_you/pages/profile/screen/organization_followers_screen.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/router/api_route.dart';
import 'package:around_you/shared/widgets/organization/organization_get_verified_banner.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// Organization-only dashboard. Uses the existing authenticated API client.
/// No sample counts or assumed notification state are displayed.
class OrganizationDashboardHeader extends StatefulWidget {
  const OrganizationDashboardHeader({super.key, required this.accountId,
    required this.isDark, required this.showVerify, required this.onVerify,
    required this.sortLabel});
  final String? accountId;
  final bool isDark;
  final bool showVerify;
  final VoidCallback onVerify;
  final String sortLabel;

  @override
  OrganizationDashboardHeaderState createState() => OrganizationDashboardHeaderState();
}

class OrganizationDashboardHeaderState extends State<OrganizationDashboardHeader> {
  static const _green = Color(0xFF32B526);
  static const _statsUrl = '${ApiRoute.baseURL}/orgs/profile_stats';
  static const _notifyUrl = '${ApiRoute.baseURL}/orgs/live_notify';
  final _dio = DioUtil();
  int _generation = 0;
  bool _statsBusy = false, _notifyBusy = false;
  bool _statsError = false, _notifyError = false;
  Map<String, int>? _stats;
  bool? _notify;

  bool _current(int generation) => mounted && generation == _generation &&
      widget.accountId != null && FirebaseAuth.instance.currentUser?.uid == widget.accountId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) refresh(); });
  }

  @override
  void didUpdateWidget(covariant OrganizationDashboardHeader oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.accountId != widget.accountId) {
      _generation++;
      _stats = null; _notify = null;
      _statsBusy = false; _notifyBusy = false;
      _statsError = false; _notifyError = false;
      WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) refresh(); });
    }
  }

  Future<void> refresh() async {
    if (!_current(_generation)) return;
    await Future.wait<void>([_loadStats(), _loadNotify()]);
  }

  // The new endpoints' full schemas were not supplied. Accept the documented
  // metric names and the existing profile stats naming conventions only.
  Map<String, dynamic> _row(dynamic value) {
    if (value is List && value.length == 1 && value.first is Map) {
      return Map<String, dynamic>.from(value.first as Map);
    }
    if (value is! Map) throw const FormatException('Expected a statistics object');
    final map = Map<String, dynamic>.from(value);
    for (final key in ['stats', 'profile_stats', 'profile', 'data']) {
      final nested = map[key];
      if (nested is Map) return Map<String, dynamic>.from(nested);
      if (nested is List && nested.length == 1 && nested.first is Map) {
        return Map<String, dynamic>.from(nested.first as Map);
      }
    }
    return map;
  }

  int _count(Map<String, dynamic> row, List<String> names) {
    for (final name in names) {
      final value = row[name];
      final count = value is int ? value : value is String ? int.tryParse(value) : null;
      if (count != null && count >= 0) return count;
    }
    throw FormatException('Missing or invalid count: ${names.first}');
  }

  Future<void> _loadStats() async {
    if (_statsBusy || !_current(_generation)) return;
    final generation = _generation;
    setState(() { _statsBusy = true; _statsError = false; });
    try {
      final response = await _dio.get(_statsUrl).timeout(const Duration(seconds: 30));
      if (!_current(generation)) return;
      final row = _row(response);
      debugPrint('[ORG_DASHBOARD] profile_stats keys=${row.keys.join(",")}');
      final counts = {
        'Posts': _count(row, ['number_of_posts', 'total_posts', 'posts', 'post_count']),
        'Followers': _count(row, ['followers', 'total_followers', 'followers_count', 'follower_count']),
        'Maps opens': _count(row, ['map_opens', 'maps_opens', 'map_counts', 'total_map_opens']),
        'Views earned': _count(row, ['views', 'views_earned', 'total_views', 'view_count']),
      };
      setState(() => _stats = counts);
      debugPrint('[ORG_DASHBOARD] profile_stats loaded counts=$counts');
    } catch (e) {
      if (_current(generation)) {
        debugPrint('[ORG_DASHBOARD] profile_stats failed: ${e.runtimeType}');
        setState(() => _statsError = true);
      }
    } finally {
      if (_current(generation)) setState(() => _statsBusy = false);
    }
  }

  bool _notifyValue(dynamic response) {
    if (response is Map && response['notify'] is bool) return response['notify'] as bool;
    throw const FormatException('Expected boolean notify in API response');
  }

  Future<void> _loadNotify() async {
    if (_notifyBusy || !_current(_generation)) return;
    final generation = _generation;
    setState(() { _notifyBusy = true; _notifyError = false; });
    try {
      final response = await _dio.get(_notifyUrl).timeout(const Duration(seconds: 30));
      if (!_current(generation)) return;
      final value = _notifyValue(response);
      setState(() => _notify = value);
      debugPrint('[ORG_DASHBOARD] live_notify GET notify=$value');
    } catch (e) {
      if (_current(generation)) {
        setState(() { _notifyError = true; });
        debugPrint('[ORG_DASHBOARD] live_notify GET failed: ${e.runtimeType}');
      }
    } finally {
      if (_current(generation)) setState(() => _notifyBusy = false);
    }
  }

  Future<void> _toggleNotify() async {
    if (_notifyBusy || _notify == null || !_current(_generation)) return;
    final generation = _generation;
    final requested = !_notify!;
    setState(() { _notifyBusy = true; _notifyError = false; });
    try {
      await _dio.put(_notifyUrl, body: {'notify': requested}).timeout(const Duration(seconds: 30));
      if (!_current(generation)) return;
      // Confirm persisted state using GET, even if PUT does not return notify.
      final response = await _dio.get(_notifyUrl).timeout(const Duration(seconds: 30));
      if (!_current(generation)) return;
      final confirmed = _notifyValue(response);
      setState(() => _notify = confirmed);
      debugPrint('[ORG_DASHBOARD] live_notify PUT requested=$requested confirmed=$confirmed');
      if (confirmed != requested) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Notification preference did not change. Please try again.')));
      }
    } catch (e) {
      if (_current(generation)) {
        setState(() { _notifyError = true; _notify = null; });
        debugPrint('[ORG_DASHBOARD] live_notify PUT failed: ${e.runtimeType}');
      }
    } finally {
      if (_current(generation)) setState(() => _notifyBusy = false);
    }
  }

  Color get _panel => widget.isDark ? const Color(0xFF141414) : Colors.white;
  Color get _line => widget.isDark ? const Color(0xFF292929) : const Color(0xFFE2E2E2);
  Color get _ink => widget.isDark ? Colors.white : const Color(0xFF171717);
  Color get _muted => widget.isDark ? const Color(0xFFA4A4A4) : Colors.black54;

  Widget _card(Widget child, {Color? color, Color? border, EdgeInsetsGeometry? padding}) => Container(
    padding: padding ?? const EdgeInsets.all(14),
    decoration: BoxDecoration(color: color ?? _panel, borderRadius: BorderRadius.circular(16),
      border: Border.all(color: border ?? _line)),
    child: child,
  );

  Future<void> _openFollowers() async {
    if (!_current(_generation)) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => OrganizationFollowersScreen(ownerUid: widget.accountId!),
    ));
    if (mounted) await _loadStats();
  }

  Widget _stat(String label) {
    final isFollowers = label == 'Followers';
    final count = _stats?[label];
    final content = Column(children: [
      SizedBox(height: 25, child: Center(
        child: count != null
            ? FittedBox(fit: BoxFit.scaleDown, child: Text('$count',
                style: TextStyle(color: label == 'Maps opens' ? _green : _ink,
                  fontWeight: FontWeight.w800, fontSize: 20)))
            : _statsError
                ? Text('N/A', style: TextStyle(color: _muted, fontSize: 12,
                    fontWeight: FontWeight.w600))
                : Semantics(label: 'Loading $label', child: Container(
                    width: 30, height: 14,
                    decoration: BoxDecoration(
                      color: widget.isDark ? const Color(0xFF303030) : const Color(0xFFE5E8E5),
                      borderRadius: BorderRadius.circular(5),
                    ),
                  )),
      )),
      const SizedBox(height: 5),
      Text(label, maxLines: 2, textAlign: TextAlign.center, style: TextStyle(color: _muted, fontSize: 11)),
    ]);
    return Expanded(child: isFollowers ? Semantics(button: true,
      child: Material(color: Colors.transparent, child: InkWell(
        borderRadius: BorderRadius.circular(8), onTap: _openFollowers,
        child: content,
      )),
    ) : content);
  }

  Widget _comingSoon(IconData icon, String title, String description) => _card(Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: [Container(padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(color: _green.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, size: 20, color: _green)), const Spacer(), Icon(Icons.lock_outline, size: 15, color: _muted)]),
      const SizedBox(height: 12),
      Text(title, style: TextStyle(color: _ink, fontSize: 15, fontWeight: FontWeight.w700)),
      Text('Coming soon', style: TextStyle(color: _muted, fontSize: 12)),
      const SizedBox(height: 8),
      Text(description, style: TextStyle(color: _muted, fontSize: 13, height: 1.35)),
    ],
  ));

  Widget _notification() {
    final registered = _notify == true;
    final enabled = !_notifyBusy && !_notifyError && _notify != null;
    final label = _notifyError
        ? 'Could not refresh notification preference. Retry'
        : _notify == null ? 'Checking notification preference…' : registered
        ? "Thank You! We'll notify you when it's live." : "Notify me when it's live";
    return Semantics(button: true, enabled: !_notifyBusy, child: Material(
      color: registered ? _green.withValues(alpha: .10) : _panel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: registered ? _green : _line)),
      child: InkWell(borderRadius: BorderRadius.circular(14),
        onTap: _notifyBusy || (_notify == null && !_notifyError) ? null : enabled ? _toggleNotify : _loadNotify,
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            if (_notifyBusy || (_notify == null && !_notifyError)) const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: _green))
            else Icon(registered ? Icons.check_circle_outline : Icons.notifications_none, size: 20, color: registered ? _green : _ink),
            const SizedBox(width: 8), Flexible(child: Text(label, textAlign: TextAlign.center,
              style: TextStyle(color: registered ? _green : _ink, fontSize: 14, fontWeight: FontWeight.w700))),
          ]))),
    ));
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _card(Column(children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [for (final label in ['Posts', 'Followers', 'Maps opens', 'Views earned']) _stat(label)]),
        if (_stats == null && !_statsError) ...[
          const SizedBox(height: 8),
          Text('Loading statistics…', style: TextStyle(color: _muted, fontSize: 11)),
        ],
        if (_statsError) TextButton(onPressed: _loadStats, child: Text(_stats == null ? 'Could not load statistics. Retry' : 'Could not refresh statistics. Retry')),
      ]), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16)),
      if (widget.showVerify) ...[const SizedBox(height: 14), OrganizationGetVerifiedBanner(isDark: widget.isDark, onVerifyNow: widget.onVerify)],
      const SizedBox(height: 14),
      IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Expanded(child: _comingSoon(Icons.people_outline, 'Find Creators', 'Local creators promote your posts.')),
        const SizedBox(width: 10),
        Expanded(child: _comingSoon(Icons.campaign_outlined, 'Run Ads', 'Reach your audience within your chosen distance and time.')),
      ])),
      const SizedBox(height: 12), _notification(),
      const SizedBox(height: 24),
      Row(children: [Text('Posts', style: TextStyle(color: _ink, fontSize: 18, fontWeight: FontWeight.w800)), const Spacer(), Text(widget.sortLabel, style: TextStyle(color: _muted, fontSize: 13))]),
    ]),
  );
}
