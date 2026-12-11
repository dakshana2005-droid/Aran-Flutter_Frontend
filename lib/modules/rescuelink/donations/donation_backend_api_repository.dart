import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/network/api_client.dart';

/// One item a relief request still needs.
class ReliefNeedItemModel {
  final String name;
  final String category;
  final String unit;
  final double quantity;

  const ReliefNeedItemModel({
    required this.name,
    required this.category,
    required this.unit,
    required this.quantity,
  });
}

/// An approved relief need a donor can give to.
class ReliefNeedModel {
  final String id;
  final String area;
  final String urgency;
  final List<ReliefNeedItemModel> items;
  final DateTime? createdAt;

  const ReliefNeedModel({
    required this.id,
    required this.area,
    required this.urgency,
    this.items = const [],
    this.createdAt,
  });

  factory ReliefNeedModel.fromJson(Map<String, dynamic> json) {
    final items = json['items'] is List ? json['items'] as List : const [];
    return ReliefNeedModel(
      id: json['reliefRequestId']?.toString() ?? '',
      area: json['area']?.toString() ?? '',
      urgency: json['urgency']?.toString() ?? 'Normal',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '')?.toLocal(),
      items: [
        for (final i in items.whereType<Map>())
          ReliefNeedItemModel(
            name: i['itemName']?.toString() ?? 'Item',
            category: i['category']?.toString() ?? '',
            unit: i['unit']?.toString() ?? 'items',
            quantity: (i['quantity'] as num?)?.toDouble() ?? 0,
          ),
      ],
    );
  }
}

/// What the donor sees about the volunteer task created for a donation.
class DonationTaskStatus {
  final String taskId;
  final String stage;
  final String? volunteerFirstName;
  final Map<String, String> itemIdsByName;

  const DonationTaskStatus({
    required this.taskId,
    required this.stage,
    this.volunteerFirstName,
    this.itemIdsByName = const {},
  });

  bool get isOpen => stage == 'Open';

  factory DonationTaskStatus.fromJson(Map<String, dynamic> json) {
    final items = json['items'] is List ? json['items'] as List : const [];
    return DonationTaskStatus(
      taskId: json['deliveryId']?.toString() ?? '',
      stage: json['stage']?.toString() ?? 'Open',
      volunteerFirstName: json['volunteerFirstName']?.toString(),
      itemIdsByName: {
        for (final i in items.whereType<Map>())
          '${i['name']}': '${i['deliveryItemId']}',
      },
    );
  }
}

/// One item of a saved donation.
class DonationRecordItem {
  final String name;
  final int quantity;
  final String unit;

  const DonationRecordItem({
    required this.name,
    required this.quantity,
    required this.unit,
  });
}

/// A donation as saved on the server (`GET /rescuelink/donations/me`).
class DonationRecord {
  final String id;
  final String status;
  final bool volunteerCollection;
  final List<DonationRecordItem> items;
  final DateTime createdAt;

  const DonationRecord({
    required this.id,
    required this.status,
    required this.volunteerCollection,
    required this.items,
    required this.createdAt,
  });

  static const _statuses = [
    'Pending',
    'Accepted',
    'Rejected',
    'Withdrawn',
    'AwaitingReceipt',
    'PartiallyReceived',
    'Received',
  ];

  /// Final states the server decides; these always win over local progress.
  bool get isFinal => const {
    'Rejected',
    'Withdrawn',
    'PartiallyReceived',
    'Received',
  }.contains(status);

  /// Status text for "My Donations" (its tabs look for deliver/cancel words).
  String get label => switch (status) {
    'Accepted' => 'Accepted',
    'Rejected' => 'Cancelled (Rejected)',
    'Withdrawn' => 'Cancelled',
    'AwaitingReceipt' => 'Awaiting receipt',
    'PartiallyReceived' => 'Partially delivered',
    'Received' => 'Delivered',
    _ => 'Submitted',
  };

  factory DonationRecord.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['status'];
    final status = rawStatus is num
        ? (rawStatus >= 0 && rawStatus < _statuses.length
              ? _statuses[rawStatus.toInt()]
              : 'Pending')
        : rawStatus?.toString() ?? 'Pending';
    final method = json['deliveryMethod'];
    final items = json['items'] is List ? json['items'] as List : const [];
    return DonationRecord(
      id: json['id']?.toString() ?? '',
      status: status,
      volunteerCollection: method == 1 || method == 'VolunteerCollection',
      items: [
        for (final i in items.whereType<Map>())
          DonationRecordItem(
            name: i['name']?.toString() ?? 'Item',
            quantity: (i['quantity'] as num?)?.round() ?? 1,
            unit: i['unitOfMeasurement']?.toString() ?? 'items',
          ),
      ],
      createdAt:
          DateTime.tryParse(json['createdAtUtc']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }
}

/// Donor-side backend calls: donations, relief needs and the volunteer task status.
class DonationBackendApiRepository {
  final ApiClient _api;

  const DonationBackendApiRepository(this._api);

  Future<List<ReliefNeedModel>> reliefNeeds() async {
    final r = await _api.get<List<Map<String, dynamic>>>(
      '/rescuelink/relief-needs',
      requiresAuth: true,
      decoder: (json) => json is List
          ? json
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
          : const <Map<String, dynamic>>[],
    );
    return (r.data ?? const []).map(ReliefNeedModel.fromJson).toList();
  }

  /// Creates the donation and returns its backend id.
  Future<String> createDonation({
    required String donorName,
    required String donorPhone,
    String? donorEmail,
    required String collectionAddress,
    double? latitude,
    double? longitude,
    required bool volunteerCollection,
    String? reliefRequestId,
    required List<Map<String, dynamic>> items,
  }) async {
    final r = await _api.post<Map<String, dynamic>>(
      '/rescuelink/donations',
      requiresAuth: true,
      data: {
        'donorName': donorName,
        'donorPhone': donorPhone,
        if (donorEmail != null && donorEmail.isNotEmpty)
          'donorEmail': donorEmail,
        'collectionAddress': collectionAddress,
        'collectionLatitude': ?latitude,
        'collectionLongitude': ?longitude,
        // 0 = SelfDelivery, 1 = VolunteerCollection
        'deliveryMethod': volunteerCollection ? 1 : 0,
        'reliefRequestId': ?reliefRequestId,
        'items': items,
      },
      decoder: (json) => Map<String, dynamic>.from(json as Map),
    );
    final id = r.data?['id']?.toString();
    if (id == null || id.isEmpty) {
      throw const FormatException('Donation response is missing an id.');
    }
    return id;
  }

  /// The volunteer task linked to a donation, or null if none was created.
  Future<DonationTaskStatus?> donationTask(String donationId) async {
    final r = await _api.get<Map<String, dynamic>?>(
      '/rescuelink/donations/$donationId/volunteer-task',
      requiresAuth: true,
      decoder: (json) => json is Map ? Map<String, dynamic>.from(json) : null,
    );
    final data = r.data;
    return data == null ? null : DonationTaskStatus.fromJson(data);
  }

  /// The signed-in donor's donations, newest first.
  Future<List<DonationRecord>> myDonations() async {
    final r = await _api.get<List<DonationRecord>>(
      '/rescuelink/donations/me',
      requiresAuth: true,
      decoder: (json) => json is List
          ? json
                .whereType<Map>()
                .map((e) => DonationRecord.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : const <DonationRecord>[],
    );
    final list = [...?r.data]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Short donor-facing reference for a backend donation id, e.g. `DN-1A2B3C`.
  static String referenceOf(String donationId) {
    final compact = donationId.replaceAll('-', '').toUpperCase();
    return 'DN-${compact.length >= 6 ? compact.substring(0, 6) : compact}';
  }

  /// Backend donation category numbers (Food = 0 … Other = 7) from an item title.
  static int categoryOf(String title) {
    final t = title.toLowerCase();
    if (t.contains('water')) return 1;
    if (t.contains('medic') || t.contains('first aid')) return 2;
    if (t.contains('shelter') ||
        t.contains('tent') ||
        t.contains('blanket') ||
        t.contains('net')) {
      return 3;
    }
    if (t.contains('cloth')) return 4;
    if (t.contains('baby')) return 5;
    if (t.contains('hygiene') || t.contains('sanitary')) return 6;
    if (t.contains('food') || t.contains('rice') || t.contains('ration')) {
      return 0;
    }
    return 7;
  }
}

final donationBackendApiRepositoryProvider =
    Provider<DonationBackendApiRepository>((ref) {
      return DonationBackendApiRepository(ref.watch(apiClientProvider));
    });
