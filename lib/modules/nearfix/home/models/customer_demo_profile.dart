import 'dart:typed_data';

class CustomerDemoProfile {
  const CustomerDemoProfile({
    required this.name,
    required this.email,
    required this.phoneNumber,
    this.photoBytes,
    this.photoRemoved = false,
  });

  static const String photoAssetPath =
      'assets/images/nearfix/customer_profile.jpg';

  static const CustomerDemoProfile localPreview = CustomerDemoProfile(
    name: 'Stefani',
    email: 'stefanimariya@gmail.com',
    phoneNumber: '+94 77 123 4567',
  );

  final String name;
  final String email;
  final String phoneNumber;
  final Uint8List? photoBytes;
  final bool photoRemoved;

  CustomerDemoProfile copyWith({
    String? name,
    String? email,
    String? phoneNumber,
    Uint8List? photoBytes,
    bool? photoRemoved,
  }) {
    final removed = photoRemoved ?? (photoBytes == null && this.photoRemoved);
    return CustomerDemoProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      photoBytes: removed ? null : (photoBytes ?? this.photoBytes),
      photoRemoved: removed,
    );
  }
}
