import 'package:around_you/responsive/app_screen_util.dart';
import 'package:around_you/shared/extensions/common_extentions.dart';
import 'package:around_you/style/constants/app_colors.dart';
import 'package:around_you/style/constants/custom_text_style.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Renders one of the legal documents shipped in `assets/legal/`.
///
/// The text lives in an asset rather than in Dart because it is ~6,000 words
/// and changes for legal reasons, not code reasons — a lawyer's edit should be
/// a text diff, not a widget rewrite.
///
/// Format: one paragraph per line. A line starting with `# ` is a heading,
/// everything else is body text. The classification is done once, when the
/// asset is generated from the source document, so nothing here has to guess
/// at structure — which also means an address like "#119" in the grievance
/// officer's details stays body text, having no space after the hash.
class LegalDocumentView extends StatefulWidget {
  const LegalDocumentView({
    super.key,
    required this.title,
    required this.assetPath,
  });

  /// App bar title. The document repeats its own title as the first heading,
  /// so this is not read from the asset.
  final String title;

  final String assetPath;

  @override
  State<LegalDocumentView> createState() => _LegalDocumentViewState();
}

class _LegalDocumentViewState extends State<LegalDocumentView> {
  late final Future<List<String>> _lines = _load();

  Future<List<String>> _load() async {
    final raw = await rootBundle.loadString(widget.assetPath);
    return raw
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(widget.title, style: CustomTextStyle.body1B()),
        backgroundColor: isDark ? AppColors.neutral01 : AppColors.neutral09,
      ),
      body: SafeArea(
        // Bottom inset only: keeps anything pinned to the bottom - a Continue
        // button, an input bar, a sign-in link - clear of the system navigation
        // bar. top is false because the top inset is already handled.
        top: false,
        child: FutureBuilder<List<String>>(
          future: _lines,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError || snapshot.data == null) {
              // An asset read failing means a packaging problem, not something
              // the reader can fix — say so plainly rather than showing a blank
              // page that looks like the policy itself is empty.
              return Padding(
                padding: EdgeInsets.all(24.widthMultiplier),
                child: Center(
                  child: Text(
                    'This document could not be opened. Please contact '
                    'support@aroundyou.co.in',
                    textAlign: TextAlign.center,
                    style: CustomTextStyle.body2R(
                      color: isDark ? AppColors.neutral07 : AppColors.neutral04,
                    ),
                  ),
                ),
              );
            }

            final lines = snapshot.data!;
            return SelectionArea(
              child: ListView.builder(
                padding: EdgeInsets.symmetric(
                  horizontal: 16.widthMultiplier,
                  vertical: 16.heightMultiplier,
                ),
                itemCount: lines.length,
                itemBuilder: (context, index) {
                  final line = lines[index];
                  if (line.startsWith('# ')) {
                    return Padding(
                      padding: EdgeInsets.only(
                        top: index == 0 ? 0 : 20.heightMultiplier,
                        bottom: 8.heightMultiplier,
                      ),
                      child: Text(
                        line.substring(2),
                        style: CustomTextStyle.body1B(),
                      ),
                    );
                  }
                  return Padding(
                    padding: EdgeInsets.only(bottom: 12.heightMultiplier),
                    child: Text(
                      line,
                      style: CustomTextStyle.body2R(
                        color:
                            isDark ? AppColors.neutral07 : AppColors.neutral03,
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
