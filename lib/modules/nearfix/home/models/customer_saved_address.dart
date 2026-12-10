class CustomerSavedAddress {
  const CustomerSavedAddress({
    required this.id,
    required this.label,
    required this.street,
    required this.city,
    required this.postalCode,
    this.isDefault = false,
    this.isSample = false,
  });

  final String id;
  final String label;
  final String street;
  final String city;
  final String postalCode;
  final bool isDefault;
  final bool isSample;

  String get displayAddress => '$street, $city.';

  CustomerSavedAddress withDefault(bool value) => CustomerSavedAddress(
    id: id,
    label: label,
    street: street,
    city: city,
    postalCode: postalCode,
    isDefault: value,
    isSample: isSample,
  );

  factory CustomerSavedAddress.fromJson(Map<String, dynamic> json) =>
      CustomerSavedAddress(
        id: json['id'] as String,
        label: json['label'] as String,
        street: json['street'] as String,
        city: json['city'] as String,
        postalCode: json['postalCode'] as String,
        isDefault: json['isDefault'] == true,
        isSample: json['isSample'] == true,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'label': label,
    'street': street,
    'city': city,
    'postalCode': postalCode,
    'isDefault': isDefault,
    'isSample': isSample,
  };
}
