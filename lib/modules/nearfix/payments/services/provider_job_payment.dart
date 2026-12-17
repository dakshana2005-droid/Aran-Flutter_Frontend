import 'package:flutter/widgets.dart';

import 'package:aran/l10n/nearfix_localizations.dart';
import '../../bookings/models/booking_model.dart';
import '../../bookings/repositories/nearfix_booking_api_repository.dart';
import '../../earnings/services/olympus_commission_calculator.dart';
import '../../home/repositories/nearfix_provider_api_repository.dart';
import '../../quotations/repositories/nearfix_quotation_api_repository.dart';

/// Where a completed job's customer payment stands, as the backend reports it.
enum ProviderPaymentState {
  /// The customer has not chosen how to pay yet.
  awaitingCustomer,

  /// The customer chose Cash on Delivery; the provider has not confirmed it.
  awaitingCash,

  /// An online (card) payment is still processing.
  onlinePending,

  /// The last payment attempt failed; the customer can pay again.
  failed,

  /// Paid: cash confirmed by the provider, or the card payment succeeded.
  paid,
}

/// The customer payment of one completed job, seen by its provider.
///
/// Built only from backend data: the provider's payment rows
/// (`/nearfix/provider/earnings/history`), its commission rows
/// (`/nearfix/provider/commission/history`) and the approved quotation.
class ProviderJobPayment {
  const ProviderJobPayment({
    required this.bookingId,
    required this.jobId,
    required this.customerName,
    required this.serviceName,
    required this.state,
    this.paymentId,
    this.method,
    this.rawStatus,
    this.isSimulated = false,
    this.serviceCharge,
    this.materialsCharge = 0,
    this.inspectionCharge = 0,
    this.transportFee,
    this.total,
    this.commissionDue,
    this.commissionCollected = 0,
    this.commissionOutstanding,
    this.paidAt,
  });

  final String bookingId;
  final String jobId;
  final String customerName;
  final String serviceName;
  final ProviderPaymentState state;
  final String? paymentId;

  /// "Cash" or "Card" as stored by the backend; null before the customer chose.
  final String? method;
  final String? rawStatus;
  final bool isSimulated;

  /// Labour only (the commission base).
  final double? serviceCharge;
  final double materialsCharge;
  final double inspectionCharge;
  final double? transportFee;
  final double? total;

  /// Platform commission the backend calculated when the payment was recorded.
  final double? commissionDue;

  /// Commission actually collected by the platform (card deductions). Cash in
  /// hand does not collect commission.
  final double commissionCollected;
  final double? commissionOutstanding;
  final DateTime? paidAt;

  bool get isPaid => state == ProviderPaymentState.paid;
  bool get isCash => method?.toLowerCase() == 'cash';

  /// Total minus the platform commission, once the commission is known.
  double? get netEarnings {
    final amount = total;
    final commission = commissionDue;
    if (amount == null || commission == null) return null;
    return amount - commission;
  }

  /// A short signature so polling can tell when something changed.
  String get signature =>
      '$state|$method|$rawStatus|$total|$commissionDue|$commissionCollected';

  static double? _num(Object? value) => value is num
      ? value.toDouble()
      : double.tryParse(value?.toString() ?? '');

  /// The payment row that describes the job now: a paid one, else one still
  /// open, else the latest (failed) attempt. Rows arrive newest first.
  static Map<String, dynamic>? pickRow(List<Map<String, dynamic>> rows) {
    String status(Map<String, dynamic> row) =>
        row['status']?.toString().toLowerCase() ?? '';
    for (final wanted in const ['paid', 'awaitingcashconfirmation', 'pending']) {
      for (final row in rows) {
        if (status(row) == wanted) return row;
      }
    }
    return rows.isEmpty ? null : rows.first;
  }

  /// Builds the payment from backend rows. [paymentRows] and [commissionRows]
  /// may hold other jobs too; only [jobId]'s rows are used.
  factory ProviderJobPayment.fromBackend({
    required String bookingId,
    required String jobId,
    required String customerName,
    required String serviceName,
    required List<Map<String, dynamic>> paymentRows,
    List<Map<String, dynamic>> commissionRows = const [],
    Map<String, dynamic>? quotation,
  }) {
    final row = pickRow(
      paymentRows.where((r) => r['jobId']?.toString() == jobId).toList(),
    );
    final status = row?['status']?.toString();
    final method = row?['method']?.toString();
    final state = switch (status?.toLowerCase()) {
      null => ProviderPaymentState.awaitingCustomer,
      'paid' => ProviderPaymentState.paid,
      'awaitingcashconfirmation' => ProviderPaymentState.awaitingCash,
      'failed' => ProviderPaymentState.failed,
      _ => ProviderPaymentState.onlinePending,
    };

    // The approved quotation holds the labour / materials split; the payment
    // row carries labour and materials together as the service amount.
    final approved =
        quotation != null && quotation['status']?.toString() == 'Approved';
    final quotedLabour = approved ? _num(quotation['labourTotalLkr']) : null;
    final quotedMaterials =
        approved ? _num(quotation['materialsTotalLkr']) ?? 0 : 0.0;
    final quotedInspection =
        approved ? _num(quotation['inspectionTotalLkr']) ?? 0 : 0.0;

    final total = _num(row?['totalLkr']) ??
        (approved ? _num(quotation['customerTotalLkr']) : null);
    final transport = _num(row?['transportLkr']) ??
        (approved ? _num(quotation['travelTotalLkr']) : null);
    final serviceAmount = _num(row?['labourLkr']);
    final labour = quotedLabour ?? serviceAmount;

    final paymentId = row?['paymentId']?.toString();
    final simulated = row?['isSimulated'] == true;
    final commissionRow = commissionRows
        .where(
          (c) =>
              (paymentId != null && c['paymentId']?.toString() == paymentId) ||
              c['jobId']?.toString() == jobId,
        )
        .firstOrNull;
    final isPaid = state == ProviderPaymentState.paid;
    final commission = isPaid ? _num(row?['commissionLkr']) : null;
    // Simulated payments keep their commission in the simulated columns.
    final collectedKey = simulated ? 'simulatedDeductedLkr' : 'deductedLkr';
    final outstandingKey = simulated
        ? 'simulatedRemainingOutstandingLkr'
        : 'outstandingLkr';

    return ProviderJobPayment(
      bookingId: bookingId,
      jobId: jobId,
      customerName: customerName,
      serviceName: serviceName,
      state: state,
      paymentId: paymentId,
      method: method,
      rawStatus: status,
      isSimulated: simulated,
      serviceCharge: labour,
      materialsCharge: quotedLabour != null ? quotedMaterials : 0,
      inspectionCharge: quotedLabour != null ? quotedInspection : 0,
      transportFee: transport,
      total: total,
      commissionDue: commission,
      commissionCollected: _num(commissionRow?[collectedKey]) ?? 0,
      commissionOutstanding: isPaid
          ? _num(commissionRow?[outstandingKey]) ?? commission
          : null,
      paidAt: isPaid
          ? DateTime.tryParse(row?['paidAtUtc']?.toString() ?? '')?.toLocal()
          : null,
    );
  }

  /// Reads the payment of [booking] from the backend.
  static Future<ProviderJobPayment> load({
    required BookingModel booking,
    required NearFixBookingApiRepository jobs,
    required NearFixProviderApiRepository provider,
    NearFixQuotationApiRepository? quotations,
    String? knownJobId,
  }) async {
    var jobId = knownJobId;
    if (jobId == null || jobId.isEmpty) {
      final rows = await jobs.getJobs();
      jobId = rows
          .where((row) => row['bookingId']?.toString() == booking.id)
          .map((row) => row['jobId']?.toString())
          .firstOrNull;
    }
    if (jobId == null || jobId.isEmpty) {
      throw StateError('Live job record not found for this booking.');
    }
    final paymentRows = await provider.getEarningsHistory();
    final paid = paymentRows.any(
      (row) =>
          row['jobId']?.toString() == jobId &&
          row['status']?.toString().toLowerCase() == 'paid',
    );
    // Commission rows exist only for paid payments.
    final commissionRows = paid
        ? await provider.getCommissionHistory()
        : const <Map<String, dynamic>>[];
    Map<String, dynamic>? quotation;
    if (quotations != null) {
      try {
        quotation = await quotations.getQuotation(bookingId: booking.id);
      } catch (_) {
        quotation = null; // Fixed-price job: no quotation.
      }
    }
    return ProviderJobPayment.fromBackend(
      bookingId: booking.id,
      jobId: jobId,
      customerName: booking.customerName?.trim().isNotEmpty == true
          ? booking.customerName!.trim()
          : 'Customer',
      serviceName: booking.serviceNames.isNotEmpty
          ? booking.serviceNames.first
          : booking.category,
      paymentRows: paymentRows,
      commissionRows: commissionRows,
      quotation: quotation,
    );
  }
}

/// "LKR 3,000.00"
String formatPaymentLkr(double amount) =>
    OlympusCommissionCalculator.formatCurrency(amount);

/// English, Tamil and Sinhala labels of the provider payment screens.
String providerPaymentText(BuildContext context, String english) {
  final l10n = NearFixLocalizations.of(context);
  final entry = _providerPaymentStrings[english];
  if (entry == null) return english;
  if (l10n.isTamil) return entry.$1;
  if (l10n.isSinhala) return entry.$2;
  return english;
}

/// "Confirm that you have received LKR 3,000.00 in cash from Stefani. ..."
String cashConfirmationMessage(
  BuildContext context,
  String amount,
  String customer,
) {
  final l10n = NearFixLocalizations.of(context);
  if (l10n.isTamil) {
    return '$customer அவர்களிடமிருந்து $amount பணமாகப் பெற்றதை உறுதிப்படுத்தவும். '
        'இது கட்டணத்தைச் செலுத்தப்பட்டதாகக் குறிக்கும்; மாற்ற முடியாது.';
  }
  if (l10n.isSinhala) {
    return '$customer වෙතින් $amount මුදලින් ලැබුණු බව තහවුරු කරන්න. '
        'මෙය බිල්පත ගෙවූ ලෙස සලකුණු කරයි; ආපසු හැරවිය නොහැක.';
  }
  return 'Confirm that you have received $amount in cash from $customer. '
      'This marks the bill as Paid and cannot be undone.';
}

const Map<String, (String, String)> _providerPaymentStrings = {
  'Unable to confirm the cash payment. Please try again.': (
    'பணம் செலுத்தலை உறுதிப்படுத்த முடியவில்லை. மீண்டும் முயற்சிக்கவும்.',
    'මුදල් ගෙවීම තහවුරු කළ නොහැකි විය. නැවත උත්සාහ කරන්න.',
  ),
  'The customer has not chosen cash payment yet.': (
    'வாடிக்கையாளர் இன்னும் பணமாகச் செலுத்துவதைத் தேர்ந்தெடுக்கவில்லை.',
    'පාරිභෝගිකයා තවම මුදලින් ගෙවීම තෝරා නැත.',
  ),
  'This cash payment cannot be confirmed right now.': (
    'இந்தப் பணம் செலுத்தலை இப்போது உறுதிப்படுத்த முடியாது.',
    'මෙම මුදල් ගෙවීම දැන් තහවුරු කළ නොහැක.',
  ),
  'Payment Details': ('கட்டண விவரங்கள்', 'ගෙවීම් විස්තර'),
  'Payment Receipt': ('கட்டண ரசீது', 'ගෙවීම් රිසිට්පත'),
  'View Payment Details': ('கட்டண விவரங்களைப் பார்க்க', 'ගෙවීම් විස්තර බලන්න'),
  'View Receipt': ('ரசீதைப் பார்க்க', 'රිසිට්පත බලන්න'),
  'Customer': ('வாடிக்கையாளர்', 'පාරිභෝගිකයා'),
  'Customer name': ('வாடிக்கையாளர் பெயர்', 'පාරිභෝගික නම'),
  'Booking ID': ('முன்பதிவு ID', 'වෙන්කිරීම් ID'),
  'Service': ('சேவை', 'සේවාව'),
  'Payment method': ('கட்டண முறை', 'ගෙවීම් ක්‍රමය'),
  'Payment status': ('கட்டண நிலை', 'ගෙවීම් තත්ත්වය'),
  'Service charge': ('சேவைக் கட்டணம்', 'සේවා ගාස්තුව'),
  'Materials & parts': ('பொருட்கள் & உதிரிபாகங்கள்', 'ද්‍රව්‍ය සහ අමතර කොටස්'),
  'Inspection fee': ('ஆய்வுக் கட்டணம்', 'පරීක්ෂණ ගාස්තුව'),
  'Transport fee': ('போக்குவரத்துக் கட்டணம்', 'ප්‍රවාහන ගාස්තුව'),
  'Total customer charge': ('மொத்த வாடிக்கையாளர் கட்டணம்', 'මුළු පාරිභෝගික ගාස්තුව'),
  'Total amount received': ('பெறப்பட்ட மொத்தத் தொகை', 'ලැබුණු මුළු මුදල'),
  'Platform commission due': ('செலுத்த வேண்டிய தள கமிஷன்', 'ගෙවිය යුතු වේදිකා කොමිස්'),
  'Commission collected': ('வசூலிக்கப்பட்ட கமிஷன்', 'එකතු කළ කොමිස්'),
  'Commission outstanding': ('நிலுவையிலுள்ள கமிஷன்', 'හිඟ කොමිස්'),
  'Your net earnings': ('உங்கள் நிகர வருமானம்', 'ඔබේ ශුද්ධ ඉපැයීම්'),
  'Payment date & time': ('கட்டணத் தேதி & நேரம்', 'ගෙවූ දිනය සහ වේලාව'),
  'Cash on Delivery': ('பணமாகச் செலுத்துதல்', 'භාණ්ඩ ලැබුණු විට මුදල්'),
  'Online payment (card)': ('ஆன்லைன் கட்டணம் (அட்டை)', 'මාර්ගගත ගෙවීම (කාඩ්පත)'),
  'Not selected yet': ('இன்னும் தேர்ந்தெடுக்கவில்லை', 'තවම තෝරා නැත'),
  'Awaiting Customer Payment': ('வாடிக்கையாளர் கட்டணத்திற்காகக் காத்திருக்கிறது', 'පාරිභෝගික ගෙවීම සඳහා රැඳී සිටී'),
  'Awaiting Cash Confirmation': ('பணம் உறுதிப்படுத்தலுக்காகக் காத்திருக்கிறது', 'මුදල් තහවුරු කිරීම සඳහා රැඳී සිටී'),
  'Payment Processing': ('கட்டணம் செயலாக்கத்தில்', 'ගෙවීම සැකසෙමින්'),
  'Payment Failed': ('கட்டணம் தோல்வியடைந்தது', 'ගෙවීම අසාර්ථකයි'),
  'Paid': ('செலுத்தப்பட்டது', 'ගෙවා ඇත'),
  'Simulated payment — no real money moved.': ('உருவகப்படுத்தப்பட்ட கட்டணம் — உண்மையான பணம் மாற்றப்படவில்லை.', 'අනුකරණය කළ ගෙවීමකි — සැබෑ මුදල් හුවමාරු නොවීය.'),
  'Cash Received': ('பணம் பெறப்பட்டது', 'මුදල් ලැබුණි'),
  'Confirming…': ('உறுதிப்படுத்துகிறது…', 'තහවුරු කරමින්…'),
  'Confirm cash received?': ('பணம் பெறப்பட்டதை உறுதிப்படுத்தவா?', 'මුදල් ලැබුණු බව තහවුරු කරන්නද?'),
  'Cancel': ('ரத்துசெய்', 'අවලංගු කරන්න'),
  'Yes, received': ('ஆம், பெறப்பட்டது', 'ඔව්, ලැබුණි'),
  'Payment Received Successfully': ('கட்டணம் வெற்றிகரமாகப் பெறப்பட்டது', 'ගෙවීම සාර්ථකව ලැබුණි'),
  'View Earnings': ('வருமானத்தைப் பார்க்க', 'ඉපැයීම් බලන්න'),
  'Back to Home': ('முகப்புக்குத் திரும்பு', 'මුල් පිටුවට'),
  'Try Again': ('மீண்டும் முயற்சிக்கவும்', 'නැවත උත්සාහ කරන්න'),
  'Amounts': ('தொகைகள்', 'මුදල්'),
  'Commission & earnings': ('கமிஷன் & வருமானம்', 'කොමිස් සහ ඉපැයීම්'),
  'Commission applies to labour only (10% / 15% / 20%). Materials, parts and transport are excluded.': (
    'கமிஷன் உழைப்புக் கட்டணத்திற்கு மட்டுமே (10% / 15% / 20%). பொருட்கள், உதிரிபாகங்கள், போக்குவரத்து சேர்க்கப்படவில்லை.',
    'කොමිස් ශ්‍රම ගාස්තුවට පමණි (10% / 15% / 20%). ද්‍රව්‍ය, අමතර කොටස් සහ ප්‍රවාහනය ඇතුළත් නොවේ.',
  ),
  'The customer has not chosen how to pay yet. This page updates automatically.': (
    'வாடிக்கையாளர் இன்னும் கட்டண முறையைத் தேர்ந்தெடுக்கவில்லை. இந்தப் பக்கம் தானாகப் புதுப்பிக்கப்படும்.',
    'පාරිභෝගිකයා තවම ගෙවීම් ක්‍රමය තෝරා නැත. මෙම පිටුව ස්වයංක්‍රීයව යාවත්කාලීන වේ.',
  ),
  'Collect the cash from the customer, then tap Cash Received.': (
    'வாடிக்கையாளரிடமிருந்து பணத்தைப் பெற்ற பின் "பணம் பெறப்பட்டது" என்பதைத் தட்டவும்.',
    'පාරිභෝගිකයාගෙන් මුදල් ලබාගෙන "මුදල් ලැබුණි" තට්ටු කරන්න.',
  ),
  'The customer is paying online. This page updates automatically.': (
    'வாடிக்கையாளர் ஆன்லைனில் செலுத்துகிறார். இந்தப் பக்கம் தானாகப் புதுப்பிக்கப்படும்.',
    'පාරිභෝගිකයා මාර්ගගතව ගෙවමින් සිටී. මෙම පිටුව ස්වයංක්‍රීයව යාවත්කාලීන වේ.',
  ),
  'The last payment attempt failed. The customer can pay again.': (
    'கடைசி கட்டண முயற்சி தோல்வியடைந்தது. வாடிக்கையாளர் மீண்டும் செலுத்தலாம்.',
    'අවසන් ගෙවීම් උත්සාහය අසාර්ථක විය. පාරිභෝගිකයාට නැවත ගෙවිය හැක.',
  ),
  'Payment details could not be loaded.': (
    'கட்டண விவரங்களை ஏற்ற முடியவில்லை.',
    'ගෙවීම් විස්තර පූරණය කළ නොහැකි විය.',
  ),
};
