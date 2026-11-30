import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/nearfix_localizations.dart';
import '../../../../shared/widgets/app_button.dart';

class CustomerLanguageSettingsScreen extends StatefulWidget {
  const CustomerLanguageSettingsScreen({super.key});

  @override
  State<CustomerLanguageSettingsScreen> createState() =>
      _CustomerLanguageSettingsScreenState();
}

class _CustomerLanguageSettingsScreenState
    extends State<CustomerLanguageSettingsScreen> {
  Locale? _selection;
  bool _saving = false;

  Future<void> _save(NearFixCustomerLocale preference, Locale selection) async {
    setState(() => _saving = true);
    try {
      await preference.save(selection);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: NearFixCustomerText(
            'Could not save the language preference. Please try again.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final preference = NearFixCustomerLocaleScope.of(context);
    final selected = _selection ?? preference.value;
    return PopScope<void>(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: const Color(0xFFFAF8F5),
        appBar: AppBar(
          backgroundColor: const Color(0xFFFAF8F5),
          foregroundColor: AppTheme.darkNavy,
          centerTitle: true,
          title: const NearFixCustomerText(
            'Language',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          leading: IconButton(
            tooltip: context.customerLabel('Back'),
            onPressed: _saving ? null : () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                children: [
                  const Center(
                    child: CircleAvatar(
                      radius: 32,
                      backgroundColor: Color(0xFFFFEADC),
                      foregroundColor: AppTheme.primaryOrange,
                      child: Icon(Icons.translate_rounded, size: 30),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const NearFixCustomerText(
                    'Choose Your Language',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppTheme.darkNavy,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 20),
                  for (final (code, name) in [
                    ('en', 'English (EN)'),
                    ('ta', 'தமிழ் (Tamil)'),
                    ('si', 'සිංහල (Sinhala)'),
                  ])
                    _languageCard(code, name, selected.languageCode),
                  const SizedBox(height: 12),
                  AppButton.gradient(
                    key: const ValueKey('customer_save_language'),
                    text: context.customerLabel('Save Language'),
                    fitText: true,
                    isLoading: _saving,
                    onPressed: _saving
                        ? null
                        : () => _save(preference, selected),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _saving
                        ? null
                        : () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.darkNavy,
                    ),
                    child: const NearFixCustomerText('Cancel'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _languageCard(String code, String name, String selection) {
    final supported = code != 'si';
    final selected = supported && selection == code;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: supported ? Colors.white : const Color(0xFFF1F2F4),
      elevation: supported ? 1 : 0,
      shadowColor: const Color(0x200F172A),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: selected ? AppTheme.primaryOrange : const Color(0xFFE7E1DA),
        ),
      ),
      child: Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: ListTile(
          key: ValueKey('customer_language_$code'),
          enabled: supported && !_saving,
          onTap: supported && !_saving
              ? () => setState(() => _selection = Locale(code))
              : null,
          title: Text(
            name,
            locale: Locale(code),
            style: TextStyle(
              color: supported ? AppTheme.darkNavy : const Color(0xFF687482),
              fontWeight: FontWeight.w700,
              fontFamilyFallback: const ['NearFixNotoTamil'],
            ),
          ),
          subtitle: supported ? null : const NearFixCustomerText('Coming Soon'),
          trailing: Icon(
            !supported
                ? Icons.lock_outline_rounded
                : selected
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_off_rounded,
            color: selected ? AppTheme.primaryOrange : const Color(0xFF687482),
          ),
        ),
      ),
    );
  }
}
