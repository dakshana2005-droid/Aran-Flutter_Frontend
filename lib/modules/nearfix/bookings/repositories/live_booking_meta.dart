/// Server-only booking facts that the local [BookingModel] has no field for.
///
/// [LiveBookingSync] records them on every sync so screens can follow the
/// backend rules (type-based cancellation deadline, provider response window,
/// resend after no reply, quotation state) instead of local defaults.
class LiveBookingMeta {
  const LiveBookingMeta({
    this.cancellationDeadline,
    this.responseDeadline,
    this.noResponseNoticeAt,
    this.canResend = false,
    this.quotationStatus,
    this.startRequestId,
  });

  /// End of the free cancellation period (server, by booking type).
  final DateTime? cancellationDeadline;

  /// When a pending request closes if the provider does not reply.
  final DateTime? responseDeadline;

  /// Set once the customer was told the provider has not replied (75 min).
  final DateTime? noResponseNoticeAt;

  /// The customer may resend the request once after the no-reply notice.
  final bool canResend;

  /// Backend quotation status (AwaitingApproval, Approved, Rejected), or null
  /// when the provider has not sent a quotation yet.
  final String? quotationStatus;

  /// Backend Start Work request awaiting the customer's authorization, or
  /// null when none is active.
  final String? startRequestId;

  static final Map<String, LiveBookingMeta> _byId = {};

  static LiveBookingMeta? of(String bookingId) => _byId[bookingId];

  static void record(
    String bookingId,
    Map<String, dynamic> row, {
    String? quotationStatus,
    String? startRequestId,
  }) {
    DateTime? time(Object? value) =>
        value == null ? null : DateTime.tryParse(value.toString())?.toLocal();
    _byId[bookingId] = LiveBookingMeta(
      cancellationDeadline: time(row['cancellationDeadlineAtUtc']),
      responseDeadline: time(row['responseDeadlineAtUtc']),
      noResponseNoticeAt: time(row['noResponseNoticeSentAtUtc']),
      canResend: row['canResend'] == true,
      quotationStatus: quotationStatus,
      startRequestId: startRequestId,
    );
  }

  static void clear() => _byId.clear();

  /// Whether the customer has a quotation to review. A live booking gets its
  /// quotation only after the provider's Start Job, so the review is offered
  /// once the provider has sent one; demo bookings keep their local rule.
  static bool hasQuoteToReview(String bookingId, {required bool isLive}) =>
      !isLive || _byId[bookingId]?.quotationStatus == 'AwaitingApproval';
}
