import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards the legal documents shipped in assets/legal/.
///
/// These fail silently in production: a missing pubspec entry or a mangled
/// extraction shows a blank or error page where the Privacy Policy should be,
/// and nobody notices until a Play review or a user complaint.
void main() {
  const privacyPath = 'assets/legal/privacy_policy.txt';
  const termsPath = 'assets/legal/terms_and_conditions.txt';

  List<String> linesOf(String path) =>
      File(path)
          .readAsStringSync()
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .toList();

  test('both documents are bundled by pubspec', () {
    // Without this entry rootBundle.loadString throws and the screen shows its
    // error state instead of the policy.
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('assets/legal/'));
  });

  group('the files exist and carry the full document', () {
    test('privacy policy', () {
      expect(File(privacyPath).existsSync(), isTrue);
      final lines = linesOf(privacyPath);
      expect(lines.first, '# Privacy Policy');
      expect(lines.length, greaterThan(80));
    });

    test('terms and conditions', () {
      expect(File(termsPath).existsSync(), isTrue);
      final lines = linesOf(termsPath);
      expect(lines.first, '# Terms and Conditions');
      expect(lines.length, greaterThan(120));
    });

    test('the sections a reviewer looks for are present', () {
      final privacy = File(privacyPath).readAsStringSync();
      for (final required in [
        'Digital Personal Data Protection Act, 2023',
        'Grievance Officer',
        'Account deletion and retention',
        'support@aroundyou.co.in',
      ]) {
        expect(privacy, contains(required), reason: 'privacy lost "$required"');
      }

      final terms = File(termsPath).readAsStringSync();
      for (final required in [
        'Account Deletion',
        'Governing Law',
        'Limitation of Liability',
        'support@aroundyou.co.in',
      ]) {
        expect(terms, contains(required), reason: 'terms lost "$required"');
      }
    });
  });

  group('the markup the renderer relies on', () {
    test('every document has headings', () {
      for (final path in [privacyPath, termsPath]) {
        final headings = linesOf(path).where((l) => l.startsWith('# '));
        expect(headings.length, greaterThan(10), reason: path);
      }
    });

    test('a heading is never empty', () {
      for (final path in [privacyPath, termsPath]) {
        for (final line in linesOf(path).where((l) => l.startsWith('# '))) {
          expect(line.substring(2).trim(), isNotEmpty, reason: path);
        }
      }
    });

    test('the grievance address is body text, not a heading', () {
      // "#119, 13thcross" has no space after the hash, so it must not be
      // mistaken for markup. This is the case that would silently mangle a
      // legally required disclosure.
      final privacy = linesOf(privacyPath);
      final withAddress = privacy.where((l) => l.contains('#119')).toList();
      expect(withAddress, isNotEmpty, reason: 'the address went missing');
      for (final line in withAddress) {
        expect(line.startsWith('# '), isFalse, reason: line);
      }
    });
  });

  group('the extraction left no residue', () {
    test('no XML or entity fragments survived the docx', () {
      for (final path in [privacyPath, termsPath]) {
        final raw = File(path).readAsStringSync();
        for (final residue in ['<w:', '</w:', '&amp;', '&lt;', '&quot;']) {
          expect(raw, isNot(contains(residue)), reason: '$path has $residue');
        }
      }
    });

    test('the two documents do not overlap', () {
      // The source file holds both; a bad split would duplicate one inside
      // the other.
      expect(
        File(privacyPath).readAsStringSync(),
        isNot(contains('23.9 Governing Language')),
        reason: 'terms content leaked into the privacy policy',
      );
      expect(
        File(termsPath).readAsStringSync(),
        isNot(contains('3.1 Account types')),
        reason: 'privacy content leaked into the terms',
      );
    });
  });
}
