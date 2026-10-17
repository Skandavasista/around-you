import 'package:around_you/constants/constants.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/chat/model/chat_guard_model.dart';
import 'package:around_you/router/api_route.dart';
import 'package:around_you/utils/storage_utils.dart';

class ChatRepository {
  static final dio = DioUtil();

  /// The backend caps a request at 10 peer UIDs.
  static const int maxIdsPerRequest = 10;

  /// Splits ids into request-sized batches, dropping empties and duplicates.
  ///
  /// Sending more than [maxIdsPerRequest] in one request is a 422, so an inbox
  /// of 100 threads must become 10 requests rather than 1 oversized one (or
  /// 100 single-id ones).
  static List<List<String>> chunkIds(List<String> ids) {
    final unique = ids.where((id) => id.isNotEmpty).toSet().toList();
    return [
      for (var start = 0; start < unique.length; start += maxIdsPerRequest)
        unique.sublist(
          start,
          start + maxIdsPerRequest > unique.length
              ? unique.length
              : start + maxIdsPerRequest,
        ),
    ];
  }

  /// Picks the endpoint matching this account's own role. All three take the
  /// same body; the backend reads the caller from the bearer token.
  Future<String> _route() async {
    final role = await SecureStorage.instance.read(AppStrings.userType);
    switch (role) {
      case 'blogger':
        return ApiRoute.checkChatAllowedBlogs;
      case 'organization':
        return ApiRoute.checkChatAllowedOrgs;
      default:
        return ApiRoute.checkChatAllowedUser;
    }
  }

  /// Picks the block endpoint matching this account's own role.
  ///
  /// Same three-way split as [_route], against the block_user family. All
  /// three take the same body; the backend reads the blocker from the token.
  Future<String> _blockRoute() async {
    final role = await SecureStorage.instance.read(AppStrings.userType);
    switch (role) {
      case 'blogger':
        return ApiRoute.blockBlogUser;
      case 'organization':
        return ApiRoute.blockOrgsUser;
      default:
        return ApiRoute.blockUser;
    }
  }

  /// Blocks [otherEntityId] on behalf of the signed-in account.
  ///
  /// Unlike [checkChatAllowed] this fails CLOSED: it rethrows so the caller can
  /// tell the user it did not work. Blocking is a safety action, and silently
  /// swallowing a failure would leave someone believing they are protected
  /// when they are not.
  Future<void> blockUser(String otherEntityId) async {
    if (otherEntityId.isEmpty) {
      throw ArgumentError('blockUser needs an entity id');
    }
    final route = await _blockRoute();
    await dio.post(route, body: {"blocked_user_id": otherEntityId});
  }

  /// Asks whether chat is permitted with each of [otherEntityIds], returning a
  /// result per id keyed by that id.
  ///
  /// Requests are chunked to [maxIdsPerRequest] because more than 10 ids is a
  /// 422. Results are keyed by `other_entity_id` from the response rather than
  /// by position, so a reordered or short response can't mislabel a peer.
  ///
  /// Fails OPEN: if a chunk errors (offline, 5xx, expired token) its ids come
  /// back as [ChatGuardResult.unchecked] — allowed. A blocked message slipping
  /// through during an outage is the behaviour that already ships today,
  /// whereas failing closed would silently break all messaging whenever the
  /// endpoint hiccups.
  Future<Map<String, ChatGuardResult>> checkChatAllowed(
    List<String> otherEntityIds,
  ) async {
    final chunks = chunkIds(otherEntityIds);
    if (chunks.isEmpty) return {};

    final results = <String, ChatGuardResult>{};
    final route = await _route();

    for (final chunk in chunks) {
      try {
        final response = await dio.post(
          route,
          body: {"other_entity_ids": chunk},
        );
        final raw = (response is Map ? response['results'] : null) as List?;
        for (final item in raw ?? const []) {
          if (item is! Map) continue;
          final parsed = ChatGuardResult.fromJson(
            Map<String, dynamic>.from(item),
          );
          if (parsed.otherEntityId.isNotEmpty) {
            results[parsed.otherEntityId] = parsed;
          }
        }
      } catch (_) {
        // Leave this chunk unresolved; filled in as allowed below.
      }

      for (final id in chunk) {
        results.putIfAbsent(id, () => ChatGuardResult.unchecked(id));
      }
    }

    return results;
  }
}
