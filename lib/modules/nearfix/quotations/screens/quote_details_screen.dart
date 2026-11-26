import 'package:flutter/material.dart';
import '../../bookings/screens/new_requests_screen.dart';
import '../../home/widgets/nearfix_palette.dart';
import '../../home/widgets/nearfix_tap_spotlight.dart';
import '../models/demo_quote.dart';

/// Screen 07: Quote Details — Read-only sent quote (Provider Preview)
///
/// Matches the design reference:
/// - Circular back button with Tap Spotlight returning to Job Details
/// - Centered "Quote Details" title
/// - Orange-to-gold corner wave accent
/// - Compact service card with service icon, name, and category
/// - Pale orange "Awaiting Customer Approval" banner with clock icon
/// - Rounded white "Itemized Quote" card showing each submitted item's
///   category, description, and right-aligned LKR amount
/// - Pale cream "Total Quote" row with dynamically computed LKR total
/// - Light-blue note: "The customer must approve this quote before work starts."
/// - Entirely read-only: no edit, delete, Add Item, or Send Quote controls
class QuoteDetailsScreen extends StatelessWidget {
  final String requestId;
  final DemoRequest? request;
  final DemoQuoteDraft? quote;

  const QuoteDetailsScreen({
    super.key,
    required this.requestId,
    this.request,
    this.quote,
  });

  static String _formatCurrency(double amount) {
    final int intVal = amount.round();
    final str = intVal.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(str[i]);
    }
    return buffer.toString();
  }

  IconData _getCategoryIcon(String category) {
    final lower = category.toLowerCase();
    if (lower.contains('labour') || lower.contains('labor')) {
      return Icons.engineering_outlined;
    }
    if (lower.contains('material') || lower.contains('part')) {
      return Icons.settings_outlined;
    }
    if (lower.contains('inspection')) {
      return Icons.search_rounded;
    }
    if (lower.contains('travel')) {
      return Icons.directions_car_rounded;
    }
    return Icons.build_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final effectiveRequest = request ??
        DemoRequest.findById(requestId) ??
        const DemoRequest(
          id: 'req_unknown',
          title: 'Service Request',
          service: 'General Service',
          badge: 'Normal',
          badgeBg: Color(0xFFFFF6E5),
          badgeColor: Color(0xFFD9780A),
          location: 'Colombo, Sri Lanka',
          time: 'Today',
          description: 'Service request.',
        );

    final effectiveQuote = quote ??
        DemoQuoteStore.getDraft(requestId) ??
        DemoQuoteDraft(
          requestId: requestId,
          serviceTitle: effectiveRequest.title,
          items: const [
            DemoQuoteItem(
              id: 'labour',
              category: 'Labour',
              description: 'Service labour',
              amount: 2500,
            ),
            DemoQuoteItem(
              id: 'materials',
              category: 'Materials & Parts',
              description: 'Materials & consumables',
              amount: 500,
            ),
          ],
          total: 3000,
          savedAt: DateTime.now(),
          isSent: true,
        );

    final bool isApproved =
        effectiveQuote.quoteStatus == DemoQuoteStatus.approved;
    final bool isRejected =
        effectiveQuote.quoteStatus == DemoQuoteStatus.rejected;

    final Color bannerBg = isApproved
        ? const Color(0xFFECFDF5)
        : (isRejected ? const Color(0xFFFEF2F2) : const Color(0xFFFFF3E6));
    final Color bannerBorder = isApproved
        ? const Color(0xFFA7F3D0)
        : (isRejected ? const Color(0xFFFECACA) : const Color(0xFFFED7AA));
    final Color bannerTextColor = isApproved
        ? const Color(0xFF047857)
        : (isRejected ? const Color(0xFFB91C1C) : const Color(0xFFC2410C));
    final IconData bannerIcon = isApproved
        ? Icons.check_circle_rounded
        : (isRejected ? Icons.cancel_rounded : Icons.schedule_rounded);
    final String bannerTitle = isApproved
        ? 'Quote Approved'
        : (isRejected ? 'Quotation Declined' : 'Awaiting Customer Approval');

    final Color noteBg = isApproved
        ? const Color(0xFFF0FDF4)
        : (isRejected ? const Color(0xFFFEF2F2) : const Color(0xFFF0F6FE));
    final Color noteBorder = isApproved
        ? const Color(0xFFBBF7D0)
        : (isRejected ? const Color(0xFFFECACA) : const Color(0xFFBAE6FD));
    final Color noteTextColor = isApproved
        ? const Color(0xFF15803D)
        : (isRejected ? const Color(0xFFB91C1C) : const Color(0xFF0369A1));
    final IconData noteIcon = isApproved
        ? Icons.check_circle_outline_rounded
        : Icons.info_outline_rounded;
    final String noteText = isApproved
        ? 'Simulated customer approval. You may now proceed with the service.'
        : (isRejected
            ? 'The customer declined this quote.'
            : 'The customer must approve this quote before work starts.');

    return NearFixTapSpotlight(
      child: Scaffold(
        backgroundColor: NearFixPalette.offWhite,
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Stack(
              children: [
                // Top-right subtle decorative wave accent
                const Positioned(
                  top: 0,
                  right: 0,
                  width: 180,
                  height: 120,
                  child: CustomPaint(
                    painter: _QuoteHeaderWavePainter(),
                  ),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      // Top Bar: Circular Back button & Centered Title
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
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
                            const Expanded(
                              child: Center(
                                child: Text(
                                  'Quote Details',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    color: NearFixPalette.navy,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 40),
                          ],
                        ),
                      ),

                      // Scrollable Body Content
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 1. Compact Service Card
                              Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 8,
                                ),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: NearFixPalette.white,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: NearFixPalette.cardShadow,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 52,
                                      height: 52,
                                      decoration: BoxDecoration(
                                        color: NearFixPalette.peachCream,
                                        borderRadius:
                                            BorderRadius.circular(16),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: Image.asset(
                                        effectiveRequest.service3DAssetPath,
                                        width: 52,
                                        height: 52,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                Center(
                                          child: Icon(
                                            effectiveRequest.icon ??
                                                Icons.build_rounded,
                                            color:
                                                NearFixPalette.vividOrange,
                                            size: 28,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Container(
                                      width: 1.5,
                                      height: 40,
                                      color: const Color(0xFFE2E8F0),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            effectiveRequest.title,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                              color: NearFixPalette.navy,
                                              letterSpacing: -0.3,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            effectiveRequest.service,
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w600,
                                              color: NearFixPalette.slate,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // 2. Status Banner (Awaiting / Approved / Declined)
                              Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 8,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: bannerBg,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: bannerBorder,
                                    width: 1,
                                  ),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        bannerIcon,
                                        color: bannerTextColor,
                                        size: 24,
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        bannerTitle,
                                        style: TextStyle(
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w800,
                                          color: bannerTextColor,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              // 3. Itemized Quote Card (Read-only)
                              Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 8,
                                ),
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: NearFixPalette.white,
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: NearFixPalette.cardShadow,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Itemized Quote',
                                      style: TextStyle(
                                        fontSize: 17.5,
                                        fontWeight: FontWeight.w800,
                                        color: NearFixPalette.navy,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                    const Padding(
                                      padding:
                                          EdgeInsets.symmetric(vertical: 12),
                                      child: Divider(
                                        height: 1,
                                        thickness: 1,
                                        color: Color(0xFFF1F5F9),
                                      ),
                                    ),

                                    // Render submitted items
                                    for (final item in effectiveQuote.items) ...[
                                      Padding(
                                        padding: const EdgeInsets.only(
                                            bottom: 12.0),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            // Category title with icon
                                            Row(
                                              children: [
                                                Container(
                                                  width: 32,
                                                  height: 32,
                                                  decoration: BoxDecoration(
                                                    color: NearFixPalette
                                                        .peachCream,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            8),
                                                  ),
                                                  child: Icon(
                                                    _getCategoryIcon(
                                                        item.category),
                                                    color: NearFixPalette
                                                        .vividOrange,
                                                    size: 18,
                                                  ),
                                                ),
                                                const SizedBox(width: 10),
                                                Text(
                                                  item.category,
                                                  style: const TextStyle(
                                                    fontSize: 15.5,
                                                    fontWeight:
                                                        FontWeight.w800,
                                                    color: NearFixPalette.navy,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),

                                            // Rounded tile: description + right-aligned amount
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 14,
                                                vertical: 12,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFF8FAFC),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                border: Border.all(
                                                  color:
                                                      const Color(0xFFE2E8F0),
                                                ),
                                              ),
                                              child: Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      item.description,
                                                      style: const TextStyle(
                                                        fontSize: 14,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        color: NearFixPalette
                                                            .slate,
                                                      ),
                                                    ),
                                                  ),
                                                  Text(
                                                    'LKR ${_formatCurrency(item.amount)}',
                                                    style: const TextStyle(
                                                      fontSize: 15.5,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color:
                                                          NearFixPalette.navy,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 6),

                                    // Pale Cream "Total Quote" Row
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 14,
                                      ),
                                      decoration: BoxDecoration(
                                        color: NearFixPalette.peachCream,
                                        borderRadius:
                                            BorderRadius.circular(14),
                                        border: Border.all(
                                          color: const Color(0xFFFDE8D4),
                                          width: 1.2,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.calculate_outlined,
                                            color: NearFixPalette.navy,
                                            size: 22,
                                          ),
                                          const SizedBox(width: 8),
                                          const Expanded(
                                            child: Text(
                                              'Total Quote',
                                              style: TextStyle(
                                                fontSize: 16.5,
                                                fontWeight: FontWeight.w800,
                                                color: NearFixPalette.navy,
                                              ),
                                            ),
                                          ),
                                          Container(
                                            width: 1.5,
                                            height: 24,
                                            color: const Color(0xFFCBD5E1),
                                          ),
                                          const SizedBox(width: 14),
                                          Text(
                                            'LKR ${_formatCurrency(effectiveQuote.total)}',
                                            style: const TextStyle(
                                              fontSize: 19,
                                              fontWeight: FontWeight.w900,
                                              color: NearFixPalette.navy,
                                              letterSpacing: -0.2,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // 4. Customer approval note
                              Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 8,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: noteBg,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: noteBorder,
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      noteIcon,
                                      color: noteTextColor,
                                      size: 22,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        noteText,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: noteTextColor,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),
                            ],
                          ),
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
}

class _QuoteHeaderWavePainter extends CustomPainter {
  const _QuoteHeaderWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final wavePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0x33FEBA35),
          Color(0x18FE5800),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(size.width, 0)
      ..lineTo(size.width * 0.3, 0)
      ..cubicTo(
        size.width * 0.5,
        size.height * 0.4,
        size.width * 0.6,
        size.height * 0.8,
        size.width,
        size.height,
      )
      ..close();

    canvas.drawPath(path, wavePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
