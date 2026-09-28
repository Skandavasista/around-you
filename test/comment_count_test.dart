import 'package:flutter_test/flutter_test.dart';

/// A comment tree node, mirroring CommentModel's id + replies.
class C {
  C(this.id, [this.replies = const []]);
  final String id;
  final List<C> replies;
}

/// Mirrors HomeCubit._countComments.
int countComments(List<C> comments) =>
    comments.fold(0, (n, c) => n + 1 + countComments(c.replies));

/// Mirrors removeCommentRecursively.
List<C> removeComment(List<C> comments, String id) => comments
    .where((c) => c.id != id)
    .map((c) => C(c.id, removeComment(c.replies, id)))
    .toList();

/// Mirrors deleteComment's count adjustment: how many comments actually went.
int removedBy(List<C> tree, String id) =>
    countComments(tree) - countComments(removeComment(tree, id));

/// Clamped decrement, as applied to postById / userPostModel / ProfileCubit.
int applyDelete(int count, int removed) {
  if (removed <= 0) return count; // nothing matched — leave it alone
  final next = count - removed;
  return next < 0 ? 0 : next;
}

void main() {
  // Comments plus one reply on the first.
  List<C> tree() => [
    C('a', [C('a1')]),
    C('b'),
    C('c', [C('c1'), C('c2', [C('c2a')])]),
  ];

  group('counting what a delete removes', () {
    test('the tree counts replies, as the add path does', () {
      // a, a1, b, c, c1, c2, c2a
      expect(countComments(tree()), 7);
    });

    test('a leaf comment removes one', () {
      expect(removedBy(tree(), 'b'), 1);
    });

    test('a reply removes one', () {
      expect(removedBy(tree(), 'a1'), 1);
    });

    test('a parent removes itself and its replies', () {
      expect(removedBy(tree(), 'a'), 2); // a + a1
      expect(removedBy(tree(), 'c'), 4); // c + c1 + c2 + c2a
    });

    test('a nested parent removes its own subtree', () {
      expect(removedBy(tree(), 'c2'), 2); // c2 + c2a
    });

    test('an unknown id removes nothing', () {
      expect(removedBy(tree(), 'nope'), 0);
    });
  });

  group('the reported bug: count only ever went up', () {
    test('deleting now decreases the count', () {
      const countBefore = 7;
      final removed = removedBy(tree(), 'b');
      expect(applyDelete(countBefore, removed), 6);
    });

    test('add then delete returns to where it started', () {
      var count = 7;
      count += 1; // posting a comment
      expect(count, 8);
      count = applyDelete(count, 1); // deleting it again
      expect(count, 7);
    });

    test('deleting a thread drops the count by the whole subtree', () {
      expect(applyDelete(7, removedBy(tree(), 'c')), 3);
    });
  });

  group('the count can never go wrong', () {
    test('never negative, even if the local number is stale', () {
      expect(applyDelete(0, 1), 0);
      expect(applyDelete(2, 5), 0);
    });

    test('an unmatched delete leaves the count untouched', () {
      expect(applyDelete(7, removedBy(tree(), 'nope')), 7);
      expect(applyDelete(7, 0), 7);
    });

    test('repeated deletes of the same id only count once', () {
      var remaining = tree();
      var count = 7;

      final first = removedBy(remaining, 'a');
      remaining = removeComment(remaining, 'a');
      count = applyDelete(count, first);
      expect(count, 5);

      // Deleting the same id again finds nothing left to remove.
      final second = removedBy(remaining, 'a');
      expect(second, 0);
      count = applyDelete(count, second);
      expect(count, 5);
    });

    test('the count always tracks the tree it describes', () {
      var remaining = tree();
      var count = countComments(remaining);
      for (final id in ['a1', 'b', 'c2', 'a', 'c']) {
        final removed = removedBy(remaining, id);
        remaining = removeComment(remaining, id);
        count = applyDelete(count, removed);
        expect(
          count,
          countComments(remaining),
          reason: 'count drifted from the tree after deleting $id',
        );
      }
      expect(count, 0);
    });
  });
}
