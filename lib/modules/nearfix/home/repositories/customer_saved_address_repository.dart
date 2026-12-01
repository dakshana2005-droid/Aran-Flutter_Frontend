import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/customer_saved_address.dart';

/// Persists the current local preview's addresses until the user exits it.
class CustomerSavedAddressRepository {
  const CustomerSavedAddressRepository();

  static const _key = 'nearfix_customer_preview_saved_addresses';

  static const _samples = [
    CustomerSavedAddress(
      id: 'sample-home',
      label: 'Home',
      street: 'No. 42, Galle Road',
      city: 'Colombo 03',
      postalCode: '00300',
      isDefault: true,
      isSample: true,
    ),
    CustomerSavedAddress(
      id: 'sample-work',
      label: 'Work',
      street: 'Level 12, World Trade Center, Echelon Square',
      city: 'Colombo 01',
      postalCode: '00100',
      isSample: true,
    ),
  ];

  Future<List<CustomerSavedAddress>> load() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.reload();
    final raw = preferences.getString(_key);
    if (raw == null) return _samples;
    final entries = jsonDecode(raw) as List<dynamic>;
    return entries
        .map(
          (entry) =>
              CustomerSavedAddress.fromJson(entry as Map<String, dynamic>),
        )
        .toList(growable: false);
  }

  Future<void> save(List<CustomerSavedAddress> addresses) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      _key,
      jsonEncode(addresses.map((address) => address.toJson()).toList()),
    );
    if (!saved) throw StateError('Could not save the local address list');
  }

  Future<void> clearPreview() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.reload();
    if (preferences.containsKey(_key) && !await preferences.remove(_key)) {
      throw StateError('Could not clear the local address list');
    }
  }
}
