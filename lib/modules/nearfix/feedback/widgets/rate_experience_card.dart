import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../bookings/models/booking_model.dart';
import '../controllers/booking_rating_controller.dart';
import '../l10n/booking_rating_strings.dart';
import '../models/booking_rating.dart';
import '../services/booking_rating_service.dart';

/// "Rate Your Experience" card shown below the Service Completed card.
///
/// Self-contained: it owns a [BookingRatingController] and reaches the
/// backend through [BookingRatingService]. It renders nothing for demo
/// (simulated) bookings, which keep their existing local review flow, and
/// nothing when no rating service is available.
class RateExperienceCard extends StatefulWidget {
  const RateExperienceCard({super.key, required this.booking, this.service});

  final BookingModel booking;

  /// Overrides the rating service, e.g. in tests. Defaults to
  /// [bookingRatingServiceProvider] from the nearest [ProviderScope].
  final BookingRatingService? service;

  /// Gold used for selected stars.
  static const Color starGold = Color(0xFFF59E0B);
  static const Color starEmpty = Color(0xFFCBD5E1);

  /// The NearFix orange-to-gold action gradient.
  static const LinearGradient actionGradient = LinearGradient(
    colors: [AppTheme.primaryOrange, starGold],
  );

  /// Only live completed bookings can be rated on the server.
  static bool isEligible(BookingModel booking) =>
      !booking.isSimulated &&
      booking.status == BookingStatus.completed &&
      booking.id.trim().isNotEmpty;

  @override
  State<RateExperienceCard> createState() => _RateExperienceCardState();
}

class _RateExperienceCardState extends State<RateExperienceCard> {
  final _review = TextEditingController();
  BookingRatingController? _controller;
  bool _attached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_attached) {
      _attached = true;
      _attach();
    }
  }

  @override
  void didUpdateWidget(covariant RateExperienceCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.booking.id != widget.booking.id ||
        oldWidget.service != widget.service ||
        RateExperienceCard.isEligible(oldWidget.booking) !=
            RateExperienceCard.isEligible(widget.booking)) {
      _detach();
      _review.clear();
      _attach();
    }
  }

  @override
  void dispose() {
    _detach();
    _review.dispose();
    super.dispose();
  }

  BookingRatingService? _resolveService() {
    final injected = widget.service;
    if (injected != null) return injected;
    try {
      return ProviderScope.containerOf(
        context,
        listen: false,
      ).read(bookingRatingServiceProvider);
    } catch (_) {
      // No ProviderScope (isolated previews): the card stays hidden.
      return null;
    }
  }

  void _attach() {
    if (!RateExperienceCard.isEligible(widget.booking)) return;
    final service = _resolveService();
    if (service == null) return;
    final controller = BookingRatingController(
      bookingId: widget.booking.id,
      service: service,
    )..addListener(_onChanged);
    _controller = controller;
    controller.load();
  }

  void _detach() {
    _controller
      ?..removeListener(_onChanged)
      ..dispose();
    _controller = null;
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    await _controller?.submit(reviewText: _review.text);
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: controller.status == BookingRatingStatus.skipped
          ? _skipped(controller)
          : _card(
              key: const ValueKey('rate_experience_card'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _header(),
                  const SizedBox(height: 14),
                  ..._body(controller),
                ],
              ),
            ),
    );
  }

  List<Widget> _body(BookingRatingController controller) {
    switch (controller.status) {
      case BookingRatingStatus.checking:
        return [
          const Row(
            key: ValueKey('rate_experience_loading'),
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTheme.primaryOrange,
                ),
              ),
              SizedBox(width: 10),
              Flexible(
                child: BookingRatingText(
                  BookingRatingStrings.checking,
                  style: TextStyle(color: AppTheme.slateMuted),
                ),
              ),
            ],
          ),
        ];
      case BookingRatingStatus.loadFailed:
        return [
          BookingRatingText(
            controller.errorMessage ?? BookingRatingController.loadErrorMessage,
            key: const ValueKey('rate_experience_load_error'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppTheme.slateMuted),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 46,
            child: OutlinedButton.icon(
              key: const ValueKey('rate_experience_retry'),
              onPressed: controller.load,
              icon: const Icon(Icons.refresh_rounded),
              label: const BookingRatingText(
                BookingRatingStrings.tryAgain,
                style: TextStyle(fontWeight: FontWeight.w800),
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
          ),
        ];
      case BookingRatingStatus.unavailable:
        return const [
          BookingRatingText(
            BookingRatingStrings.unavailable,
            key: ValueKey('rate_experience_unavailable'),
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.slateMuted),
          ),
        ];
      case BookingRatingStatus.submitted:
        return _thankYou(controller);
      case BookingRatingStatus.alreadyReviewed:
        return _alreadyReviewed(controller);
      case BookingRatingStatus.ready:
      case BookingRatingStatus.submitting:
      case BookingRatingStatus.skipped:
        return _form(controller);
    }
  }

  Widget _header() {
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient: RateExperienceCard.actionGradient,
          ),
          child: const Icon(Icons.star_rounded, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const BookingRatingText(
                BookingRatingStrings.title,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkNavy,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                bookingRatingSubtitle(context, widget.booking.providerName),
                style: const TextStyle(
                  color: AppTheme.slateMuted,
                  fontSize: 13,
                  fontFamilyFallback: ['NearFixNotoTamil'],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _form(BookingRatingController controller) {
    final ready = controller.status == BookingRatingStatus.ready;
    final submitting = controller.status == BookingRatingStatus.submitting;
    final description = controller.ratingDescription;
    final error = controller.errorMessage;
    return [
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 2,
        children: [
          for (
            var value = BookingRatingScale.minStars;
            value <= BookingRatingScale.maxStars;
            value++
          )
            IconButton(
              key: ValueKey('rate_experience_star_$value'),
              tooltip: bookingRatingLabel(
                context,
                BookingRatingStrings.outOfFive(value),
              ),
              isSelected: value <= controller.stars,
              iconSize: 38,
              onPressed: ready ? () => controller.selectStars(value) : null,
              icon: Icon(
                Icons.star_rounded,
                color: value <= controller.stars
                    ? RateExperienceCard.starGold
                    : RateExperienceCard.starEmpty,
              ),
            ),
        ],
      ),
      const SizedBox(height: 2),
      BookingRatingText(
        description ?? BookingRatingStrings.tapToRate,
        key: const ValueKey('rate_experience_description'),
        textAlign: TextAlign.center,
        style: description == null
            ? const TextStyle(color: AppTheme.slateMuted)
            : const TextStyle(
                color: AppTheme.darkNavy,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
      ),
      const SizedBox(height: 14),
      TextField(
        key: const ValueKey('rate_experience_review_field'),
        controller: _review,
        enabled: ready,
        minLines: 3,
        maxLines: 5,
        maxLength: BookingRatingScale.maxReviewLength,
        textCapitalization: TextCapitalization.sentences,
        style: const TextStyle(
          color: AppTheme.darkNavy,
          fontFamilyFallback: ['NearFixNotoTamil'],
        ),
        decoration: InputDecoration(
          hintText: bookingRatingLabel(
            context,
            BookingRatingStrings.reviewHint,
          ),
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppTheme.borderGrey),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppTheme.borderGrey),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppTheme.primaryOrange),
          ),
        ),
      ),
      if (error != null) ...[
        const SizedBox(height: 4),
        BookingRatingText(
          error,
          key: const ValueKey('rate_experience_error'),
          textAlign: TextAlign.center,
          style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 13),
        ),
      ],
      const SizedBox(height: 10),
      _submitButton(enabled: controller.canSubmit, submitting: submitting),
      const SizedBox(height: 4),
      Center(
        child: TextButton(
          key: const ValueKey('rate_experience_skip'),
          onPressed: ready ? controller.skip : null,
          style: TextButton.styleFrom(foregroundColor: AppTheme.slateMuted),
          child: const BookingRatingText(
            BookingRatingStrings.skip,
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
    ];
  }

  Widget _submitButton({required bool enabled, required bool submitting}) {
    final active = enabled || submitting;
    return SizedBox(
      height: 50,
      width: double.infinity,
      child: ElevatedButton(
        key: const ValueKey('rate_experience_submit'),
        onPressed: enabled ? _submit : null,
        style: ElevatedButton.styleFrom(
          elevation: 0,
          padding: EdgeInsets.zero,
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: active ? RateExperienceCard.actionGradient : null,
            color: active ? null : AppTheme.borderGrey,
          ),
          child: Center(
            child: submitting
                ? const SizedBox.square(
                    key: ValueKey('rate_experience_submitting'),
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : BookingRatingText(
                    BookingRatingStrings.submit,
                    style: TextStyle(
                      color: enabled ? Colors.white : AppTheme.slateMuted,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  List<Widget> _thankYou(BookingRatingController controller) {
    final saved = controller.savedRating;
    return [
      Center(
        child: Container(
          width: 56,
          height: 56,
          decoration: const BoxDecoration(
            color: Color(0xFFF0FDF4),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_circle_rounded,
            color: Color(0xFF16A34A),
            size: 34,
          ),
        ),
      ),
      const SizedBox(height: 10),
      const BookingRatingText(
        BookingRatingStrings.thankYou,
        key: ValueKey('rate_experience_thank_you'),
        textAlign: TextAlign.center,
        style: TextStyle(
          color: AppTheme.darkNavy,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 8),
      ..._savedStars(controller.stars),
      const SizedBox(height: 8),
      const BookingRatingText(
        BookingRatingStrings.thankYouDetail,
        textAlign: TextAlign.center,
        style: TextStyle(color: AppTheme.slateMuted),
      ),
      if (saved != null && !saved.isPublished) ...[
        const SizedBox(height: 4),
        const BookingRatingText(
          BookingRatingStrings.pendingPublish,
          key: ValueKey('rate_experience_pending_publish'),
          textAlign: TextAlign.center,
          style: TextStyle(color: AppTheme.slateMuted, fontSize: 12.5),
        ),
      ],
    ];
  }

  List<Widget> _alreadyReviewed(BookingRatingController controller) {
    final text = controller.savedRating?.reviewText;
    return [
      const BookingRatingText(
        BookingRatingStrings.alreadyReviewed,
        key: ValueKey('rate_experience_already_reviewed'),
        textAlign: TextAlign.center,
        style: TextStyle(color: AppTheme.darkNavy, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 8),
      ..._savedStars(controller.stars),
      if (text != null) ...[
        const SizedBox(height: 8),
        Text(
          '"$text"',
          textAlign: TextAlign.center,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppTheme.slateMuted,
            fontStyle: FontStyle.italic,
            fontFamilyFallback: ['NearFixNotoTamil'],
          ),
        ),
      ],
    ];
  }

  List<Widget> _savedStars(int stars) {
    final description = BookingRatingScale.describe(stars);
    return [
      Semantics(
        label: bookingRatingLabel(
          context,
          BookingRatingStrings.outOfFive(stars),
        ),
        excludeSemantics: true,
        child: Row(
          key: const ValueKey('rate_experience_saved_stars'),
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (
              var value = BookingRatingScale.minStars;
              value <= BookingRatingScale.maxStars;
              value++
            )
              Icon(
                Icons.star_rounded,
                size: 26,
                color: value <= stars
                    ? RateExperienceCard.starGold
                    : RateExperienceCard.starEmpty,
              ),
          ],
        ),
      ),
      if (description != null)
        BookingRatingText(
          description,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: AppTheme.darkNavy,
            fontWeight: FontWeight.w700,
          ),
        ),
    ];
  }

  Widget _skipped(BookingRatingController controller) => _card(
    key: const ValueKey('rate_experience_skipped'),
    padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
    // One row when it fits; longer translations put the button underneath.
    child: OverflowBar(
      alignment: MainAxisAlignment.spaceBetween,
      overflowAlignment: OverflowBarAlignment.end,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.star_outline_rounded,
                color: RateExperienceCard.starGold,
              ),
              SizedBox(width: 10),
              Flexible(
                child: BookingRatingText(
                  BookingRatingStrings.skipped,
                  style: TextStyle(color: AppTheme.darkNavy),
                ),
              ),
            ],
          ),
        ),
        TextButton(
          key: const ValueKey('rate_experience_resume'),
          onPressed: controller.resume,
          style: TextButton.styleFrom(foregroundColor: const Color(0xFFB93800)),
          child: const BookingRatingText(
            BookingRatingStrings.rateNow,
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    ),
  );

  Widget _card({
    required Key key,
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(16),
  }) => Container(
    key: key,
    width: double.infinity,
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppTheme.borderGrey),
      boxShadow: const [
        BoxShadow(
          color: Color(0x070F172A),
          blurRadius: 8,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: child,
  );
}
