import 'dart:async';
import 'package:around_you/constants/constants.dart';
import 'package:around_you/utils/storage_utils.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/chat/domain/chat_state.dart';
import 'package:around_you/pages/chat/model/chat_guard_model.dart';
import 'package:around_you/pages/chat/repository/chat_repository.dart';
import 'package:around_you/pages/chat/domain/user_presence_service.dart';
import 'package:around_you/pages/profile/domain/profile_state.dart';
import 'package:around_you/utils/app_debouncer.dart';
import 'package:around_you/utils/snack_bar.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart';

class ChatCubit extends Cubit<ChatState> {
  ChatCubit() : super(ChatState.init()) {
    deBouncer = AppDeBouncer(delay: const Duration(milliseconds: 800));
  }

  late AppDeBouncer deBouncer;
  final ChatRepository chatRepository = ChatRepository();

  /// First-seen timestamp per message id, so a message never changes identity.
  ///
  /// A just-sent message arrives twice: once as a local write with no resolved
  /// serverTimestamp (so it falls back to "now"), then again once the server
  /// stamps it. Letting createdAt change between the two made it a different
  /// object, so the list was replaced and the bubble visibly vanished and came
  /// back. Pinning the first value keeps it stable — the time shown is the
  /// local send time, which is what messaging apps display anyway.
  final Map<String, DateTime> _messageCreatedAt = {};

  /// The last send that was accepted, used to swallow a double tap.
  ///
  /// Sending awaits a permission check before it writes anything, and the send
  /// button stays live throughout — so a second tap in that window produced a
  /// second identical message. Keyed on chat + text rather than a plain
  /// in-flight flag so genuinely different messages sent in quick succession
  /// all still go through.
  String? _lastSentKey;
  DateTime? _lastSentAt;
  static const Duration _duplicateSendWindow = Duration(seconds: 2);

  /// Short-lived cache of check_chat_allowed verdicts, so opening a thread and
  /// immediately sending doesn't hit the endpoint twice. The guide suggests
  /// ~30s; a block taking effect one message late is acceptable, and every
  /// send re-checks once the entry goes stale.
  static const Duration _guardCacheTtl = Duration(seconds: 30);
  final Map<String, ChatGuardResult> _guardCache = {};
  final Map<String, DateTime> _guardCachedAt = {};

  bool _guardIsFresh(String id) {
    final at = _guardCachedAt[id];
    return at != null && DateTime.now().difference(at) < _guardCacheTtl;
  }

  void _cacheGuards(Map<String, ChatGuardResult> results) {
    final now = DateTime.now();
    for (final entry in results.entries) {
      _guardCache[entry.key] = entry.value;
      _guardCachedAt[entry.key] = now;
    }
  }

  /// Verdict for one peer, from cache when fresh.
  Future<ChatGuardResult> chatGuardFor(
    String otherUserId, {
    bool forceRefresh = false,
  }) async {
    if (otherUserId.isEmpty) return ChatGuardResult.unchecked(otherUserId);
    if (!forceRefresh && _guardIsFresh(otherUserId)) {
      return _guardCache[otherUserId]!;
    }
    final results = await chatRepository.checkChatAllowed([otherUserId]);
    _cacheGuards(results);
    return results[otherUserId] ?? ChatGuardResult.unchecked(otherUserId);
  }

  /// Blocks the other party in a thread, then re-reads the guard so the open
  /// screen swaps its composer for the blocked notice.
  ///
  /// Returns true when the block went through. The cached verdict for that
  /// peer is dropped first, so the refresh cannot be answered from the stale
  /// "allowed" entry written moments earlier when the thread was opened.
  ///
  /// The guard refresh is best-effort: if it fails the block has still
  /// happened server-side, so returning false here would be a lie. The caller
  /// leaves the thread either way and the inbox re-checks on its next pass.
  Future<bool> blockUser(String otherUserId) async {
    if (otherUserId.isEmpty) return false;
    try {
      await chatRepository.blockUser(otherUserId);
    } catch (e) {
      print('blockUser failed: $e');
      return false;
    }
    _guardCache.remove(otherUserId);
    _guardCachedAt.remove(otherUserId);
    try {
      await loadActiveChatGuard(otherUserId);
    } catch (e) {
      print('blockUser: guard refresh failed: $e');
    }
    return true;
  }

  /// Refreshes the verdict for the thread being opened and publishes it so the
  /// detail screen can swap the composer for a notice.
  Future<ChatGuardResult> loadActiveChatGuard(String otherUserId) async {
    final result = await chatGuardFor(otherUserId, forceRefresh: true);
    emit(state.copyWith(activeChatGuard: result));
    return result;
  }

  /// Peers whose tile the inbox can actually render right now: the open tab
  /// only. The other tabs' threads are checked when their tab is selected,
  /// which keeps a mixed inbox from paying for rows nobody is looking at.
  List<String> _visibleInboxPeerIds() {
    final tabType = switch (state.tabIndex) {
      2 => 'organization',
      _ => 'user',
    };
    return _allChats
        .where((chat) => chat['userType'] == tabType)
        .map((chat) => (chat['otherUserId'] ?? '').toString())
        .where((id) => id.isNotEmpty && id != state.currentUserId)
        .toSet()
        .toList();
  }

  /// Batch-checks the peers on the open inbox tab.
  ///
  /// Only peers whose verdict has gone stale are requested, because the chats
  /// listener re-fires on every message in every thread — without this, an
  /// active conversation would replay the whole batch on each keystroke's
  /// worth of traffic. A 100-thread inbox costs ceil(n/10) calls at most once
  /// per cache window, and 0 while the window holds.
  Future<void> refreshInboxChatGuards() async {
    final ids = _visibleInboxPeerIds();
    if (ids.isEmpty) return;

    final stale = ids.where((id) => !_guardIsFresh(id)).toList();
    if (stale.isEmpty) {
      // Nothing to fetch, but a tab switch still needs the cached verdicts
      // published so its badges appear without a round trip.
      _publishGuards({
        for (final id in ids)
          if (_guardCache[id] != null) id: _guardCache[id]!,
      });
      return;
    }

    final results = await chatRepository.checkChatAllowed(stale);
    if (isClosed) return;
    _cacheGuards(results);
    _publishGuards(results);
  }

  void _publishGuards(Map<String, ChatGuardResult> results) {
    if (results.isEmpty || isClosed) return;
    emit(state.copyWith(chatGuard: {...state.chatGuard, ...results}));
  }
  void clearHomeCubit() {
    _allChats = [];
    _guardCache.clear();
    _guardCachedAt.clear();
    _unreadInFlight.clear();
    emit(ChatState.init());
  }

  void onTabIndex(int index) {
    emit(state.copyWith(tabIndex: index == 2 ? 2 : 0));
    _filterChatsByUserType();
    unawaited(refreshInboxChatGuards());
  }

  StreamSubscription? _chatsSub;
  StreamSubscription? _presenceSub;
  StreamSubscription? _requestsSub;
  StreamSubscription? _messagesSub;
  StreamSubscription<bool>? _onlineStatusSubscription;
  StreamSubscription<DateTime?>? _lastSeenSubscription;

  String? _currentChatId;

  // --- Utility to generate chatId ---
  String _generateChatId(String uid1, String uid2) {
    final sorted = [uid1, uid2]..sort();
    return '${sorted[0]}_${sorted[1]}';
  }

  Future<String?> _allowedPeerType() async {
    final role = await SecureStorage.instance.read(AppStrings.userType);
    if (role == 'user') return 'organization';
    if (role == 'organization') return 'user';
    return null;
  }

  // --- START CHAT (create if doesn't exist) ---
  Future<String> startChat(String otherUserId, String userType) async {
    final allowedPeer = await _allowedPeerType();
    if (allowedPeer == null || userType != allowedPeer ||
        otherUserId.isEmpty || state.currentUserId.isEmpty ||
        otherUserId == state.currentUserId) {
      throw StateError('Only user–organization chats are supported.');
    }
    final chatId = _generateChatId(state.currentUserId, otherUserId);
    final chatRef = FirebaseFirestore.instance.collection('chats').doc(chatId);

    // The inbox already loaded and validated this existing conversation.
    // Keep the permission check at the caller; avoid a duplicate document read.
    if (_allChats.any((chat) => chat['chatId'] == chatId &&
        chat['otherUserId'] == otherUserId && chat['userType'] == allowedPeer)) {
      return chatId;
    }
    final doc = await chatRef.get(const GetOptions(source: Source.server));

    if (!doc.exists) {
      await chatRef.set({
        'participants': [state.currentUserId, otherUserId],
        // Empty, not a placeholder. This was hardcoded to 'hii', which the
        // inbox and request list render as the preview — so both sides saw a
        // message nobody had typed. No document is written to `messages`
        // here, so the thread really is empty until someone sends something;
        // the tiles now say so instead.
        'lastMessage': '',
        'lastTimestamp': FieldValue.serverTimestamp(),
        'status': {
          state.currentUserId:
              'requested', // 🔥 changed from accepted → requested
          otherUserId: 'pending', // 🔥 keep pending for other side
        },
        'userType': userType,
      });
    }
    return chatId;
  }

  // --- LISTEN TO CHATS ---
  void listenChats() {
    emit(state.copyWith(chatLoading: ApiStatus.loading));

    _chatsSub?.cancel();

    _chatsSub = FirebaseFirestore.instance
        .collection('chats')
        .where('participants', arrayContains: state.currentUserId)
        .snapshots(includeMetadataChanges: true)
        .listen(
          (snapshot) async {
            try {
              if (snapshot.metadata.hasPendingWrites) {
                return;
              }

              if (snapshot.metadata.isFromCache && snapshot.docs.isNotEmpty) {
                _forceServerFetch();
                return;
              }

              if (snapshot.docs.isEmpty) {
                _allChats = [];
                emit(
                  state.copyWith(
                    chatDetails: [],
                    chatLoading: ApiStatus.success,
                  ),
                );
                return;
              }

              await _processChatsSnapshot(snapshot);
            } catch (e) {
              print('Error in listenChats: $e');
              emit(
                state.copyWith(
                  error: e.toString(),
                  chatLoading: ApiStatus.failed,
                ),
              );
            }
          },
          onError: (e) {
            print('Firestore listener error: $e');
            emit(
              state.copyWith(
                error: e.toString(),
                chatLoading: ApiStatus.failed,
              ),
            );
          },
        );
  }

  // Force server fetch when cache is detected
  void _forceServerFetch() async {
    try {
      final serverSnapshot = await FirebaseFirestore.instance
          .collection('chats')
          .where('participants', arrayContains: state.currentUserId)
          .get(const GetOptions(source: Source.server));

      await _processChatsSnapshot(serverSnapshot);
    } catch (e) {
      print('Error forcing server fetch: $e');
    }
  }

  // Process chats snapshot
  String _searchQuery = '';
  List<Map<String, dynamic>> _allChats = [];

  Future<void> _processChatsSnapshot(QuerySnapshot snapshot) async {
    try {
      if (snapshot.docs.isEmpty) {
        _allChats = [];
        emit(state.copyWith(chatDetails: [], chatLoading: ApiStatus.success));
        return;
      }

      final allowedPeer = await _allowedPeerType();
      final userCache = <String, Map<String, dynamic>>{};
      final futures =
          snapshot.docs.map((doc) async {
            try {
              final data = doc.data() as Map<String, dynamic>;
              final participants = List<String>.from(
                data['participants'] ?? [],
              );

              final otherUserId = participants.firstWhere(
                (id) => id != state.currentUserId,
                orElse: () => state.currentUserId,
              );

              // Cache user data to avoid repeated fetches
              if (!userCache.containsKey(otherUserId)) {
                final userDoc = await FirebaseFirestore.instance
                    .collection('users')
                    .doc(otherUserId)
                    .get(const GetOptions(source: Source.server));
                userCache[otherUserId] = userDoc.data() ?? {};
              }

              final otherUserData = userCache[otherUserId]!;
              if (allowedPeer == null || otherUserId == state.currentUserId ||
                  otherUserData['type'] != allowedPeer) return null;

              // Get unread count for this chat
              final unreadCount = await _getUnreadCount(doc.id, otherUserId);

              // Safely get status and userType
              final status = data['status'] as Map<String, dynamic>? ?? {};
              final otherUserStatus = status[otherUserId] ?? {};
              final userType = otherUserData['type'];

              return {
                'chatId': doc.id,
                'lastMessage': data['lastMessage'] ?? '',
                'lastTimestamp': data['lastTimestamp'],
                'otherUserId': otherUserId,
                'otherUserName': otherUserData['name'] ?? 'Unknown',
                'otherUserPhoto': otherUserData['photoUrl'] ?? '',
                'unreadCount': unreadCount,
                'status': otherUserStatus,
                'userType': userType,
              };
            } catch (e) {
              print('Error processing individual chat ${doc.id}: $e');
              return null; // Return null for failed chats
            }
          }).toList();

      final results = await Future.wait(futures);

      // Filter out null results (failed chats)
      final chatWithDetails =
          results
              .where((chat) => chat != null)
              .cast<Map<String, dynamic>>()
              .toList();

      // Sort by lastTimestamp
      chatWithDetails.sort((a, b) {
        final aTime = a['lastTimestamp'] as Timestamp?;
        final bTime = b['lastTimestamp'] as Timestamp?;
        if (aTime == null && bTime == null) return 0;
        if (aTime == null) return 1;
        if (bTime == null) return -1;
        return bTime.compareTo(aTime);
      });

      // Store all chats for search functionality
      _allChats = chatWithDetails;
      //apply filter
      _filterChatsByUserType();

      // Fire-and-forget: the list renders immediately and blocked/deleted
      // threads pick up their badge when the verdicts land. Awaiting here
      // would stall the inbox behind a network call.
      unawaited(refreshInboxChatGuards());

      emit(state.copyWith(chatLoading: ApiStatus.success));
    } catch (e) {
      emit(state.copyWith(error: e.toString(), chatLoading: ApiStatus.failed));
    }
  }

  // Helper method to filter chats by search query
  List<Map<String, dynamic>> _filterChatsBySearch(
    List<Map<String, dynamic>> chats,
    String query,
  ) {
    final lowerQuery = query.toLowerCase().trim();
    if (lowerQuery.isEmpty) return chats;

    return chats.where((chat) {
      final otherUserName = (chat['otherUserName'] as String).toLowerCase();
      final lastMessage = (chat['lastMessage'] as String).toLowerCase();

      return otherUserName.contains(lowerQuery) ||
          lastMessage.contains(lowerQuery);
    }).toList();
  }

  // Search method
  void searchChats() {
    deBouncer(() {
      _searchQuery = state.searchText.text.trim();
      _filterChatsByUserType();
    });
  }

  // Clear search
  void clearSearch() {
    _searchQuery = '';
    state.searchText.clear();
    _filterChatsByUserType();
  }

  // --- GET UNREAD COUNT ---
  final Map<String, Future<int>> _unreadInFlight = {};

  Future<int> _getUnreadCount(String chatId, String peerId) async {
    final viewer = state.currentUserId;
    final key = '$viewer:$chatId';
    final existing = _unreadInFlight[key];
    if (existing != null) return existing;
    final request = _readUnreadCount(chatId, peerId, viewer);
    _unreadInFlight[key] = request;
    try {
      return await request;
    } finally {
      if (identical(_unreadInFlight[key], request)) _unreadInFlight.remove(key);
    }
  }

  Future<int> _readUnreadCount(String chatId, String peerId, String viewer) async {
    try {
      // Two-party chats: fetch only the peer's messages using one indexed field.
      // A missing readBy entry is unread; no per-user composite index needed.
      final messages = await FirebaseFirestore.instance
          .collection('chats').doc(chatId).collection('messages')
          .where('senderId', isEqualTo: peerId).get();
      return messages.docs.where((doc) {
        final readBy = doc.data()['readBy'];
        return readBy is! Map || readBy[viewer] == null;
      }).length;
    } catch (e) {
      debugPrint('[CHAT] Unread count failed: $e');
      return 0;
    }
  }

  // --- REFRESH CHATS ---
  void refreshChats() {
    emit(state.copyWith(chatLoading: ApiStatus.loading));
    _forceServerFetch();
  }

  // --- LISTEN TO ACTIVE USERS (PRESENCE) ---
  void listenOnlineUsers() {
    emit(state.copyWith(chatLoading: ApiStatus.loading));

    _presenceSub?.cancel();

    _presenceSub = FirebaseDatabase.instance
        .ref('presence')
        .onValue
        .listen(
          (event) async {
            final data = event.snapshot.value as Map<dynamic, dynamic>? ?? {};
            final onlineIds =
                data.entries
                    .where((entry) => entry.value == true)
                    .map((e) => e.key.toString())
                    .where((id) => id != state.currentUserId)
                    .toList();

            final List<Map<String, dynamic>> userDetails = [];
            for (final uid in onlineIds) {
              try {
                final doc = await FirebaseFirestore.instance
                    .collection('users')
                    .doc(uid)
                    .get(const GetOptions(source: Source.server));
                if (doc.exists) {
                  final userData = doc.data()!;
                  userDetails.add({
                    'uid': uid,
                    'name': userData['name'],
                    'photoUrl': userData['photoUrl'],
                    'type': userData['type'],
                  });
                }
              } catch (_) {}
            }

            emit(
              state.copyWith(
                onlineUsers: userDetails,
                chatLoading: ApiStatus.success,
              ),
            );
          },
          onError: (e) {
            emit(
              state.copyWith(
                error: e.toString(),
                chatLoading: ApiStatus.failed,
              ),
            );
          },
        );
  }

  void listenRequests() {
    emit(state.copyWith(chatLoading: ApiStatus.loading));

    _requestsSub?.cancel();

    _requestsSub = FirebaseFirestore.instance
        .collection('chats')
        .where('participants', arrayContains: state.currentUserId)
        .snapshots(includeMetadataChanges: true)
        .listen(
          (snapshot) async {
            if (snapshot.metadata.hasPendingWrites) return;

            final pendingDocs =
                snapshot.docs.where((doc) {
                  final data = doc.data();
                  final status = Map<String, dynamic>.from(
                    data['status'] ?? {},
                  );

                  // ✅ Only requests where my status is "pending"
                  final myStatus = status[state.currentUserId];
                  return myStatus == 'pending';
                }).toList();

            if (pendingDocs.isEmpty) {
              emit(
                state.copyWith(requests: [], chatLoading: ApiStatus.success),
              );
              return;
            }

            final allowedPeer = await _allowedPeerType();
            final userCache = <String, Map<String, dynamic>>{};

            final futures =
                pendingDocs.map((doc) async {
                  final data = doc.data();
                  final participants = List<String>.from(data['participants']);
                  final otherUserId = participants.firstWhere(
                    (id) => id != state.currentUserId,
                    orElse: () => state.currentUserId,
                  );

                  if (!userCache.containsKey(otherUserId)) {
                    final userDoc =
                        await FirebaseFirestore.instance
                            .collection('users')
                            .doc(otherUserId)
                            .get();
                    userCache[otherUserId] = userDoc.data() ?? {};
                  }

                  final otherUserData = userCache[otherUserId]!;
                  if (allowedPeer == null || otherUserId == state.currentUserId ||
                      otherUserData['type'] != allowedPeer) return null;

                  return {
                    'chatId': doc.id,
                    'lastMessage': data['lastMessage'] ?? '',
                    'lastTimestamp': data['lastTimestamp'],
                    'otherUserId': otherUserId,
                    'otherUserName': otherUserData['name'] ?? 'Unknown',
                    'otherUserPhoto': otherUserData['photoUrl'] ?? '',
                    'status': data['status'],
                  };
                }).toList();

            final requestsWithDetails = await Future.wait(futures);

            emit(
              state.copyWith(
                requests: requestsWithDetails.whereType<Map<String, dynamic>>().toList(),
                chatLoading: ApiStatus.success,
              ),
            );
          },
          onError: (e) {
            emit(
              state.copyWith(
                error: e.toString(),
                chatLoading: ApiStatus.failed,
              ),
            );
          },
        );
  }

  // --- SEARCH ---

  // --- ACCEPT REQUEST ---
  Future<void> acceptRequest(String chatId) async {
    await FirebaseFirestore.instance.collection('chats').doc(chatId).update({
      'status.${state.currentUserId}': 'accepted',
    });
  }

  // --- SEND MESSAGE ---
  /// Sends a message unless chat with [otherUserId] is barred.
  ///
  /// Returns false when the send was refused, so the caller can surface the
  /// reason and keep the text in the composer. Passing a null/empty
  /// [otherUserId] skips the check and preserves the old behaviour.
  Future<bool> sendMessage({
    required String chatId,
    required String text,
    String? otherUserId,
  }) async {
    final body = text.trim();
    if (body.isEmpty) return false;

    // Swallow a repeat of the same text in the same chat within a short
    // window: that is a double tap, not two messages.
    final now = DateTime.now();
    final sendKey = '$chatId::$body';
    if (_lastSentKey == sendKey &&
        _lastSentAt != null &&
        now.difference(_lastSentAt!) < _duplicateSendWindow) {
      return false;
    }
    _lastSentKey = sendKey;
    _lastSentAt = now;

    // S13: a thread can outlive the block that was placed after it started, so
    // re-check on every send rather than trusting the verdict from entry.
    if (otherUserId != null && otherUserId.isNotEmpty) {
      final guard = await chatGuardFor(otherUserId);
      if (!guard.allowed) {
        _lastSentKey = null; // nothing was sent; don't block a retry
        if (!isClosed) emit(state.copyWith(activeChatGuard: guard));
        AppSnackBar.show(text: guard.denialMessage);
        return false;
      }
    }

    try {
      // 🔥 Keep your existing accept logic
      acceptRequest(chatId);

      final batch = FirebaseFirestore.instance.batch();

      // Generate message doc reference upfront so optimistic UI and Firestore use same ID
      final messageRef =
          FirebaseFirestore.instance
              .collection('chats')
              .doc(chatId)
              .collection('messages')
              .doc();

      final messageId = messageRef.id;

      // Firestore payload
      final newMessage = {
        'senderId': state.currentUserId,
        'text': body,
        'timestamp': FieldValue.serverTimestamp(),
        'type': 'text',
        'readBy': {state.currentUserId: FieldValue.serverTimestamp()},
      };

      // Add message to batch
      batch.set(messageRef, newMessage);

      // Update chat metadata in batch
      final chatRef = FirebaseFirestore.instance
          .collection('chats')
          .doc(chatId);
      batch.update(chatRef, {
        'lastMessage': body,
        'lastTimestamp': FieldValue.serverTimestamp(),
      });

      // Commit batch
      await batch.commit();

      // ✅ Optimistic update with the same ID to prevent duplicates
      // if (_currentChatId == chatId &&
      //     !state.messages.any((m) => m.id == messageId)) {
      //   final optimisticMessage = TextMessage(
      //     id: messageId,
      //     authorId: state.currentUserId,
      //     createdAt: DateTime.now(),
      //     text: text,
      //   );

      //   final updatedMessages = [...state.messages, optimisticMessage];
      //   emit(state.copyWith(messages: updatedMessages));
      // }
      return true;
    } catch (e) {
      _lastSentKey = null; // the write failed; allow an immediate retry
      print('Error sending message: $e');
      emit(state.copyWith(error: 'Failed to send message: ${e.toString()}'));
      return false;
    }
  }

  // --- SEND TYPING INDICATOR ---
  Future<void> setTyping(String chatId, bool isTyping) async {
    try {
      await FirebaseDatabase.instance
          .ref('typing')
          .child(chatId)
          .child(state.currentUserId)
          .set(isTyping ? ServerValue.timestamp : null);
    } catch (e) {
      print('Error setting typing status: $e');
    }
  }

  // --- LISTEN TO TYPING INDICATORS ---
  void listenToTyping(String chatId) {
    FirebaseDatabase.instance.ref('typing').child(chatId).onValue.listen((
      event,
    ) {
      final data = event.snapshot.value as Map<dynamic, dynamic>? ?? {};

      // Check if other users are typing
      final otherUsersTyping =
          data.entries
              .where(
                (entry) =>
                    entry.key != state.currentUserId && entry.value != null,
              )
              .isNotEmpty;

      emit(state.copyWith(isOtherUserTyping: otherUsersTyping));
    });
  }

  // --- INITIALIZE LISTENERS ---
  void initializeListeners() {
    listenChats();
    listenOnlineUsers();
    listenRequests();
  }

  // --- CLOSE SUBSCRIPTIONS ---
  @override
  Future<void> close() {
    _chatsSub?.cancel();
    _presenceSub?.cancel();
    _requestsSub?.cancel();
    _messagesSub?.cancel();
    return super.close();
  }

  void listenToMessages(String chatId) {
    _messagesSub?.cancel();
    _messageCreatedAt.clear();
    emit(state.copyWith(messages: const [], messagesLoading: ApiStatus.loading));

    _messagesSub = FirebaseFirestore.instance
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots(includeMetadataChanges: true)
        .listen(
          (snapshot) {
            // Pending writes are rendered, not skipped.
            //
            // Firestore is offline-first: committing the batch writes locally
            // and fires a snapshot immediately, before the server has seen it.
            // That snapshot is the instant echo that makes sending feel
            // immediate. Dropping it meant the message only appeared after a
            // full server round trip, which is the lag when sending.
            try {
              final messages =
                  snapshot.docs.map((doc) {
                    final data = doc.data();
                    final timestamp = data['timestamp'] as Timestamp?;

                    return TextMessage(
                      id: doc.id, // 🔑 unique identifier for deduplication
                      authorId: data['senderId'] ?? '',
                      // Pinned on first sight — see _messageCreatedAt.
                      createdAt: _messageCreatedAt.putIfAbsent(
                        doc.id,
                        () =>
                            timestamp?.toDate().toUtc() ??
                            DateTime.now().toUtc(),
                      ),
                      text: data['text'] ?? '',
                    );
                  }).toList();

              // ✅ Deduplicate messages by Firestore document ID
              final uniqueMessages =
                  {for (var m in messages) m.id: m}.values.toList();

              // A pending write has no resolved serverTimestamp yet, so its
              // `timestamp` field is null and the query's orderBy can't place
              // it correctly. The mapping above falls back to "now" for those,
              // so order by that here instead of trusting the snapshot order —
              // otherwise a just-sent message lands at the wrong end until the
              // server confirms it.
              uniqueMessages.sort((a, b) {
                final at = a.createdAt;
                final bt = b.createdAt;
                if (at == null || bt == null) return 0;
                return bt.compareTo(at);
              });

              emit(
                state.copyWith(
                  messages: uniqueMessages,
                  messagesLoading: ApiStatus.success,
                ),
              );
            } catch (e) {
              emit(
                state.copyWith(
                  error: e.toString(),
                  messagesLoading: ApiStatus.failed,
                ),
              );
            }
          },
          onError: (e) {
            emit(
              state.copyWith(
                error: e.toString(),
                messagesLoading: ApiStatus.failed,
              ),
            );
          },
        );
  }

  // Listen to other user's online status
  void listenToUserOnlineStatus(String userId) {
    _onlineStatusSubscription?.cancel();
    _lastSeenSubscription?.cancel();

    // Listen to online status
    _onlineStatusSubscription = UserPresenceService.getUserOnlineStatus(
      userId,
    ).listen((isOnline) {
      emit(state.copyWith(otherUserOnline: isOnline));
    });

    // Listen to last seen
    _lastSeenSubscription = UserPresenceService.getUserLastSeen(userId).listen((
      lastSeen,
    ) {
      emit(state.copyWith(otherUserLastSeen: lastSeen));
    });
  }

  // Set current user online
  Future<void> setCurrentUserOnline() async {
    await UserPresenceService.setUserOnline();
  }

  // Set current user offline
  Future<void> setCurrentUserOffline() async {
    await UserPresenceService.setUserOffline();
  }

  void _filterChatsByUserType() {
    List<Map<String, dynamic>> filteredChats;

    switch (state.tabIndex) {
      case 0:
        filteredChats =
            _allChats.where((chat) {
              // 🔥 changed: show chats where current user already accepted OR requested
              final status = chat['status'];
              return chat['userType'] == 'user' &&
                  (status == 'accepted' ||
                      status == 'requested' ||
                      status == 'pending');
            }).toList();
        break;
      case 2:
        filteredChats =
            _allChats.where((chat) {
              final status = chat['status'];
              return chat['userType'] == 'organization' &&
                  (status == 'accepted' ||
                      status == 'requested' ||
                      status == 'pending');
            }).toList();
        break;
      default:
        filteredChats = [];
    }

    if (_searchQuery.isNotEmpty) {
      filteredChats = _filterChatsBySearch(filteredChats, _searchQuery);
    }

    emit(state.copyWith(chatDetails: filteredChats));
  }

  void currentUserId(String id) {
    final user = FirebaseAuth.instance.currentUser;
    emit(state.copyWith(currentUserId: user?.uid ?? ''));
  }
}
