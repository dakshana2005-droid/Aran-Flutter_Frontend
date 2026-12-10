import 'package:flutter/foundation.dart';

import '../models/rescue_request_model.dart';

/// Central repository managing emergency SOS requests for RescueLink LK.
///
/// Holds in-memory requests for the user session and supports reactive UI
/// updates via [ValueNotifier]. Ready for future backend sync integration.
class RescueRequestRepository {
  RescueRequestRepository._internal();

  static final RescueRequestRepository instance =
      RescueRequestRepository._internal();

  final List<RescueRequestModel> _requests = [];

  final ValueNotifier<List<RescueRequestModel>> requestsNotifier =
      ValueNotifier<List<RescueRequestModel>>([]);

  /// Read-only snapshot of submitted requests (most recent first).
  List<RescueRequestModel> get requests => List.unmodifiable(_requests);

  /// Generates a standardized, unique, offline-compatible Request ID (RL-YYYYMMDD-XXXX).
  ///
  /// Example: RL-20261130-0001
  static String generateLocalReferenceId([DateTime? timestamp]) {
    final now = timestamp ?? DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    int count = RescueRequestRepository.instance.requests.length + 1;
    String candidate = 'RL-$y$m$d-${count.toString().padLeft(4, '0')}';
    final existingIds = RescueRequestRepository.instance.requests
        .map((r) => r.localReferenceId)
        .toSet();
    while (existingIds.contains(candidate)) {
      count++;
      candidate = 'RL-$y$m$d-${count.toString().padLeft(4, '0')}';
    }
    return candidate;
  }

  /// Returns true if at least one request has been recorded.
  bool get hasRequests => _requests.isNotEmpty;

  /// Returns the most recently prepared/submitted request, if any.
  RescueRequestModel? get latestRequest =>
      _requests.isNotEmpty ? _requests.first : null;

  /// Adds a new request at the front of the list.
  void addRequest(RescueRequestModel request) {
    // Avoid duplicate reference IDs
    _requests.removeWhere(
      (r) =>
          r.localReferenceId == request.localReferenceId ||
          (request.serverRequestId != null &&
              r.serverRequestId == request.serverRequestId),
    );
    _requests.insert(0, request);
    requestsNotifier.value = List.unmodifiable(_requests);
  }

  /// Updates an existing request in place.
  void updateRequest(RescueRequestModel updated) {
    final idx = _requests.indexWhere(
      (r) =>
          r.localReferenceId == updated.localReferenceId ||
          (updated.serverRequestId != null &&
              r.serverRequestId == updated.serverRequestId),
    );
    if (idx != -1) {
      _requests[idx] = updated;
      requestsNotifier.value = List.unmodifiable(_requests);
    }
  }

  /// Retrieves the stored verification code string (preserving leading zeros)
  /// strictly for the specified [requestId], or null if unset/not found.
  String? getVerificationCode(String requestId) {
    for (final r in _requests) {
      if (r.localReferenceId == requestId || r.serverRequestId == requestId) {
        return r.effectiveVerificationCode;
      }
    }
    return null;
  }

  /// Validates and stores the optional verification [code] (6-digit numeric string,
  /// or legacy 4-digit numeric string, or null/empty to clear) strictly on the
  /// matching request. Returns true if updated or unchanged validly, false if rejected.
  bool updateVerificationCode(String requestId, String? code) {
    if (!RescueRequestModel.isValidVerificationCode(code)) {
      return false;
    }
    final idx = _requests.indexWhere(
      (r) => r.localReferenceId == requestId || r.serverRequestId == requestId,
    );
    if (idx == -1) return false;

    final current = _requests[idx];
    final next = (code == null || code.isEmpty)
        ? current.copyWith(clearVerificationCode: true)
        : current.copyWith(verificationCode: code);
    _requests[idx] = next;
    requestsNotifier.value = List.unmodifiable(_requests);
    return true;
  }

  /// Clears all requests (e.g. for testing or session reset).
  void clear() {
    _requests.clear();
    requestsNotifier.value = List.unmodifiable(_requests);
  }
}
