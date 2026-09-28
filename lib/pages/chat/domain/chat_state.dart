import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart';
import 'package:around_you/core/api_client/api_client.dart';
import 'package:around_you/pages/chat/model/chat_guard_model.dart';

class ChatState {
  final int tabIndex;
  final String currentUserId;
  final List<Map<String, dynamic>> chatDetails;
  final List<Map<String, dynamic>> searchhatDetails;
  final List<Map<String, dynamic>> onlineUsers;
  final List<Map<String, dynamic>> requests;
  final List<QueryDocumentSnapshot> chats;
  final TextEditingController searchText;
  final ApiStatus chatLoading;
  final String? error;

  // New message-related fields
  final String? currentChatId;
  final List<Message> messages;
  final ApiStatus messagesLoading;
  final bool isOtherUserTyping;
  final bool otherUserOnline; // Add this
  final DateTime? otherUserLastSeen;

  /// check_chat_allowed verdicts for inbox peers, keyed by their UID. A peer
  /// missing from the map has not been checked yet and is treated as allowed.
  final Map<String, ChatGuardResult> chatGuard;

  /// Verdict for the thread currently open, refreshed on entry and before a
  /// send. Null means not checked yet.
  final ChatGuardResult? activeChatGuard;

  ChatState({
    required this.tabIndex,
    required this.currentUserId,
    required this.chatDetails,
    required this.searchhatDetails,
    required this.onlineUsers,
    required this.requests,
    required this.chats,
    required this.searchText,
    required this.chatLoading,
    this.error,
    this.currentChatId,
    this.messages = const [],
    this.messagesLoading = ApiStatus.int,
    this.isOtherUserTyping = false,
    this.otherUserOnline = false, // Add this
    this.otherUserLastSeen,
    this.chatGuard = const {},
    this.activeChatGuard,
  });

  ChatState.init()
    : tabIndex = 0,
      currentUserId = '',
      chatDetails = [],
      searchhatDetails = [],
      onlineUsers = [],
      requests = [],
      chats = [],
      searchText = TextEditingController(),
      chatLoading = ApiStatus.int,
      error = null,
      currentChatId = null,
      messages = [],
      messagesLoading = ApiStatus.int,
      isOtherUserTyping = false,
      otherUserOnline = false,
      otherUserLastSeen = null,
      chatGuard = const {},
      activeChatGuard = null;

  ChatState copyWith({
    int? tabIndex,
    String? currentUserId,
    List<Map<String, dynamic>>? chatDetails,
    List<Map<String, dynamic>>? searchhatDetails,
    List<Map<String, dynamic>>? onlineUsers,
    List<Map<String, dynamic>>? requests,
    List<QueryDocumentSnapshot>? chats,
    TextEditingController? searchText,
    ApiStatus? chatLoading,
    String? error,
    String? currentChatId,
    List<Message>? messages,
    ApiStatus? messagesLoading,
    bool? isOtherUserTyping,
    bool? otherUserOnline, // Add this
    DateTime? otherUserLastSeen,
    Map<String, ChatGuardResult>? chatGuard,
    ChatGuardResult? activeChatGuard,
  }) {
    return ChatState(
      tabIndex: tabIndex ?? this.tabIndex,
      currentUserId: currentUserId ?? this.currentUserId,
      chatDetails: chatDetails ?? this.chatDetails,
      onlineUsers: onlineUsers ?? this.onlineUsers,
      requests: requests ?? this.requests,
      chats: chats ?? this.chats,
      searchText: searchText ?? this.searchText,
      chatLoading: chatLoading ?? this.chatLoading,
      error: error ?? this.error,
      currentChatId: currentChatId ?? this.currentChatId,
      messages: messages ?? this.messages,
      messagesLoading: messagesLoading ?? this.messagesLoading,
      isOtherUserTyping: isOtherUserTyping ?? this.isOtherUserTyping,
      otherUserOnline: otherUserOnline ?? this.otherUserOnline,
      otherUserLastSeen: otherUserLastSeen ?? this.otherUserLastSeen,
      searchhatDetails: searchhatDetails ?? this.searchhatDetails,
      chatGuard: chatGuard ?? this.chatGuard,
      // A verdict carries the peer it was made for, and the detail screen only
      // trusts one matching the thread it is showing — so a stale verdict from
      // the previously open thread can never be applied to the next one.
      activeChatGuard: activeChatGuard ?? this.activeChatGuard,
    );
  }
}
