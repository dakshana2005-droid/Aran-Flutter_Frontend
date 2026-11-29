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

  /// Returns true if at least one request has been recorded.
  bool get hasRequests => _requests.isNotEmpty;

  /// Returns the most recently prepared/submitted request, if any.
  RescueRequestModel? get latestRequest =>
      _requests.isNotEmpty ? _requests.first : null;

  /// Adds a new request at the front of the list.
  void addRequest(RescueRequestModel request) {
    // Avoid duplicate reference IDs
    _requests.removeWhere((r) =>
        r.localReferenceId == request.localReferenceId ||
        (request.serverRequestId != null &&
            r.serverRequestId == request.serverRequestId));
    _requests.insert(0, request);
    requestsNotifier.value = List.unmodifiable(_requests);
  }

  /// Updates an existing request in place.
  void updateRequest(RescueRequestModel updated) {
    final idx = _requests.indexWhere((r) =>
        r.localReferenceId == updated.localReferenceId ||
        (updated.serverRequestId != null &&
            r.serverRequestId == updated.serverRequestId));
    if (idx != -1) {
      _requests[idx] = updated;
      requestsNotifier.value = List.unmodifiable(_requests);
    }
  }

  /// Clears all requests (e.g. for testing or session reset).
  void clear() {
    _requests.clear();
    requestsNotifier.value = List.unmodifiable(_requests);
  }
}
