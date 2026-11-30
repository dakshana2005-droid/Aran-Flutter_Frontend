import 'package:aran/l10n/nearfix_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../providers/widgets/nearfix_provider_avatar.dart';
import '../models/booking_model.dart';
import '../repositories/booking_repository.dart';
import '../../notifications/repositories/customer_notification_repository.dart';

/// Model representing a single message in the customer-to-provider chat thread.
class ChatMessageItem {
  const ChatMessageItem({
    required this.id,
    required this.text,
    required this.isCustomer,
    required this.timeString,
    this.isDemo = false,
  });

  final String id;
  final String text;
  final bool isCustomer;
  final String timeString;
  final bool isDemo;
}

/// Customer-side Booking Chat Screen (Image 1 reference).
/// Tied to the specific active booking request.
/// Displays:
/// - Provider photo and name with call icon
/// - Service label and "PROVIDER EN ROUTE" status badge
/// - ETA strip: "Estimated arrival in 12 mins"
/// - "Today" divider with realistic message bubbles
/// - Quick reply chips (e.g. "Ring the second bell", "Park in visitor slot")
/// - Message input field and send button
class CustomerBookingChatScreen extends StatefulWidget {
  const CustomerBookingChatScreen({
    super.key,
    this.booking,
    this.bookingId,
  });

  final BookingModel? booking;
  final String? bookingId;

  @override
  State<CustomerBookingChatScreen> createState() =>
      _CustomerBookingChatScreenState();
}

class _CustomerBookingChatScreenState extends State<CustomerBookingChatScreen> {
  late final BookingModel _booking;
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late final List<ChatMessageItem> _messages;

  static const List<String> _quickReplies = [
    'Ring the second bell',
    'Park in visitor slot',
    'I am waiting outside',
    'Need help finding the gate?',
    'Take your time, no rush',
  ];

  @override
  void initState() {
    super.initState();
    _booking = _resolveBooking();
    _initializeSampleMessages();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      CustomerNotificationRepository.instance.markConversationAsRead(_booking.id);
    });
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  BookingModel _resolveBooking() {
    if (widget.booking != null) return widget.booking!;
    if (widget.bookingId != null) {
      final found = BookingRepository.getBookingById(widget.bookingId!);
      if (found != null) return found;
    }
    final all = BookingRepository.getAllBookings();
    if (all.isNotEmpty) return all.first;

    // Resilient fallback if opened in isolation
    return BookingModel(
      id: widget.bookingId ?? 'NF-88241',
      providerId: 'ravi_ac_01',
      providerName: 'Ravi AC Service',
      providerAvatar: 'assets/images/nearfix/provider_avatar.png',
      serviceNames: const ['AC Repair', 'AC Gas Refill'],
      category: 'AC Repair',
      location: 'No. 42, Galle Road, Colombo 03',
      locationLabel: 'Home',
      scheduledDate: DateTime.now(),
      timeSlot: '10:00 AM – 12:00 PM',
      status: BookingStatus.inProgress,
      createdAt: DateTime.now(),
      estimatedTotal: 4800,
      isSimulated: true,
    );
  }

  void _initializeSampleMessages() {
    final service = _booking.serviceNames.isNotEmpty
        ? _booking.serviceNames.first
        : _booking.category;

    _messages = [
      for (final notification in CustomerNotificationRepository.instance
          .demoMessagesForBooking(_booking))
        ChatMessageItem(
          id: notification.id,
          text: notification.description,
          isCustomer: false,
          timeString: notification.time,
          isDemo: true,
        ),
      ChatMessageItem(
        id: 'msg_01',
        text:
            'Hello! I have confirmed your booking for $service. I am gathering the necessary equipment and replacement parts.',
        isCustomer: false,
        timeString: '10:14 AM',
      ),
      ChatMessageItem(
        id: 'msg_02',
        text:
            'I am on my way to your location (${_booking.locationLabel} • ${_booking.location}). Estimated arrival is around 12 minutes.',
        isCustomer: false,
        timeString: '10:18 AM',
      ),
      const ChatMessageItem(
        id: 'msg_03',
        text: 'Thank you! Please call me when you reach the main gate.',
        isCustomer: true,
        timeString: '10:20 AM',
      ),
      const ChatMessageItem(
        id: 'msg_04',
        text: 'Sure, will do! See you shortly.',
        isCustomer: false,
        timeString: '10:21 AM',
      ),
    ];
  }

  void _sendMessage(String text) {
    final clean = text.trim();
    if (clean.isEmpty) return;

    final now = DateTime.now();
    final hour = now.hour > 12
        ? now.hour - 12
        : (now.hour == 0 ? 12 : now.hour);
    final minute = now.minute.toString().padLeft(2, '0');
    final ampm = now.hour >= 12 ? 'PM' : 'AM';
    final timeStr = '$hour:$minute $ampm';

    setState(() {
      _messages.add(
        ChatMessageItem(
          id: 'msg_${DateTime.now().millisecondsSinceEpoch}',
          text: clean,
          isCustomer: true,
          timeString: timeStr,
        ),
      );
    });

    _textController.clear();

    // Scroll to bottom after new message
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _onBackTapped() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(
        '/nearfix/bookings/summary',
        extra: _booking,
      );
    }
  }

  void _onCallTapped() {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.phone_rounded, color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Calling ${_booking.providerName}... (Demo Call)',
              ),
            ),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primaryService = _booking.serviceNames.isNotEmpty
        ? _booking.serviceNames.first
        : _booking.category;

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9), // Desktop preview frame
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Container(
            decoration: const BoxDecoration(
              color: AppTheme.scaffoldBg,
              boxShadow: [
                BoxShadow(
                  color: Color(0x12000000),
                  blurRadius: 24,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: SafeArea(
              child: Column(
                children: [
                  // 1. Top App Bar (Back, Avatar, Name, Online status, Call Icon)
                  _buildHeader(),

                  // 2. Booking Context & ETA Banner
                  _buildEtaBanner(primaryService),

                  // 3. Message Thread Area
                  Expanded(
                    child: ListView(
                      controller: _scrollController,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      children: [
                        // "Today" Divider
                        _buildDateDivider(),

                        const SizedBox(height: 12),

                        // Message Bubbles
                        for (final msg in _messages) ...[
                          _buildChatBubble(msg),
                          const SizedBox(height: 10),
                        ],
                      ],
                    ),
                  ),

                  // 4. Quick Reply Chips
                  _buildQuickRepliesBar(),

                  // 5. Message Input Bar
                  _buildMessageInputBar(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 1. Header (Provider info + Call icon)
  // ---------------------------------------------------------------------------
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFF1F5F9)),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x060F172A),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Back button
          InkWell(
            key: const ValueKey('chat_back_button'),
            onTap: _onBackTapped,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Center(
                child: Icon(
                  Icons.arrow_back_rounded,
                  color: AppTheme.darkNavy,
                  size: 20,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Provider Avatar
          NearFixProviderAvatar(
            providerId: _booking.providerId,
            providerName: _booking.providerName,
            avatarAsset: _booking.providerAvatar,
            size: 40,
            borderWidth: 1.5,
          ),
          const SizedBox(width: 10),

          // Name and Online status
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _booking.providerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppTheme.darkNavy,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: Color(0xFF16A34A),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      const NearFixCustomerText(
                        'Online • Verified Pro',
                        style: TextStyle(
                          color: Color(0xFF16A34A),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Call button
          InkWell(
            key: const ValueKey('chat_call_button'),
            onTap: _onCallTapped,
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF7ED),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFFED7AA)),
              ),
              child: const Center(
                child: Icon(
                  Icons.phone_rounded,
                  color: AppTheme.primaryOrange,
                  size: 19,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. Booking Context & ETA Banner
  // ---------------------------------------------------------------------------
  Widget _buildEtaBanner(String primaryService) {
    return Container(
      key: const ValueKey('chat_eta_banner'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      child: Column(
        children: [
          // Service label and PROVIDER EN ROUTE status badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      Icons.build_circle_rounded,
                      size: 15,
                      color: AppTheme.primaryOrange,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        primaryService,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xFF475569),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFFFED7AA)),
                  ),
                  child: const NearFixCustomerText(
                    'PROVIDER EN ROUTE',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Color(0xFFC2410C),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          // ETA Strip: "Estimated arrival in 12 mins"
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.directions_car_rounded,
                  size: 17,
                  color: AppTheme.primaryOrange,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: NearFixCustomerText(
                    'Estimated arrival in 12 mins',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppTheme.darkNavy,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '#${_booking.id.replaceAll('REQ-', '')}',
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 3. Message Thread Divider & Bubbles
  // ---------------------------------------------------------------------------
  Widget _buildDateDivider() {
    return const Row(
      children: [
        Expanded(child: Divider(color: Color(0xFFE2E8F0), height: 1)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: NearFixCustomerText(
            'Today',
            style: TextStyle(
              color: Color(0xFF94A3B8),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(child: Divider(color: Color(0xFFE2E8F0), height: 1)),
      ],
    );
  }

  Widget _buildChatBubble(ChatMessageItem message) {
    final isCustomer = message.isCustomer;

    return Align(
      alignment: isCustomer ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 290),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isCustomer ? const Color(0xFFFFF7ED) : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isCustomer ? 16 : 4),
            bottomRight: Radius.circular(isCustomer ? 4 : 16),
          ),
          border: Border.all(
            color: isCustomer
                ? const Color(0xFFFED7AA)
                : const Color(0xFFE2E8F0),
            width: 1.0,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x060F172A),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment:
              isCustomer ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: const TextStyle(
                color: AppTheme.darkNavy,
                fontSize: 14,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  message.isDemo
                      ? 'Demo message · ${message.timeString}'
                      : message.timeString,
                  style: TextStyle(
                    color: isCustomer
                        ? const Color(0xFFC2410C).withAlpha(180)
                        : const Color(0xFF94A3B8),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (isCustomer) ...[
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.done_all_rounded,
                    size: 13,
                    color: AppTheme.primaryOrange,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. Quick Reply Chips
  // ---------------------------------------------------------------------------
  Widget _buildQuickRepliesBar() {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _quickReplies.length,
        separatorBuilder: (_, index) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final reply = _quickReplies[index];
          return ActionChip(
            key: ValueKey('quick_reply_$reply'),
            onPressed: () => _sendMessage(reply),
            label: Text(
              reply,
              style: const TextStyle(
                color: Color(0xFF334155),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
            backgroundColor: Colors.white,
            side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.0),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 5. Message Input Field & Send Button
  // ---------------------------------------------------------------------------
  Widget _buildMessageInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 14, 10),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFF1F5F9)),
        ),
      ),
      child: Row(
        children: [
          // Camera / Attachment Icon (Decorative)
          InkWell(
            key: const ValueKey('chat_attach_button'),
            onTap: () {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: NearFixCustomerText('Photo attachment simulated (Demo)'),
                  behavior: SnackBarBehavior.floating,
                  duration: Duration(seconds: 1),
                ),
              );
            },
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Icon(
                Icons.camera_alt_outlined,
                color: Color(0xFF64748B),
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Text Input Field
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: TextField(
                key: const ValueKey('chat_input_field'),
                controller: _textController,
                textInputAction: TextInputAction.send,
                onSubmitted: _sendMessage,
                style: const TextStyle(
                  color: AppTheme.darkNavy,
                  fontSize: 14,
                ),
                decoration: InputDecoration(
                  hintText: context.customerLabel('Type your message...'),
                  hintStyle: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 13.5,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Send Button
          InkWell(
            key: const ValueKey('chat_send_button'),
            onTap: () => _sendMessage(_textController.text),
            borderRadius: BorderRadius.circular(22),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFFE5800), Color(0xFFF59E0B)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryOrange.withAlpha(80),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  Icons.send_rounded,
                  color: Colors.white,
                  size: 19,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
