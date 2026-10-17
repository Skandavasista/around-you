import 'package:around_you/pages/profile/screen/widget/legal_document_view.dart';
import 'package:flutter/material.dart';

/// The Terms and Conditions, as published on aroundyou.co.in/terms.
///
/// The text used to be a hand-maintained summary written directly in this
/// file, which meant any legal change needed an app release. It is now the
/// full published document, shipped as an asset — see
/// assets/legal/terms_and_conditions.txt.
class TermAndCondition extends StatelessWidget {
  const TermAndCondition({super.key});

  @override
  Widget build(BuildContext context) {
    return const LegalDocumentView(
      title: 'Terms and Conditions',
      assetPath: 'assets/legal/terms_and_conditions.txt',
    );
  }
}
