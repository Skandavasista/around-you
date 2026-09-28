/// Why the backend denied chat with a peer. `null` reason + allowed=true means
/// chat is permitted.
enum ChatGuardReason {
  /// Either side blocked the other — the block is bidirectional for chat.
  blocked,

  /// The other account was deleted, or the UID is unknown/empty.
  deleted,

  /// The peer is the caller. Message entry points should be hidden.
  self,

  /// A reason string the backend added after this build shipped.
  unknown;

  static ChatGuardReason? parse(dynamic raw) {
    switch (raw) {
      case null:
        return null;
      case 'blocked':
        return ChatGuardReason.blocked;
      case 'deleted':
        return ChatGuardReason.deleted;
      case 'self':
        return ChatGuardReason.self;
      default:
        return ChatGuardReason.unknown;
    }
  }
}

/// One entry of `check_chat_allowed`'s `results` array.
class ChatGuardResult {
  const ChatGuardResult({
    required this.otherEntityId,
    required this.allowed,
    this.reason,
  });

  final String otherEntityId;
  final bool allowed;
  final ChatGuardReason? reason;

  /// Used when the check can't be completed (offline, server error). Chat is
  /// allowed so an outage never bricks messaging — see ChatRepository.
  const ChatGuardResult.unchecked(this.otherEntityId)
    : allowed = true,
      reason = null;

  factory ChatGuardResult.fromJson(Map<String, dynamic> json) =>
      ChatGuardResult(
        otherEntityId: json['other_entity_id']?.toString() ?? '',
        allowed: json['allowed'] == true,
        reason: ChatGuardReason.parse(json['reason']),
      );

  /// Message shown where the composer would be, per the integration guide.
  String get denialMessage {
    switch (reason) {
      case ChatGuardReason.deleted:
        return 'This account is no longer available.';
      case ChatGuardReason.blocked:
      case ChatGuardReason.self:
      case ChatGuardReason.unknown:
      case null:
        return "You can't message this account.";
    }
  }
}
