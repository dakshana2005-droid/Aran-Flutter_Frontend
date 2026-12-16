import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/routes/app_router.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../l10n/nearfix_localizations.dart';
import '../../bookings/models/booking_model.dart';
import '../../bookings/models/customer_chat.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../bookings/screens/my_bookings_screen.dart';
import '../../home/screens/nearfix_home_screen.dart';
import '../../providers/repositories/provider_repository.dart';
import '../../providers/widgets/nearfix_provider_avatar.dart';
import '../models/booking_review.dart';
import '../widgets/rate_experience_card.dart';

BookingModel? _completedBooking(String id) {
  final booking = BookingRepository.getBookingById(id);
  if (booking == null || booking.status != BookingStatus.completed) {
    return null;
  }
  // A live booking's owner is checked by the backend.
  return !booking.isSimulated || booking.customerId == CustomerChatSession.id
      ? booking
      : null;
}

/// Back to the NearFix home screen.
void _goNearFixHome(BuildContext context) {
  final router = GoRouter.maybeOf(context);
  if (router != null) {
    router.go('/nearfix/home');
  } else {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const NearfixHomeScreen()),
      (_) => false,
    );
  }
}

void openCompletedBooking(
  BuildContext context,
  String id, {
  bool replace = false,
}) {
  final router = GoRouter.maybeOf(context);
  final path = '/nearfix/bookings/completed?id=${Uri.encodeComponent(id)}';
  if (router != null) {
    if (replace) {
      router.go(path);
    } else {
      router.push<void>(path);
    }
  } else {
    final route = MaterialPageRoute<void>(
      builder: (_) => ServiceCompletedScreen(bookingId: id),
    );
    if (replace) {
      Navigator.of(context).pushReplacement(route);
    } else {
      Navigator.of(context).push(route);
    }
  }
}

class ServiceCompletedScreen extends StatelessWidget {
  const ServiceCompletedScreen({super.key, required this.bookingId});

  final String bookingId;

  void _back(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go('/nearfix/bookings?tab=completed');
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) =>
              const MyBookingsScreen(initialTab: BookingFilterTab.completed),
        ),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: BookingRepository.repositoryRevision,
      builder: (context, _) {
        final booking = _completedBooking(bookingId);
        return _reviewPage(
          context,
          title: 'Service Completed',
          highlightTitle: true,
          onBack: () => _back(context),
          children: [
            if (booking == null)
              const NearFixCustomerText('Booking unavailable.')
            else
              _card(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    const _CompletionMark(),
                    const SizedBox(height: 16),
                    const NearFixCustomerText(
                      'Service Completed!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.darkNavy,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const NearFixCustomerText(
                      'Your service has been marked as completed successfully.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    const NearFixCustomerText(
                      'Thank you for using NearFix!',
                      textAlign: TextAlign.center,
                    ),
                    if (booking.customerLifecycle != null)
                      NearFixCustomerText(
                        booking.displayPaymentStatus,
                        textAlign: TextAlign.center,
                      ),
                    if (booking.isSimulated) ...[
                      const SizedBox(height: 10),
                      const NearFixCustomerText(
                        'Completed locally (Demo)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 12,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    if (BookingRepository.canReview(booking))
                      _outline(Icons.star_outline_rounded, 'Rate & Review', () {
                        final router = GoRouter.maybeOf(context);
                        if (router != null) {
                          router.push<void>(
                            '/nearfix/bookings/review?id=${Uri.encodeComponent(bookingId)}',
                          );
                        } else {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  RateBookingScreen(bookingId: bookingId),
                            ),
                          );
                        }
                      })
                    else if (booking.customerReview != null)
                      NearFixCustomerText(
                        booking.isSimulated
                            ? 'Review Saved (Demo)'
                            : 'Review Submitted',
                        textAlign: TextAlign.center,
                      ),
                  ],
                ),
              ),
            if (booking != null) RateExperienceCard(booking: booking),
            if (booking != null) ...[
              const SizedBox(height: 18),
              SizedBox(
                height: 50,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFE5800), Color(0xFFF59E0B)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: ElevatedButton(
                    key: const ValueKey('service_completed_home_button'),
                    onPressed: () => _goNearFixHome(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const NearFixCustomerText(
                      'Home',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _CompletionMark extends StatelessWidget {
  const _CompletionMark();

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Center(
        child: SizedBox(
          width: 148,
          height: 112,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                top: 11,
                left: 16,
                child: Transform.rotate(
                  angle: .6,
                  child: Container(
                    width: 4,
                    height: 12,
                    color: AppTheme.primaryOrange,
                  ),
                ),
              ),
              const Positioned(
                top: 10,
                right: 16,
                child: Icon(
                  Icons.auto_awesome,
                  size: 18,
                  color: Color(0xFFF59E0B),
                ),
              ),
              const Positioned(
                bottom: 13,
                left: 14,
                child: Icon(Icons.circle, size: 7, color: Color(0xFF22C55E)),
              ),
              const Positioned(
                bottom: 18,
                right: 13,
                child: Icon(Icons.circle, size: 8, color: Color(0xFFF59E0B)),
              ),
              Container(
                width: 96,
                height: 96,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFF59E0B), width: 3),
                ),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0xFF16A34A),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 52,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RateBookingScreen extends StatefulWidget {
  const RateBookingScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  State<RateBookingScreen> createState() => _RateBookingScreenState();
}

class _RateBookingScreenState extends State<RateBookingScreen> {
  final _comment = TextEditingController();
  final _qualities = <String>{};
  int _rating = 0;
  bool _submitting = false;

  static const _ratingLabels = [
    'Poor',
    'Fair',
    'Good',
    'Very Good',
    'Excellent',
  ];

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _goHome({bool saved = false}) {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go('/nearfix/home');
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const NearfixHomeScreen()),
        (_) => false,
      );
    }
    if (saved) {
      messenger.showSnackBar(
        const SnackBar(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NearFixCustomerText('Review Saved (Demo)'),
              NearFixCustomerText(
                'Your review is saved on this device. It has not been published.',
              ),
            ],
          ),
        ),
      );
    }
  }

  Future<void> _home() async {
    if (_rating != 0 || _qualities.isNotEmpty || _comment.text.isNotEmpty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const NearFixCustomerText('Discard review?'),
          content: const NearFixCustomerText(
            'Your unsaved review will be lost.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const NearFixCustomerText('Keep editing'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const NearFixCustomerText('Discard'),
            ),
          ],
        ),
      );
      if (!mounted || discard != true) return;
    }
    _goHome();
  }

  void _back() {
    final router = GoRouter.maybeOf(context);
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else if (router != null) {
      openCompletedBooking(context, widget.bookingId, replace: true);
    }
  }

  Future<void> _submit() async {
    if (_rating == 0 || _submitting) return;
    setState(() => _submitting = true);
    final booking = _completedBooking(widget.bookingId);
    if (booking != null && !booking.isSimulated) {
      ProviderContainer? container;
      try {
        container = ProviderScope.containerOf(context, listen: false);
      } catch (_) {
        container = null;
      }
      if (container == null) {
        if (kReleaseMode) {
          setState(() => _submitting = false);
          return;
        }
      } else {
        try {
          final api = container.read(nearFixBookingApiRepositoryProvider);
          final jobs = await api.getJobs();
          final job = jobs
              .where(
                (item) => item['bookingId']?.toString() == widget.bookingId,
              )
              .firstOrNull;
          final jobId = job?['jobId']?.toString();
          if (jobId == null) throw StateError('Live job not found.');
          try {
            await api.submitReview(
              jobId,
              stars: _rating,
              reviewText: _comment.text.trim().isEmpty
                  ? null
                  : _comment.text.trim(),
            );
          } on AppException catch (error) {
            // Already rated (a retry after a lost response): it is saved.
            if (error.statusCode != 409) rethrow;
          }
        } catch (_) {
          if (!mounted) return;
          setState(() => _submitting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: NearFixCustomerText(
                'Review could not be published by the backend.',
              ),
            ),
          );
          return;
        }
      }
    }
    final saved = await BookingRepository.saveCustomerReview(
      widget.bookingId,
      BookingReview(
        rating: _rating,
        comment: _comment.text.trim(),
        qualityTags: _qualities,
      ),
    );
    if (!mounted) return;
    if (saved && booking != null && !booking.isSimulated) {
      // Live review published: the service is finished; that screen leads
      // home.
      final messenger = ScaffoldMessenger.of(context);
      openCompletedBooking(context, widget.bookingId, replace: true);
      messenger.showSnackBar(
        const SnackBar(
          content: NearFixCustomerText(
            'Thank you! Your review has been submitted.',
          ),
        ),
      );
    } else if (saved) {
      _goHome(saved: true);
    } else {
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: NearFixCustomerText(
            'Could not save the review. Check the booking and try again.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = _completedBooking(widget.bookingId);
    final canReview = booking != null && BookingRepository.canReview(booking);
    final provider = booking == null
        ? null
        : ProviderRepository.allProviders
              .where((entry) => entry.id == booking.providerId)
              .firstOrNull;
    return _reviewPage(
      context,
      title: 'Rate & Review',
      onBack: _back,
      children: [
        if (booking == null)
          const NearFixCustomerText('Booking unavailable.')
        else ...[
          _card(
            Row(
              children: [
                NearFixProviderAvatar(
                  providerId: booking.providerId,
                  providerName: booking.providerName,
                  avatarAsset: booking.providerAvatar,
                  size: 54,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              booking.providerName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.darkNavy,
                              ),
                            ),
                          ),
                          if (provider?.isVerified == true) ...[
                            const SizedBox(width: 5),
                            Tooltip(
                              message: context.customerLabel('Verified'),
                              child: const Icon(
                                Icons.verified_rounded,
                                color: AppTheme.primaryOrange,
                                size: 18,
                              ),
                            ),
                          ],
                        ],
                      ),
                      NearFixCustomerText(booking.category),
                      Text(
                        '#${booking.id}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                      if (provider != null)
                        Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: Color(0xFFF59E0B),
                            ),
                            Text(
                              '${provider.rating.toStringAsFixed(1)} (${provider.reviewCount})',
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (!canReview)
            NearFixCustomerText(
              booking.customerReview != null
                  ? 'Review Saved (Demo)'
                  : 'This booking cannot be reviewed.',
            )
          else ...[
            _card(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Heading('Overall Rating'),
                  Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      children: [
                        for (int value = 1; value <= 5; value++)
                          IconButton(
                            key: ValueKey('review_star_$value'),
                            tooltip: context.customerLabel('$value out of 5'),
                            isSelected: value <= _rating,
                            selectedIcon: const Icon(
                              Icons.star_rounded,
                              color: Color(0xFFF59E0B),
                              size: 32,
                            ),
                            icon: const Icon(
                              Icons.star_rounded,
                              color: Color(0xFFCBD5E1),
                              size: 32,
                            ),
                            onPressed: _submitting
                                ? null
                                : () => setState(() => _rating = value),
                          ),
                      ],
                    ),
                  ),
                  if (_rating != 0)
                    Text(
                      '${context.customerLabel(_ratingLabels[_rating - 1])} \u00b7 ${context.customerLabel('$_rating out of 5')}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppTheme.darkNavy,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _card(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Heading('Your Review (Optional)'),
                  const SizedBox(height: 8),
                  TextField(
                    key: const ValueKey('booking_review_comment'),
                    controller: _comment,
                    enabled: !_submitting,
                    minLines: 3,
                    maxLines: 5,
                    maxLength: 500,
                    style: const TextStyle(
                      fontFamilyFallback: ['NearFixNotoTamil'],
                    ),
                    decoration: InputDecoration(
                      hintText: context.customerLabel(
                        'Write about your service experience...',
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _card(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Heading('Service Quality'),
                  const SizedBox(height: 4),
                  const NearFixCustomerText(
                    "Select all that highlight your technician's work today.",
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final tag in BookingReview.qualities)
                        FilterChip(
                          label: NearFixCustomerText(
                            tag,
                            style: TextStyle(
                              color: _qualities.contains(tag)
                                  ? Colors.white
                                  : AppTheme.darkNavy,
                            ),
                          ),
                          selected: _qualities.contains(tag),
                          selectedColor: const Color(0xFFB93800),
                          backgroundColor: const Color(0xFFF1F5F9),
                          checkmarkColor: Colors.white,
                          onSelected: _submitting
                              ? null
                              : (selected) => setState(() {
                                  if (selected) {
                                    _qualities.add(tag);
                                  } else {
                                    _qualities.remove(tag);
                                  }
                                }),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                key: const ValueKey('submit_booking_review'),
                onPressed: _rating == 0 || _submitting ? null : _submit,
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  padding: EdgeInsets.zero,
                  backgroundColor: Colors.transparent,
                  disabledBackgroundColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Ink(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: _rating == 0 || _submitting
                        ? const Color(0xFFE2E8F0)
                        : null,
                    gradient: _rating == 0 || _submitting
                        ? null
                        : const LinearGradient(
                            colors: [Color(0xFFD34400), Color(0xFFA76200)],
                          ),
                  ),
                  child: Center(
                    child: NearFixCustomerText(
                      'Submit Review',
                      style: TextStyle(
                        color: _rating == 0 || _submitting
                            ? AppTheme.darkNavy
                            : Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
        _outline(Icons.home_outlined, 'Home', _submitting ? null : _home),
      ],
    );
  }
}

Widget _reviewPage(
  BuildContext context, {
  required String title,
  required VoidCallback onBack,
  required List<Widget> children,
  bool highlightTitle = false,
}) => Scaffold(
  backgroundColor: const Color(0xFFF1F5F9),
  body: Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 430),
      child: ColoredBox(
        color: AppTheme.scaffoldBg,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const SizedBox(width: double.infinity, height: 48),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 52),
                      child: highlightTitle
                          ? Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFEDD5),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: _Heading(title),
                            )
                          : _Heading(title),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        tooltip: MaterialLocalizations.of(context)
                            .backButtonTooltip,
                        onPressed: onBack,
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0xFFFFEDD5),
                          minimumSize: const Size.square(48),
                        ),
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

class _Heading extends StatelessWidget {
  const _Heading(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => NearFixCustomerText(
    label,
    textAlign: TextAlign.center,
    style: const TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w800,
      color: AppTheme.darkNavy,
    ),
  );
}

Widget _outline(IconData icon, String label, VoidCallback? onPressed) =>
    SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: NearFixCustomerText(
          label,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFFB93800),
          backgroundColor: Colors.white,
          side: const BorderSide(color: AppTheme.primaryOrange),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );

Widget _card(Widget child) => Container(
  width: double.infinity,
  padding: const EdgeInsets.all(14),
  decoration: BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: const Color(0xFFE2E8F0)),
    boxShadow: const [
      BoxShadow(color: Color(0x070F172A), blurRadius: 8, offset: Offset(0, 2)),
    ],
  ),
  child: child,
);
