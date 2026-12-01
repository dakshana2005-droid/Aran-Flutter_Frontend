import 'dart:math';
import 'dart:typed_data';

import 'booking_model.dart';

/// Identifies this demo session without using profile details or credentials.
class CustomerChatSession {
  CustomerChatSession._();

  static String _id = _newId();
  static String get id => _id;

  static void restore(String id) => _id = id;

  static void renew() => _id = _newId();

  static String _newId() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }
}

enum CustomerMessageStatus { incoming, notSent }

class CustomerChatMessage {
  const CustomerChatMessage({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.text,
    required this.timestamp,
    required this.status,
    this.attachment,
    this.isSample = false,
  });

  final String id;
  final String conversationId;
  final String senderId;
  final String text;
  final DateTime timestamp;
  final CustomerMessageStatus status;
  final Uint8List? attachment;
  final bool isSample;

  bool get isCustomer => status == CustomerMessageStatus.notSent;
}

class CustomerChatConversation {
  const CustomerChatConversation({
    required this.id,
    required this.customerId,
    required this.booking,
    required this.messages,
    required this.unreadCount,
  });

  final String id;
  final String customerId;
  final BookingModel booking;
  final List<CustomerChatMessage> messages;
  final int unreadCount;

  CustomerChatMessage? get lastMessage =>
      messages.isEmpty ? null : messages.last;

  DateTime get lastActivity => lastMessage?.timestamp ?? booking.createdAt;
}

/// Legacy shared fixtures are selectable only for their original providers.
const customerChatSampleProviders = {
  'NF-88242': 'ravi_ac_01',
  'NF-88243': 'priyantha_paint_01',
  'NF-88241': 'kandy_cool_01',
};

bool mayOpenCustomerChat(BookingModel booking) =>
    booking.isSimulated &&
    booking.isContactAuthorized &&
    (booking.customerId == CustomerChatSession.id ||
        (booking.customerId == null &&
            customerChatSampleProviders[booking.id] == booking.providerId));
