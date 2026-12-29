import 'dart:math' as math;
import 'package:around_you/pages/create_post/screen/around_you_share_form_screen.dart';
import 'package:flutter/material.dart';

class ShareOptionsScreen extends StatelessWidget {
  const ShareOptionsScreen({super.key, required this.username, this.profileImageUrl});
  final String username;
  final String? profileImageUrl;
  static const Color _green = Color(0xFF32B526);
  void _openShareForm(BuildContext context, AroundShareType type) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => AroundYouShareFormScreen(type: type, username: username, profileImageUrl: profileImageUrl),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final cards = <_ShareCard>[
      _ShareCard(title: 'Share a Post', description: 'Share anything: photos, videos, reels, thoughts and more.', icon: Icons.add_box_outlined, accent: _green, background: const Color(0xFF0E200D), border: const Color(0xFF275825), onTap: () => _openShareForm(context, AroundShareType.post)),
      _ShareCard(title: "What's New", description: "What's new, available or happening near you.", icon: Icons.calendar_month_outlined, accent: const Color(0xFF6B9CFF), background: const Color(0xFF0C192B), border: const Color(0xFF31558A), onTap: () => _openShareForm(context, AroundShareType.whatsNew)),
      _ShareCard(title: 'Need Help', description: 'Lost and Found, emergencies and assistance.', icon: Icons.error_outline, accent: const Color(0xFFFFAA24), background: const Color(0xFF251708), border: const Color(0xFF805011), onTap: () => _openShareForm(context, AroundShareType.help)),
      _ShareCard(title: 'Share a Memory', description: 'Memories, experiences, special moments and throwbacks.', icon: Icons.image_outlined, accent: const Color(0xFFB58AFB), background: const Color(0xFF1F142D), border: const Color(0xFF624385), onTap: () => _openShareForm(context, AroundShareType.memory)),
    ];
    return Scaffold(
      backgroundColor: const Color(0xFF080808),
      body: SafeArea(child: LayoutBuilder(builder: (context, constraints) {
        const gap = 12.0;
        final width = math.min(constraints.maxWidth, 640.0);
        final columns = width < 310 || MediaQuery.textScalerOf(context).scale(18) > 27 ? 1 : 2;
        final cardWidth = (width - 32 - (columns - 1) * gap) / columns;
        final padding = cardWidth < 155 ? 12.0 : 16.0;
        double measure(String text, TextStyle style) {
          final painter = TextPainter(text: TextSpan(text: text, style: DefaultTextStyle.of(context).style.merge(style)), textDirection: Directionality.of(context), textScaler: MediaQuery.textScalerOf(context))..layout(maxWidth: math.max(1.0, cardWidth - padding * 2));
          final height = painter.height;
          painter.dispose();
          return height;
        }
        final headingHeight = cards.map((c) => measure(c.title, _ShareCard.headingStyle)).reduce(math.max);
        final descriptionHeight = cards.map((c) => measure(c.description, _ShareCard.descriptionStyle)).reduce(math.max);
        final cardHeight = math.max(200.0, padding * 2 + 48 + 14 + headingHeight + 8 + descriptionHeight + 4);
        return SingleChildScrollView(child: Center(child: SizedBox(width: width, child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(height: 56, child: Stack(alignment: Alignment.center, children: [
              const Center(child: Text.rich(TextSpan(children: [TextSpan(text: 'Around\u00A0', style: TextStyle(color: Colors.white)), TextSpan(text: 'You', style: TextStyle(color: _green))]), style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900))),
              Positioned(right: 0, child: IconButton(onPressed: () => Navigator.of(context).pop(), style: IconButton.styleFrom(backgroundColor: const Color(0xFF222225), minimumSize: const Size(40, 40), padding: EdgeInsets.zero), icon: const Icon(Icons.close, color: Colors.white, size: 19))),
            ])),
            const SizedBox(height: 12),
            const Text('What do you want to share?', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, height: 1.25)),
            const SizedBox(height: 8),
            const Text('Choose an option to get started on Around You.', style: TextStyle(color: Color(0xFFC2C2C8), fontSize: 14, height: 1.45)),
            const SizedBox(height: 20),
            GridView.count(crossAxisCount: columns, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), padding: EdgeInsets.zero, mainAxisSpacing: gap, crossAxisSpacing: gap, mainAxisExtent: cardHeight, children: [for (final card in cards) card.withLayout(padding, headingHeight)]),
          ]),
        ))));
      })),
    );
  }
}

class _ShareCard extends StatelessWidget {
  const _ShareCard({required this.title, required this.description, required this.icon, required this.accent, required this.background, required this.border, required this.onTap, this.padding = 16, this.headingHeight});
  final String title, description;
  final IconData icon;
  final Color accent, background, border;
  final VoidCallback onTap;
  final double padding;
  final double? headingHeight;
  static const headingStyle = TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700, height: 1.25);
  static const descriptionStyle = TextStyle(color: Color(0xFFDFDFE5), fontSize: 14, height: 1.45);
  _ShareCard withLayout(double padding, double headingHeight) => _ShareCard(title: title, description: description, icon: icon, accent: accent, background: background, border: border, onTap: onTap, padding: padding, headingHeight: headingHeight);
  @override
  Widget build(BuildContext context) {
    return Material(color: background, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: border)), clipBehavior: Clip.antiAlias, child: InkWell(onTap: onTap, child: Padding(padding: EdgeInsets.all(padding), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Container(width: 48, height: 48, alignment: Alignment.center, decoration: BoxDecoration(border: Border.all(color: border), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: accent, size: 28)),
        const Icon(Icons.chevron_right, color: Colors.white70, size: 20),
      ]),
      const SizedBox(height: 14),
      SizedBox(height: headingHeight, child: Align(alignment: Alignment.topLeft, child: Text(title, style: headingStyle))),
      const SizedBox(height: 8),
      Text(description, style: descriptionStyle),
    ]))));
  }
}
