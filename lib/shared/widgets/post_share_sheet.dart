import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:around_you/pages/chat/domain/chat_cubit.dart';
import 'package:around_you/pages/chat/domain/chat_state.dart';
import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/shared/shared.dart';

const _appLink = 'https://play.google.com/store/apps/details?id=com.arounds.you';
const _green = Color(0xFF32B526);

Future<void> showPostShareSheet(BuildContext context, {
  required String caption, required List<String> mediaUrls,
}) async {
  final chat = context.read<ChatCubit>();
  final role = context.read<HomeCubit>().state.userType;
  final peerType = role == UserType.user ? 'organization' :
      role == UserType.organization ? 'user' : null;
  await showModalBottomSheet<void>(
    context: context, isScrollControlled: true, useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => BlocProvider.value(value: chat, child: _PostShareSheet(
      caption: caption, mediaUrls: List<String>.of(mediaUrls), peerType: peerType,
    )),
  );
}

class _PostShareSheet extends StatefulWidget {
  const _PostShareSheet({required this.caption, required this.mediaUrls, required this.peerType});
  final String caption;
  final List<String> mediaUrls;
  final String? peerType;
  @override
  State<_PostShareSheet> createState() => _PostShareSheetState();
}

class _PostShareSheetState extends State<_PostShareSheet> {
  String _query = '';
  final _sending = <String>{};
  final _sent = <String>{};
  bool _externalBusy = false;
  String? _notice;
  String get _text => [if (widget.caption.trim().isNotEmpty) widget.caption.trim(),
    'Around You app: $_appLink'].join('\n\n');

  @override
  void initState() {
    super.initState();
    final chat = context.read<ChatCubit>();
    if (widget.peerType != null && chat.state.currentUserId.isNotEmpty) {
      // Select the permitted inbox tab; no new conversation is created.
      chat.onTabIndex(widget.peerType == 'organization' ? 2 : 0);
    }
  }

  Future<void> _send(Map<String, dynamic> row) async {
    final chat = context.read<ChatCubit>();
    final id = (row['chatId'] ?? '').toString();
    final peer = (row['otherUserId'] ?? '').toString();
    if (id.isEmpty || peer.isEmpty || peer == chat.state.currentUserId ||
        chat.state.currentUserId.isEmpty || widget.peerType == null ||
        row['userType'] != widget.peerType || row['status'] != 'accepted' ||
        _sending.contains(id) || _sent.contains(id)) return;
    setState(() { _sending.add(id); _notice = null; });
    try {
      final ok = await chat.sendMessage(chatId: id, text: _text, otherUserId: peer);
      if (!mounted) return;
      setState(() {
        if (ok) { _sent.add(id); } else { _notice = 'Message not sent. Please try again.'; }
      });
    } catch (_) {
      if (mounted) setState(() => _notice = 'Message not sent. Please try again.');
    } finally {
      if (mounted) setState(() => _sending.remove(id));
    }
  }

  Future<void> _external(Future<void> Function() action) async {
    if (_externalBusy) return;
    setState(() { _externalBusy = true; _notice = null; });
    try { await action(); }
    catch (_) { if (mounted) setState(() => _notice = 'Unable to share. Try More or try again.'); }
    finally { if (mounted) setState(() => _externalBusy = false); }
  }

  Future<void> _launch(Uri uri) async {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw StateError('No app available');
    }
  }

  Widget _shortcut(IconData icon, String label, VoidCallback action) => Expanded(
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      IconButton.filledTonal(onPressed: _externalBusy ? null : action, icon: Icon(icon)),
      Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 11)),
    ]),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Material(
        color: dark ? const Color(0xFF1C1C1E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(top: false, child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * .65),
          child: SingleChildScrollView(padding: const EdgeInsets.all(16), child: Column(
            mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Container(width: 36, height: 4, decoration: BoxDecoration(color: Colors.grey, borderRadius: BorderRadius.circular(4)))),
              Row(children: [Text('Share', style: theme.textTheme.titleLarge), const Spacer(), IconButton(onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close))]),
              if (widget.peerType != null) ...[
                TextField(onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
                  decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: widget.peerType == 'organization' ? 'Search organizations' : 'Search users', filled: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none), isDense: true)),
                const SizedBox(height: 12),
                BlocBuilder<ChatCubit, ChatState>(builder: (context, state) {
                  final rows = state.chatDetails.where((row) => row['userType'] == widget.peerType && row['status'] == 'accepted' &&
                      (row['otherUserId'] ?? '').toString().isNotEmpty && row['otherUserId'] != state.currentUserId &&
                      (row['otherUserName'] ?? '').toString().toLowerCase().contains(_query)).toList();
                  if (rows.isEmpty) return const Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Text('No matching existing chats. You can still share using More.', textAlign: TextAlign.center));
                  return GridView.builder(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: rows.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisExtent: 132, crossAxisSpacing: 8),
                    itemBuilder: (_, i) {
                      final row = rows[i];
                      final id = (row['chatId'] ?? '').toString();
                      final name = (row['otherUserName'] ?? 'Unknown').toString();
                      final photo = (row['otherUserPhoto'] ?? '').toString();
                      final uri = Uri.tryParse(photo);
                      final image = uri != null && (uri.scheme == 'https' || uri.scheme == 'http') ? NetworkImage(photo) : null;
                      return Column(children: [
                        CircleAvatar(radius: 25, backgroundColor: const Color(0xFF234637), foregroundColor: Colors.white, foregroundImage: image, child: Text(name.isEmpty ? '?' : name.substring(0,1).toUpperCase())),
                        const SizedBox(height: 5), Text(name, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                        const SizedBox(height: 4), SizedBox(height: 32, width: double.infinity, child: FilledButton(
                          style: FilledButton.styleFrom(backgroundColor: _green, foregroundColor: Colors.white, padding: EdgeInsets.zero),
                          onPressed: _sending.contains(id) || _sent.contains(id) ? null : () => _send(row),
                          child: Text(_sent.contains(id) ? 'Sent' : _sending.contains(id) ? 'Sending…' : 'Send', style: const TextStyle(fontSize: 11)),
                        )),
                      ]);
                    });
                }),
                const Text('Chat sharing sends the caption and app link.', style: TextStyle(fontSize: 11)),
              ],
              const Divider(height: 24),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _shortcut(Icons.link, 'Copy app link', () => _external(() async {
                  await Clipboard.setData(const ClipboardData(text: _appLink));
                  if (mounted) setState(() => _notice = 'App link copied');
                })),
                _shortcut(Icons.chat_outlined, 'WhatsApp\n(text)', () => _external(() => _launch(Uri.parse('whatsapp://send?text=${Uri.encodeComponent(_text)}')))),
                _shortcut(Icons.sms_outlined, 'Messages\n(text)', () => _external(() => _launch(Uri.parse('sms:?body=${Uri.encodeComponent(_text)}')))),
                _shortcut(Icons.share_outlined, 'More', () => _external(() => sharePost(caption: widget.caption, appLink: _appLink, mediaUrl: null, mediaUrls: widget.mediaUrls))),
              ]),
              if (_externalBusy) const Padding(padding: EdgeInsets.all(8), child: Center(child: CircularProgressIndicator(color: _green))),
              if (_notice != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_notice!, textAlign: TextAlign.center)),
            ],
          )),
        )),
      ),
    );
  }
}
