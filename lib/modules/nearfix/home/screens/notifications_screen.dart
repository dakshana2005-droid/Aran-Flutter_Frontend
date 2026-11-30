import 'package:flutter/material.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
import '../models/demo_chat_message.dart';
import '../widgets/nearfix_palette.dart';
import '../widgets/nearfix_tap_spotlight.dart';
import 'demo_chat_screen.dart';

/// Data model representing a mock notification in the provider preview.
class DemoNotificationItem {
  final String id;
  final String conversationId;
  final String sender;
  final String message;
  final String time;
  final bool isUnread;

  const DemoNotificationItem({
    required this.id,
    required this.conversationId,
    required this.sender,
    required this.message,
    required this.time,
    this.isUnread = false,
  });

  DemoNotificationItem copyWith({
    String? id,
    String? conversationId,
    String? sender,
    String? message,
    String? time,
    bool? isUnread,
  }) {
    return DemoNotificationItem(
      id: id ?? this.id,
      conversationId: conversationId ?? this.conversationId,
      sender: sender ?? this.sender,
      message: message ?? this.message,
      time: time ?? this.time,
      isUnread: isUnread ?? this.isUnread,
    );
  }

  String get initial => sender.isNotEmpty ? sender[0].toUpperCase() : '?';
}

/// Screen: Notifications (Provider Preview)
///
/// Features:
/// - Circular in-app back button with Tap Spotlight returning to dashboard
/// - Bold dark navy "Notifications" title
/// - Layered orange-to-gold decorative wave accent in the top-right corner
/// - Warm off-white background (#FAF7F2)
/// - Slim, full-width pale-peach section strips for "Today" and "Earlier" aligned with cards
/// - Compact rounded white cards with soft shadows
/// - Each card is a single tap target that shows Tap Spotlight and opens its demo conversation
/// - Peach circular initial avatars with dark navy initials
/// - Thin vertical divider between avatar and content
/// - Bold sender name and 2-line message preview that does not overlap timestamp
/// - Right-aligned timestamp at top right with small orange dot below for unread messages only
/// - Marking as read upon opening chat, updating the unread dot, and preserving scroll on Back
/// - Scrollable on mobile and centered at a readable width in Chrome
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  /// Set of notification IDs marked as read in local demo state.
  static final Set<String> readNotificationIds = {};

  /// Resets demo state (useful for tests and new sessions).
  static void resetDemoState() {
    readNotificationIds.clear();
    DemoChatStore.clear();
  }

  /// Check if a notification has been marked as read.
  static bool isRead(String id) => readNotificationIds.contains(id);

  /// Mark a notification as read in local demo state.
  static void markAsRead(String id) {
    readNotificationIds.add(id);
  }

  static const List<DemoNotificationItem> todayNotifications = [
    DemoNotificationItem(
      id: 'notif_stefani',
      conversationId: 'conv_stefani',
      sender: 'Stefani',
      message: 'Hi, can you come at 10 AM?',
      time: '5 min ago',
      isUnread: true,
    ),
    DemoNotificationItem(
      id: 'notif_asha',
      conversationId: 'conv_asha',
      sender: 'Asha',
      message: 'Can you bring a replacement washer for the kitchen tap?',
      time: '12 min ago',
      isUnread: true,
    ),
    DemoNotificationItem(
      id: 'notif_kavitha',
      conversationId: 'conv_kavitha',
      sender: 'Kavitha',
      message: 'I’ve sent a photo of the leaking tap.',
      time: '25 min ago',
      isUnread: true,
    ),
    DemoNotificationItem(
      id: 'notif_dilshan',
      conversationId: 'conv_dilshan',
      sender: 'Dilshan',
      message: 'I’ll be home after 2 PM for the light installation.',
      time: '45 min ago',
      isUnread: false,
    ),
  ];

  static const List<DemoNotificationItem> earlierNotifications = [
    DemoNotificationItem(
      id: 'notif_suresh',
      conversationId: 'conv_suresh',
      sender: 'Suresh',
      message: 'Thanks, that time works for me.',
      time: '1 hr ago',
      isUnread: false,
    ),
    DemoNotificationItem(
      id: 'notif_tharushi',
      conversationId: 'conv_tharushi',
      sender: 'Tharushi',
      message: 'The AC is running, but it isn’t cooling the room.',
      time: '3 hr ago',
      isUnread: false,
    ),
    DemoNotificationItem(
      id: 'notif_nimal',
      conversationId: 'conv_nimal',
      sender: 'Nimal',
      message: 'Please ring the bell when you arrive.',
      time: 'Yesterday',
      isUnread: false,
    ),
    DemoNotificationItem(
      id: 'notif_fathima',
      conversationId: 'conv_fathima',
      sender: 'Fathima',
      message: 'Please message me when you’re on your way.',
      time: 'Yesterday',
      isUnread: false,
    ),
  ];

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  Future<void> _openConversation(DemoNotificationItem item) async {
    // Mark as read in local demo state
    NotificationsScreen.markAsRead(item.id);
    if (mounted) {
      setState(() {});
    }

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => DemoChatScreen(notification: item),
      ),
    );

    // Refresh UI on return so the unread dot is updated while preserving scroll
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = NearFixLocalizations.of(context);
    return NearFixTapSpotlight(
      child: Scaffold(
        backgroundColor: NearFixPalette.offWhite,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Stack(
              children: [
                // Layered orange-to-gold wave in the top-right corner, kept inside header bounds
                const Positioned(
                  top: 0,
                  right: 0,
                  width: 160,
                  height: 95,
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _NotificationsCornerWavePainter(),
                    ),
                  ),
                ),

                SafeArea(
                  child: Column(
                    children: [
                      // Top Bar: Left Back Arrow & Centered Bold Title
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Semantics(
                              label: l10n.back,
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
                                      color: NearFixPalette.vividOrange
                                          .withValues(alpha: 0.6),
                                      width: 1.5,
                                    ),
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
                            Expanded(
                              child: Center(
                                child: Text(
                                  l10n.notifications,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: NearFixPalette.navy,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 40), // Balance back button
                          ],
                        ),
                      ),

                      // Scrollable Notification Groups (Preserving scroll position)
                      Expanded(
                        child: ListView(
                          key: const PageStorageKey<String>(
                            'notifications_list_view',
                          ),
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                          children: [
                            // 1. Today Group
                            _buildGroupHeader(l10n.today),
                            const SizedBox(height: 10),
                            ...NotificationsScreen.todayNotifications.map(
                              (item) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _buildNotificationCard(context, item),
                              ),
                            ),

                            const SizedBox(height: 8),

                            // 2. Earlier Group
                            _buildGroupHeader(l10n.earlier),
                            const SizedBox(height: 10),
                            ...NotificationsScreen.earlierNotifications.map(
                              (item) => Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: _buildNotificationCard(context, item),
                              ),
                            ),
                          ],
                        ),
                      ),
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

  Widget _buildGroupHeader(String title) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: NearFixPalette.peachCream,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
          color: NearFixPalette.navy,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  Widget _buildNotificationCard(
    BuildContext context,
    DemoNotificationItem item,
  ) {
    final bool isUnread =
        item.isUnread && !NotificationsScreen.isRead(item.id);

    return Semantics(
      label: 'Notification from ${item.sender}',
      button: true,
      child: NearFixTapSpotlightTarget(
        borderRadius: 16,
        isNavigation: true,
        onTap: () => _openConversation(item),
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: NearFixPalette.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: NearFixPalette.cardShadow,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Peach Initial Avatar with dark navy initial
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: NearFixPalette.peachCream,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    item.initial,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: NearFixPalette.navy,
                    ),
                  ),
                ),
              ),

              // Thin Vertical Divider
              Container(
                width: 1,
                height: 44,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                color: const Color(0xFFE2E8F0),
              ),

              // Center Column: Sender Name + Message Preview (wraps to 2 lines)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.sender,
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: NearFixPalette.navy,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: NearFixPalette.slate,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // Trailing Column: Timestamp aligned at top right, small orange dot below for unread
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item.time,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: NearFixPalette.slate,
                    ),
                  ),
                  if (isUnread) ...[
                    const SizedBox(height: 6),
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: NearFixPalette.vividOrange,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Custom painter for the layered orange-to-gold wave in the top-right corner.
class _NotificationsCornerWavePainter extends CustomPainter {
  const _NotificationsCornerWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Layer 1: Soft Gold Wave (more distinct gradient)
    final goldPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0x52FEBA35),
          Color(0x24FDD47E),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final goldPath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.22, 0)
      ..cubicTo(
        size.width * 0.45,
        size.height * 0.35,
        size.width * 0.58,
        size.height * 0.75,
        size.width,
        size.height,
      )
      ..close();

    canvas.drawPath(goldPath, goldPaint);

    // Layer 2: Vivid Orange Wave (more distinct gradient)
    final orangePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0x4AFE5800),
          Color(0x22FEBA35),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final orangePath = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.38, 0)
      ..cubicTo(
        size.width * 0.55,
        size.height * 0.42,
        size.width * 0.68,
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
