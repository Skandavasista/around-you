import 'package:flutter_test/flutter_test.dart';

/// Mirrors HomeCubit.roleBasedAccess's handling of the feed list.
///
/// The real cubit cannot be constructed in a unit test — it holds a
/// `FirebaseFirestore.instance` field initializer — so the rules are restated
/// here. Keep them in step with home_cubit.dart.
enum Status { int, loading, success, failed }

class Feed {
  List<String> posts = [];
  Status status = Status.int;
  String nextCursor = '';
  int currentPage = 0;
  bool lastWasLoadMore = false;

  /// Frames the UI would have painted, recorded at every yield point.
  final List<String> paintedFrames = [];

  /// What the feed renders for a given state, mirroring home_screen's
  /// if/else-if chain: loading first, then empty, then the list.
  String get rendered {
    if (status == Status.loading || status == Status.int) return 'shimmer';
    if (posts.isEmpty) return 'empty';
    return posts.join(',');
  }

  /// roleBasedAccess as it now stands. The recorded frame stands in for the
  /// await on SecureStorage: the point at which a frame can be painted.
  void roleBasedAccess({bool lodeMore = false}) {
    if (!lodeMore) {
      status = Status.loading;
      posts = [];
      currentPage = 0;
      nextCursor = '';
    }
    paintedFrames.add(rendered); // the await yields here
    // ...the fetch follows and replaces the list.
  }

  void onPostsArrived(List<String> fresh, {String cursor = 'c2'}) {
    posts = lastWasLoadMore ? [...posts, ...fresh] : fresh;
    status = Status.success;
    nextCursor = cursor;
  }
}

/// The same method before the fix: nothing emitted before the await.
class LegacyFeed extends Feed {
  @override
  void roleBasedAccess({bool lodeMore = false}) {
    paintedFrames.add(rendered); // the await yields here, state untouched
  }
}

void main() {
  group('the reported bug: previous tab posts flash on switch', () {
    test('legacy painted the previous tab list', () {
      final feed =
          LegacyFeed()
            ..posts = ['home-1', 'home-2']
            ..status = Status.success;

      feed.roleBasedAccess(); // user taps Sales & Offers

      expect(
        feed.paintedFrames.single,
        'home-1,home-2',
        reason: 'the old tab content was visible under the new tab',
      );
    });

    test('the gap now paints the shimmer instead', () {
      final feed =
          Feed()
            ..posts = ['home-1', 'home-2']
            ..status = Status.success;

      feed.roleBasedAccess();

      expect(feed.paintedFrames.single, 'shimmer');
    });

    test('no stale post can survive into the painted frame', () {
      for (final previous in [
        <String>[],
        ['a'],
        ['a', 'b', 'c'],
      ]) {
        final feed =
            Feed()
              ..posts = List.of(previous)
              ..status = Status.success;
        feed.roleBasedAccess();
        expect(feed.paintedFrames.single, 'shimmer', reason: '$previous');
        expect(feed.posts, isEmpty);
      }
    });

    test('the new tab list replaces it once it arrives', () {
      final feed =
          Feed()
            ..posts = ['home-1']
            ..status = Status.success;
      feed.roleBasedAccess();
      feed.onPostsArrived(['sales-1', 'sales-2']);
      expect(feed.rendered, 'sales-1,sales-2');
    });
  });

  group('pagination must not be broken by the clear', () {
    test('scrolling to the bottom keeps the loaded posts', () {
      // The scroll listener calls roleBasedAccess(lodeMore: true). Clearing
      // unconditionally here would wipe the feed on every scroll — the bug
      // this guard exists to prevent.
      final feed =
          Feed()
            ..posts = ['p1', 'p2', 'p3']
            ..status = Status.success
            ..nextCursor = 'c1'
            ..lastWasLoadMore = true;

      feed.roleBasedAccess(lodeMore: true);

      expect(feed.posts, ['p1', 'p2', 'p3']);
      expect(feed.paintedFrames.single, 'p1,p2,p3');
    });

    test('load-more keeps the cursor it needs', () {
      final feed =
          Feed()
            ..posts = ['p1']
            ..status = Status.success
            ..nextCursor = 'c1'
            ..lastWasLoadMore = true;

      feed.roleBasedAccess(lodeMore: true);

      expect(feed.nextCursor, 'c1', reason: 'the next page would be lost');
    });

    test('load-more does not flip the status to loading', () {
      // That would swap the list for a shimmer mid-scroll.
      final feed =
          Feed()
            ..posts = ['p1']
            ..status = Status.success
            ..lastWasLoadMore = true;

      feed.roleBasedAccess(lodeMore: true);

      expect(feed.status, Status.success);
    });

    test('load-more appends rather than replacing', () {
      final feed =
          Feed()
            ..posts = ['p1', 'p2']
            ..status = Status.success
            ..lastWasLoadMore = true;

      feed.roleBasedAccess(lodeMore: true);
      feed.onPostsArrived(['p3']);

      expect(feed.posts, ['p1', 'p2', 'p3']);
    });

    test('a fresh load resets the cursor so it starts from page one', () {
      final feed =
          Feed()
            ..posts = ['p1']
            ..nextCursor = 'c9'
            ..currentPage = 4
            ..status = Status.success;

      feed.roleBasedAccess();

      expect(feed.nextCursor, '');
      expect(feed.currentPage, 0);
    });
  });

  test('legacy and new agree once the data has arrived', () {
    // The fix changes only the frame painted during the gap, never the
    // end state.
    final now =
        Feed()
          ..posts = ['old']
          ..status = Status.success;
    now.roleBasedAccess();
    now.onPostsArrived(['new-1', 'new-2']);

    final before =
        LegacyFeed()
          ..posts = ['old']
          ..status = Status.success;
    before.roleBasedAccess();
    before.onPostsArrived(['new-1', 'new-2']);

    expect(now.rendered, before.rendered);
    expect(now.posts, before.posts);
  });
}
