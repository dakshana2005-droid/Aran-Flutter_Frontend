class ReliefRequestItemModel {
  final String category;
  final String itemName;
  final String unit;
  final double quantity;

  const ReliefRequestItemModel({
    required this.category,
    required this.itemName,
    required this.unit,
    required this.quantity,
  });

  factory ReliefRequestItemModel.fromJson(Map<String, dynamic> json) {
    final quantity = json['quantity'];
    if (quantity is! num) {
      throw const FormatException('Relief item quantity is missing.');
    }

    return ReliefRequestItemModel(
      category: _requiredString(json, 'category'),
      itemName: _requiredString(json, 'itemName'),
      unit: _requiredString(json, 'unit'),
      quantity: quantity.toDouble(),
    );
  }
}

class ReliefRequestModel {
  static const _urgencies = ['Low', 'Normal', 'High', 'Critical'];
  static const _statuses = [
    'Submitted',
    'UnderReview',
    'Approved',
    'PartiallyFulfilled',
    'Fulfilled',
    'Rejected',
    'Cancelled',
  ];

  final String id;
  final int affectedPersonCount;
  final String urgency;
  final String locationDescription;
  final double? latitude;
  final double? longitude;
  final String status;
  final DateTime createdAt;
  final List<ReliefRequestItemModel> items;

  const ReliefRequestModel({
    required this.id,
    required this.affectedPersonCount,
    required this.urgency,
    required this.locationDescription,
    required this.status,
    required this.createdAt,
    required this.items,
    this.latitude,
    this.longitude,
  });

  factory ReliefRequestModel.fromJson(Map<String, dynamic> json) {
    final personCount = json['affectedPersonCount'];
    final itemsJson = json['items'];
    final createdAtValue = json['createdAt'];
    if (personCount is! num || itemsJson is! List) {
      throw const FormatException('Relief request response is incomplete.');
    }
    if (createdAtValue is! String) {
      throw const FormatException('Relief request timestamp is missing.');
    }
    final createdAt = DateTime.tryParse(createdAtValue);
    if (createdAt == null) {
      throw const FormatException('Relief request timestamp is invalid.');
    }

    return ReliefRequestModel(
      id: _requiredString(json, 'id'),
      affectedPersonCount: personCount.toInt(),
      urgency: _enumValue(json['urgency'], _urgencies),
      locationDescription: _requiredString(json, 'locationDescription'),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      status: _enumValue(json['status'], _statuses),
      createdAt: createdAt,
      items: itemsJson
          .map(
            (item) => ReliefRequestItemModel.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(growable: false),
    );
  }

  static String _enumValue(dynamic value, List<String> values) {
    if (value is num) {
      final index = value.toInt();
      if (index >= 0 && index < values.length) return values[index];
    }
    final text = value?.toString();
    if (text != null && values.contains(text)) return text;
    throw const FormatException('Relief request contains an unknown status value.');
  }
}

String _requiredString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Relief request field "$key" is missing.');
  }
  return value;
}
