import 'package:shared_preferences/shared_preferences.dart';

enum CustomerAlertPreference {
  booking('Booking Updates'),
  messages('New Messages'),
  quotations('Quotation Updates'),
  jobs('Job Status Updates'),
  payments('Payment Notifications');

  const CustomerAlertPreference(this.label);
  final String label;
}

class CustomerNotificationPreferences {
  const CustomerNotificationPreferences();

  static const _key = 'nearfix_customer_preview_disabled_alerts';

  Future<Set<CustomerAlertPreference>> loadDisabled() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.reload();
    final names = preferences.getStringList(_key) ?? const [];
    return CustomerAlertPreference.values
        .where((alert) => names.contains(alert.name))
        .toSet();
  }

  Future<void> saveDisabled(Set<CustomerAlertPreference> disabled) async {
    final preferences = await SharedPreferences.getInstance();
    if (!await preferences.setStringList(
      _key,
      disabled.map((alert) => alert.name).toList(),
    )) {
      throw StateError('Unable to write preview alert preferences');
    }
  }

  Future<void> clearPreview() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.reload();
    if (preferences.containsKey(_key) && !await preferences.remove(_key)) {
      throw StateError('Unable to clear preview alert preferences');
    }
  }
}
