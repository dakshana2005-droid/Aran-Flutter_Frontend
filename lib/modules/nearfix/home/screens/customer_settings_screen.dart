import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/nearfix_localizations.dart';
import '../../../../shared/widgets/app_button.dart';
import '../repositories/customer_notification_preferences.dart';
import '../widgets/customer_information_page.dart';
import 'customer_change_password_screen.dart';
import 'customer_language_settings_screen.dart';

class CustomerSettingsScreen extends StatelessWidget {
  const CustomerSettingsScreen({
    super.key,
    required this.onEditProfile,
    required this.onSelectLocation,
  });

  final Future<void> Function(BuildContext) onEditProfile;
  final Future<bool> Function() onSelectLocation;

  @override
  Widget build(BuildContext context) => CustomerInformationPage(
    title: 'Settings',
    children: [
      const CustomerSectionTitle('App Preferences'),
      _option(
        Icons.translate_rounded,
        'Language',
        NearFixLocalizations.customerOf(context).customerLanguageName,
        () => openCustomerPage<void>(
          context,
          const CustomerLanguageSettingsScreen(),
        ),
      ),
      _option(
        Icons.notifications_none_rounded,
        'Notification Preferences',
        'Manage your alerts.',
        () => openCustomerPage<void>(
          context,
          const CustomerNotificationPreferencesScreen(),
        ),
      ),
      _option(
        Icons.location_on_outlined,
        'Location Settings',
        'Manage location access.',
        () => openCustomerPage<void>(
          context,
          CustomerLocationSettingsScreen(onSelectLocation: onSelectLocation),
        ),
      ),
      const CustomerSectionTitle('Account & Security'),
      _option(
        Icons.person_outline_rounded,
        'Personal Information',
        'Manage your profile.',
        kDebugMode ? () => onEditProfile(context) : null,
      ),
      _option(
        Icons.lock_outline_rounded,
        'Change Password',
        'Manage account security.',
        kDebugMode
            ? () => openCustomerPage<void>(
                context,
                const CustomerChangePasswordScreen(),
              )
            : null,
      ),
      const SizedBox(height: 12),
      const Text(
        'NearFix',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppTheme.darkNavy, fontWeight: FontWeight.w800),
      ),
      const NearFixCustomerText(
        'Developed by Team Olympus',
        textAlign: TextAlign.center,
      ),
    ],
  );

  Widget _option(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback? onTap,
  ) => CustomerInfoCard(
    padding: EdgeInsets.zero,
    child: ListTile(
      leading: CustomerInfoIcon(icon),
      title: NearFixCustomerText(
        title,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: NearFixCustomerText(subtitle),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: AppTheme.primaryOrange,
      ),
      onTap: onTap,
    ),
  );
}

class CustomerNotificationPreferencesScreen extends StatefulWidget {
  const CustomerNotificationPreferencesScreen({super.key});

  @override
  State<CustomerNotificationPreferencesScreen> createState() =>
      _CustomerNotificationPreferencesScreenState();
}

class _CustomerNotificationPreferencesScreenState
    extends State<CustomerNotificationPreferencesScreen> {
  static const _store = CustomerNotificationPreferences();
  Set<CustomerAlertPreference>? _disabled;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _busy = true);
    try {
      final disabled = await _store.loadDisabled();
      if (mounted) setState(() => _disabled = disabled);
    } catch (_) {
      if (mounted) _notice('Could not load your alert preferences.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggle(CustomerAlertPreference alert, bool enabled) async {
    if (_busy) return;
    final updated = {..._disabled!};
    if (enabled) {
      updated.remove(alert);
    } else {
      updated.add(alert);
    }
    setState(() => _busy = true);
    try {
      await _store.saveDisabled(updated);
      if (mounted) setState(() => _disabled = updated);
    } catch (_) {
      if (mounted) _notice('Could not save your alert preferences.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _notice(String label) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: NearFixCustomerText(label)));

  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop: !_busy,
    child: CustomerInformationPage(
      title: 'Notification Preferences',
      children: [
        const CustomerInfoCard(
          highlight: true,
          child: NearFixCustomerText(
            'These choices are saved on this device. Notification delivery integration is pending. Your notification history is unchanged.',
          ),
        ),
        if (_busy) const LinearProgressIndicator(),
        if (_disabled == null && !_busy)
          TextButton(
            onPressed: _load,
            child: const NearFixCustomerText('Try Again'),
          ),
        if (_disabled != null)
          for (final alert in CustomerAlertPreference.values)
            CustomerInfoCard(
              padding: EdgeInsets.zero,
              child: SwitchListTile(
                key: ValueKey('customer_alert_${alert.name}'),
                title: NearFixCustomerText(alert.label),
                activeThumbColor: AppTheme.primaryOrange,
                inactiveThumbColor: Colors.grey.shade600,
                value: !_disabled!.contains(alert),
                onChanged: _busy ? null : (enabled) => _toggle(alert, enabled),
              ),
            ),
      ],
    ),
  );
}

class CustomerLocationSettingsScreen extends StatefulWidget {
  const CustomerLocationSettingsScreen({
    super.key,
    required this.onSelectLocation,
    this.checkPermission = Geolocator.checkPermission,
    this.isServiceEnabled = Geolocator.isLocationServiceEnabled,
    this.requestPermission = Geolocator.requestPermission,
  });

  final Future<bool> Function() onSelectLocation;
  final Future<LocationPermission> Function() checkPermission;
  final Future<bool> Function() isServiceEnabled;
  final Future<LocationPermission> Function() requestPermission;

  @override
  State<CustomerLocationSettingsScreen> createState() =>
      _CustomerLocationSettingsScreenState();
}

class _CustomerLocationSettingsScreenState
    extends State<CustomerLocationSettingsScreen>
    with WidgetsBindingObserver {
  LocationPermission? _permission;
  bool _checked = false;
  bool _busy = false;
  String? _notice;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_busy) _check();
  }

  Future<void> _check() async {
    LocationPermission? permission;
    try {
      if (await widget.isServiceEnabled()) {
        permission = await widget.checkPermission();
      }
    } catch (_) {
      // Unsupported platform or unavailable location service.
    }
    if (mounted) {
      setState(() {
        _permission = permission;
        _checked = true;
      });
    }
  }

  String get _status => switch (_permission) {
    LocationPermission.always || LocationPermission.whileInUse => 'Granted',
    LocationPermission.denied => 'Denied',
    LocationPermission.deniedForever => 'Permanently denied',
    LocationPermission.unableToDetermine || null => 'Unavailable',
  };

  Future<void> _managePermission() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    try {
      if (_permission == LocationPermission.deniedForever ||
          _permission == LocationPermission.always ||
          _permission == LocationPermission.whileInUse) {
        final opened = !kIsWeb && await Geolocator.openAppSettings();
        if (!opened && mounted) _showPermissionHelp();
      } else if (await widget.isServiceEnabled()) {
        final result = await widget.requestPermission();
        if (mounted) setState(() => _permission = result);
      } else if (mounted) {
        _showPermissionHelp();
      }
    } catch (_) {
      if (mounted) _showPermissionHelp();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showPermissionHelp() => setState(() {
    _notice = 'Manage location access in your browser or device settings.';
  });

  Future<void> _useCurrentLocation() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _notice = null;
    });
    var available = false;
    try {
      if (await widget.isServiceEnabled() &&
          _permission != LocationPermission.deniedForever) {
        if (!kIsWeb && _permission == LocationPermission.denied) {
          final permission = await widget.requestPermission();
          if (mounted) setState(() => _permission = permission);
        }
        if (kIsWeb ||
            _permission == LocationPermission.whileInUse ||
            _permission == LocationPermission.always) {
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.low,
            ),
          ).timeout(const Duration(seconds: 12));
          available = true;
        }
      }
    } catch (_) {
      // The page reports availability without displaying or retaining coordinates.
    }
    if (!mounted) return;
    await _check();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _notice = available
          ? 'Current location is available. Choose a service address manually for a booking.'
          : 'Current location is unavailable. You can still choose a location manually.';
    });
  }

  @override
  Widget build(BuildContext context) => CustomerInformationPage(
    title: 'Location Settings',
    children: [
      CustomerInfoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CustomerInfoIcon(Icons.location_on_outlined),
            const CustomerSectionTitle('Location permission status'),
            NearFixCustomerText(_checked ? _status : 'Checking location access...'),
            const SizedBox(height: 8),
            const NearFixCustomerText(
              'Location access is optional and only requested when you act. NearFix does not use background tracking from this screen.',
            ),
          ],
        ),
      ),
      AppButton.gradient(
        fitText: true,
        text: context.customerLabel('Manage Location Permission'),
        onPressed: _busy ? null : _managePermission,
      ),
      TextButton.icon(
        onPressed: _busy ? null : _useCurrentLocation,
        icon: const Icon(Icons.my_location_rounded),
        label: const NearFixCustomerText('Use Current Location'),
      ),
      TextButton.icon(
        onPressed: _busy
            ? null
            : () async {
                final selected = await widget.onSelectLocation();
                if (selected && mounted) {
                  setState(() => _notice = 'Service location updated.');
                }
              },
        icon: const Icon(Icons.map_outlined),
        label: const NearFixCustomerText('Choose Location Manually'),
      ),
      if (_notice != null)
        CustomerInfoCard(highlight: true, child: NearFixCustomerText(_notice!)),
    ],
  );
}
