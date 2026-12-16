import '../../../../core/storage/local_booking_storage.dart';
import 'package:flutter/foundation.dart';

import '../../notifications/models/customer_notification.dart';
import '../../notifications/repositories/customer_notification_repository.dart';
import '../models/booking_model.dart';
import '../models/customer_chat.dart';
import 'booking_repository.dart';
import 'live_chat_store.dart';

/// Incoming messages and read state come from the notification repository.
/// Unsent drafts that were added to a thread stay in memory for this session.
class CustomerChatRepository {
  CustomerChatRepository._();

  static final instance = CustomerChatRepository._();
  final _changed = ValueNotifier<int>(0);
  final _localMessages = <String, List<CustomerChatMessage>>{};
  int _nextMessage = 0;

  late final Listenable changes = Listenable.merge([
    _changed,
    BookingRepository.bookingsNotifier,
    _notifications.notificationsNotifier,
    LiveChatStore.changes,
  ]);

  CustomerNotificationRepository get _notifications =>
      CustomerNotificationRepository.instance;

  /// A real booking from the backend: the signed-in customer and the
  /// assigned provider message each other through the booking messages API
  /// (the backend checks who may read and write). Demo bookings keep the
  /// local rules of [mayOpenCustomerChat].
  static bool _isLiveChat(BookingModel booking) =>
      !BookingRepository.isDemoMode &&
      !booking.isSimulated &&
      booking.providerId.isNotEmpty;

  static bool _mayOpen(BookingModel booking) =>
      mayOpenCustomerChat(booking) || _isLiveChat(booking);

  List<CustomerChatConversation> get conversations {
    final chats =
        [
          for (final booking in BookingRepository.getAllBookings())
            if (_mayOpen(booking)) _buildConversation(booking),
        ]..removeWhere(
          (chat) =>
              chat.messages.isEmpty &&
              (chat.booking.customerId == null ||
                  // Live bookings appear once they are accepted or have
                  // messages, not for every past or pending request.
                  (_isLiveChat(chat.booking) &&
                      !(chat.booking.isProviderAccepted &&
                          chat.booking.status != BookingStatus.completed &&
                          chat.booking.status != BookingStatus.cancelled))),
        );
    chats.sort((a, b) => b.lastActivity.compareTo(a.lastActivity));
    return chats;
  }

  CustomerChatConversation? conversationForBooking(String? bookingId) {
    if (bookingId == null) return null;
    final booking = BookingRepository.getBookingById(bookingId);
    return booking != null && _mayOpen(booking)
        ? _buildConversation(booking)
        : null;
  }

  CustomerChatConversation _buildConversation(BookingModel booking) {
    final id = '${CustomerChatSession.id}|${booking.providerId}|${booking.id}';
    final incoming = _notifications
        .getNotificationsForFilter(NotificationFilter.messages)
        .where((item) => (item.bookingId ?? item.conversationId) == booking.id);
    // Messages stored on the backend for this booking (both directions).
    final me = LiveChatStore.myUserId;
    final live = LiveChatStore.messagesFor(booking.id);
    final liveIncoming = live.where((m) => m.senderUserId != me);
    final messages = [
      for (final m in live)
        CustomerChatMessage(
          id: m.id,
          conversationId: id,
          senderId: m.senderUserId == me
              ? CustomerChatSession.id
              : booking.providerId,
          text: m.content,
          timestamp: m.createdAt,
          status: m.senderUserId == me
              ? CustomerMessageStatus.notSent
              : CustomerMessageStatus.incoming,
        ),
      for (final item in incoming)
        CustomerChatMessage(
          id: item.messageId ?? item.id,
          conversationId: id,
          senderId: booking.providerId,
          text: item.description,
          timestamp:
              item.messageTimestamp ??
              CustomerNotification.parseMessageTime(item.time, item.dateGroup),
          status: CustomerMessageStatus.incoming,
          isSample: item.isDemoMessage,
        ),
      ...?_localMessages[id],
    ]..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return CustomerChatConversation(
      id: id,
      customerId: CustomerChatSession.id,
      booking: booking,
      messages: List.unmodifiable(messages),
      unreadCount:
          incoming.where((item) => !item.isRead).length +
          liveIncoming.where((m) => !m.isRead).length,
    );
  }

  void markRead(String bookingId) {
    final chat = conversationForBooking(bookingId);
    if (chat != null && chat.unreadCount > 0) {
      _notifications.markConversationAsRead(bookingId);
    }
  }

  bool addLocalMessage(
    CustomerChatConversation conversation,
    String text,
    Uint8List? attachment,
  ) {
    final current = conversationForBooking(conversation.booking.id);
    final clean = text.trim();
    if (current?.id != conversation.id ||
        (clean.isEmpty && (attachment == null || attachment.isEmpty))) {
      return false;
    }
    (_localMessages[conversation.id] ??= []).add(
      CustomerChatMessage(
        id: 'local-${_nextMessage++}',
        conversationId: conversation.id,
        senderId: conversation.customerId,
        text: clean,
        timestamp: DateTime.now(),
        status: CustomerMessageStatus.notSent,
        attachment: attachment,
      ),
    );
    _changed.value++;
    return true;
  }

  void endSession() {
    _localMessages.clear();
    CustomerChatSession.renew();
    LocalBookingStorage.saveCustomerSession();
    _notifications.clearCustomerMessageSession();
    _changed.value++;
  }
}
