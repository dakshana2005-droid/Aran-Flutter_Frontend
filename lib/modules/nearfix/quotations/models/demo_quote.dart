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
  final String serviceTitle;
  final List<DemoQuoteItem> items;
  final double total;
  final DateTime savedAt;
  final bool isSent;
  final String status;

  const DemoQuoteDraft({
    required this.requestId,
    required this.serviceTitle,
    required this.items,
    required this.total,
    required this.savedAt,
    this.isSent = false,
    this.status = 'Awaiting Customer Approval',
  });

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

  static void saveDraft(DemoQuoteDraft draft) {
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
