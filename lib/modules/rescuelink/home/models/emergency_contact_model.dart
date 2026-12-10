class EmergencyContactModel {
  final String id;
  final String name;
  final String phoneNumber;
  final String? relationship;
  final bool notifyOnSos;

  const EmergencyContactModel({
    required this.id,
    required this.name,
    required this.phoneNumber,
    this.relationship,
    required this.notifyOnSos,
  });

  factory EmergencyContactModel.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    final phoneNumber = json['phoneNumber'];
    if (id is! String || name is! String || phoneNumber is! String) {
      throw const FormatException('Emergency contact response is invalid.');
    }

    return EmergencyContactModel(
      id: id,
      name: name,
      phoneNumber: phoneNumber,
      relationship: json['relationship'] is String
          ? json['relationship'] as String
          : null,
      notifyOnSos: json['notifyOnSos'] is bool
          ? json['notifyOnSos'] as bool
          : true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'phoneNumber': phoneNumber,
    'relationship': relationship,
    'notifyOnSos': notifyOnSos,
  };
}
