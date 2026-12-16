import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/nearfix_localizations.dart';
import '../../home/widgets/customer_information_page.dart';
import '../../providers/repositories/provider_repository.dart';
import '../../providers/screens/provider_profile_screen.dart';
import '../../providers/widgets/nearfix_provider_avatar.dart';
import '../models/booking_model.dart';
import '../models/customer_chat.dart';
import '../repositories/booking_repository.dart';
import '../repositories/customer_chat_repository.dart';
import '../repositories/live_chat_store.dart';
import '../services/live_poller.dart';
import 'booking_summary_screen.dart';

String customerChatDate(
  BuildContext context,
  DateTime timestamp, {
  bool showTimeToday = false,
}) {
  final date = DateUtils.dateOnly(timestamp.toLocal());
  final now = DateTime.now();
  if (DateUtils.isSameDay(date, now)) {
    return showTimeToday
        ? _messageTime(context, timestamp)
        : context.customerLabel('Today');
  }
  if (DateUtils.isSameDay(date, DateTime(now.year, now.month, now.day - 1))) {
    return context.customerLabel('Yesterday');
  }
  return MaterialLocalizations.of(context).formatShortDate(date);
}

String _messageTime(BuildContext context, DateTime timestamp) =>
    MaterialLocalizations.of(context)
        .formatTimeOfDay(TimeOfDay.fromDateTime(timestamp.toLocal()));

enum _ChatAction { profile, booking }

class CustomerBookingChatScreen extends StatefulWidget {
  const CustomerBookingChatScreen({
    super.key,
    this.booking,
    this.bookingId,
    this.maxAttachmentBytes = 5 * 1024 * 1024,
  });

  final BookingModel? booking;
  final String? bookingId;
  final int maxAttachmentBytes;

  static Future<void> open(BuildContext context, String bookingId) async {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await router.push<void>(
        Uri(
          path: AppRoutes.bookingChat,
          queryParameters: {'bookingId': bookingId},
        ).toString(),
      );
    } else {
      await openCustomerPage<void>(
        context,
        CustomerBookingChatScreen(bookingId: bookingId),
      );
    }
  }

  @override
  State<CustomerBookingChatScreen> createState() =>
      _CustomerBookingChatScreenState();
}

class _CustomerBookingChatScreenState extends State<CustomerBookingChatScreen> {
  final _repository = CustomerChatRepository.instance;
  final _session = CustomerChatSession.id;
  final _composer = TextEditingController();
  final _scroll = ScrollController();
  Uint8List? _attachment;
  bool _picking = false;
  bool _sending = false;
  LivePoller? _poller;

  String? get _bookingId => widget.bookingId ?? widget.booking?.id;

  /// A real booking: its messages live on the backend and reach the provider.
  bool get _isLive {
    final id = _bookingId;
    if (id == null || BookingRepository.isDemoMode) return false;
    return BookingRepository.getBookingById(id)?.isSimulated != true;
  }

  @override
  void initState() {
    super.initState();
    if (_isLive) {
      // Provider replies arrive without a manual refresh.
      _poller = LivePoller(
        onTick: _syncLive,
        isVisible: () =>
            mounted && (ModalRoute.of(context)?.isCurrent ?? true),
      )..start();
    }
  }

  Future<String?> _syncLive() async {
    final id = _bookingId!;
    final container = ProviderScope.containerOf(context, listen: false);
    final api = container.read(nearFixBookingApiRepositoryProvider);
    final me = container.read(authSessionServiceProvider).state.userId;
    LiveChatStore.myUserId = me ?? LiveChatStore.myUserId;
    await LiveChatStore.sync(api, id);
    if (me != null && mounted && (ModalRoute.of(context)?.isCurrent ?? true)) {
      await LiveChatStore.markIncomingRead(api, id, me);
    }
    return LiveChatStore.signatureOf(id);
  }

  @override
  void dispose() {
    _poller?.dispose();
    _composer.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool get _canAdd =>
      !_picking &&
      !_sending &&
      (_composer.text.trim().isNotEmpty || _attachment != null);

  Future<void> _add(CustomerChatConversation chat) async {
    if (!_canAdd) return;
    final text = _composer.text.trim();
    var sentLive = false;
    if (!BookingRepository.isDemoMode && text.isNotEmpty) {
      setState(() => _sending = true);
      try {
        final container = ProviderScope.containerOf(context, listen: false);
        final api = container.read(nearFixBookingApiRepositoryProvider);
        if (_isLive) {
          // Stored on the backend and shown from there (no local copy that
          // would duplicate it); the provider receives it.
          await LiveChatStore.send(api, chat.booking.id, text);
          sentLive = true;
        } else {
          await api.sendMessage(chat.booking.id, text);
        }
      } catch (_) {
        if (!mounted) return;
        setState(() => _sending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: NearFixCustomerText('Message could not be sent.'),
          ),
        );
        return;
      }
      if (!mounted) return;
      setState(() => _sending = false);
    }
    // Photos are not stored on the backend; they stay on this device.
    final localText = sentLive ? '' : _composer.text;
    final localAttachment = _attachment;
    if (!(sentLive && localAttachment == null) &&
        !_repository.addLocalMessage(chat, localText, localAttachment)) {
      return;
    }
    _poller?.poke();
    if (!mounted) return;
    setState(() {
      _composer.clear();
      _attachment = null;
    });
    if (_scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _chooseAttachment() async {
    if (_picking) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const NearFixCustomerText('Take Photo'),
                onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const NearFixCustomerText('Choose from Gallery'),
                onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
              ),
              TextButton(
                onPressed: () => Navigator.pop(sheetContext),
                child: const NearFixCustomerText('Cancel'),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null || !mounted) return;
    setState(() => _picking = true);
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: picker.supportsImageSource(source)
            ? source
            : ImageSource.gallery,
        requestFullMetadata: false,
      );
      if (file == null || !mounted) return;
      if (await file.length() > widget.maxAttachmentBytes) {
        _notify('The attachment exceeds the size limit.');
        return;
      }
      final bytes = await file.readAsBytes();
      if (bytes.length > widget.maxAttachmentBytes) {
        _notify('The attachment exceeds the size limit.');
        return;
      }
      final jpeg =
          bytes.length >= 3 &&
          bytes[0] == 0xff &&
          bytes[1] == 0xd8 &&
          bytes[2] == 0xff;
      const png = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
      final isPng =
          bytes.length >= png.length &&
          listEquals(bytes.sublist(0, png.length), png);
      if (!jpeg && !isPng) {
        _notify('Choose a JPG, JPEG or PNG photo.');
        return;
      }
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: 1);
      try {
        final frame = await codec.getNextFrame();
        frame.image.dispose();
      } finally {
        codec.dispose();
      }
      if (mounted) setState(() => _attachment = bytes);
    } on PlatformException {
      _notify(
        'Photo access is unavailable. Check your device or browser permissions.',
      );
    } catch (_) {
      _notify('Unable to load the photo. Choose a valid JPG or PNG image.');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: NearFixCustomerText(message)));
  }

  void _back() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      GoRouter.maybeOf(context)?.go(AppRoutes.chats);
    }
  }

  void _profile(BookingModel booking) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push<void>(
        '/nearfix/providers/${Uri.encodeComponent(booking.providerId)}',
      );
    } else {
      openCustomerPage<void>(
        context,
        ProviderProfileScreen(providerId: booking.providerId),
      );
    }
  }

  void _bookingDetails(BookingModel booking) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push<void>(
        Uri(
          path: AppRoutes.bookingSummary,
          queryParameters: {'bookingId': booking.id},
        ).toString(),
      );
    } else {
      openCustomerPage<void>(
        context,
        BookingSummaryScreen(bookingId: booking.id),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    return ListenableBuilder(
      listenable: _repository.changes,
      builder: (context, _) {
        final chat = _session == CustomerChatSession.id
            ? _repository.conversationForBooking(widget.bookingId ?? widget.booking?.id)
            : null;
        if (chat == null) {
          return CustomerInformationPage(
            title: 'Chats',
            onBack: _back,
            children: const [
              CustomerInfoCard(
                child: NearFixCustomerText(
                  'You are not authorized to access this conversation.',
                ),
              ),
            ],
          );
        }
        if (isCurrent && chat.unreadCount > 0) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && (ModalRoute.of(context)?.isCurrent ?? true)) {
              _repository.markRead(chat.booking.id);
            }
          });
        }
        return Scaffold(
          backgroundColor: const Color(0xFFF8F6F2),
          body: SafeArea(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxHeight < 340;
                    final details = [
                      _bookingCard(chat.booking),
                      // Live chats reach the provider; only the demo is local.
                      if (!_isLive) _demoNotice,
                    ];
                    return Column(
                      children: [
                        _header(chat.booking),
                        if (!compact) ...details,
                        Expanded(
                          child: _history(
                            chat,
                            top: compact ? details : const [],
                          ),
                        ),
                        _input(chat, compact: compact),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _header(BookingModel booking) {
    final hasProfile = ProviderRepository.allProviders.any(
      (provider) => provider.id == booking.providerId,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 6),
      child: Row(
        children: [
          IconButton(
            key: const ValueKey('chat_back_button'),
            tooltip: context.customerLabel('Back'),
            onPressed: _back,
            icon: const CustomerInfoIcon(Icons.arrow_back_rounded, radius: 16),
          ),
          Expanded(
            child: InkWell(
              onTap: hasProfile ? () => _profile(booking) : null,
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    NearFixProviderAvatar(
                      providerId: booking.providerId,
                      providerName: booking.providerName,
                      avatarAsset: booking.providerAvatar,
                      size: 38,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            booking.providerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.darkNavy,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          NearFixCustomerText(
                            booking.category,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          PopupMenuButton<_ChatAction>(
            tooltip: context.customerLabel('Chat options'),
            onSelected: (action) => switch (action) {
              _ChatAction.profile => _profile(booking),
              _ChatAction.booking => _bookingDetails(booking),
            },
            itemBuilder: (_) => [
              if (hasProfile)
                const PopupMenuItem(
                  value: _ChatAction.profile,
                  child: NearFixCustomerText('View Provider Profile'),
                ),
              const PopupMenuItem(
                value: _ChatAction.booking,
                child: NearFixCustomerText('View Booking Details'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bookingCard(BookingModel booking) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12),
    child: CustomerInfoCard(
      padding: EdgeInsets.zero,
      child: ListTile(
        key: const ValueKey('chat_booking_card'),
        dense: true,
        leading: const CustomerInfoIcon(Icons.event_note_outlined, radius: 15),
        title: Text(
          booking.serviceNames.isEmpty
              ? booking.category
              : booking.serviceNames.first,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text('${context.customerLabel('Booking ID')}: ${booking.id}'),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => _bookingDetails(booking),
      ),
    ),
  );

  static const _demoNotice = Padding(
    padding: EdgeInsets.fromLTRB(12, 4, 12, 4),
    child: NearFixCustomerText(
      'Demo chat — messages are stored locally and are not sent to service providers.',
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 12, color: AppTheme.darkNavy),
    ),
  );

  Widget _history(CustomerChatConversation chat, {required List<Widget> top}) {
    if (chat.messages.isEmpty && top.isEmpty) {
      return const Center(child: NearFixCustomerText('No messages yet.'));
    }
    return ListView.builder(
      controller: _scroll,
      reverse: true,
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      itemCount: chat.messages.length + (top.isEmpty ? 0 : 1),
      itemBuilder: (context, index) {
        if (index == chat.messages.length) {
          return Column(
            children: [
              ...top,
              if (chat.messages.isEmpty)
                const NearFixCustomerText('No messages yet.'),
            ],
          );
        }
        final position = chat.messages.length - 1 - index;
        final message = chat.messages[position];
        final startsDay =
            position == 0 ||
            !DateUtils.isSameDay(
              chat.messages[position - 1].timestamp,
              message.timestamp,
            );
        return Column(
          key: ValueKey(message.id),
          children: [
            if (startsDay)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(customerChatDate(context, message.timestamp)),
              ),
            _bubble(message),
          ],
        );
      },
    );
  }

  Widget _bubble(CustomerChatMessage message) => Align(
    alignment: message.isCustomer
        ? Alignment.centerRight
        : Alignment.centerLeft,
    child: FractionallySizedBox(
      widthFactor: 0.78,
      alignment: message.isCustomer
          ? Alignment.centerRight
          : Alignment.centerLeft,
      child: Align(
        alignment: message.isCustomer
            ? Alignment.centerRight
            : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: message.isCustomer ? const Color(0xFFFFCA9D) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [
              BoxShadow(color: Color(0x140F172A), blurRadius: 5),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (message.attachment case final bytes?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: _photo(bytes, 140),
                ),
              if (message.text.isNotEmpty)
                Text(
                  message.text,
                  style: const TextStyle(color: AppTheme.darkNavy),
                ),
              const SizedBox(height: 4),
              Text(
                [
                  if (message.isSample) context.customerLabel('Demo message'),
                  if (message.isCustomer) context.customerLabel('Not Sent'),
                  _messageTime(context, message.timestamp),
                ].join(' · '),
                style: const TextStyle(fontSize: 11, color: Color(0xFF455064)),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _photo(Uint8List bytes, double height) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: Image.memory(
      bytes,
      height: height,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) =>
          const NearFixCustomerText('Photo preview unavailable.'),
    ),
  );

  Widget _input(CustomerChatConversation chat, {required bool compact}) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
        child: Column(
          children: [
            if (_attachment case final bytes?)
              CustomerInfoCard(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    SizedBox(width: 56, child: _photo(bytes, 40)),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: NearFixCustomerText(
                        'Local attachment · Not uploaded or sent',
                      ),
                    ),
                    IconButton(
                      tooltip: context.customerLabel('Remove attachment'),
                      onPressed: () => setState(() => _attachment = null),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  key: const ValueKey('chat_attach_button'),
                  tooltip: context.customerLabel('Attach photo'),
                  color: AppTheme.primaryOrange,
                  onPressed: _picking ? null : _chooseAttachment,
                  icon: const Icon(Icons.attach_file_rounded),
                ),
                Expanded(
                  child: CallbackShortcuts(
                    bindings: {
                      const SingleActivator(
                        LogicalKeyboardKey.enter,
                        control: true,
                      ): () =>
                          _add(chat),
                      const SingleActivator(
                        LogicalKeyboardKey.enter,
                        meta: true,
                      ): () =>
                          _add(chat),
                    },
                    child: TextField(
                      key: const ValueKey('chat_input_field'),
                      controller: _composer,
                      minLines: 1,
                      maxLines: compact ? 2 : 3,
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: context.customerLabel('Type a message...'),
                        filled: true,
                        fillColor: Colors.white,
                        isDense: true,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: _canAdd ? AppColors.orangeGoldGradient : null,
                    color: _canAdd ? null : const Color(0xFFE8E4E0),
                  ),
                  child: IconButton(
                    key: const ValueKey('chat_send_button'),
                    tooltip: context.customerLabel('Add local message'),
                    onPressed: _canAdd ? () => _add(chat) : null,
                    color: AppTheme.darkNavy,
                    icon: const Icon(Icons.send_rounded),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}
