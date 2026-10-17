import 'package:around_you/pages/profile/screen/widget/legal_document_view.dart';
import 'package:flutter/material.dart';

/// The Privacy Policy, as published on aroundyou.co.in/privacy.
///
/// The text used to be a hand-maintained summary written directly in this
/// file. It is now the full published document, shipped as an asset so the
/// app, the website and the Play Console data-safety declaration can all state
/// the same thing — see assets/legal/privacy_policy.txt.
class PrivacyPolicy extends StatelessWidget {
  const PrivacyPolicy({super.key});

  @override
  Widget build(BuildContext context) {
    return const LegalDocumentView(
      title: 'Privacy Policy',
      assetPath: 'assets/legal/privacy_policy.txt',
    );
  }
}
