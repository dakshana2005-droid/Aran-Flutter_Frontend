import '../../home/repositories/nearfix_provider_api_repository.dart';
import '../../quotations/repositories/nearfix_quotation_api_repository.dart';
import '../models/booking_model.dart';
import '../models/customer_booking_lifecycle.dart';
import '../utils/customer_area_label.dart';
import 'booking_repository.dart';
import 'live_booking_meta.dart';
import 'nearfix_booking_api_repository.dart';

/// Brings live NearFix bookings from the backend into [BookingRepository].
///
/// The customer and provider act on different devices (or sessions), so a
/// step taken by one side (accept, arrival, quotation, completion, payment)
/// only reaches the other side through the backend. Every screen reads the
/// local repository, so this sync writes the server state into the same
/// fields the local workflow uses (status, request status, quotation,
/// lifecycle timestamps, payment). Server timestamps are used so the values
/// stay stable between syncs and the screens' request checks still match.
class LiveBookingSync {
  const LiveBookingSync._();

  /// Customer side: all of the signed-in customer's live bookings.
  static Future<List<BookingModel>> syncCustomer(
    NearFixBookingApiRepository api, {
    NearFixQuotationApiRepository? quotations,
  }) async {
    // Independent reads run together instead of one after another.
    final rowsRead = api.getBookings();
    final jobsRead = _jobsByBooking(api);
    final rows = await rowsRead;
    final jobs = await jobsRead;
    return _syncAll(
      rows,
      (row) => _syncRow(
        api,
        row,
        jobs?[row['bookingId']?.toString()],
        jobsKnown: jobs != null,
        quotations: quotations,
        asCustomer: true,
      ),
    );
  }

  /// Bookings synced at once: fast without flooding the backend.
  static const int _rowConcurrency = 4;

  /// Syncs [rows] a few at a time, keeping their order.
  static Future<List<BookingModel>> _syncAll(
    List<Map<String, dynamic>> rows,
    Future<BookingModel?> Function(Map<String, dynamic> row) sync,
  ) async {
    final result = <BookingModel>[];
    for (var i = 0; i < rows.length; i += _rowConcurrency) {
      final batch = rows.skip(i).take(_rowConcurrency);
      for (final model in await Future.wait(batch.map(sync))) {
        if (model != null) result.add(model);
      }
    }
    return result;
  }

  /// Provider side: the bookings behind the signed-in provider's jobs.
  /// Providers read bookings through the provider booking list; the
  /// customer booking endpoint answers 404 for them.
  static Future<List<BookingModel>> syncProviderJobs(
    NearFixBookingApiRepository api,
    NearFixProviderApiRepository providerApi, {
    NearFixQuotationApiRepository? quotations,
  }) async {
    // Both reads may fail; Future.wait reports the first failure and keeps
    // the other from surfacing as an unhandled error.
    final reads = await Future.wait([
      api.getJobs(),
      providerApi.getBookings(),
    ]);
    final jobs = reads[0];
    final rows = <String, Map<String, dynamic>>{
      for (final row in reads[1])
        if (row['bookingId'] != null) row['bookingId'].toString(): row,
    };
    final jobById = <String, Map<String, dynamic>>{};
    final ordered = <Map<String, dynamic>>[];
    for (final job in jobs) {
      final bookingId = job['bookingId']?.toString();
      if (bookingId == null || bookingId.isEmpty) continue;
      final row = rows[bookingId];
      if (row == null) continue;
      jobById[bookingId] = job;
      ordered.add(row);
    }
    return _syncAll(
      ordered,
      (row) => _syncRow(
        api,
        row,
        jobById[row['bookingId'].toString()],
        quotations: quotations,
        asCustomer: false,
      ),
    );
  }

  /// Re-syncs a single booking after an action. Pass [providerApi] on the
  /// provider side.
  /// Concurrent calls for the same booking (several screens or timers) share
  /// one request instead of each reading the backend again.
  static Future<BookingModel?> syncBooking(
    NearFixBookingApiRepository api,
    String bookingId, {
    NearFixQuotationApiRepository? quotations,
    NearFixProviderApiRepository? providerApi,
  }) {
    final key = '${providerApi == null ? 'c' : 'p'}:$bookingId';
    final running = _inFlight[key];
    if (running != null) return running;
    final future = _syncBookingNow(
      api,
      bookingId,
      quotations: quotations,
      providerApi: providerApi,
    ).whenComplete(() {
      // A block, not `=> _inFlight.remove(key)`: remove() returns this same
      // future, and whenComplete waits for a returned future, so the read
      // would wait on itself and never finish (the screen then stopped
      // updating until it was reopened).
      _inFlight.remove(key);
    });
    _inFlight[key] = future;
    return future;
  }

  static final Map<String, Future<BookingModel?>> _inFlight = {};

  /// What the last sync read for [bookingId]; screens poll faster while it
  /// keeps changing and back off while it stays the same.
  static String? signatureOf(String bookingId) => _signatures[bookingId];

  static final Map<String, String> _signatures = {};

  static Future<BookingModel?> _syncBookingNow(
    NearFixBookingApiRepository api,
    String bookingId, {
    NearFixQuotationApiRepository? quotations,
    NearFixProviderApiRepository? providerApi,
  }) async {
    final asCustomer = providerApi == null;
    final rowRead = asCustomer
        ? api.getBookingById(bookingId)
        : providerApi.getBookingById(bookingId);
    final jobsRead = _jobsByBooking(api);
    final row = await rowRead;
    final jobs = await jobsRead;
    if (row.isEmpty) return null;
    return _syncRow(
      api,
      row,
      jobs?[bookingId],
      jobsKnown: jobs != null,
      quotations: quotations,
      asCustomer: asCustomer,
    );
  }

  /// Null when the job list could not be read (a failed or cancelled request).
  static Future<Map<String, Map<String, dynamic>>?> _jobsByBooking(
    NearFixBookingApiRepository api,
  ) async {
    try {
      final jobs = await api.getJobs();
      return {
        for (final job in jobs)
          if (job['bookingId'] != null) job['bookingId'].toString(): job,
      };
    } catch (_) {
      return null;
    }
  }

  static Future<Map<String, dynamic>?> _optional(
    Future<Map<String, dynamic>> Function() read,
  ) async {
    try {
      final value = await read();
      return value.isEmpty ? null : value;
    } catch (_) {
      // A missing arrival report, quotation or payment is a normal state.
      return null;
    }
  }

  static Future<BookingModel?> _syncRow(
    NearFixBookingApiRepository api,
    Map<String, dynamic> row,
    Map<String, dynamic>? job, {
    NearFixQuotationApiRepository? quotations,
    required bool asCustomer,
    bool jobsKnown = true,
  }) async {
    final id = row['bookingId']?.toString() ?? '';
    if (id.isEmpty) return null;
    // Anything the backend returns is live, even if a screen created a local
    // placeholder for it earlier (those are marked simulated); the server wins.
    final existing = BookingRepository.getBookingById(id);
    // An accepted booking's progress lives on its job. If the job list could
    // not be read this time, keep the last known state instead of mapping it
    // as "not started", which made the summary flip between states.
    if (!jobsKnown &&
        row['status']?.toString() == 'Accepted' &&
        existing != null &&
        !existing.isSimulated) {
      return existing;
    }

    final jobId = job?['jobId']?.toString();
    final jobStatus = job?['status']?.toString();
    final accepted = row['status']?.toString() == 'Accepted';
    // Both the customer and the assigned provider read the arrival state.
    Future<Map<String, dynamic>?> none() async => null;
    // These reads are independent, so they run together.
    final arrivalRead = accepted && jobId != null && jobStatus == 'Pending'
        ? _optional(() => api.getArrival(jobId))
        : none();
    final quoteRead = accepted && quotations != null
        ? _optional(() => quotations.getQuotation(bookingId: id))
        : none();
    final paymentRead =
        asCustomer && jobId != null && jobStatus == 'Completed'
        ? _optional(() => api.getPayment(jobId))
        : none();
    // Latest Admin-reviewed cancellation request, if any.
    final cancellationRead = asCustomer && accepted
        ? _optional(() async {
            final rows = await api.getCancellationRequests(id);
            return rows.isEmpty ? const <String, dynamic>{} : rows.first;
          })
        : none();
    final arrival = await arrivalRead;
    final quote = await quoteRead;
    final payment = await paymentRead;
    final cancellation = await cancellationRead;
    _signatures[id] = [
      row['status'],
      row['updatedAtUtc'],
      job?['status'],
      job?['updatedAtUtc'],
      job?['activeStartRequestId'],
      arrival?['status'],
      arrival?['updatedAtUtc'],
      quote?['status'],
      quote?['updatedAtUtc'],
      payment?['status'],
      cancellation?['status'],
    ].join('|');

    LiveBookingMeta.record(
      id,
      row,
      quotationStatus: quote?['status']?.toString(),
      startRequestId: jobStatus == 'Pending'
          ? (job?['activeStartRequestId'])?.toString()
          : null,
    );
    final model = apply(
      existing,
      row,
      job,
      arrival: arrival,
      quote: quote,
      payment: payment,
      cancellation: cancellation,
      asCustomer: asCustomer,
    );
    BookingRepository.updateBooking(model);
    return model;
  }

  static DateTime? _time(Object? value) =>
      // Server times are UTC; screens show the device's local time.
      value == null ? null : DateTime.tryParse(value.toString())?.toLocal();

  static String? _iso(Object? value) => _time(value)?.toIso8601String();

  /// Pure mapping from backend records to the local booking model.
  static BookingModel apply(
    BookingModel? existing,
    Map<String, dynamic> row,
    Map<String, dynamic>? job, {
    Map<String, dynamic>? arrival,
    Map<String, dynamic>? quote,
    Map<String, dynamic>? payment,
    Map<String, dynamic>? cancellation,
    required bool asCustomer,
  }) {
    final id = row['bookingId'].toString();
    final preferred = _time(row['preferredAtUtc'])?.toLocal() ?? DateTime.now();
    final labour = (row['agreedLabourChargeLkr'] as num?) ?? 0;
    final transport = (row['agreedTransportChargeLkr'] as num?) ?? 0;
    final description = row['workDescription']?.toString().trim();
    final serviceName = row['serviceName']?.toString().trim().isNotEmpty == true
        ? row['serviceName'].toString().trim()
        : (description?.isNotEmpty == true ? description! : 'NearFix service');
    final base =
        existing ??
        BookingModel(
          id: id,
          providerId: row['providerId']?.toString() ?? '',
          providerName: row['providerName']?.toString() ?? 'Assigned provider',
          providerAvatar: 'assets/images/nearfix/provider_avatar.png',
          serviceNames: [serviceName],
          category: 'NearFix',
          location: CustomerAreaLabel.describe(
            (row['customerLatitude'] as num?)?.toDouble(),
            (row['customerLongitude'] as num?)?.toDouble(),
          ),
          locationLabel: asCustomer ? 'Customer location' : 'Service location',
          scheduledDate: preferred,
          timeSlot:
              '${preferred.hour.toString().padLeft(2, '0')}:${preferred.minute.toString().padLeft(2, '0')}',
          status: BookingStatus.pendingConfirmation,
          createdAt: _time(row['createdAtUtc'])?.toLocal() ?? preferred,
          estimatedTotal: labour + transport,
          isQuoteApproved: false,
          isWorkFinished: false,
          isSimulated: false,
          paymentStatus: 'Unpaid',
          otherServiceDescription: description,
          latitude: (row['customerLatitude'] as num?)?.toDouble(),
          longitude: (row['customerLongitude'] as num?)?.toDouble(),
          customerId: asCustomer ? null : row['customerUserId']?.toString(),
          customerName: row['customerName']?.toString(),
          serviceCharge: labour,
          transportFee: transport,
          customerLifecycle: const CustomerBookingLifecycle(),
        );
    var lifecycle = base.customerLifecycle ?? const CustomerBookingLifecycle();
    final changes = <String, Object?>{};

    var status = base.status;
    var requestStatus = base.requestStatus;
    var isWorkFinished = base.isWorkFinished;
    var arrivalStatus = base.arrivalConfirmationStatus;
    var completionStatus = base.completionConfirmationStatus;
    DateTime? arrivalRequestedAt = base.arrivalRequestedAt;
    DateTime? jobStart = base.jobStartTimestamp;
    DateTime? completionRequestedAt = base.completionRequestedAt;
    DateTime? completionAt = base.completionDateTime;
    String? progress = base.serviceProgress;

    final bookingStatus = row['status']?.toString() ?? 'Pending';
    final acceptedAt = _time(row['acceptedAtUtc']);
    switch (bookingStatus) {
      case 'Pending':
        status = BookingStatus.pendingConfirmation;
        requestStatus = BookingRequestStatus.pendingAcceptance;
      case 'Rejected':
        status = BookingStatus.cancelled;
        requestStatus = BookingRequestStatus.declined;
      case 'Expired':
        status = BookingStatus.cancelled;
        requestStatus = BookingRequestStatus.expired;
      case 'Cancelled':
      case 'Terminated':
        status = BookingStatus.cancelled;
        requestStatus = acceptedAt != null
            ? BookingRequestStatus.accepted
            : BookingRequestStatus.cancelled;
      case 'Accepted':
        requestStatus = BookingRequestStatus.accepted;
        final startedAt = _time(job?['startedAtUtc']);
        final workDoneAt = _time(job?['workCompletedAtUtc']);
        final confirmedAt =
            _time(job?['confirmedAtUtc']) ?? _time(job?['adminVerifiedAtUtc']);
        void markStarted() {
          final at = startedAt ?? _time(job?['updatedAtUtc']) ?? DateTime.now();
          if (lifecycle.startRequestedAt == null) {
            changes['startRequestedAt'] = at.toIso8601String();
          }
          if (lifecycle.arrivalConfirmedAt == null) {
            changes['arrivalConfirmedAt'] = at.toIso8601String();
          }
          arrivalStatus = ArrivalConfirmationStatus.confirmed;
          jobStart = startedAt ?? jobStart ?? at;
        }

        switch (job?['status']?.toString() ?? 'Pending') {
          case 'InProgress':
            status = BookingStatus.inProgress;
            isWorkFinished = false;
            markStarted();
            progress = 'Work in Progress';
          case 'AwaitingConfirmation':
            status = BookingStatus.inProgress;
            isWorkFinished = true;
            markStarted();
            completionRequestedAt = workDoneAt ?? completionRequestedAt;
            changes['completionRequestedAt'] = _iso(
              job?['workCompletedAtUtc'],
            );
            completionStatus = CompletionConfirmationStatus.awaitingCustomer;
            progress = 'Awaiting Completion Confirmation';
          case 'Disputed':
            status = BookingStatus.inProgress;
            isWorkFinished = false;
            markStarted();
            if (lifecycle.completionRejectedAt == null) {
              changes['completionRejectedAt'] = _iso(job?['updatedAtUtc']);
            }
            completionStatus = CompletionConfirmationStatus.rejected;
            progress = 'Completion Under Review';
          case 'Completed':
            status = BookingStatus.completed;
            isWorkFinished = true;
            markStarted();
            completionRequestedAt = workDoneAt ?? completionRequestedAt;
            changes['completionRequestedAt'] =
                _iso(job?['workCompletedAtUtc']) ?? _iso(job?['confirmedAtUtc']);
            changes['completionConfirmedAt'] =
                confirmedAt?.toIso8601String() ??
                lifecycle.completionConfirmedAt?.toIso8601String();
            completionStatus = CompletionConfirmationStatus.confirmed;
            completionAt = confirmedAt ?? completionAt;
            progress = 'Completed';
          case 'Cancelled':
          case 'Terminated':
            status = BookingStatus.cancelled;
          default:
            // Accepted job that has not started yet.
            status = BookingStatus.confirmed;
            isWorkFinished = false;
            final reportStatus = arrival?['status']?.toString();
            final reportedAt = arrival?['reportedAtUtc'];
            if (reportStatus != null) {
              changes['startRequestedAt'] = _iso(reportedAt);
              arrivalRequestedAt = _time(reportedAt);
            }
            if (reportStatus == 'Pending') {
              arrivalStatus = ArrivalConfirmationStatus.awaitingCustomer;
              progress = 'Awaiting Start Confirmation';
            } else if (reportStatus == 'Confirmed') {
              changes['arrivalConfirmedAt'] = _iso(arrival?['decidedAtUtc']);
              arrivalStatus = ArrivalConfirmationStatus.confirmed;
              progress = quote?['status']?.toString() != 'Approved'
                  ? 'Awaiting Quotation Approval'
                  : (job?['activeStartRequestId']) != null
                  ? 'Awaiting Work Start Authorization'
                  : 'Awaiting Start Work Request';
            } else if (reportStatus == 'Disputed') {
              changes['startRejectedAt'] = _iso(arrival?['decidedAtUtc']);
              arrivalStatus = ArrivalConfirmationStatus.rejected;
              progress = 'Awaiting Provider Arrival Confirmation';
            } else {
              progress ??= 'Awaiting Provider Arrival';
            }
        }
    }

    // Quotation: work may only start on a customer-approved quote, so a job
    // that has not started needs one. A job the backend already started
    // without a quote (older bookings) keeps the price agreed at booking.
    final jobStarted = job != null &&
        (job['status']?.toString() ?? 'Pending') != 'Pending';
    var isQuoteApproved = base.isQuoteApproved;
    num? approvedQuoteAmount = base.approvedQuoteAmount;
    final quoteStatus = quote?['status']?.toString();
    if (quoteStatus == 'Approved') {
      isQuoteApproved = true;
      approvedQuoteAmount = quote?['customerTotalLkr'] as num?;
      changes['quotationApprovedAt'] = _iso(quote?['decidedAtUtc']);
    } else if (quoteStatus == 'AwaitingApproval' || quoteStatus == 'Rejected') {
      isQuoteApproved = false;
    } else if (bookingStatus == 'Accepted' && jobStarted) {
      isQuoteApproved = true;
      approvedQuoteAmount ??= labour + transport;
    } else if (bookingStatus == 'Accepted') {
      isQuoteApproved = false;
    }

    // After completion the backend payment holds the final amount (approved
    // quotation, or the labour the provider confirmed + transport). Use it so
    // the customer's bill total matches its own breakdown and the provider.
    num? serviceCharge = base.serviceCharge;
    num? transportFee = base.transportFee;
    final paymentTotal = payment?['totalLkr'] as num?;
    if (paymentTotal != null && paymentTotal > 0) {
      isQuoteApproved = true;
      approvedQuoteAmount = paymentTotal;
      transportFee = (payment?['transportLkr'] as num?) ?? transportFee;
      serviceCharge = (payment?['labourLkr'] as num?) ??
          paymentTotal - (transportFee ?? 0);
    }

    var paymentStatus = base.paymentStatus;
    var paymentMethod = base.selectedPaymentMethod;
    final payStatus = payment?['status']?.toString();
    if (payStatus != null) {
      paymentMethod = payment?['method']?.toString() == 'Card'
          ? 'Online Payment'
          : 'Cash Payment';
      paymentStatus = switch (payStatus) {
        'Paid' => 'Paid',
        'Failed' => 'Failed',
        'Pending' || 'AwaitingCashConfirmation' => 'Payment Pending',
        _ => 'Unpaid',
      };
    }

    final cancellationStatus = cancellation?['status']?.toString();
    if (cancellationStatus != null) {
      changes['cancellationRequestedAt'] = _iso(cancellation?['createdAtUtc']);
      changes['cancellationReason'] = cancellation?['reason']?.toString();
      changes['cancellationState'] = switch (cancellationStatus) {
        'Approved' => CustomerCancellationState.approved.name,
        'Rejected' => CustomerCancellationState.rejected.name,
        _ => CustomerCancellationState.requested.name,
      };
      changes['cancellationDecidedAt'] = _iso(cancellation?['decidedAtUtc']);
      changes['cancellationDecisionReason'] = cancellation?['adminNote']
          ?.toString();
    }

    changes.removeWhere((key, value) => value == null);
    if (changes.isNotEmpty) lifecycle = lifecycle.withChanges(changes);

    // Who cancelled and why, so each side sees e.g. that the provider
    // cancelled (the backend stores the reason given with the cancellation).
    final isCancelled = bookingStatus == 'Cancelled';
    final cancelledById = row['cancelledByUserId']?.toString();
    final customerUserId = row['customerUserId']?.toString();
    final cancelledBy = !isCancelled || cancelledById == null
        ? null
        : cancelledById == customerUserId
        ? 'Customer'
        : 'Provider';
    final cancelReason = row['reason']?.toString().trim();

    final customerLat = (row['customerLatitude'] as num?)?.toDouble();
    final customerLng = (row['customerLongitude'] as num?)?.toDouble();
    // The backend shares the other participant's number only before work starts.
    final contactPhone = row['contactPhone']?.toString().trim();
    final hasContact = contactPhone != null && contactPhone.isNotEmpty;
    return base.copyWith(
      customerPhone: !asCustomer && hasContact ? contactPhone : null,
      providerPhone: asCustomer && hasContact ? contactPhone : null,
      location: customerLat != null && customerLng != null
          ? CustomerAreaLabel.describe(customerLat, customerLng)
          : base.location,
      providerName: row['providerName']?.toString() ?? base.providerName,
      customerName: row['customerName']?.toString() ?? base.customerName,
      serviceNames: [serviceName],
      status: status,
      requestStatus: requestStatus,
      acceptanceTimestamp: acceptedAt?.toLocal() ?? base.acceptanceTimestamp,
      providerResponseTimestamp:
          (acceptedAt ?? _time(row['rejectedAtUtc']))?.toLocal() ??
          base.providerResponseTimestamp,
      isWorkFinished: isWorkFinished,
      isQuoteApproved: isQuoteApproved,
      approvedQuoteAmount: approvedQuoteAmount,
      serviceCharge: serviceCharge,
      transportFee: transportFee,
      arrivalConfirmationStatus: arrivalStatus,
      arrivalRequestedAt: arrivalRequestedAt,
      jobStartTimestamp: jobStart,
      completionConfirmationStatus: completionStatus,
      completionRequestedAt: completionRequestedAt,
      completionDateTime: completionAt,
      serviceProgress: progress,
      paymentStatus: paymentStatus,
      selectedPaymentMethod: paymentMethod,
      isSimulated: false,
      customerLifecycle: lifecycle,
      cancelledBy: cancelledBy,
      cancellationDateTime: isCancelled ? _time(row['cancelledAtUtc']) : null,
      cancellationReason: isCancelled && cancelReason != null &&
              cancelReason.isNotEmpty
          ? cancelReason
          : null,
    );
  }
}
