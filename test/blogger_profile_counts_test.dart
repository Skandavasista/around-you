import 'package:around_you/pages/profile/model/blogger_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('followers reaches the UI whatever shape the API sends', () {
    test('nested inside profile[0] (unchanged behaviour)', () {
      final m = BloggerProfileModel.fromJson({
        'profile': [{'blogger_id': 'b1', 'followers': 2, 'total_posts': 7}],
        'posts': [],
      });
      expect(m.profile!.first.followers, 2);
      expect(m.profile!.first.totalPosts, 7);
    });

    test('at the root, alongside profile — was rendering blank', () {
      final m = BloggerProfileModel.fromJson({
        'profile': [{'blogger_id': 'b1'}],
        'posts': [],
        'followers': 2,
        'total_posts': 7,
      });
      expect(m.profile!.first.followers, 2);
      expect(m.profile!.first.totalPosts, 7);
    });

    test('nested wins over root, never overwritten', () {
      final m = BloggerProfileModel.fromJson({
        'profile': [{'blogger_id': 'b1', 'followers': 5}],
        'posts': [],
        'followers': 99,
      });
      expect(m.profile!.first.followers, 5);
    });

    test('numeric string does not throw and parses', () {
      final m = BloggerProfileModel.fromJson({
        'profile': [{'blogger_id': 'b1', 'followers': '2'}],
        'posts': [],
      });
      expect(m.profile!.first.followers, 2);
    });

    test('absent everywhere stays null', () {
      final m = BloggerProfileModel.fromJson({
        'profile': [{'blogger_id': 'b1'}],
        'posts': [],
      });
      expect(m.profile!.first.followers, isNull);
    });
  });
}
