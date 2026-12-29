import 'package:around_you/pages/home/domain/home_cubit.dart';
import 'package:flutter/material.dart';
import 'package:around_you/utils/snack_bar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ReportOptions extends StatefulWidget {
  final ReportEntityType entityType;
  final String entityId;
  const ReportOptions({super.key, required this.entityType, required this.entityId});

  @override
  State<ReportOptions> createState() => _ReportOptionsState();
}

class _ReportOptionsState extends State<ReportOptions> {
  bool _submitting = false;
  final List<String> reportReasons = const [
    "I just don't like it",
    "Bullying or unwanted contact",
    "Suicide, self-injury or eating disorders",
    "Violence, hate or exploitation",
    "Selling or promoting restricted items",
    "Nudity or sexual activity",
    "Scam, fraud or spam",
    "False information",
    "Intellectual property",
  ];

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final foreground = dark ? Colors.white : Colors.black87;
    final muted = dark ? Colors.white70 : Colors.black54;
    final surface = dark ? const Color(0xFF242424) : Colors.white;
    return FractionallySizedBox(
      heightFactor: 0.88,
      child: Material(
        color: surface,
        child: SafeArea(
          top: false,
          child: Column(children: [
            const SizedBox(height: 10),
            Container(width: 36, height: 4, decoration: BoxDecoration(color: muted, borderRadius: BorderRadius.circular(8))),
            Row(children: [
              IconButton(tooltip: 'Back', icon: Icon(Icons.arrow_back, color: foreground), onPressed: () => Navigator.pop(context)),
              Expanded(child: Text('Report', textAlign: TextAlign.center, style: TextStyle(color: foreground, fontSize: 18, fontWeight: FontWeight.bold))),
              IconButton(tooltip: 'Close', icon: Icon(Icons.close, color: foreground), onPressed: () => Navigator.pop(context)),
            ]),
            Expanded(child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), child: Text(widget.entityType == ReportEntityType.comment ? 'Why are you reporting this comment?' : 'Why are you reporting this post?', style: TextStyle(color: foreground, fontSize: 17, fontWeight: FontWeight.w700))),
                Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 16), child: Text("Your report is anonymous. If someone is in immediate danger, call the local emergency services - don't wait.", style: TextStyle(color: muted, fontSize: 14, height: 1.4))),
                for (final reason in reportReasons) ...[
                  Divider(height: 1, color: dark ? Colors.white12 : Colors.black12),
                  ListTile(
                    title: Text(reason, style: TextStyle(color: foreground, fontSize: 14)),
                    trailing: Icon(Icons.chevron_right, color: muted),
                    onTap: _submitting ? null : () async {
                      final cubit = context.read<HomeCubit>();
                      setState(() => _submitting = true);
                      final ok = await cubit.reportUser(entityType: widget.entityType, entityId: widget.entityId, reportingReason: reason);
                      if (!mounted) return;
                      setState(() => _submitting = false);
                      AppSnackBar.show(
                        context: context,
                        text: ok ? 'Report submitted.' : 'Unable to submit report. Please try again.',
                        kind: ok ? AppSnackBarKind.success : AppSnackBarKind.error,
                      );
                      if (ok) Navigator.pop(context);
                    },
                  ),
                ],
              ],
            )),
          ]),
        ),
      ),
    );
  }
}
