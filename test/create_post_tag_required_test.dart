import 'package:flutter_test/flutter_test.dart';

enum Account { user, organization, blogger }

/// What the submit path does about tags.
class TagGate {
  TagGate({
    required this.account,
    required this.category,
    required this.selectedTags,
    required this.isEdit,
  });

  final Account account;
  final String category;
  final List<String> selectedTags;
  final bool isEdit;

  /// CreatePostCubit._isTagsRequired
  bool get isTagsRequired =>
      category.isNotEmpty || account != Account.user;

  /// Whether the Tags section renders at all. The screen bails with
  /// SizedBox.shrink when the category is empty, and an organization's category
  /// is derived from its organization type rather than the dropdown, so it is
  /// never empty there.
  bool get tagsSectionVisible =>
      account == Account.organization || category.isNotEmpty;

  /// CreatePostCubit._blockedOnMissingTags — true means the submit stops.
  bool get blocked {
    if (isEdit || !isTagsRequired || selectedTags.isNotEmpty) return false;
    return true;
  }

  /// The snackbar text, or null when nothing is shown.
  String? get message {
    if (!blocked) return null;
    final needsCategoryFirst =
        account == Account.blogger && category.isEmpty;
    return needsCategoryFirst
        ? 'Please select a category, then choose at least one tag'
        : 'Please select at least one tag';
  }
}

/// Before the fix: the submit stopped identically, but said nothing.
String? legacyMessage(TagGate gate) => null;

TagGate gate({
  Account account = Account.user,
  String category = 'Regular',
  List<String> selectedTags = const [],
  bool isEdit = false,
}) => TagGate(
  account: account,
  category: category,
  selectedTags: selectedTags,
  isEdit: isEdit,
);

void main() {
  group('the check itself was already there', () {
    test('a required tag blocks the submit', () {
      expect(gate(selectedTags: []).blocked, isTrue);
    });

    test('one tag is enough', () {
      expect(gate(selectedTags: ['help']).blocked, isFalse);
    });

    test('editing is exempt, as before', () {
      expect(gate(selectedTags: [], isEdit: true).blocked, isFalse);
    });

    test('a user with no category is exempt, as before', () {
      expect(gate(category: '', selectedTags: []).blocked, isFalse);
    });
  });

  group('the reported gap: no snackbar', () {
    test('it used to block in silence', () {
      final g = gate(selectedTags: []);
      expect(g.blocked, isTrue);
      expect(legacyMessage(g), isNull);
    });

    test('now it says so', () {
      expect(gate(selectedTags: []).message,
          'Please select at least one tag');
    });

    test('nothing is said when the submit is allowed through', () {
      expect(gate(selectedTags: ['help']).message, isNull);
      expect(gate(selectedTags: [], isEdit: true).message, isNull);
      expect(gate(category: '', selectedTags: []).message, isNull);
    });
  });

  group('the blogger dead end', () {
    test('a blogger with no category is required to tag but shown no tags', () {
      final g = gate(account: Account.blogger, category: '', selectedTags: []);
      expect(g.isTagsRequired, isTrue);
      expect(g.tagsSectionVisible, isFalse, reason: 'nothing to select');
      expect(g.blocked, isTrue);
      // Previously: blocked, inline error unrenderable, no snackbar — the Post
      // button did nothing at all, with no way to find out why.
      expect(legacyMessage(g), isNull);
    });

    test('the message names the category, which is the real blocker', () {
      expect(
        gate(account: Account.blogger, category: '', selectedTags: []).message,
        'Please select a category, then choose at least one tag',
      );
    });

    test('picking a category recovers: tags appear and can satisfy it', () {
      final chosen =
          gate(account: Account.blogger, category: 'Food', selectedTags: []);
      expect(chosen.tagsSectionVisible, isTrue);
      expect(chosen.message, 'Please select at least one tag');

      final tagged = gate(
        account: Account.blogger,
        category: 'Food',
        selectedTags: ['tasty'],
      );
      expect(tagged.blocked, isFalse);
    });

    test('an organization is not in that position', () {
      // Its category comes from the organization type, so tags always render
      // and the plain message is the actionable one.
      final g = gate(
        account: Account.organization,
        category: '',
        selectedTags: [],
      );
      expect(g.tagsSectionVisible, isTrue);
      expect(g.message, 'Please select at least one tag');
    });
  });

  test('what is accepted has not changed anywhere in the matrix', () {
    for (final account in Account.values) {
      for (final category in ['', 'Regular']) {
        for (final tags in [<String>[], ['help']]) {
          for (final isEdit in [false, true]) {
            final g = gate(
              account: account,
              category: category,
              selectedTags: tags,
              isEdit: isEdit,
            );
            // The legacy condition, spelled out.
            final legacyBlocked =
                !isEdit &&
                (category.isNotEmpty || account != Account.user) &&
                tags.isEmpty;
            expect(
              g.blocked,
              legacyBlocked,
              reason: '$account category="$category" tags=$tags edit=$isEdit',
            );
          }
        }
      }
    }
  });
}
