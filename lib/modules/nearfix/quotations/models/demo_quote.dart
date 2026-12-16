/// Status of a NearFix quotation lifecycle.
enum DemoQuoteStatus {
  awaitingApproval,
  approved,
  rejected;

  String get label {
    switch (this) {
      case DemoQuoteStatus.awaitingApproval:
        return 'Awaiting Customer Approval';
      case DemoQuoteStatus.approved:
        return 'Approved';
      case DemoQuoteStatus.rejected:
        return 'Rejected';
    }
  }

  static DemoQuoteStatus fromString(String val) {
    final clean = val.trim().toLowerCase();
    if (clean == 'approved') return DemoQuoteStatus.approved;
    if (clean == 'rejected') return DemoQuoteStatus.rejected;
    return DemoQuoteStatus.awaitingApproval;
  }
}

/// Data model representing an item in an itemized quote.
class DemoQuoteItem {
  final String id;
  final String category;
  final String description;
  final double amount;

  const DemoQuoteItem({
    required this.id,
    required this.category,
    required this.description,
    required this.amount,
  });

  DemoQuoteItem copyWith({
    String? id,
    String? category,
    String? description,
    double? amount,
  }) {
    return DemoQuoteItem(
      id: id ?? this.id,
      category: category ?? this.category,
      description: description ?? this.description,
      amount: amount ?? this.amount,
    );
  }
}

/// Data model representing a saved local quote draft for a request.
class DemoQuoteDraft {
  final String requestId;
  final String? providerId;
  final String serviceTitle;
  final List<DemoQuoteItem> items;
  final double total;
  final DateTime savedAt;
  final bool isSent;
  final DemoQuoteStatus quoteStatus;

  const DemoQuoteDraft({
    required this.requestId,
    this.providerId,
    required this.serviceTitle,
    required this.items,
    required this.total,
    required this.savedAt,
    this.isSent = false,
    DemoQuoteStatus? quoteStatus,
    String? status,
  }) : quoteStatus = quoteStatus ??
            (status != null
                ? (status == 'Approved'
                    ? DemoQuoteStatus.approved
                    : (status == 'Rejected'
                        ? DemoQuoteStatus.rejected
                        : DemoQuoteStatus.awaitingApproval))
                : DemoQuoteStatus.awaitingApproval);

  /// Backwards-compatible string status accessor.
  String get status => quoteStatus.label;

  DemoQuoteDraft copyWith({
    String? requestId,
    String? providerId,
    String? serviceTitle,
    List<DemoQuoteItem>? items,
    double? total,
    DateTime? savedAt,
    bool? isSent,
    DemoQuoteStatus? quoteStatus,
  }) {
    return DemoQuoteDraft(
      requestId: requestId ?? this.requestId,
      providerId: providerId ?? this.providerId,
      serviceTitle: serviceTitle ?? this.serviceTitle,
      items: items ?? this.items,
      total: total ?? this.total,
      savedAt: savedAt ?? this.savedAt,
      isSent: isSent ?? this.isSent,
      quoteStatus: quoteStatus ?? this.quoteStatus,
    );
  }

  Map<String, Object?> toCustomerJson() => {
    'requestId': requestId,
    'providerId': providerId,
    'serviceTitle': serviceTitle,
    'items': [
      for (final item in items) {
        'id': item.id,
        'category': item.category,
        'description': item.description,
        'amount': item.amount,
      },
    ],
    'total': total,
    'savedAt': savedAt.toIso8601String(),
    'isSent': isSent,
    'status': quoteStatus.name,
  };

  factory DemoQuoteDraft.fromCustomerJson(Map<String, dynamic> json) => DemoQuoteDraft(
    requestId: json['requestId'] as String,
    providerId: json['providerId'] as String?,
    serviceTitle: json['serviceTitle'] as String,
    items: (json['items'] as List).whereType<Map<String, dynamic>>().map((item) =>
      DemoQuoteItem(
        id: item['id'] as String,
        category: item['category'] as String,
        description: item['description'] as String,
        amount: (item['amount'] as num).toDouble(),
      ),
    ).toList(),
    total: (json['total'] as num).toDouble(),
    savedAt: DateTime.parse(json['savedAt'] as String),
    isSent: json['isSent'] == true,
    quoteStatus: DemoQuoteStatus.fromString(json['status'] as String),
  );

  double get labour => items
      .where((i) => i.category.toLowerCase().contains('labour'))
      .fold(0.0, (sum, i) => sum + i.amount);

  double get materials => items
      .where((i) => i.category.toLowerCase().contains('material'))
      .fold(0.0, (sum, i) => sum + i.amount);

  double get inspection => items
      .where((i) => i.category.toLowerCase().contains('inspection'))
      .fold(0.0, (sum, i) => sum + i.amount);

  double get travel => items
      .where((i) => i.category.toLowerCase().contains('travel'))
      .fold(0.0, (sum, i) => sum + i.amount);
}

/// In-memory storage for local demo quote drafts.
class DemoQuoteStore {
  static final Map<String, DemoQuoteDraft> _drafts = {};
  static void Function(DemoQuoteDraft)? onSubmitted;
  static bool Function(DemoQuoteDraft, DemoQuoteDraft)? canReviseCustomerQuote;

  static void restoreCustomerQuote(DemoQuoteDraft draft) {
    _drafts.putIfAbsent(draft.requestId, () => draft);
  }

  /// Saves or updates a draft.
  /// If [preventOverwriteIfApproved] is true and an approved or rejected quote exists,
  /// or if [preventOverwriteIfSubmitted] is true and any submitted quote exists
  /// (awaiting approval, approved, or rejected), the save operation is rejected
  /// to prevent duplicate submissions or silent state resets.
  /// Legitimate unsent drafts (isSent == false and not approved/rejected) can be freely edited.
  static bool saveDraft(
    DemoQuoteDraft draft, {
    bool preventOverwriteIfApproved = true,
    bool preventOverwriteIfSubmitted = true,
  }) {
    final existing = _drafts[draft.requestId];
    final isRevision = existing != null &&
        existing.quoteStatus == DemoQuoteStatus.rejected && draft.isSent &&
        canReviseCustomerQuote?.call(existing, draft) == true;
    if (existing != null && !isRevision) {
      final isSubmitted = existing.isSent ||
          existing.quoteStatus == DemoQuoteStatus.approved ||
          existing.quoteStatus == DemoQuoteStatus.rejected;

      if (preventOverwriteIfSubmitted && isSubmitted) {
        // Protect submitted quotations (pending, approved, rejected) from being overwritten
        return false;
      }

      if (preventOverwriteIfApproved &&
          (existing.quoteStatus == DemoQuoteStatus.approved ||
              existing.quoteStatus == DemoQuoteStatus.rejected)) {
        return false; // Cannot overwrite an approved or rejected quotation
      }
    }
    _drafts[draft.requestId] = draft;
    if (draft.isSent) onSubmitted?.call(draft);
    return true;
  }

  /// Explicitly transitions a pending quotation to approved.
  /// Returns false if quotation does not exist or is not awaiting approval.
  static bool approveQuote(String requestId) {
    final existing = _drafts[requestId];
    if (existing == null) return false;
    if (existing.quoteStatus != DemoQuoteStatus.awaitingApproval) {
      return false; // Can only approve from awaitingApproval state
    }
    _drafts[requestId] = existing.copyWith(
      quoteStatus: DemoQuoteStatus.approved,
    );
    return true;
  }

  /// Explicitly transitions a pending quotation to rejected.
  /// Returns false if quotation does not exist or is not awaiting approval.
  static bool rejectQuote(String requestId) {
    final existing = _drafts[requestId];
    if (existing == null) return false;
    if (existing.quoteStatus != DemoQuoteStatus.awaitingApproval) {
      return false; // Can only reject from awaitingApproval state
    }
    _drafts[requestId] = existing.copyWith(
      quoteStatus: DemoQuoteStatus.rejected,
    );
    return true;
  }

  /// Stores the server's current copy of a live quotation, replacing any older
  /// local copy, so a revised quote or a decision made elsewhere is shown.
  static void applyServerQuote(DemoQuoteDraft draft) {
    _drafts[draft.requestId] = draft;
  }

  static DemoQuoteDraft? getDraft(String requestId) {
    return _drafts[requestId];
  }

  static bool hasDraft(String requestId) {
    return _drafts.containsKey(requestId);
  }

  static void clear() {
    _drafts.clear();
  }
}
