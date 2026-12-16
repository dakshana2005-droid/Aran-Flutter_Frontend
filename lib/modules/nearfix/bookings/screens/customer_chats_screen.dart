import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/nearfix_localizations.dart';
import '../../home/widgets/customer_information_page.dart';
import '../../providers/widgets/nearfix_provider_avatar.dart';
import '../models/customer_chat.dart';
import '../repositories/booking_repository.dart';
import '../repositories/customer_chat_repository.dart';
import '../repositories/live_chat_store.dart';
import '../services/live_poller.dart';
import 'customer_booking_chat_screen.dart';

class CustomerChatsScreen extends StatefulWidget {
  const CustomerChatsScreen({super.key});

  @override
  State<CustomerChatsScreen> createState() => _CustomerChatsScreenState();
}

class _CustomerChatsScreenState extends State<CustomerChatsScreen> {
  final _search = TextEditingController();
  final _repository = CustomerChatRepository.instance;
  bool _unreadOnly = false;
  LivePoller? _poller;

  @override
  void initState() {
    super.initState();
    if (!BookingRepository.isDemoMode) {
      // New provider messages show here without a manual refresh.
      _poller = LivePoller(
        onTick: _syncLiveChats,
        isVisible: () =>
            mounted && (ModalRoute.of(context)?.isCurrent ?? true),
      )..start();
    }
  }

  /// Reads the backend messages of each live booking chat, a few at a time.
  Future<String?> _syncLiveChats() async {
    final container = ProviderScope.containerOf(context, listen: false);
    final api = container.read(nearFixBookingApiRepositoryProvider);
    LiveChatStore.myUserId =
        container.read(authSessionServiceProvider).state.userId ??
        LiveChatStore.myUserId;
    final ids = [
      for (final chat in _repository.conversations)
        if (!chat.booking.isSimulated) chat.booking.id,
    ];
    for (var i = 0; i < ids.length; i += 4) {
      await Future.wait(
        ids.skip(i).take(4).map(
          (id) => LiveChatStore.sync(api, id).catchError(
            (_) => const <LiveChatMessage>[],
          ),
        ),
      );
    }
    return ids.map(LiveChatStore.signatureOf).join(';');
  }

  @override
  void dispose() {
    _poller?.dispose();
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _repository.changes,
    builder: (context, _) {
      final chats = _repository.conversations;
      final query = _search.text.trim().toLowerCase();
      final matching = chats.where((chat) {
        final booking = chat.booking;
        final searchable =
            '${booking.providerName} ${booking.category} '
                    '${context.customerLabel(booking.category)}'
                .toLowerCase();
        return (!_unreadOnly || chat.unreadCount > 0) &&
            searchable.contains(query);
      }).toList();
      return CustomerInformationPage(
        title: 'Chats',
        onBack: () {
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else {
            GoRouter.maybeOf(context)?.go(AppRoutes.nearfixHome);
          }
        },
        children: [
          TextField(
            key: const ValueKey('chat_search_field'),
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: context.customerLabel('Search conversations...'),
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: context.customerLabel('Clear search'),
                      onPressed: () => setState(_search.clear),
                      icon: const Icon(Icons.close_rounded),
                    ),
              fillColor: Colors.white,
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [_filter('All', false), _filter('Unread', true)],
          ),
          const SizedBox(height: 10),
          if (matching.isEmpty)
            _emptyState(chats.isEmpty, query.isNotEmpty)
          else
            for (final chat in matching) _conversationCard(chat),
        ],
      );
    },
  );

  Widget _filter(String label, bool unread) {
    final selected = _unreadOnly == unread;
    return ChoiceChip(
      label: NearFixCustomerText(
        label,
        style: TextStyle(color: selected ? Colors.white : AppTheme.darkNavy),
      ),
      selected: selected,
      selectedColor: const Color(0xFFB74700),
      backgroundColor: Colors.white,
      showCheckmark: false,
      shape: const StadiumBorder(),
      onSelected: (_) => setState(() => _unreadOnly = unread),
    );
  }

  Widget _conversationCard(CustomerChatConversation chat) {
    final booking = chat.booking;
    final last = chat.lastMessage;
    return CustomerInfoCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        key: ValueKey('chat_conversation_${booking.id}'),
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          FocusScope.of(context).unfocus();
          CustomerBookingChatScreen.open(context, booking.id);
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NearFixProviderAvatar(
                providerId: booking.providerId,
                providerName: booking.providerName,
                avatarAsset: booking.providerAvatar,
                size: 42,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            booking.providerName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.darkNavy,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (last != null) ...[
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              customerChatDate(
                                context,
                                last.timestamp,
                                showTimeToday: true,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF596078),
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    NearFixCustomerText(
                      booking.category,
                      style: const TextStyle(
                        color: Color(0xFF9F4100),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: last == null || last.text.isEmpty
                              ? NearFixCustomerText(
                                  last == null
                                      ? 'No messages yet.'
                                      : 'Photo attachment',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                )
                              : Text(
                                  last.text,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                        ),
                        if (chat.unreadCount > 0) ...[
                          const SizedBox(width: 6),
                          Semantics(
                            key: ValueKey('chat_unread_${booking.id}'),
                            label:
                                '${context.customerLabel('Unread messages')}: ${chat.unreadCount}',
                            child: Badge(
                              backgroundColor: const Color(0xFFB74700),
                              label: Text('${chat.unreadCount}'),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState(bool noChats, bool searching) {
    final (title, description) = noChats
        ? (
            'No conversations yet.',
            'Your conversations with service professionals will appear here.',
          )
        : searching
        ? ('No conversations found.', 'Try searching with a different name.')
        : ("You're all caught up.", 'No unread messages.');
    return CustomerInfoCard(
      child: Column(
        children: [
          const CustomerInfoIcon(Icons.chat_bubble_outline_rounded),
          CustomerSectionTitle(title),
          NearFixCustomerText(description, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
