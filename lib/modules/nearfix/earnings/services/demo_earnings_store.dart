import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../app/routes/app_router.dart';
import '../../../../core/errors/app_exception.dart';
import '../../bookings/models/booking_model.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../bookings/repositories/nearfix_booking_api_repository.dart';
import '../../quotations/repositories/nearfix_quotation_api_repository.dart';
import '../../bookings/utils/booking_schedule_utils.dart';
import '../../home/repositories/nearfix_provider_api_repository.dart';
import '../../home/screens/notifications_screen.dart';
import '../../home/widgets/nearfix_assets.dart';
import '../models/earnings_models.dart';
import 'olympus_commission_calculator.dart';

/// Shared financial data store for NearFix Provider Earning module.
///
/// Keeps all summary cards, history records, detail screens, and Home Dashboard
/// strictly synchronized with zero data discrepancies.
class DemoEarningsStore {
  /// Reactive notifier triggered whenever financial state changes.
  static final ValueNotifier<int> notifier = ValueNotifier<int>(0);

  /// Active filter for the Earnings History list.
  static EarningsDateFilter selectedFilter = EarningsDateFilter.all;

  /// Base initial demo job records.
  static final List<DemoJobEarningsRecord> _initialRecords = [
    DemoJobEarningsRecord(
      id: 'job_ceiling_fan_01',
      jobReference: 'JOB-2026-CF-018',
      serviceName: 'Ceiling Fan Repair',
      serviceCategory: 'Electrical Work',
      serviceAssetPath: NearFixAssets.serviceLightInstallation3D,
      serviceIcon: Icons.electric_bolt_rounded,
      completionDate: DateTime(2026, 11, 18, 14, 30),
      paymentDate: DateTime(2026, 11, 18, 14, 45),
      laborAmount: 4000.0,
      materialsAmount: 0.0,
      paymentStatus: CustomerPaymentStatus.paid,
      paymentMethod: 'Cash',
      commissionCollected: 0.0,
      commissionSettlementStatus: CommissionSettlementStatus.unsettled,
      receiptReference: 'REC-2026-0081',
      customerNameOverride: 'Nimal Perera',
    ),
    DemoJobEarningsRecord(
      id: 'job_water_pipe_02',
      jobReference: 'JOB-2026-WP-015',
      serviceName: 'Water Pipe Replacement',
      serviceCategory: 'Plumbing Service',
      serviceAssetPath: NearFixAssets.serviceTapRepair3D,
      serviceIcon: Icons.plumbing_rounded,
      completionDate: DateTime(2026, 11, 15, 11, 0),
      paymentDate: DateTime(2026, 11, 15, 11, 20),
      laborAmount: 6000.0,
      materialsAmount: 0.0,
      paymentStatus: CustomerPaymentStatus.paid,
      paymentMethod: 'Bank Transfer',
      commissionCollected: 0.0,
      commissionSettlementStatus: CommissionSettlementStatus.unsettled,
      receiptReference: 'REC-2026-0074',
      customerNameOverride: 'Sunil Silva',
    ),
    DemoJobEarningsRecord(
      id: 'job_socket_repair_03',
      jobReference: 'JOB-2026-ES-012',
      serviceName: 'Electrical Socket Repair',
      serviceCategory: 'Electrical Work',
      serviceAssetPath: NearFixAssets.serviceLightInstallation3D,
      serviceIcon: Icons.power_rounded,
      completionDate: DateTime(2026, 11, 12, 16, 15),
      paymentDate: DateTime(2026, 11, 12, 16, 30),
      laborAmount: 2450.0,
      materialsAmount: 0.0,
      paymentStatus: CustomerPaymentStatus.paid,
      paymentMethod: 'Cash',
      commissionCollected: 0.0,
      commissionSettlementStatus: CommissionSettlementStatus.unsettled,
      receiptReference: 'REC-2026-0069',
      customerNameOverride: 'Kamal Fernando',
    ),
    DemoJobEarningsRecord(
      id: 'job_bath_leak_04',
      jobReference: 'JOB-2026-BL-008',
      serviceName: 'Bathroom Leakage Repair',
      serviceCategory: 'Plumbing Service',
      serviceAssetPath: NearFixAssets.serviceTapRepair3D,
      serviceIcon: Icons.water_damage_rounded,
      completionDate: DateTime(2026, 11, 8, 10, 0),
      paymentDate: null,
      laborAmount: 2500.0,
      materialsAmount: 0.0,
      paymentStatus: CustomerPaymentStatus.pending,
      paymentMethod: null,
      commissionCollected: 0.0,
      commissionSettlementStatus: CommissionSettlementStatus.unsettled,
      receiptReference: null,
      customerNameOverride: 'Priya Wickramasinghe',
    ),
  ];

  static List<DemoJobEarningsRecord> _records =
      List.from(_initialRecords);

  static final List<DemoCommissionSettlementRecord> _settlements = [];

  /// Optional override for testing time-relative date filters.
  static DateTime? filterReferenceDate;
  static bool _syncedLive = false;
  static NearFixBookingApiRepository? _jobsApi;
  static NearFixQuotationApiRepository? _quotationsApi;

  /// Clears demo records and syncs live earnings & commission history from
  /// `NearFixProviderApiRepository` when running with `NEARFIX_DEMO_MODE=false`.
  static Future<void> syncFromBackend(
    NearFixProviderApiRepository api, {
    NearFixBookingApiRepository? jobs,
    NearFixQuotationApiRepository? quotations,
  }) async {
    if (BookingRepository.isDemoMode) return;
    _jobsApi = jobs ?? _jobsApi;
    _quotationsApi = quotations ?? _quotationsApi;
    if (!_syncedLive) {
      _records.clear();
      _settlements.clear();
      notifier.value++;
    }
    try {
      final earningsHistory = await api.getEarningsHistory();
      final commissionHistory = await api.getCommissionHistory();
      final commissionByJob = <String, Map<String, dynamic>>{
        for (final row in commissionHistory)
          if (row['jobId'] != null) row['jobId'].toString(): row,
      };
      final mapped = <DemoJobEarningsRecord>[];
      final settlements = <DemoCommissionSettlementRecord>[];
      for (final row in earningsHistory) {
        final jobId = row['jobId']?.toString() ?? '';
        if (jobId.isEmpty) continue;
        final comm = commissionByJob[jobId];
        var labour = (row['labourLkr'] as num?)?.toDouble() ??
            (row['labourEarningsLkr'] as num?)?.toDouble() ??
            0.0;
        var materials = (row['materialsLkr'] as num?)?.toDouble() ?? 0.0;
        // The payment row carries the whole amount as labour. The approved
        // quotation of this job holds its real labour / materials split.
        String? bookingId;
        try {
          final job = await _jobsApi?.getJobById(jobId);
          bookingId = job?['bookingId']?.toString();
          if (bookingId != null && _quotationsApi != null) {
            final quote =
                await _quotationsApi!.getQuotation(bookingId: bookingId);
            if (quote['status']?.toString() == 'Approved') {
              final quotedLabour =
                  (quote['labourTotalLkr'] as num?)?.toDouble();
              final total = (row['totalLkr'] as num?)?.toDouble() ??
                  (quote['customerTotalLkr'] as num?)?.toDouble();
              if (quotedLabour != null && total != null) {
                labour = quotedLabour;
                materials = (total - quotedLabour).clamp(0.0, double.infinity);
              }
            }
          }
        } catch (_) {
          // No quotation for this job: keep the payment amounts.
        }
        final deducted = (comm?['deductedLkr'] as num?)?.toDouble() ?? 0.0;
        final outstanding = (comm?['outstandingLkr'] as num?)?.toDouble() ?? 0.0;
        final paidAtUtc = DateTime.tryParse(row['paidAtUtc']?.toString() ?? '');
        final createdAt =
            DateTime.tryParse(row['createdAtUtc']?.toString() ?? '')?.toLocal();
        final paidAt = paidAtUtc?.toLocal() ?? createdAt ?? DateTime.now();
        // Only a backend "Paid" payment is paid. AwaitingCashConfirmation means
        // the customer chose cash and the provider has not confirmed receipt.
        final isPaid = row['status']?.toString() == 'Paid';
        final commission = (row['commissionLkr'] as num?)?.toDouble();
        final customerUserId = row['customerUserId']?.toString();
        final customerName = customerUserId == null
            ? null
            : BookingRepository.getAllBookings()
                .where((b) => b.customerId == customerUserId)
                .map((b) => b.customerName)
                .firstWhere((n) => n != null && n.isNotEmpty, orElse: () => null);
        final customerPhone = BookingRepository.getAllBookings()
            .where((b) => bookingId != null
                ? b.id == bookingId
                : b.customerId == customerUserId)
            .map((b) => b.customerPhone)
            .firstWhere((n) => n != null && n.isNotEmpty, orElse: () => null);
        final settlementStatus = outstanding <= 0 && deducted > 0
            ? CommissionSettlementStatus.settled
            : deducted > 0
                ? CommissionSettlementStatus.partiallySettled
                : CommissionSettlementStatus.unsettled;
        mapped.add(
          DemoJobEarningsRecord(
            id: jobId,
            jobReference: 'JOB-${jobId.substring(0, jobId.length >= 8 ? 8 : jobId.length).toUpperCase()}',
            serviceName: row['serviceName']?.toString() ?? 'NearFix Service',
            serviceCategory: 'NearFix',
            serviceAssetPath: NearFixAssets.serviceLightInstallation3D,
            serviceIcon: Icons.build_rounded,
            completionDate: paidAt,
            paymentDate: isPaid ? paidAt : null,
            laborAmount: labour,
            materialsAmount: materials,
            paymentStatus: isPaid
                ? CustomerPaymentStatus.paid
                : CustomerPaymentStatus.pending,
            paymentMethod: row['method']?.toString(),
            commissionCollected: deducted,
            commissionSettlementStatus: settlementStatus,
            receiptReference: row['paymentId']?.toString(),
            customerNameOverride: customerName ?? 'NearFix customer',
            customerPhoneOverride: customerPhone ?? '-',
            backendCommission: isPaid ? commission : null,
          ),
        );
        if (deducted > 0) {
          settlements.add(
            DemoCommissionSettlementRecord(
              settlementReference: 'SET-${jobId.substring(0, jobId.length >= 8 ? 8 : jobId.length).toUpperCase()}',
              jobReference: 'JOB-${jobId.substring(0, jobId.length >= 8 ? 8 : jobId.length).toUpperCase()}',
              serviceName: row['serviceName']?.toString() ?? 'NearFix Service',
              amountCollected: deducted,
              settlementDate: paidAt,
              paymentMethod: row['method']?.toString() ?? 'Card',
              receiptReference: comm?['paymentId']?.toString() ?? jobId,
            ),
          );
        }
      }
      _records
        ..clear()
        ..addAll(mapped);
      _settlements
        ..clear()
        ..addAll(settlements);
      // Settlements the provider recorded in the app are not on the backend;
      // put them back on top of the fresh backend figures.
      await _saving;
      _applySavedLiveSettlements(await _loadSavedLiveSettlements());
      _syncedLive = true;
      notifier.value++;
    } catch (_) {
      _records.clear();
      _settlements.clear();
      notifier.value++;
    }
  }

  /// All records in the store.
  static List<DemoJobEarningsRecord> get records =>
      List.unmodifiable(_records);

  /// All reconciled commission settlements.
  static List<DemoCommissionSettlementRecord> get settlements =>
      List.unmodifiable(_settlements);

  // --- Financial Computations ---

  /// Total gross labor earnings from confirmed paid jobs.
  static double get totalPaidLaborEarnings => _records
      .where((r) => r.isPaid)
      .fold(0.0, (sum, r) => sum + r.grossPaidLaborEarnings);

  /// Total platform commission assessed across all confirmed paid jobs.
  static double get totalAssessedCommission => _records
      .where((r) => r.isPaid)
      .fold(0.0, (sum, r) => sum + r.totalCommissionAssessed);

  /// Total net labor earnings (paid labor minus assessed commission).
  static double get totalNetLaborEarnings =>
      (totalPaidLaborEarnings - totalAssessedCommission)
          .clamp(0.0, double.infinity)
          .toDouble();

  /// Count of completed and paid jobs.
  static int get completedAndPaidJobsCount =>
      _records.where((r) => r.isPaid).length;

  /// Total pending customer payments (completed jobs awaiting customer payment).
  static double get totalPendingCustomerPayment => _records
      .where((r) => !r.isPaid)
      .fold(0.0, (sum, r) => sum + r.remainingCustomerPayment);

  /// Total platform commission outstanding (assessed minus collected).
  static double get totalCommissionOutstanding => _records
      .where((r) => r.isPaid)
      .fold(0.0, (sum, r) => sum + r.commissionOutstanding);

  /// Total platform commission successfully collected/reconciled.
  static double get totalCommissionCollected =>
      _settlements.fold(0.0, (sum, s) => sum + s.amountCollected);

  // Aliases for convenience
  static double get commissionOutstandingTotal =>
      totalCommissionOutstanding;

  static double get commissionCollectedTotal =>
      totalCommissionCollected;

  // --- Filtered Sub-Lists ---

  /// List of completed & paid jobs.
  static List<DemoJobEarningsRecord> get completedAndPaidJobs =>
      _records.where((r) => r.isPaid).toList();

  /// List of completed jobs with pending customer payments.
  static List<DemoJobEarningsRecord> get pendingCustomerPayments =>
      _records.where((r) => !r.isPaid).toList();

  static List<DemoJobEarningsRecord> get pendingJobs =>
      pendingCustomerPayments;

  /// List of paid jobs that still have outstanding commission.
  static List<DemoJobEarningsRecord> get outstandingCommissionJobs =>
      _records
          .where((r) => r.isPaid && r.commissionOutstanding > 0)
          .toList();

  static List<DemoJobEarningsRecord> get unsettledJobs =>
      outstandingCommissionJobs;

  // --- Currency Formatting Helpers ---

  /// Formats amount in LKR with commas.
  /// Example: "LKR 12,450.00" or "LKR 12,450".
  static String formatLkr(
    double amount, {
    bool showDecimals = true,
  }) {
    return OlympusCommissionCalculator.formatCurrency(
      amount,
      showDecimals: showDecimals,
    );
  }

  /// Compact dashboard string (e.g. "LKR 12,450").
  static String get formattedDashboardEarnings =>
      'LKR ${OlympusCommissionCalculator.formatIntegerWithCommas(totalPaidLaborEarnings.toInt())}';

  static String get formattedTotalPaidLaborEarnings =>
      OlympusCommissionCalculator.formatCurrency(
        totalPaidLaborEarnings,
        showDecimals: false,
      );

  static String get formattedTotalPlatformCommission =>
      OlympusCommissionCalculator.formatCurrency(
        totalAssessedCommission,
      );

  static String get formattedTotalNetLaborEarnings =>
      OlympusCommissionCalculator.formatCurrency(
        totalNetLaborEarnings,
      );

  static String get formattedPendingCustomerPaymentTotal =>
      OlympusCommissionCalculator.formatCurrency(
        totalPendingCustomerPayment,
      );

  static String get formattedCommissionOutstandingTotal =>
      OlympusCommissionCalculator.formatCurrency(
        totalCommissionOutstanding,
      );

  static String get formattedCommissionCollectedTotal =>
      OlympusCommissionCalculator.formatCurrency(
        totalCommissionCollected,
      );

  // --- Date Filtering for Earnings History ---

  static void setFilter(EarningsDateFilter filter) {
    selectedFilter = filter;
    notifier.value++;
  }

  static List<DemoJobEarningsRecord> getFilteredRecords() {
    return getFilteredHistory(selectedFilter);
  }

  /// Returns records filtered by date filter and sorted most recent first.
  static List<DemoJobEarningsRecord> getFilteredHistory(
    EarningsDateFilter filter, {
    DateTime? referenceDate,
  }) {
    final now =
        referenceDate ?? filterReferenceDate ?? DateTime.now();

    final sorted = List<DemoJobEarningsRecord>.from(_records)
      ..sort(
        (a, b) => b.completionDate.compareTo(a.completionDate),
      );

    switch (filter) {
      case EarningsDateFilter.all:
        return sorted;

      case EarningsDateFilter.today:
        return sorted.where((r) {
          final target = r.paymentDate ?? r.completionDate;

          return target.year == now.year &&
              target.month == now.month &&
              target.day == now.day;
        }).toList();

      case EarningsDateFilter.thisWeek:
        final startOfWeek =
            now.subtract(Duration(days: now.weekday - 1));

        final startBoundary = DateTime(
          startOfWeek.year,
          startOfWeek.month,
          startOfWeek.day,
        );

        final endBoundary =
            startBoundary.add(const Duration(days: 7));

        return sorted.where((r) {
          final target = r.paymentDate ?? r.completionDate;

          return target.isAfter(
                startBoundary.subtract(
                  const Duration(milliseconds: 1),
                ),
              ) &&
              target.isBefore(endBoundary);
        }).toList();

      case EarningsDateFilter.thisMonth:
        return sorted.where((r) {
          final target = r.paymentDate ?? r.completionDate;

          return target.year == now.year &&
              target.month == now.month;
        }).toList();
    }
  }

  // --- Dynamic Workflow State Mutators ---

  /// Finds a job record by ID.
  static DemoJobEarningsRecord? findById(String id) {
    for (final r in _records) {
      if (r.id == id || r.jobReference == id) {
        return r;
      }
    }

    return null;
  }

  static DemoJobEarningsRecord? findRecord(String id) =>
      findById(id);

  /// "Record Customer Payment" from the earnings screens. Live: the provider
  /// confirms the customer's cash on the backend (which marks the customer's
  /// bill Paid and books the commission), then the store re-syncs. Demo: the
  /// local record is marked paid. Returns an error message, or null.
  static Future<String?> confirmCustomerPayment(
    NearFixProviderApiRepository? api,
    String jobId, {
    dynamic method,
  }) async {
    if (BookingRepository.isDemoMode || api == null) {
      recordCustomerPayment(jobId, method: method);
      return null;
    }
    try {
      await api.confirmCashPayment(jobId);
    } on AppException catch (error) {
      if (error.statusCode == 404) {
        return 'The customer has not chosen cash payment yet.';
      }
      if (error.statusCode != 409) {
        return 'Unable to confirm the cash payment. Please try again.';
      }
      // 409: already confirmed; the re-sync shows it as paid.
    } catch (_) {
      return 'Unable to confirm the cash payment. Please try again.';
    }
    await syncFromBackend(api);
    return null;
  }

  /// Records a confirmed customer payment for an existing completed job.
  /// Automatically transitions job from pending to paid
  /// and triggers commission assessment.
  static void recordCustomerPayment(
    String jobId, {
    DateTime? paymentDate,
    dynamic method,
  }) {
    final index = _records.indexWhere(
      (r) => r.id == jobId || r.jobReference == jobId,
    );

    if (index == -1) return;

    final existing = _records[index];

    if (existing.isPaid) return;

    final updatedDate = paymentDate ?? DateTime.now();

    String paymentMethodStr = 'Cash';

    if (method is PaymentMethod) {
      paymentMethodStr = method == PaymentMethod.card
          ? 'Card'
          : (method == PaymentMethod.online
              ? 'Online'
              : 'Cash');
    } else if (method is String) {
      paymentMethodStr = method;
    }

    final booking =
        BookingRepository.getBookingById(existing.id);

    if (booking != null) {
      if (!booking.isFinalAmountConfirmed) return;

      if (!booking.hasActualPayment &&
          BookingRepository.confirmDemoPayment(
                booking.id,
                method: paymentMethodStr,
              ) ==
              null) {
        return;
      }
    }

    final updatedRecord = existing.copyWith(
      paymentStatus: CustomerPaymentStatus.paid,
      paymentDate: updatedDate,
      paymentMethod: paymentMethodStr,
      commissionSettlementStatus:
          CommissionSettlementStatus.unsettled,
      receiptReference:
          'REC-${updatedDate.year}-${(1000 + index).toString()}',
    );

    _records[index] = updatedRecord;

    ProviderNotificationStore.addCustomerPaymentReceivedNotification(
      updatedRecord,
      timestamp: BookingClock.now(),
    );

    notifier.value++;
  }

  /// Records a platform commission settlement reconciliation payment.
  /// Supports full or partial collection.
  /// Updates collected amount and outstanding balance.
  /// Validates that amount is positive, finite,
  /// and does not exceed outstanding commission.
  /// Unpaid jobs cannot be settled.
  static void recordCommissionSettlement({
    required String jobReference,
    required double amount,
    String paymentMethod = 'Direct Bank Transfer',
    String? receiptRef,
  }) {
    if (amount <= 0 || !amount.isFinite) return;

    final index = _records.indexWhere(
      (r) => r.jobReference == jobReference,
    );

    if (index == -1) return;

    final existing = _records[index];

    // Cannot settle unpaid job commission.
    if (!existing.isPaid) return;

    final totalAssessed =
        existing.totalCommissionAssessed;

    final maxCollectable =
        (totalAssessed - existing.commissionCollected)
            .clamp(0.0, totalAssessed)
            .toDouble();

    // Already fully settled.
    if (maxCollectable <= 0) return;

    final effectiveAmount =
        amount > maxCollectable ? maxCollectable : amount;

    final newCollected =
        existing.commissionCollected + effectiveAmount;

    CommissionSettlementStatus newStatus;

    if (newCollected >= totalAssessed - 0.01) {
      newStatus = CommissionSettlementStatus.settled;
    } else if (newCollected > 0) {
      newStatus = CommissionSettlementStatus.partiallySettled;
    } else {
      newStatus = CommissionSettlementStatus.unsettled;
    }

    _records[index] = existing.copyWith(
      commissionCollected: newCollected,
      commissionSettlementStatus: newStatus,
    );

    // Live jobs: the backend has no settlement endpoint yet, so the
    // settlement is kept on this device (labelled Simulated) and re-applied
    // after each backend refresh.
    if (_syncedLive && !BookingRepository.isDemoMode) {
      final ref = receiptRef ??
          'SIM-COMM-${DateTime.now().millisecondsSinceEpoch}-${_settlements.length}';
      final at = DateTime.now();
      unawaited(
        _saveLiveSettlement({
          'recordId': existing.id,
          'amount': effectiveAmount,
          'method': paymentMethod,
          'at': at.toIso8601String(),
          'ref': ref,
        }),
      );
      _settlements.add(
        DemoCommissionSettlementRecord(
          settlementReference: ref,
          jobReference: existing.jobReference,
          serviceName: existing.serviceName,
          amountCollected: effectiveAmount,
          settlementDate: at,
          paymentMethod: '$paymentMethod (Simulated)',
          receiptReference: ref,
          status: 'Simulated',
        ),
      );
      notifier.value++;
      return;
    }

    _settlements.add(
      DemoCommissionSettlementRecord(
        settlementReference:
            'SETTLE-${DateTime.now().year}-${(_settlements.length + 1).toString().padLeft(3, '0')}',
        jobReference: existing.jobReference,
        serviceName: existing.serviceName,
        amountCollected: effectiveAmount,
        settlementDate: DateTime.now(),
        paymentMethod: paymentMethod,
        receiptReference: receiptRef ??
            'COMM-REC-${DateTime.now().millisecondsSinceEpoch % 100000}',
        status:
            newStatus == CommissionSettlementStatus.settled
                ? 'Fully Reconciled'
                : 'Partially Collected',
      ),
    );

    notifier.value++;
  }

  static const String _liveSettlementsKey =
      'nearfix_simulated_commission_settlements_v1';

  static Future<List<Map<String, dynamic>>> _loadSavedLiveSettlements() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_liveSettlementsKey);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map) Map<String, dynamic>.from(item),
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Saves run one after another so two settlements never overwrite each
  /// other.
  static Future<void> _saving = Future<void>.value();

  /// Adds [entry] to the saved settlements (kept by their reference).
  static Future<void> _saveLiveSettlement(Map<String, dynamic> entry) =>
      _saving = _saving.then((_) => _writeLiveSettlement(entry));

  static Future<void> _writeLiveSettlement(Map<String, dynamic> entry) async {
    try {
      final saved = [...await _loadSavedLiveSettlements()];
      if (saved.any((e) => e['ref'] == entry['ref'])) return;
      saved.add(entry);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_liveSettlementsKey, jsonEncode(saved));
    } catch (_) {
      // Storage unavailable: the settlement lasts for this session only.
    }
  }

  /// Re-applies saved settlements to the records just read from the backend,
  /// never collecting more than a job's assessed commission.
  static void _applySavedLiveSettlements(List<Map<String, dynamic>> saved) {
    for (final entry in saved) {
      final recordId = entry['recordId']?.toString();
      final amount = (entry['amount'] as num?)?.toDouble() ?? 0;
      if (recordId == null || amount <= 0) continue;
      final index = _records.indexWhere((r) => r.id == recordId && r.isPaid);
      if (index == -1) continue;
      final record = _records[index];
      final assessed = record.totalCommissionAssessed;
      final room = (assessed - record.commissionCollected)
          .clamp(0.0, assessed)
          .toDouble();
      if (room <= 0) continue;
      final applied = amount > room ? room : amount;
      final collected = record.commissionCollected + applied;
      _records[index] = record.copyWith(
        commissionCollected: collected,
        commissionSettlementStatus: collected >= assessed - 0.01
            ? CommissionSettlementStatus.settled
            : CommissionSettlementStatus.partiallySettled,
      );
      final ref = entry['ref']?.toString() ?? recordId;
      _settlements.add(
        DemoCommissionSettlementRecord(
          settlementReference: ref,
          jobReference: record.jobReference,
          serviceName: record.serviceName,
          amountCollected: applied,
          settlementDate:
              DateTime.tryParse(entry['at']?.toString() ?? '') ??
              DateTime.now(),
          paymentMethod: '${entry['method'] ?? 'Bank Transfer'} (Simulated)',
          receiptReference: ref,
          status: 'Simulated',
        ),
      );
    }
  }

  /// Convenience method for settling any outstanding commission amount.
  static void recordSettlement({
    required double amount,
    String method = 'Bank Transfer',
  }) {
    double remaining = amount;

    for (int i = 0; i < _records.length; i++) {
      final rec = _records[i];

      if (rec.isPaid && rec.commissionOutstanding > 0) {
        final toSettle = rec.commissionOutstanding;

        if (remaining >= toSettle) {
          recordCommissionSettlement(
            jobReference: rec.jobReference,
            amount: toSettle,
            paymentMethod: method,
          );

          remaining -= toSettle;
        } else if (remaining > 0) {
          recordCommissionSettlement(
            jobReference: rec.jobReference,
            amount: remaining,
            paymentMethod: method,
          );

          remaining = 0;
          break;
        }
      }
    }
  }

  /// Records a completed service as payment-pending in the earnings store.
  /// Only records bookings with a confirmed final amount.
  /// Does NOT mark customer payment as received.
  /// Guards against duplicate entries by booking ID.
  static void recordCompletedService(BookingModel booking) {
    if (booking.status == BookingStatus.cancelled ||
        !booking.isFinalAmountConfirmed) {
      return;
    }

    final normalizedId =
        booking.id.trim().toLowerCase();

    final existingIdx = _records.indexWhere(
      (r) =>
          r.id.trim().toLowerCase() == normalizedId ||
          r.jobReference.trim().toLowerCase() == normalizedId,
    );

    // Prevent duplicate records.
    if (existingIdx != -1) return;

    final serviceName = booking.serviceNames.isNotEmpty
        ? booking.serviceNames.first
        : booking.category;

    final laborAmount =
        (booking.serviceCharge ?? 0).toDouble();

    final excludedCharges =
        (booking.effectiveAmount - laborAmount)
            .clamp(0, double.infinity)
            .toDouble();

    final double transportFee =
        (booking.transportFee ?? 0).toDouble();

    final DateTime completedAt =
        booking.completionDateTime ?? BookingClock.now();

    final cleanBookingId = booking.id
        .replaceAll(RegExp(r'[^a-zA-Z0-9]'), '')
        .toUpperCase();

    final shortBookingId = cleanBookingId.substring(
      0,
      cleanBookingId.length.clamp(0, 6).toInt(),
    );

    final record = DemoJobEarningsRecord(
      id: booking.id,
      jobReference:
          'JOB-${completedAt.year}-$shortBookingId',
      serviceName: serviceName,
      serviceCategory: booking.category,
      completionDate: completedAt,
      laborAmount: laborAmount,
      materialsAmount: excludedCharges,
      paymentStatus: CustomerPaymentStatus.pending,
      commissionCollected: 0.0,
      commissionSettlementStatus:
          CommissionSettlementStatus.unsettled,
      customerNameOverride: booking.customerName,
      customerPhoneOverride: booking.customerPhone,
      isTransportFeeBreakdown:
          booking.transportFee != null &&
              (excludedCharges - transportFee).abs() < 0.01,
      providerId: booking.providerId.isNotEmpty
          ? booking.providerId
          : 'ravi_ac_01',
    );

    _records.insert(0, record);

    notifier.value++;
  }

  /// Resets the store back to initial pristine demo state.
  /// Used for tests and teardown.
  static void reset() {
    _records = List.from(_initialRecords);
    _settlements.clear();
    _syncedLive = false;
    selectedFilter = EarningsDateFilter.all;
    filterReferenceDate = null;

    notifier.value++;
  }
}
/// The live provider API for [context], or null outside a ProviderScope
/// (demo previews and widget tests), where the local demo store is used.
NearFixProviderApiRepository? providerApiOf(BuildContext context) {
  try {
    return ProviderScope.containerOf(context, listen: false)
        .read(nearFixProviderApiRepositoryProvider);
  } catch (_) {
    return null;
  }
}
