import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../bookings/repositories/live_chat_store.dart';
import '../../bookings/services/live_poller.dart';
import '../models/demo_chat_message.dart';
import '../widgets/nearfix_palette.dart';
import '../widgets/nearfix_tap_spotlight.dart';
import 'notifications_screen.dart';

/// Screen: Demo Chat (Provider Preview)
///
/// Features:
/// - Circular in-app Back button with Tap Spotlight returning to Notifications
/// - Sender avatar with dark navy initials and customer name
/// - Decorative top-right wave accent matching NearFix styling
/// - Incoming chat bubble showing the customer's message preview
/// - Outgoing chat bubbles for provider replies stored by conversation ID
/// - Bottom reply bar with text field and Send button (blank messages ignored)
/// - Live bookings ([liveBookingId]) use the backend booking messages; others
///   keep the local in-memory preview
/// - Scrollable message list centered at a readable width in Chrome
class DemoChatScreen extends StatefulWidget {
  final DemoNotificationItem notification;

  /// A live booking: messages are read from and sent to the backend
  /// (`/api/nearfix/bookings/{id}/messages`), so the customer receives them.
  /// Null keeps the local preview.
  final String? liveBookingId;

  const DemoChatScreen({
    super.key,
    required this.notification,
    this.liveBookingId,
  });

  @override
  State<DemoChatScreen> createState() => _DemoChatScreenState();
}

class _DemoChatScreenState extends State<DemoChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  LivePoller? _poller;
  bool _sending = false;
  String? _myUserId;

  bool get _isLive => widget.liveBookingId != null;

  @override
  void initState() {
    super.initState();
    if (_isLive) {
      LiveChatStore.changes.addListener(_onLiveChanged);
      _poller = LivePoller(
        onTick: _syncLive,
        isVisible: () =>
            mounted && (ModalRoute.of(context)?.isCurrent ?? true),
      )..start();
    }
  }

  void _onLiveChanged() {
    if (!mounted) return;
    setState(() {});
    _scrollToEnd();
  }

  Future<String?> _syncLive() async {
    final bookingId = widget.liveBookingId!;
    final container = ProviderScope.containerOf(context, listen: false);
    final api = container.read(nearFixBookingApiRepositoryProvider);
    _myUserId ??= container.read(authSessionServiceProvider).state.userId;
    await LiveChatStore.sync(api, bookingId);
    final me = _myUserId;
    if (me != null) {
      await LiveChatStore.markIncomingRead(api, bookingId, me);
    }
    return LiveChatStore.signatureOf(bookingId);
  }

  List<DemoChatMessage> get _liveMessages {
    final bookingId = widget.liveBookingId!;
    final me = _myUserId;
    return [
      for (final m in LiveChatStore.messagesFor(bookingId))
        DemoChatMessage(
          id: m.id,
          conversationId: widget.notification.conversationId,
          text: m.content,
          isFromProvider: me != null && m.senderUserId == me,
          time: MaterialLocalizations.of(context).formatTimeOfDay(
            TimeOfDay.fromDateTime(m.createdAt),
          ),
        ),
    ];
  }

  Future<void> _sendLive(String text) async {
    if (_sending) return;
    setState(() => _sending = true);
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      await LiveChatStore.send(
        container.read(nearFixBookingApiRepositoryProvider),
        widget.liveBookingId!,
        text,
      );
      _textController.clear();
      _poller?.poke();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Message could not be sent.')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _scrollToEnd() {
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

  List<DemoChatMessage> get _conversationMessages {
    if (_isLive) return _liveMessages;
    final initialMessage = DemoChatMessage(
      id: '${widget.notification.conversationId}_initial',
      conversationId: widget.notification.conversationId,
      text: widget.notification.message,
      isFromProvider: false,
      time: widget.notification.time,
    );

    final replies = DemoChatStore.getReplies(
      widget.notification.conversationId,
    );
    return [initialMessage, ...replies];
  }

  void _sendMessage() {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    if (_isLive) {
      _sendLive(text);
      return;
    }

    final newReply = DemoChatMessage(
      id: 'reply_${widget.notification.conversationId}_${DateTime.now().microsecondsSinceEpoch}',
      conversationId: widget.notification.conversationId,
      text: text,
      isFromProvider: true,
      time: 'Just now',
    );

    DemoChatStore.addReply(widget.notification.conversationId, newReply);
    _textController.clear();
    setState(() {});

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

  @override
  void dispose() {
    _poller?.dispose();
    if (_isLive) LiveChatStore.changes.removeListener(_onLiveChanged);
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final messages = _conversationMessages;

    return NearFixTapSpotlight(
      child: Scaffold(
        backgroundColor: NearFixPalette.offWhite,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Stack(
              children: [
                // Top-right corner wave accent
                const Positioned(
                  top: 0,
                  right: 0,
                  width: 150,
                  height: 90,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _ChatCornerWavePainter(),
                    ),
                  ),
                ),

                SafeArea(
                  child: Column(
                    children: [
                      // Header Bar
                      _buildHeader(context),

                      // Thin divider
                      Container(
                        height: 1,
                        color: const Color(0xFFE2E8F0),
                      ),

                      // Messages list
                      Expanded(
                        child: ListView.builder(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                          itemCount: messages.length,
                          itemBuilder: (context, index) {
                            final msg = messages[index];
                            return _buildMessageBubble(msg);
                          },
                        ),
                      ),

                      // Bottom Reply Input Bar
                      _buildBottomReplyBar(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          // Circular Back Button
          Semantics(
            label: 'Back',
            button: true,
            child: NearFixTapSpotlightTarget(
              isCircle: true,
              isNavigation: true,
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: NearFixPalette.vividOrange.withValues(alpha: 0.6),
                    width: 1.5,
                  ),
                  color: NearFixPalette.white,
                ),
                child: const Center(
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: NearFixPalette.navy,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Peach Avatar with Dark Navy Initial
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: NearFixPalette.peachCream,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                widget.notification.initial,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: NearFixPalette.navy,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Sender Name and Subtitle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.notification.sender,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: NearFixPalette.navy,
                    letterSpacing: -0.3,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: Color(0xFF10B981),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    const Text(
                      'Customer',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: NearFixPalette.slate,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Demo Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: NearFixPalette.peachCream,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Demo',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: NearFixPalette.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(DemoChatMessage msg) {
    if (msg.isFromProvider) {
      // Outgoing provider reply bubble
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.75,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: const BoxDecoration(
            color: NearFixPalette.vividOrange,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomLeft: Radius.circular(16),
              bottomRight: Radius.circular(4),
            ),
            boxShadow: [
              BoxShadow(
                color: Color(0x2EFE5800),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                msg.text,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                msg.time,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
        ),
      );
    } else {
      // Incoming customer message bubble
      return Align(
        alignment: Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.75,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: NearFixPalette.white,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
              bottomRight: Radius.circular(16),
              bottomLeft: Radius.circular(4),
            ),
            boxShadow: NearFixPalette.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                msg.text,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: NearFixPalette.navy,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                msg.time,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: NearFixPalette.slate,
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  Widget _buildBottomReplyBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      decoration: BoxDecoration(
        color: NearFixPalette.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: const Color(0xFFE2E8F0),
                  width: 1,
                ),
              ),
              child: TextField(
                controller: _textController,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
                style: const TextStyle(
                  fontSize: 14.5,
                  color: NearFixPalette.navy,
                ),
                decoration: const InputDecoration(
                  hintText: 'Type a reply...',
                  hintStyle: TextStyle(
                    fontSize: 14,
                    color: NearFixPalette.slate,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            label: 'Send',
            button: true,
            child: NearFixTapSpotlightTarget(
              isCircle: true,
              onTap: _sendMessage,
              child: Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: NearFixPalette.vividOrange,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x3DFE5800),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    Icons.send_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom painter for the subtle corner accent in the chat screen header.
class _ChatCornerWavePainter extends CustomPainter {
  const _ChatCornerWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final goldPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0x47FEBA35),
          Color(0x1FFDD47E),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final goldPath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.25, 0)
      ..cubicTo(
        size.width * 0.45,
        size.height * 0.35,
        size.width * 0.6,
        size.height * 0.75,
        size.width,
        size.height,
      )
      ..close();

    canvas.drawPath(goldPath, goldPaint);

    final orangePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0x3DFE5800),
          Color(0x1AFEBA35),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final orangePath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.4, 0)
      ..cubicTo(
        size.width * 0.55,
        size.height * 0.45,
        size.width * 0.7,
        size.height * 0.82,
        size.width,
        size.height * 0.88,
      )
      ..close();

    canvas.drawPath(orangePath, orangePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
