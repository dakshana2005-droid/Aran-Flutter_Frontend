/// Status of a NearFix customer booking.
enum BookingStatus {
  pendingConfirmation,
  confirmed,
  inProgress,
  completed,
  cancelled,
}

/// Model representing a submitted customer booking request.
class BookingModel {
  const BookingModel({
    required this.id,
    required this.providerId,
    required this.providerName,
    required this.providerAvatar,
    required this.serviceNames,
    required this.category,
    required this.location,
    required this.locationLabel,
    required this.scheduledDate,
    required this.timeSlot,
    required this.status,
    required this.createdAt,
    required this.estimatedTotal,
    this.approvedQuoteAmount,
    this.isQuoteApproved = true,
    this.isWorkFinished = true,
    this.selectedPaymentMethod,
    this.paymentStatus = 'Pending',
    this.isSimulated = true,
    this.otherServiceDescription,
    this.hasSavedBill = false,
    this.billReference,
    this.serviceProgress,
    this.cancellationDateTime,
    this.cancelledBy,
    this.cancellationReason,
    this.refundStatus,
    this.fullAddress,
    this.landmark,
    this.latitude,
    this.longitude,
    this.customerName,
    this.customerPhone,
    this.isContactAuthorized = true,
    this.isLocationAuthorized = true,
  });

  final String id;
  final String providerId;
  final String providerName;
  final String providerAvatar;
  final List<String> serviceNames;
  final String category;
  final String location;
  final String locationLabel;
  final DateTime scheduledDate;
  final String timeSlot;
  final BookingStatus status;
  final DateTime createdAt;
  final num estimatedTotal;
  final num? approvedQuoteAmount;
  final bool isQuoteApproved;
  final bool isWorkFinished;
  final String? selectedPaymentMethod;
  final String paymentStatus;
  final bool isSimulated;
  final String? otherServiceDescription;
  final bool hasSavedBill;
  final String? billReference;
  final String? serviceProgress;
  final DateTime? cancellationDateTime;
  final String? cancelledBy;
  final String? cancellationReason;
  final String? refundStatus;
  final String? fullAddress;
  final String? landmark;
  final double? latitude;
  final double? longitude;
  final String? customerName;
  final String? customerPhone;
  final bool isContactAuthorized;
  final bool isLocationAuthorized;

  /// Resolves service progress title dynamically:
  /// - Work in Progress
  /// - On the Way
  /// - Provider Confirmed
  String get progressTitle {
    final progress = serviceProgress?.trim();
    if (progress != null && progress.isNotEmpty) {
      if (progress.toLowerCase().contains('way')) return 'On the Way';
      if (progress.toLowerCase().contains('confirm') ||
          progress.toLowerCase().contains('accept')) {
        return 'Provider Confirmed';
      }
      if (progress.toLowerCase().contains('progress') ||
          progress.toLowerCase().contains('start')) {
        return 'Work in Progress';
      }
      return progress;
    }
    if (status == BookingStatus.inProgress) {
      return 'Work in Progress';
    }
    return 'Provider Confirmed';
  }

  /// Resolves the description corresponding to the progress title.
  String get progressDescription {
    final title = progressTitle;
    if (title == 'On the Way') {
      return 'Your provider is on the way.';
    } else if (title == 'Provider Confirmed') {
      return 'Your provider has accepted the booking. Work has not started yet.';
    }
    return 'The technician has started the service. Work is not finished yet.';
  }

  /// Resolves the approved amount from the latest approved quote if present,
  /// otherwise falls back to the estimated total.
  num get effectiveAmount => approvedQuoteAmount ?? estimatedTotal;

  BookingModel copyWith({
    String? id,
    String? providerId,
    String? providerName,
    String? providerAvatar,
    List<String>? serviceNames,
    String? category,
    String? location,
    String? locationLabel,
    DateTime? scheduledDate,
    String? timeSlot,
    BookingStatus? status,
    DateTime? createdAt,
    num? estimatedTotal,
    num? approvedQuoteAmount,
    bool? isQuoteApproved,
    bool? isWorkFinished,
    String? selectedPaymentMethod,
    String? paymentStatus,
    bool? isSimulated,
    String? otherServiceDescription,
    bool? hasSavedBill,
    String? billReference,
    String? serviceProgress,
    DateTime? cancellationDateTime,
    String? cancelledBy,
    String? cancellationReason,
    String? refundStatus,
    String? fullAddress,
    String? landmark,
    double? latitude,
    double? longitude,
    String? customerName,
    String? customerPhone,
    bool? isContactAuthorized,
    bool? isLocationAuthorized,
  }) {
    return BookingModel(
      id: id ?? this.id,
      providerId: providerId ?? this.providerId,
      providerName: providerName ?? this.providerName,
      providerAvatar: providerAvatar ?? this.providerAvatar,
      serviceNames: serviceNames ?? this.serviceNames,
      category: category ?? this.category,
      location: location ?? this.location,
      locationLabel: locationLabel ?? this.locationLabel,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      timeSlot: timeSlot ?? this.timeSlot,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      estimatedTotal: estimatedTotal ?? this.estimatedTotal,
      approvedQuoteAmount: approvedQuoteAmount ?? this.approvedQuoteAmount,
      isQuoteApproved: isQuoteApproved ?? this.isQuoteApproved,
      isWorkFinished: isWorkFinished ?? this.isWorkFinished,
      selectedPaymentMethod:
          selectedPaymentMethod ?? this.selectedPaymentMethod,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      isSimulated: isSimulated ?? this.isSimulated,
      otherServiceDescription:
          otherServiceDescription ?? this.otherServiceDescription,
      hasSavedBill: hasSavedBill ?? this.hasSavedBill,
      billReference: billReference ?? this.billReference,
      serviceProgress: serviceProgress ?? this.serviceProgress,
      cancellationDateTime:
          cancellationDateTime ?? this.cancellationDateTime,
      cancelledBy: cancelledBy ?? this.cancelledBy,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      refundStatus: refundStatus ?? this.refundStatus,
      fullAddress: fullAddress ?? this.fullAddress,
      landmark: landmark ?? this.landmark,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      isContactAuthorized: isContactAuthorized ?? this.isContactAuthorized,
      isLocationAuthorized: isLocationAuthorized ?? this.isLocationAuthorized,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'providerId': providerId,
      'providerName': providerName,
      'providerAvatar': providerAvatar,
      'serviceNames': serviceNames,
      'category': category,
      'location': location,
      'locationLabel': locationLabel,
      'scheduledDate': scheduledDate.toIso8601String(),
      'timeSlot': timeSlot,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
      'estimatedTotal': estimatedTotal,
      'approvedQuoteAmount': approvedQuoteAmount,
      'isQuoteApproved': isQuoteApproved,
      'isWorkFinished': isWorkFinished,
      'selectedPaymentMethod': selectedPaymentMethod,
      'paymentStatus': paymentStatus,
      'isSimulated': isSimulated,
      'otherServiceDescription': otherServiceDescription,
      'hasSavedBill': hasSavedBill,
      'billReference': billReference,
      'serviceProgress': serviceProgress,
      'cancellationDateTime': cancellationDateTime?.toIso8601String(),
      'cancelledBy': cancelledBy,
      'cancellationReason': cancellationReason,
      'refundStatus': refundStatus,
      'fullAddress': fullAddress,
      'landmark': landmark,
      'latitude': latitude,
      'longitude': longitude,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'isContactAuthorized': isContactAuthorized,
      'isLocationAuthorized': isLocationAuthorized,
    };
  }

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    return BookingModel(
      id: json['id'] as String? ?? 'NF-00000',
      providerId: json['providerId'] as String? ?? '',
      providerName: json['providerName'] as String? ?? 'Provider',
      providerAvatar: json['providerAvatar'] as String? ?? '',
      serviceNames: (json['serviceNames'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      category: json['category'] as String? ?? 'Service',
      location: json['location'] as String? ?? '',
      locationLabel: json['locationLabel'] as String? ?? 'Home',
      scheduledDate: json['scheduledDate'] != null
          ? DateTime.tryParse(json['scheduledDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
      timeSlot: json['timeSlot'] as String? ?? '10:00 AM – 12:00 PM',
      status: BookingStatus.values.firstWhere(
        (s) => s.name == json['status'],
        orElse: () => BookingStatus.pendingConfirmation,
      ),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      estimatedTotal: (json['estimatedTotal'] as num?) ?? 0,
      approvedQuoteAmount: json['approvedQuoteAmount'] as num?,
      isQuoteApproved: (json['isQuoteApproved'] as bool?) ?? true,
      isWorkFinished: (json['isWorkFinished'] as bool?) ?? true,
      selectedPaymentMethod: json['selectedPaymentMethod'] as String?,
      paymentStatus: json['paymentStatus'] as String? ?? 'Pending',
      isSimulated: (json['isSimulated'] as bool?) ?? true,
      otherServiceDescription: json['otherServiceDescription'] as String?,
      hasSavedBill: (json['hasSavedBill'] as bool?) ??
          (json['selectedPaymentMethod'] != null),
      billReference: json['billReference'] as String?,
      serviceProgress: json['serviceProgress'] as String?,
      cancellationDateTime: json['cancellationDateTime'] != null
          ? DateTime.tryParse(json['cancellationDateTime'].toString())
          : null,
      cancelledBy: json['cancelledBy'] as String?,
      cancellationReason: json['cancellationReason'] as String?,
      refundStatus: json['refundStatus'] as String?,
      fullAddress: json['fullAddress'] as String?,
      landmark: json['landmark'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      customerName: json['customerName'] as String?,
      customerPhone: json['customerPhone'] as String?,
      isContactAuthorized: (json['isContactAuthorized'] as bool?) ?? true,
      isLocationAuthorized: (json['isLocationAuthorized'] as bool?) ?? true,
    );
  }
}
