import 'package:flutter/foundation.dart';

import 'nearfix_booking_api_repository.dart';

/// One booking chat message from the backend
/// (`/api/nearfix/bookings/{id}/messages`).
@immutable
class LiveChatMessage {
  const LiveChatMessage({
    required this.id,
    required this.bookingId,
    required this.senderUserId,
    required this.content,
    required this.isRead,
    required this.createdAt,
  });

  final String id;
  final String bookingId;
  final String senderUserId;
  final String content;
  final bool isRead;
  final DateTime createdAt;

  static LiveChatMessage? fromJson(Map<String, dynamic> json) {
    final id = json['messageId']?.toString() ?? '';
    final content = json['content']?.toString() ?? '';
    if (id.isEmpty || content.isEmpty) return null;
    return LiveChatMessage(
      id: id,
      bookingId: json['bookingId']?.toString() ?? '',
      senderUserId: json['senderUserId']?.toString() ?? '',
      content: content,
      isRead: json['isRead'] == true,
      createdAt:
          DateTime.tryParse(json['createdAtUtc']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }
}

/// Booking chat messages shared by the customer and provider chat screens,
/// read from the backend. Both participants use the same endpoints; the
/// backend only allows the booking's customer and assigned provider.
class LiveChatStore {
  LiveChatStore._();

  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  /// The signed-in user on this device, set by the screens that sync; a
  /// message from anyone else is incoming.
  static String? myUserId;
  static final Map<String, List<LiveChatMessage>> _messages = {};
  static final Map<String, Future<List<LiveChatMessage>>> _inFlight = {};

  /// Backend page size limit.
  static const int _pageSize = 100;

  static List<LiveChatMessage> messagesFor(String bookingId) =>
      List.unmodifiable(_messages[bookingId] ?? const <LiveChatMessage>[]);

  static bool hasLoaded(String bookingId) => _messages.containsKey(bookingId);

  /// Last message id, so pollers back off while the chat is quiet.
  static String signatureOf(String bookingId) {
    final list = _messages[bookingId];
    if (list == null || list.isEmpty) return '';
    return '${list.length}|${list.last.id}|${list.where((m) => m.isRead).length}';
  }

  /// Reads every message of [bookingId] (oldest first). Concurrent calls
  /// share one request.
  static Future<List<LiveChatMessage>> sync(
    NearFixBookingApiRepository api,
    String bookingId,
  ) {
    final running = _inFlight[bookingId];
    if (running != null) return running;
    // A block: `=> _inFlight.remove(..)` returns this same future, and
    // whenComplete would wait for it, so the read would never finish.
    final future = _load(api, bookingId).whenComplete(() {
      _inFlight.remove(bookingId);
    });
    _inFlight[bookingId] = future;
    return future;
  }

  static Future<List<LiveChatMessage>> _load(
    NearFixBookingApiRepository api,
    String bookingId,
  ) async {
    final all = <LiveChatMessage>[];
    for (var page = 1; ; page++) {
      final rows = await api.getMessages(
        bookingId,
        page: page,
        pageSize: _pageSize,
      );
      all.addAll(rows.map(LiveChatMessage.fromJson).whereType<LiveChatMessage>());
      if (rows.length < _pageSize) break;
    }
    final loadedBefore = _messages.containsKey(bookingId);
    final before = signatureOf(bookingId);
    _messages[bookingId] = all;
    if (!loadedBefore || signatureOf(bookingId) != before) changes.value++;
    return all;
  }

  /// Sends [text] and refreshes the thread so both screens show the stored
  /// message (never a local copy that could duplicate it).
  static Future<void> send(
    NearFixBookingApiRepository api,
    String bookingId,
    String text,
  ) async {
    await api.sendMessage(bookingId, text);
    await sync(api, bookingId);
  }

  /// Marks messages sent by the other participant as read (best effort).
  static Future<void> markIncomingRead(
    NearFixBookingApiRepository api,
    String bookingId,
    String myUserId,
  ) async {
    final unread = messagesFor(bookingId).where(
      (m) => !m.isRead && m.senderUserId != myUserId,
    );
    for (final message in unread) {
      try {
        await api.markMessageRead(bookingId, message.id);
      } catch (_) {}
    }
  }

  /// Clears cached threads, e.g. on sign-out.
  static void clear() {
    _messages.clear();
    changes.value++;
  }
}
