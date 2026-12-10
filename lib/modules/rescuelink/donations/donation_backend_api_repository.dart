import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/network/api_client.dart';

/// An approved relief need a donor can give to.
class ReliefNeedModel {
  final String id;
  final String area;
  final String urgency;

  const ReliefNeedModel({
    required this.id,
    required this.area,
    required this.urgency,
  });

  factory ReliefNeedModel.fromJson(Map<String, dynamic> json) =>
      ReliefNeedModel(
        id: json['reliefRequestId']?.toString() ?? '',
        area: json['area']?.toString() ?? '',
        urgency: json['urgency']?.toString() ?? 'Normal',
      );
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
