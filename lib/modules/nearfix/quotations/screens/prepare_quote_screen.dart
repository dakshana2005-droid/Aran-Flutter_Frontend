import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../bookings/screens/new_requests_screen.dart';
import '../../home/widgets/nearfix_palette.dart';
import '../../home/widgets/nearfix_tap_spotlight.dart';
import '../../providers/models/transport_fee_model.dart';
import '../../providers/repositories/transport_fee_repository.dart';
import '../models/demo_quote.dart';
import 'quote_details_screen.dart';

/// Screen 05: Prepare Quote — Itemized quote form (Provider Preview)
///
/// Matches the design reference:
/// - Centered "Prepare Quote" heading with circular back button
/// - Orange-to-gold wave accent in the top-right corner
/// - Compact white service card with selected request's icon, service name, and category
/// - Rounded white "Itemized Quote" card with compact editable item rows
/// - Starts with Labour and Materials & Parts; Inspection & Travel are optional
/// - Outlined "+ Add Item" button to add optional items
/// - Delete button on each item row
/// - Pale cream "Total Quote" row with dynamically updating total in LKR
/// - Rejection of negative or invalid amounts
/// - Light-blue customer approval notice
/// - Orange-to-gold gradient "Send Quote" button with double-tap protection
class PrepareQuoteScreen extends StatefulWidget {
  final String requestId;
  final DemoRequest? request;
  final String? providerId;

  const PrepareQuoteScreen({
    super.key,
    required this.requestId,
    this.request,
    this.providerId,
  });

  @override
  State<PrepareQuoteScreen> createState() => _PrepareQuoteScreenState();
}

class _ItemEntry {
  final String id;
  String category;
  String description;
  final TextEditingController amountController;
  final TextEditingController descController;
  final bool requiresManualEntry;
  String? error;

  _ItemEntry({
    required this.id,
    required this.category,
    required this.description,
    required double? initialAmount,
    this.requiresManualEntry = false,
  }) : amountController = TextEditingController(
         text: initialAmount != null ? initialAmount.round().toString() : '',
       ),
       descController = TextEditingController(text: description);

  void dispose() {
    amountController.dispose();
    descController.dispose();
  }
}

class _PrepareQuoteScreenState extends State<PrepareQuoteScreen> {
  late final DemoRequest _request;
  final List<_ItemEntry> _items = [];

  double _total = 0.0;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();

    _request =
        widget.request ??
        DemoRequest.findById(widget.requestId) ??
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

    final savedDraft = DemoQuoteStore.getDraft(_request.effectiveId);

    if (savedDraft != null && savedDraft.items.isNotEmpty) {
      for (final item in savedDraft.items) {
        _items.add(
          _ItemEntry(
            id: item.id,
            category: item.category,
            description: item.description,
            initialAmount: item.amount,
          ),
        );
      }
    } else {
      // Default to 2 compact items: Labour and Materials & Parts
      double defaultLabour = 2500;
      double defaultMaterials = 500;
      String labourDesc = 'Tap repair';
      String materialsDesc = 'Replacement washer';

      if (_request.title == 'AC Service') {
        defaultLabour = 4000;
        defaultMaterials = 1000;
        labourDesc = 'AC servicing';
        materialsDesc = 'Filter & coolant';
      } else if (_request.title == 'Light Installation') {
        defaultLabour = 1500;
        defaultMaterials = 1000;
        labourDesc = 'Ceiling installation';
        materialsDesc = 'Fixtures & wiring';
      } else {
        labourDesc = '${_request.title} labour';
        materialsDesc = 'Parts & consumables';
      }

      _items.add(
        _ItemEntry(
          id: 'labour',
          category: 'Labour',
          description: labourDesc,
          initialAmount: defaultLabour,
        ),
      );
      _items.add(
        _ItemEntry(
          id: 'materials',
          category: 'Materials & Parts',
          description: materialsDesc,
          initialAmount: defaultMaterials,
        ),
      );
    }

    _recalculateTotal();
  }

  @override
  void dispose() {
    for (final item in _items) {
      item.dispose();
    }
    super.dispose();
  }

  void _recalculateTotal() {
    double runningTotal = 0.0;
    bool hasInvalid = false;

    for (final item in _items) {
      final text = item.amountController.text.trim();
      if (text.isEmpty) {
        if (item.requiresManualEntry) {
          item.error = 'Please enter travel fee';
          hasInvalid = true;
        } else {
          item.error = null;
        }
        continue;
      }
      final parsed = double.tryParse(text.replaceAll(',', ''));
      if (parsed == null || !parsed.isFinite) {
        item.error = 'Invalid amount';
        hasInvalid = true;
      } else if (parsed < 0) {
        item.error = 'Cannot be negative';
        hasInvalid = true;
      } else {
        item.error = null;
        runningTotal += parsed;
      }
    }

    if (hasInvalid) {
      _total = -1;
    } else {
      _total = runningTotal;
    }
  }

  String? get _resolvedProviderId {
    if (widget.providerId != null && widget.providerId!.isNotEmpty) {
      return widget.providerId!;
    }
    if (_request.providerId != null && _request.providerId!.isNotEmpty) {
      return _request.providerId!;
    }
    final booking = BookingRepository.getBookingById(_request.effectiveId);
    if (booking != null && booking.providerId.isNotEmpty) {
      return booking.providerId;
    }
    // Match against verified seeded demo requests in NewRequestsScreen
    final matchedSeeded = DemoRequest.findById(_request.effectiveId);
    if (matchedSeeded != null &&
        matchedSeeded.providerId != null &&
        matchedSeeded.providerId!.isNotEmpty) {
      return matchedSeeded.providerId!;
    }
    return null;
  }

  /// Resolves the transport fee amount, descriptive subtitle, and manual entry requirement
  /// based on provider settings and customer distance.
  ({double? amount, String subtitle, bool requiresManualEntry})
  _resolveTravelOption() {
    final providerId = _resolvedProviderId;

    final repo = TransportFeeRepository.instance;

    // Unknown provider identity or unconfigured settings: require explicit manual entry
    if (providerId == null ||
        providerId.isEmpty ||
        providerId == 'default_provider' ||
        !repo.hasConfiguredSettings(providerId)) {
      return (
        amount: null,
        subtitle: 'Transport fee unconfigured • Enter fee manually',
        requiresManualEntry: true,
      );
    }

    final settings = repo.getSettings(providerId);

    switch (settings.feeType) {
      case TransportFeeType.free:
        return (
          amount: 0.0,
          subtitle: 'Free transport included',
          requiresManualEntry: false,
        );
      case TransportFeeType.fixed:
        final fixedFee = settings.calculateFee(0.0);
        return (
          amount: fixedFee,
          subtitle: 'Fixed transport fee',
          requiresManualEntry: false,
        );
      case TransportFeeType.distanceBased:
        final distance = _request.distanceKm;
        final rate = settings.chargePerKm;
        if (distance != null &&
            distance.isFinite &&
            distance >= 0 &&
            rate > 0) {
          final fee = settings.calculateFee(distance);
          final distStr = distance % 1 == 0
              ? distance.toInt().toString()
              : distance.toString();
          return (
            amount: fee,
            subtitle: 'Distance & transport ($distStr km)',
            requiresManualEntry: false,
          );
        } else if (rate <= 0) {
          return (
            amount: null,
            subtitle: 'Transport rate unavailable • Rate not configured',
            requiresManualEntry: false,
          );
        } else {
          // Missing distance
          return (
            amount: null,
            subtitle: 'Distance unavailable • Enter fee manually',
            requiresManualEntry: true,
          );
        }
    }
  }

  bool get _hasError => _total < 0 || _items.any((i) => i.error != null);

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

  void _addItem({
    required String id,
    required String category,
    required String description,
    required double? amount,
    bool requiresManualEntry = false,
  }) {
    setState(() {
      _items.add(
        _ItemEntry(
          id: id,
          category: category,
          description: description,
          initialAmount: amount,
          requiresManualEntry: requiresManualEntry,
        ),
      );
      _recalculateTotal();
    });
  }

  void _removeItem(String id) {
    setState(() {
      final index = _items.indexWhere((i) => i.id == id);
      if (index != -1) {
        _items[index].dispose();
        _items.removeAt(index);
      }
      _recalculateTotal();
    });
  }

  void _showAddItemOptions() {
    var isLiveSession = false;
    try {
      ProviderScope.containerOf(
        context,
        listen: false,
      ).read(nearFixQuotationApiRepositoryProvider);
      isLiveSession = true;
    } catch (_) {
      isLiveSession = false;
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final hasInspection = _items.any((i) => i.id == 'inspection');
        final hasTravel = _items.any((i) => i.id == 'travel');

        return Container(
          decoration: const BoxDecoration(
            color: NearFixPalette.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Add Quote Item',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: NearFixPalette.navy,
                ),
              ),
              const SizedBox(height: 14),
              if (!hasInspection)
                _buildAddItemOption(
                  title: 'Inspection',
                  subtitle: 'Initial site diagnosis',
                  defaultAmount: 500,
                  icon: Icons.search_rounded,
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _addItem(
                      id: 'inspection',
                      category: 'Inspection',
                      description: 'Initial site check',
                      amount: 500,
                    );
                  },
                ),
              if (!hasTravel && !isLiveSession)
                () {
                  final travelOpt = _resolveTravelOption();
                  return _buildAddItemOption(
                    title: 'Travel',
                    subtitle: travelOpt.subtitle,
                    defaultAmount: travelOpt.amount,
                    icon: Icons.directions_car_rounded,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      _addItem(
                        id: 'travel',
                        category: 'Travel',
                        description: 'Transport & travel fee',
                        amount: travelOpt.amount,
                        requiresManualEntry: travelOpt.requiresManualEntry,
                      );
                    },
                  );
                }(),
              _buildAddItemOption(
                title: 'Custom Item',
                subtitle: 'Add additional parts or labor',
                defaultAmount: 1000,
                icon: Icons.add_circle_outline_rounded,
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  final newId =
                      'custom_${DateTime.now().millisecondsSinceEpoch}';
                  _addItem(
                    id: newId,
                    category: 'Custom Item',
                    description: 'Additional service / parts',
                    amount: 1000,
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAddItemOption({
    required String title,
    required String subtitle,
    required double? defaultAmount,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: NearFixPalette.peachCream,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    icon,
                    color: NearFixPalette.vividOrange,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: NearFixPalette.navy,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        defaultAmount != null
                            ? '$subtitle • LKR ${_formatCurrency(defaultAmount)}'
                            : subtitle,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: NearFixPalette.slate,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.add_circle_rounded,
                  color: NearFixPalette.vividOrange,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleSendQuote() async {
    if (_isSubmitting) return;
    _isSubmitting = true;

    setState(() {
      _recalculateTotal();
    });

    if (_hasError) {
      final hasEmptyManualTravel = _items.any(
        (i) => i.requiresManualEntry && i.amountController.text.trim().isEmpty,
      );
      final errorMsg = hasEmptyManualTravel
          ? 'Cannot send quote: Please enter travel fee.'
          : 'Cannot send quote: Please enter valid positive amounts.';

      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: NearFixPalette.deepOrange,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          content: Text(
            errorMsg,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
      _isSubmitting = false;
      return;
    }

    final apiItems = _items.map((item) {
      final amount =
          double.tryParse(
            item.amountController.text.replaceAll(',', '').trim(),
          ) ??
          0.0;
      final category = item.category.toLowerCase();
      final itemType = category.contains('labour') || category.contains('labor')
          ? 'Labour'
          : category.contains('material')
          ? 'Materials'
          : category.contains('inspection')
          ? 'Inspection'
          : category.contains('travel')
          ? 'Travel'
          : 'Materials';
      return <String, dynamic>{
        'itemType': itemType,
        'description': item.description,
        'amountLkr': amount,
      };
    }).toList();

    final existingDraft = DemoQuoteStore.getDraft(_request.effectiveId);
    final usesLiveRepository = (() {
      try {
        ProviderScope.containerOf(
          context,
          listen: false,
        ).read(nearFixQuotationApiRepositoryProvider);
        return true;
      } catch (_) {
        return false;
      }
    })();
    if (!usesLiveRepository &&
        existingDraft != null &&
        (existingDraft.isSent ||
            existingDraft.quoteStatus != DemoQuoteStatus.awaitingApproval)) {
      final errorMessage = existingDraft.quoteStatus == DemoQuoteStatus.approved
          ? 'Cannot modify quote: This quotation has already been approved by the customer.'
          : existingDraft.quoteStatus == DemoQuoteStatus.rejected
          ? 'Cannot modify quote: This quotation was declined by the customer.'
          : 'Cannot modify quote: Quotation has already been submitted and is awaiting approval.';
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: NearFixPalette.deepOrange,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          content: Text(errorMessage),
          duration: const Duration(seconds: 2),
        ),
      );
      _isSubmitting = false;
      return;
    }

    DemoQuoteDraft draft;
    var liveSubmission = false;
    try {
      ProviderContainer? container;
      try {
        container = ProviderScope.containerOf(context, listen: false);
      } catch (_) {
        container = null;
      }
      if (container == null && kReleaseMode) {
        throw StateError('Live quotation session is unavailable.');
      }
      if (container == null) {
        final draftItems = _items
            .map(
              (item) => DemoQuoteItem(
                id: item.id,
                category: item.category,
                description: item.description,
                amount:
                    double.tryParse(
                      item.amountController.text.replaceAll(',', '').trim(),
                    ) ??
                    0.0,
              ),
            )
            .toList();
        draft = DemoQuoteDraft(
          requestId: _request.effectiveId,
          providerId: _resolvedProviderId,
          serviceTitle: _request.title,
          items: draftItems,
          total: _total,
          savedAt: DateTime.now(),
          isSent: true,
          quoteStatus: DemoQuoteStatus.awaitingApproval,
        );
        DemoQuoteStore.restoreCustomerQuote(draft);
        DemoQuoteStore.saveDraft(draft);
      } else {
        liveSubmission = true;
        final repository = container.read(
          nearFixQuotationApiRepositoryProvider,
        );
        final response = await repository.createQuotation(
          bookingId: _request.effectiveId,
          items: apiItems,
        );
        if (response.isEmpty) throw StateError('Quotation response was empty.');
        final responseItems = (response['items'] as List? ?? const [])
            .whereType<Map>()
            .map(
              (item) => DemoQuoteItem(
                id: item['itemId']?.toString() ?? '',
                category: item['itemType']?.toString() ?? 'Materials',
                description: item['description']?.toString() ?? '',
                amount: (item['amountLkr'] as num).toDouble(),
              ),
            )
            .toList();
        draft = DemoQuoteDraft(
          requestId: _request.effectiveId,
          providerId: _resolvedProviderId,
          serviceTitle: _request.title,
          items: responseItems,
          total: (response['customerTotalLkr'] as num).toDouble(),
          savedAt: DateTime.now(),
          isSent: true,
          quoteStatus: DemoQuoteStatus.fromString(
            response['status']?.toString() ?? 'AwaitingApproval',
          ),
        );
        DemoQuoteStore.restoreCustomerQuote(draft);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: NearFixPalette.deepOrange,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          content: const Text(
            'Quotation could not be sent. Please try again.',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
      _isSubmitting = false;
      return;
    }

    if (!mounted) {
      _isSubmitting = false;
      return;
    }
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: NearFixPalette.navy,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        content: Text(
          liveSubmission
              ? 'Quote sent — awaiting customer approval.'
              : 'Demo quote sent — awaiting customer approval.',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        duration: const Duration(seconds: 2),
      ),
    );

    if (mounted) {
      await Navigator.of(context).pushReplacement<void, void>(
        MaterialPageRoute(
          builder: (context) => QuoteDetailsScreen(
            requestId: _request.effectiveId,
            request: _request,
            quote: draft,
          ),
        ),
      );
    }

    _isSubmitting = false;
  }

  Key _getKeyForItem(String id, String category) {
    if (id == 'labour' || category.toLowerCase().contains('labour')) {
      return const Key('prepare_quote_labour_input');
    }
    if (id == 'materials' || category.toLowerCase().contains('material')) {
      return const Key('prepare_quote_materials_input');
    }
    if (id == 'inspection' || category.toLowerCase().contains('inspection')) {
      return const Key('prepare_quote_inspection_input');
    }
    if (id == 'travel' || category.toLowerCase().contains('travel')) {
      return const Key('prepare_quote_travel_input');
    }
    return Key('quote_amount_$id');
  }

  Widget _buildCompactItemRow(_ItemEntry item) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: NearFixPalette.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: item.error != null
              ? Colors.redAccent
              : const Color(0xFFE2E8F0),
          width: 1.2,
        ),
      ),
      child: Row(
        children: [
          // Category and description on left
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.category,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: NearFixPalette.navy,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.description,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: NearFixPalette.slate,
                  ),
                ),
                if (item.error != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.error!,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Colors.redAccent,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Container(width: 1.5, height: 32, color: const Color(0xFFE2E8F0)),
          const SizedBox(width: 8),

          // LKR amount on right
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'LKR ',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: NearFixPalette.navy,
                ),
              ),
              SizedBox(
                width: 70,
                child: TextField(
                  key: _getKeyForItem(item.id, item.category),
                  controller: item.amountController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: NearFixPalette.navy,
                  ),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (_) {
                    setState(() {
                      _recalculateTotal();
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),

          // Small Delete Button
          Semantics(
            label: 'Delete ${item.category}',
            button: true,
            child: NearFixTapSpotlightTarget(
              borderRadius: 8,
              isNavigation: false,
              onTap: () => _removeItem(item.id),
              child: Container(
                key: Key('delete_item_${item.id}'),
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFFFDEEE6),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Center(
                  child: Icon(
                    Icons.delete_outline_rounded,
                    color: Color(0xFFE85A1C),
                    size: 18,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                  child: CustomPaint(painter: _QuoteHeaderWavePainter()),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      // Top Bar: Back button & Centered "Prepare Quote" title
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
                                  'Prepare Quote',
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

                      // Scrollable Form Content
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // 1. Compact Selected Request Service Card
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
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: Image.asset(
                                        _request.service3DAssetPath,
                                        width: 52,
                                        height: 52,
                                        fit: BoxFit.cover,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                Center(
                                                  child: Icon(
                                                    _request.icon ??
                                                        Icons.build_rounded,
                                                    color: NearFixPalette
                                                        .vividOrange,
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
                                            _request.title,
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w800,
                                              color: NearFixPalette.navy,
                                              letterSpacing: -0.3,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            _request.service,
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

                              // 2. Itemized Quote Section Card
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
                                    // Section Header: Icon + "Itemized Quote"
                                    Row(
                                      children: [
                                        Container(
                                          width: 32,
                                          height: 32,
                                          decoration: BoxDecoration(
                                            color: NearFixPalette.peachCream,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: const Center(
                                            child: Icon(
                                              Icons.receipt_long_rounded,
                                              color: NearFixPalette.vividOrange,
                                              size: 20,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        const Text(
                                          'Itemized Quote',
                                          style: TextStyle(
                                            fontSize: 17,
                                            fontWeight: FontWeight.w800,
                                            color: NearFixPalette.navy,
                                            letterSpacing: -0.2,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 16),

                                    // Compact Item Rows
                                    for (final item in _items) ...[
                                      _buildCompactItemRow(item),
                                      const SizedBox(height: 10),
                                    ],

                                    // Outlined "+ Add Item" Button
                                    NearFixTapSpotlightTarget(
                                      borderRadius: 24,
                                      isNavigation: false,
                                      onTap: _showAddItemOptions,
                                      child: Container(
                                        key: const Key(
                                          'prepare_quote_add_item_button',
                                        ),
                                        width: double.infinity,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFF7F2),
                                          borderRadius: BorderRadius.circular(
                                            24,
                                          ),
                                          border: Border.all(
                                            color: NearFixPalette.vividOrange,
                                            width: 1.5,
                                          ),
                                        ),
                                        child: const Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.add_rounded,
                                              color: NearFixPalette.vividOrange,
                                              size: 20,
                                            ),
                                            SizedBox(width: 6),
                                            Text(
                                              'Add Item',
                                              style: TextStyle(
                                                fontSize: 14.5,
                                                fontWeight: FontWeight.w800,
                                                color:
                                                    NearFixPalette.vividOrange,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 16),

                                    // Pale Cream "Total Quote" Card
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 14,
                                      ),
                                      decoration: BoxDecoration(
                                        color: NearFixPalette.peachCream,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: _total >= 0
                                              ? const Color(0xFFFDE8D4)
                                              : Colors.redAccent.withValues(
                                                  alpha: 0.5,
                                                ),
                                          width: 1.2,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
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
                                            _total >= 0
                                                ? 'LKR ${_formatCurrency(_total)}'
                                                : 'Invalid',
                                            style: TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.w900,
                                              color: _total >= 0
                                                  ? NearFixPalette.navy
                                                  : Colors.redAccent,
                                              letterSpacing: -0.2,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (_hasError) ...[
                                      const SizedBox(height: 6),
                                      const Text(
                                        'Please enter valid non-negative amounts for all entries.',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: Colors.redAccent,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),

                              // 3. Customer approval note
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
                                  color: const Color(0xFFF0F6FE),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: const Color(0xFFBAE6FD),
                                    width: 1,
                                  ),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline_rounded,
                                      color: Color(0xFF0284C7),
                                      size: 22,
                                    ),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'The customer must approve this quote before work starts.',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF0369A1),
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // 4. Action Button: Send Quote (Orange-to-gold gradient)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 14,
                                ),
                                child: NearFixTapSpotlightTarget(
                                  borderRadius: 16,
                                  isNavigation: true,
                                  onTap: _handleSendQuote,
                                  child: Container(
                                    key: const Key('prepare_quote_send_button'),
                                    width: double.infinity,
                                    height: 52,
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          NearFixPalette.vividOrange,
                                          NearFixPalette.gold,
                                        ],
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                      boxShadow: [
                                        BoxShadow(
                                          color: NearFixPalette.vividOrange
                                              .withValues(alpha: 0.35),
                                          blurRadius: 12,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                    ),
                                    child: const Center(
                                      child: Text(
                                        'Send Quote',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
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
        colors: [Color(0x33FEBA35), Color(0x18FE5800)],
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
