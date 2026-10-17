import 'package:around_you/pages/profile/screen/widget/legal_document_view.dart';
import 'package:flutter/material.dart';

/// The Community Guidelines.
///
/// The Terms and Conditions already refer to "our Community Guidelines" in two
/// places, and both comment screens styled the phrase as a link, but no such
/// document existed — the link was inert text. This is that document.
class CommunityGuidelines extends StatelessWidget {
  const CommunityGuidelines({super.key});

  @override
  Widget build(BuildContext context) {
    return const LegalDocumentView(
      title: 'Community Guidelines',
      assetPath: 'assets/legal/community_guidelines.txt',
    );
  }
}
