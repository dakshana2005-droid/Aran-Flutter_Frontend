import 'package:dio/dio.dart';

import '../../../../core/errors/app_exception.dart';
import '../../../../core/network/api_client.dart';
import '../models/volunteer_registration_models.dart';

/// Backend presence returned by `/api/rescuelink/volunteer/presence`.
class VolunteerPresenceModel {
  final bool isOnline;
  final double? latitude;
  final double? longitude;
  final DateTime? onlineSinceUtc;

  const VolunteerPresenceModel({
    required this.isOnline,
    this.latitude,
    this.longitude,
    this.onlineSinceUtc,
  });

  factory VolunteerPresenceModel.fromJson(Map<String, dynamic> json) =>
      VolunteerPresenceModel(
        isOnline: json['isOnline'] == true,
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        onlineSinceUtc: DateTime.tryParse(
          json['onlineSinceUtc']?.toString() ?? '',
        )?.toLocal(),
      );
}

/// My Tasks grouped by state.
class VolunteerMyTasks {
  final List<VolunteerTaskItem> active;
  final List<VolunteerTaskItem> completed;
  final List<VolunteerTaskItem> cancelled;

  const VolunteerMyTasks({
    this.active = const [],
    this.completed = const [],
    this.cancelled = const [],
  });
}

/// Repository for the RescueLink volunteer task backend (presence, tasks, delivery).
class VolunteerTaskApiRepository {
  final ApiClient _api;

  const VolunteerTaskApiRepository(this._api);

  static const String _base = '/rescuelink/volunteer';

  Map<String, dynamic> _map(dynamic json) =>
      Map<String, dynamic>.from(json as Map);

  List<Map<String, dynamic>> _list(dynamic json) => json is List
      ? json.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : const <Map<String, dynamic>>[];

  Future<VolunteerPresenceModel> getPresence({CancelToken? cancelToken}) async {
    final r = await _api.get<Map<String, dynamic>>(
      '$_base/presence',
      requiresAuth: true,
      cancelToken: cancelToken,
      decoder: _map,
    );
    return VolunteerPresenceModel.fromJson(r.data ?? const {});
  }

  Future<VolunteerPresenceModel> setPresence({
    required bool isOnline,
    double? latitude,
    double? longitude,
  }) async {
    final r = await _api.put<Map<String, dynamic>>(
      '$_base/presence',
      data: {
        'isOnline': isOnline,
        if (latitude != null && longitude != null) ...{
          'latitude': latitude,
          'longitude': longitude,
        },
      },
      decoder: _map,
    );
    return VolunteerPresenceModel.fromJson(r.data ?? const {});
  }

  Future<List<VolunteerTaskItem>> openTasks({
    double? latitude,
    double? longitude,
  }) async {
    final r = await _api.get<List<Map<String, dynamic>>>(
      '$_base/tasks/open',
      queryParameters: {
        if (latitude != null && longitude != null) ...{
          'latitude': latitude,
          'longitude': longitude,
        },
      },
      requiresAuth: true,
      decoder: _list,
    );
    return (r.data ?? const []).map(VolunteerTaskMapper.fromJson).toList();
  }

  Future<VolunteerMyTasks> myTasks() async {
    final r = await _api.get<Map<String, dynamic>>(
      '$_base/tasks/me',
      requiresAuth: true,
      decoder: _map,
    );
    final data = r.data ?? const {};
    List<VolunteerTaskItem> read(String key) =>
        _list(data[key]).map(VolunteerTaskMapper.fromJson).toList();
    return VolunteerMyTasks(
      active: read('active'),
      completed: read('completed'),
      cancelled: read('cancelled'),
    );
  }

  Future<VolunteerTaskItem> getTask(String id) => _task('GET', id);

  Future<VolunteerTaskItem> accept(String id) => _task('POST', id, 'accept');

  Future<VolunteerTaskItem> release(String id) => _task('POST', id, 'release');

  Future<VolunteerTaskItem> startDelivery(String id) =>
      _task('POST', id, 'start-delivery');

  Future<VolunteerTaskItem> arrivedAtPickup(
    String id,
    double latitude,
    double longitude,
  ) => _taskWith('POST', id, 'arrived-pickup', {
    'latitude': latitude,
    'longitude': longitude,
  });

  Future<VolunteerTaskItem> arrivedAtDestination(
    String id,
    double latitude,
    double longitude,
  ) => _taskWith('POST', id, 'arrived-destination', {
    'latitude': latitude,
    'longitude': longitude,
  });

  /// Confirms delivery with the recipient's 6-digit code. [items] maps backend item id to quantity.
  Future<VolunteerTaskItem> deliver(
    String id, {
    required String code,
    Map<String, int>? items,
    String? clientRequestId,
  }) => _taskWith('POST', id, 'deliver', {
    'code': code,
    if (clientRequestId != null) 'clientRequestId': clientRequestId,
    if (items != null)
      'items': [
        for (final e in items.entries)
          {'deliveryItemId': e.key, 'quantity': e.value},
      ],
  });

  Future<VolunteerTaskItem> _task(String method, String id, [String? action]) =>
      _taskWith(method, id, action, null);

  Future<VolunteerTaskItem> _taskWith(
    String method,
    String id,
    String? action,
    Object? data,
  ) async {
    final path = action == null
        ? '$_base/tasks/$id'
        : '$_base/tasks/$id/$action';
    final r = method == 'GET'
        ? await _api.get<Map<String, dynamic>>(
            path,
            requiresAuth: true,
            decoder: _map,
          )
        : await _api.post<Map<String, dynamic>>(
            path,
            data: data,
            requiresAuth: true,
            decoder: _map,
          );
    return VolunteerTaskMapper.fromJson(r.data ?? const {});
  }

  /// Message safe to show a volunteer for a failed call.
  static String messageOf(
    Object error, {
    String fallback = 'Please try again.',
  }) {
    if (error is AppException && error.message.trim().isNotEmpty) {
      return error.message;
    }
    return fallback;
  }
}

/// Maps a backend `VolunteerTaskResponse` to the volunteer screens' task model.
class VolunteerTaskMapper {
  const VolunteerTaskMapper._();

  static VolunteerTaskItem fromJson(Map<String, dynamic> json) {
    final pickup = _obj(json['pickup']);
    final dropoff = _obj(json['dropoff']);
    final stage = json['stage']?.toString() ?? 'Open';
    final isMine = json['isAssignedToMe'] == true;
    final items = _objs(json['items']);
    final donationItems = [
      for (final i in items)
        VolunteerDonationItem(
          id: i['deliveryItemId']?.toString() ?? '',
          name: i['name']?.toString() ?? 'Item',
          expectedQuantity: _int(i['plannedQuantity']),
          unit: i['unit']?.toString() ?? '',
        ),
    ];
    final firstName = items.isEmpty
        ? 'Donation'
        : (items.first['name'] ?? 'Donation');
    final title = items.length > 1
        ? '$firstName + ${items.length - 1} more'
        : '$firstName';
    final totalLabel = items
        .map((i) => '${_int(i['plannedQuantity'])} ${i['unit'] ?? ''}'.trim())
        .join(', ');
    final created = _date(json['createdAtUtc']);
    final deadline = _date(json['completeByUtc']);
    final routeKm = (json['routeKm'] as num?)?.toDouble();
    final fromMe = (json['distanceFromMeKm'] as num?)?.toDouble();

    final status = switch (stage) {
      'Open' => VolunteerTaskStatus.open,
      'Delivered' => VolunteerTaskStatus.completed,
      'Cancelled' => VolunteerTaskStatus.cancelled,
      _ => VolunteerTaskStatus.assigned,
    };
    final pickupStage = switch (stage) {
      'ArrivedAtPickup' => VolunteerPickupStage.arrived,
      'Collected' ||
      'OnTheWay' ||
      'ArrivedAtDestination' ||
      'Delivered' => VolunteerPickupStage.collected,
      _ => VolunteerPickupStage.accepted,
    };
    final deliveryStage = switch (stage) {
      'OnTheWay' => VolunteerDeliveryStage.onTheWay,
      'ArrivedAtDestination' => VolunteerDeliveryStage.arrived,
      'Delivered' => VolunteerDeliveryStage.delivered,
      _ => VolunteerDeliveryStage.collected,
    };
    final dropArea = dropoff['area']?.toString() ?? '';
    // The server has already verified the pickup: rebuild the collection
    // record from its quantities so a task reopened from My Tasks (or after
    // a restart) can continue to Confirm Delivery.
    final pickedUpAt = _date(json['pickedUpAtUtc']);
    final collectionConfirmation =
        isMine && pickupStage == VolunteerPickupStage.collected
        ? VolunteerPickupCollectionConfirmation(
            taskId: json['taskId']?.toString() ?? '',
            volunteerId: '',
            donorName: pickup['contactName']?.toString() ?? 'Donor',
            items: [
              for (final i in items)
                VolunteerCollectionQuantityEntry(
                  itemId: i['deliveryItemId']?.toString() ?? '',
                  itemName: i['name']?.toString() ?? 'Item',
                  unit: i['unit']?.toString() ?? '',
                  expectedQuantity: _int(i['plannedQuantity']),
                  collectedQuantity: _int(i['pickedUpQuantity']),
                ),
            ],
            confirmedAt: pickedUpAt ?? DateTime.now(),
            idempotencyKey: 'server-pickup-${json['taskId'] ?? ''}',
          )
        : null;

    return VolunteerTaskItem(
      id: json['taskId']?.toString() ?? '',
      referenceCode: 'Task ${json['taskCode'] ?? ''}'.trim(),
      title: title,
      generalArea: pickup['area']?.toString() ?? 'Nearby',
      category: VolunteerTaskCategory.donationPickup,
      distanceLabel: fromMe == null ? null : '${fromMe.toStringAsFixed(1)} km',
      createdAt: created,
      quantityAndWeightLabel: totalLabel.isEmpty ? null : totalLabel,
      priority: json['isUrgent'] == true
          ? VolunteerTaskPriority.urgent
          : VolunteerTaskPriority.normal,
      deliveryMethod: VolunteerDeliveryMethod.localDelivery,
      status: status,
      completionWindow: const Duration(hours: 2),
      protectedDonorName: pickup['contactName']?.toString(),
      protectedPickupAddress: pickup['address']?.toString(),
      protectedDropoffAddress: dropoff['address']?.toString(),
      protectedContactPhone: pickup['contactPhone']?.toString(),
      pickupLatitude: (pickup['latitude'] as num?)?.toDouble(),
      pickupLongitude: (pickup['longitude'] as num?)?.toDouble(),
      pickupStage: pickupStage,
      arrivedAt: _date(json['pickupArrivedAtUtc']),
      collectedAt: pickedUpAt,
      collectionConfirmation: collectionConfirmation,
      donationItems: donationItems,
      deliveryDestinationName: dropArea.isEmpty ? null : dropArea,
      deliveryDestinationAddress: dropoff['address']?.toString(),
      deliveryDestinationLatitude: (dropoff['latitude'] as num?)?.toDouble(),
      deliveryDestinationLongitude: (dropoff['longitude'] as num?)?.toDouble(),
      protectedRecipientName: dropoff['contactName']?.toString(),
      protectedRecipientPhone: dropoff['contactPhone']?.toString(),
      deliveryDistanceLabel: routeKm == null
          ? null
          : '${routeKm.toStringAsFixed(1)} km',
      deliveryStage: deliveryStage,
      deliveryArrivedAt: _date(json['destinationArrivedAtUtc']),
      deliveredAt: _date(json['completedAtUtc']),
      completionDeadlineLabel: deadline == null
          ? null
          : 'Complete by ${_clock(deadline)}',
      isAssigned: isMine,
      isCompletedToday: stage == 'Delivered',
    );
  }

  static Map<String, dynamic> _obj(dynamic v) =>
      v is Map ? Map<String, dynamic>.from(v) : const {};

  static List<Map<String, dynamic>> _objs(dynamic v) => v is List
      ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
      : const [];

  static int _int(dynamic v) => v is num ? v.round() : int.tryParse('$v') ?? 0;

  static DateTime? _date(dynamic v) =>
      DateTime.tryParse(v?.toString() ?? '')?.toLocal();

  static String _clock(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m ${t.hour >= 12 ? 'PM' : 'AM'}';
  }
}
