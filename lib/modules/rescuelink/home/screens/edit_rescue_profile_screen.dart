import 'package:flutter/material.dart';

import '../../../../l10n/rescuelink_localizations.dart';
import '../models/rescue_user_profile_model.dart';
import '../repositories/rescue_profile_repository.dart';
import '../services/rescue_account_profile_sync.dart';
import '../../widgets/rescuelink_validators.dart';
import 'rescuelink_home_screen.dart' show RescueLinkColors, RescueLinkAssets;

/// Secondary screen for editing user profile details.
/// Strictly NO bottom navigation bar.
class EditRescueProfileScreen extends StatefulWidget {
  const EditRescueProfileScreen({super.key});

  @override
  State<EditRescueProfileScreen> createState() =>
      _EditRescueProfileScreenState();
}

class _EditRescueProfileScreenState extends State<EditRescueProfileScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late String _selectedLanguage;

  @override
  void initState() {
    super.initState();
    final current = RescueProfileRepository.instance.currentProfile;
    _nameController = TextEditingController(text: current.name);
    _phoneController = TextEditingController(text: current.contactNumber);
    _selectedLanguage = current.preferredLanguage;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  String? _nameError;
  String? _phoneError;

  static const _errorRed = Color(0xFFDC2626);

  /// Red outline + message under the box while a field has an error.
  InputDecoration _withError(InputDecoration decoration, String? error) =>
      decoration.copyWith(
        errorText: error,
        errorMaxLines: 2,
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _errorRed),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _errorRed, width: 1.5),
        ),
      );

  bool _saving = false;

  Future<void> _saveProfile(RescueLinkLocalizations l10n) async {
    if (_saving) return;
    final nameError = RescueLinkValidators.name(_nameController.text);
    // The contact number is optional here, but must be valid when given.
    final phoneError = RescueLinkValidators.phone(
      _phoneController.text,
      required: false,
    );
    if (nameError != null || phoneError != null) {
      setState(() {
        _nameError = nameError;
        _phoneError = phoneError;
      });
      return;
    }
    final name = _nameController.text.trim();
    final phone = RescueLinkValidators.compactPhone(_phoneController.text);

    // Signed in: the account holds the name and mobile number, so save there
    // first; the profile screens show the account's details.
    _saving = true;
    final result = await saveRescueDetailsToAccount(
      context,
      name: name,
      mobile: phone,
    );
    _saving = false;
    if (!mounted) return;
    if (result == RescueAccountSaveResult.failed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not update your account. Please try again.'),
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    final updated = RescueProfileRepository.instance.currentProfile.copyWith(
      name: name,
      contactNumber: phone,
      preferredLanguage: _selectedLanguage,
    );
    RescueProfileRepository.instance.updateProfile(updated);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n.profileUpdatedSuccess),
        duration: const Duration(seconds: 2),
        backgroundColor: RescueLinkColors.darkTeal,
      ),
    );

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<RescueUserProfileModel>(
      valueListenable: RescueProfileRepository.instance.profileNotifier,
      builder: (context, profile, _) {
        final l10n = RescueLinkLocalizations.fromLanguage(
          profile.preferredLanguage,
        );

        return Scaffold(
          backgroundColor: RescueLinkColors.background,
          bottomNavigationBar: null, // Strictly NO bottom navigation
          body: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  children: [
                    _buildHeader(context),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              l10n.editProfileTitle,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: RescueLinkColors.navy,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n.editProfileSubtitle,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF334A64),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 20),

                            // Form card
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: const Color(0xFFE2E9F0),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: RescueLinkColors.navy.withValues(
                                      alpha: 0.05,
                                    ),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.fullNameLabel,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: RescueLinkColors.navy,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextField(
                                    controller: _nameController,
                                    onChanged: (_) {
                                      if (_nameError != null) {
                                        setState(() => _nameError = null);
                                      }
                                    },
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                      color: RescueLinkColors.navy,
                                    ),
                                    decoration: _withError(InputDecoration(
                                      hintText: l10n.enterYourNameHint,
                                      hintStyle: const TextStyle(
                                        color: Color(0xFF94A3B8),
                                        fontSize: 14,
                                      ),
                                      prefixIcon: const Icon(
                                        Icons.person_outline_rounded,
                                        color: RescueLinkColors.darkTeal,
                                        size: 20,
                                      ),
                                      filled: true,
                                      fillColor: const Color(0xFFF8FAFC),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 12,
                                          ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                          color: Color(0xFFE2E9F0),
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                          color: Color(0xFFE2E9F0),
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                          color: RescueLinkColors.darkTeal,
                                          width: 1.5,
                                        ),
                                      ),
                                    ), _nameError),
                                  ),
                                  const SizedBox(height: 16),

                                  Text(
                                    l10n.contactNumberLabel,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: RescueLinkColors.navy,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  TextField(
                                    controller: _phoneController,
                                    keyboardType: TextInputType.phone,
                                    onChanged: (_) {
                                      if (_phoneError != null) {
                                        setState(() => _phoneError = null);
                                      }
                                    },
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                      color: RescueLinkColors.navy,
                                    ),
                                    decoration: _withError(InputDecoration(
                                      hintText: 'e.g. 0771234567',
                                      hintStyle: const TextStyle(
                                        color: Color(0xFF94A3B8),
                                        fontSize: 14,
                                      ),
                                      prefixIcon: const Icon(
                                        Icons.phone_outlined,
                                        color: RescueLinkColors.darkTeal,
                                        size: 20,
                                      ),
                                      filled: true,
                                      fillColor: const Color(0xFFF8FAFC),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 12,
                                          ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                          color: Color(0xFFE2E9F0),
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                          color: Color(0xFFE2E9F0),
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: const BorderSide(
                                          color: RescueLinkColors.darkTeal,
                                          width: 1.5,
                                        ),
                                      ),
                                    ), _phoneError),
                                  ),
                                  const SizedBox(height: 18),

                                  Text(
                                    l10n.preferredLanguageLabel,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: RescueLinkColors.navy,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 10,
                                    children: RescueUserProfileModel
                                        .supportedLanguages
                                        .map((lang) {
                                          final isSelected =
                                              _selectedLanguage == lang;
                                          return ChoiceChip(
                                            label: Text(lang),
                                            selected: isSelected,
                                            onSelected: (selected) {
                                              if (selected) {
                                                setState(() {
                                                  _selectedLanguage = lang;
                                                });
                                              }
                                            },
                                            selectedColor:
                                                RescueLinkColors.darkTeal,
                                            backgroundColor: Colors.white,
                                            labelStyle: TextStyle(
                                              color: isSelected
                                                  ? Colors.white
                                                  : RescueLinkColors.navy,
                                              fontWeight: isSelected
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              side: BorderSide(
                                                color: isSelected
                                                    ? RescueLinkColors.darkTeal
                                                    : const Color(0xFFCBD5E1),
                                              ),
                                            ),
                                          );
                                        })
                                        .toList(),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 24),

                            // Save Changes button
                            SizedBox(
                              height: 52,
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: () => _saveProfile(l10n),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: RescueLinkColors.darkTeal,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  elevation: 2,
                                ),
                                child: Text(
                                  l10n.saveChangesButton,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      color: RescueLinkColors.background,
      width: double.infinity,
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.of(context).pop(),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E9F0)),
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: RescueLinkColors.darkTeal,
                  size: 22,
                ),
              ),
            ),
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  RescueLinkAssets.logo,
                  width: 36,
                  height: 36,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.health_and_safety_rounded,
                      size: 32,
                      color: RescueLinkColors.darkTeal,
                    );
                  },
                ),
                const SizedBox(width: 8),
                const Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'RescueLink ',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: RescueLinkColors.navy,
                            ),
                          ),
                          TextSpan(
                            text: 'LK',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: RescueLinkColors.brightTeal,
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 40),
        ],
      ),
    );
  }
}
