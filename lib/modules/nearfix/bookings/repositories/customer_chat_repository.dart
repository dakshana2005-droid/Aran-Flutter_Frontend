import '../../../../core/storage/local_booking_storage.dart';
import 'package:flutter/foundation.dart';

import '../../notifications/models/customer_notification.dart';
import '../../notifications/repositories/customer_notification_repository.dart';
import '../models/booking_model.dart';
import '../models/customer_chat.dart';
import 'booking_repository.dart';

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
  ]);

  CustomerNotificationRepository get _notifications =>
      CustomerNotificationRepository.instance;

  List<CustomerChatConversation> get conversations {
    final chats =
        [
          for (final booking in BookingRepository.getAllBookings())
            if (mayOpenCustomerChat(booking)) _buildConversation(booking),
        ]..removeWhere(
          (chat) => chat.booking.customerId == null && chat.messages.isEmpty,
        );
    chats.sort((a, b) => b.lastActivity.compareTo(a.lastActivity));
    return chats;
  }

  CustomerChatConversation? conversationForBooking(String? bookingId) {
    if (bookingId == null) return null;
    final booking = BookingRepository.getBookingById(bookingId);
    return booking != null && mayOpenCustomerChat(booking)
        ? _buildConversation(booking)
        : null;
  }

  CustomerChatConversation _buildConversation(BookingModel booking) {
    final id = '${CustomerChatSession.id}|${booking.providerId}|${booking.id}';
    final incoming = _notifications
        .getNotificationsForFilter(NotificationFilter.messages)
        .where((item) => (item.bookingId ?? item.conversationId) == booking.id);
    final messages = [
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
      unreadCount: incoming.where((item) => !item.isRead).length,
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
