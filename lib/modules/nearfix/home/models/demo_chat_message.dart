/// Data model representing a message in a demo chat conversation.
class DemoChatMessage {
  final String id;
  final String conversationId;
  final String text;
  final bool isFromProvider;
  final String time;

  const DemoChatMessage({
    required this.id,
    required this.conversationId,
    required this.text,
    required this.isFromProvider,
    required this.time,
  });

  DemoChatMessage copyWith({
    String? id,
    String? conversationId,
    String? text,
    bool? isFromProvider,
    String? time,
  }) {
    return DemoChatMessage(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      text: text ?? this.text,
      isFromProvider: isFromProvider ?? this.isFromProvider,
      time: time ?? this.time,
    );
  }
}

/// In-memory demo store for provider replies per conversation ID.
///
/// Keeps replies keyed by stable demo conversation ID so they persist
/// across screen transitions and reopening during the preview session.
class DemoChatStore {
  static final Map<String, List<DemoChatMessage>> _replies = {};

  /// Get all provider replies for a conversation.
  static List<DemoChatMessage> getReplies(String conversationId) {
    return List.unmodifiable(_replies[conversationId] ?? const []);
  }

  /// Append a new reply to a conversation.
  static void addReply(String conversationId, DemoChatMessage message) {
    final list = _replies.putIfAbsent(conversationId, () => []);
    list.add(message);
  }

  /// Check if a conversation has any replies.
  static bool hasReplies(String conversationId) {
    final list = _replies[conversationId];
    return list != null && list.isNotEmpty;
  }

  /// Clear all stored replies (useful for resetting demo state between test runs).
  static void clear() {
    _replies.clear();
  }
}
