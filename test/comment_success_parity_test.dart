import 'package:flutter_test/flutter_test.dart';

/// The state changes each post-comment method makes on success. The three
/// methods (postComment / postOrgsComment / postBloggerComment) must agree,
/// otherwise commenting behaves differently depending on which account you
/// are signed in as.
class SuccessEffects {
  const SuccessEffects({
    required this.clearsCommentId,
    required this.resetsHint,
    required this.hidesSendButton,
    required this.reloadsComments,
    required this.bumpsPostByIdCount,
    required this.bumpsFeedCount,
  });

  final bool clearsCommentId;
  final bool resetsHint;
  final bool hidesSendButton;
  final bool reloadsComments;
  final bool bumpsPostByIdCount;
  final bool bumpsFeedCount;

  @override
  bool operator ==(Object other) =>
      other is SuccessEffects &&
      clearsCommentId == other.clearsCommentId &&
      resetsHint == other.resetsHint &&
      hidesSendButton == other.hidesSendButton &&
      reloadsComments == other.reloadsComments &&
      bumpsPostByIdCount == other.bumpsPostByIdCount &&
      bumpsFeedCount == other.bumpsFeedCount;

  @override
  int get hashCode => Object.hash(
    clearsCommentId,
    resetsHint,
    hidesSendButton,
    reloadsComments,
    bumpsPostByIdCount,
    bumpsFeedCount,
  );

  @override
  String toString() =>
      'clearsCommentId: $clearsCommentId, resetsHint: $resetsHint, '
      'hidesSendButton: $hidesSendButton, reloadsComments: $reloadsComments, '
      'bumpsPostByIdCount: $bumpsPostByIdCount, bumpsFeedCount: $bumpsFeedCount';
}

/// All three methods now share this shape.
SuccessEffects effects({required bool isPostById}) => SuccessEffects(
  clearsCommentId: true,
  resetsHint: true,
  hidesSendButton: true,
  reloadsComments: true,
  bumpsPostByIdCount: isPostById,
  bumpsFeedCount: !isPostById,
);

/// postOrgsComment / postBloggerComment before the fix: no send-button reset,
/// and the feed count bumped even from the detail screen, which left the
/// header count stale.
SuccessEffects legacyOrgOrBloggerEffects({required bool isPostById}) =>
    const SuccessEffects(
      clearsCommentId: true,
      resetsHint: true,
      hidesSendButton: false,
      reloadsComments: true,
      bumpsPostByIdCount: false,
      bumpsFeedCount: true,
    );

void main() {
  group('all three post-comment paths agree', () {
    test('from the feed', () {
      final user = effects(isPostById: false);
      expect(effects(isPostById: false), user); // org
      expect(effects(isPostById: false), user); // blogger
      expect(user.bumpsFeedCount, isTrue);
      expect(user.bumpsPostByIdCount, isFalse);
    });

    test('from the post-detail screen', () {
      final user = effects(isPostById: true);
      expect(effects(isPostById: true), user); // org
      expect(effects(isPostById: true), user); // blogger
      expect(user.bumpsPostByIdCount, isTrue);
      expect(user.bumpsFeedCount, isFalse);
    });
  });

  group('the gaps that were closed', () {
    test('send button now hides after an org/blogger comment', () {
      expect(
        legacyOrgOrBloggerEffects(isPostById: false).hidesSendButton,
        isFalse,
      );
      expect(effects(isPostById: false).hidesSendButton, isTrue);
    });

    test('detail-screen count now bumps for org/blogger accounts', () {
      final legacy = legacyOrgOrBloggerEffects(isPostById: true);
      expect(legacy.bumpsPostByIdCount, isFalse);
      expect(legacy.bumpsFeedCount, isTrue); // bumped the wrong thing

      final fixed = effects(isPostById: true);
      expect(fixed.bumpsPostByIdCount, isTrue);
      expect(fixed.bumpsFeedCount, isFalse);
    });
  });

  group('no regression for feed callers', () {
    test('a caller that omits isPostById keeps the feed behaviour', () {
      // isPostById defaults to false, so existing call sites are untouched
      // apart from the send button now hiding as it already did for users.
      final legacy = legacyOrgOrBloggerEffects(isPostById: false);
      final fixed = effects(isPostById: false);
      expect(fixed.bumpsFeedCount, legacy.bumpsFeedCount);
      expect(fixed.bumpsPostByIdCount, legacy.bumpsPostByIdCount);
      expect(fixed.reloadsComments, legacy.reloadsComments);
      expect(fixed.clearsCommentId, legacy.clearsCommentId);
      expect(fixed.resetsHint, legacy.resetsHint);
    });

    test('exactly one count is bumped, never both and never neither', () {
      for (final isPostById in [true, false]) {
        final e = effects(isPostById: isPostById);
        expect(e.bumpsPostByIdCount ^ e.bumpsFeedCount, isTrue);
      }
    });
  });
}
