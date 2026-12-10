import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../aran/role_management/repositories/role_application_api_repository.dart';
import '../../donations/donation_needs_screen.dart';
import '../../donations/donor_home_screen.dart';
import '../../donations/donor_notifications_screen.dart';
import '../../volunteers/l10n/volunteer_registration_l10n.dart';
import '../../volunteers/live/live_volunteer_application.dart';
import '../../volunteers/live/live_volunteer_dashboard.dart';
import '../../volunteers/models/volunteer_registration_models.dart';
import '../../volunteers/screens/volunteer_application_submitted_screen.dart';
import '../../volunteers/screens/volunteer_registration_screen.dart';
import '../../widgets/rescuelink_phone_frame.dart';
import '../repositories/rescue_profile_repository.dart';
import '../screens/rescuelink_home_screen.dart' show RescueLinkColors;

/// Profile buttons that switch between the normal RescueLink user and the
/// Donor / Volunteer modes, like switching accounts in a social media app.
///
/// * Donor: no approval. "Become a Donor" asks for consent and activates the
///   donor role at once; afterwards the button reads "Switch to Donor".
/// * Volunteer: "Become a Volunteer" opens the registration form, which goes to
///   the admin. Until the admin approves, the button shows the pending
///   application. Only an approved volunteer sees "Switch to Volunteer".
class RescueLinkModeSwitchButtons extends ConsumerStatefulWidget {
  const RescueLinkModeSwitchButtons({super.key});

  @override
  ConsumerState<RescueLinkModeSwitchButtons> createState() =>
      _RescueLinkModeSwitchButtonsState();
}

class _RescueLinkModeSwitchButtonsState
    extends ConsumerState<RescueLinkModeSwitchButtons> {
  static String? _donorStoreOwner;

  RoleApplicationDto? _volunteerApplication;
  bool _busy = false;

  bool get _isDonor => ref
      .read(rolePermissionServiceProvider)
      .canAccessRescueLinkDonor(ref.read(authSessionServiceProvider).state);

  bool get _isVolunteer => ref
      .read(rolePermissionServiceProvider)
      .canAccessRescueLinkVolunteer(ref.read(authSessionServiceProvider).state);

  bool get _hasPendingApplication =>
      _volunteerApplication?.status == 'Pending';

  @override
  void initState() {
    super.initState();
    _loadVolunteerApplication();
  }

  Future<void> _loadVolunteerApplication() async {
    if (_isVolunteer) return;
    try {
      final latest = await ref.read(volunteerApplicationApiProvider).latest();
      if (!mounted) return;
      setState(() => _volunteerApplication = latest);
      // Approved after this session signed in: refresh so the new role is in
      // the token, then the button becomes "Switch to Volunteer".
      if (latest?.status == 'Approved' && !_isVolunteer) {
        await ref.read(authSessionServiceProvider).refreshSession();
        if (mounted) setState(() {});
      }
    } catch (_) {
      // Offline or not signed in: keep "Become a Volunteer".
    }
  }

  void _message(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
      );
  }

  String _errorText(Object error, String fallback) {
    if (error is AppException && error.message.trim().isNotEmpty) {
      return error.message;
    }
    return fallback;
  }

  /// Pops every mode screen and returns to the profile.
  VoidCallback _backToProfile() {
    final navigator = Navigator.of(context);
    final base = ModalRoute.of(context);
    return () => navigator.popUntil((route) => route == base);
  }

  // --------------------------------------------------------------------------
  // Donor
  // --------------------------------------------------------------------------

  Future<void> _onDonorPressed() async {
    if (_busy) return;
    if (!_isDonor) {
      final agreed = await _confirmBecomeDonor();
      if (agreed != true || !mounted) return;
      setState(() => _busy = true);
      try {
        await ref
            .read(apiClientProvider)
            .post<void>('/roles/donor/activate', requiresAuth: true);
        await ref.read(authSessionServiceProvider).refreshSession();
      } catch (error) {
        if (mounted) {
          _message(_errorText(error, 'Could not make you a donor. Try again.'));
        }
        return;
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      if (!mounted) return;
      if (!_isDonor) {
        _message('You are now a donor. Please sign in again to continue.');
        return;
      }
    }
    await _openDonorMode();
  }

  Future<bool?> _confirmBecomeDonor() {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Become a Donor'),
        content: const Text(
          'You can offer supplies to people affected by disasters. '
          'No approval is needed.\n\n'
          'When you ask for a volunteer pickup, your name, phone number and '
          'pickup location are shared with the volunteer who collects it.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Become a Donor'),
          ),
        ],
      ),
    );
  }

  void _prepareDonorProfile() {
    final session = ref.read(authSessionServiceProvider).state;
    final userId = session.userId ?? '';
    // Another account used donor mode on this device: start a clean list.
    if (_donorStoreOwner != userId) {
      DemonstrationDonationStore.instance.clear();
      _donorStoreOwner = userId;
    }
    final profile = RescueProfileRepository.instance.currentProfile;
    final donor = DonorProfileData.current;
    final name = (session.profile?.displayName ?? profile.name).trim();
    donor
      ..displayName = name.isEmpty ? 'Donor' : name
      ..contactPhone = profile.contactNumber.trim()
      ..preferredLanguage = profile.preferredLanguage
      ..photoAsset = DonorProfileData.defaultPhotoAsset
      ..personalAddress = 'Not added yet'
      ..isAuthenticated = true;
  }

  Future<void> _openDonorMode() async {
    _prepareDonorProfile();
    DonorModeSession.onSwitchToUser = _backToProfile();
    DonorModeSession.liveNeeds = null;
    DonorNotificationsStore.instance.enterLiveMode();
    await Navigator.of(context).push(
      RescueLinkPhoneFrame.route<void>(
        (_) => DonorHomeScreen(area: DonorProfileData.current.district),
        name: '/donor-live',
      ),
    );
    DonorModeSession.onSwitchToUser = null;
    DonorModeSession.liveNeeds = null;
    DonorNotificationsStore.instance.exitLiveMode();
    if (mounted) setState(() {});
  }

  // --------------------------------------------------------------------------
  // Volunteer
  // --------------------------------------------------------------------------

  Future<void> _onVolunteerPressed() async {
    if (_busy) return;
    final back = _backToProfile();
    if (_isVolunteer) {
      await Navigator.of(context).push(
        RescueLinkPhoneFrame.route<void>(
          (_) => LiveVolunteerDashboard(onSwitchedToUserMode: back),
          name: '/volunteer-live',
        ),
      );
    } else if (_hasPendingApplication) {
      await Navigator.of(context).push(
        RescueLinkPhoneFrame.route<void>(
          (_) => VolunteerApplicationSubmittedScreen(
            applicationRecord: VolunteerApplicationApi.recordOf(
              _volunteerApplication!,
            ),
            initialLanguage: _language,
            onGoToHome: back,
            onWithdrawApplication: (record) => _withdraw(record, back),
          ),
          name: '/volunteer-application-submitted',
        ),
      );
    } else {
      setState(() => _busy = true);
      final email = await ref
          .read(volunteerApplicationApiProvider)
          .signInEmail();
      if (!mounted) return;
      setState(() => _busy = false);
      final account = _account(email);
      await Navigator.of(context).push(
        RescueLinkPhoneFrame.route<void>(
          (_) => VolunteerRegistrationScreen(
            account: account,
            onBackPressed: back,
            onSubmitApplication: _submit,
            onApplicationCompletedGoHome: back,
            onWithdrawApplication: (record) => _withdraw(record, back),
          ),
          name: '/volunteer-registration',
        ),
      );
    }
    if (!mounted) return;
    setState(() {});
    await _loadVolunteerApplication();
  }

  VolunteerLanguage get _language => VolunteerLanguage.fromProfileName(
    RescueProfileRepository.instance.currentProfile.preferredLanguage,
  );

  /// The signed-in account: its email was already verified at sign-up, so the
  /// form does not ask for another email code.
  VolunteerAccountSummary _account(String email) {
    final session = ref.read(authSessionServiceProvider).state;
    final profile = RescueProfileRepository.instance.currentProfile;
    final name = (session.profile?.displayName ?? profile.name).trim();
    return VolunteerAccountSummary(
      fullName: name,
      phoneNumber: profile.contactNumber.trim(),
      email: email,
      isEmailVerified: true,
    );
  }

  Future<VolunteerApplicationRecord?> _submit(
    VolunteerPersonalDetailsData personal,
    VolunteerSkillsAvailabilityData skills,
    VolunteerIdentityVerificationData identity,
  ) async {
    try {
      final api = ref.read(volunteerApplicationApiProvider);
      final record = await api.submit(personal, skills, identity);
      if (api.photoUploadFailed && mounted) {
        _message(
          'Application sent, but a photo could not be uploaded. '
          'The admin will review your details.',
        );
      }
      return record;
    } catch (error) {
      if (mounted) {
        _message(
          _errorText(error, 'Could not send your application. Try again.'),
        );
      }
      return null;
    }
  }

  Future<bool> _withdraw(
    VolunteerApplicationRecord record,
    VoidCallback back,
  ) async {
    try {
      await ref
          .read(volunteerApplicationApiProvider)
          .withdraw(record.applicationId);
    } catch (error) {
      if (mounted) {
        _message(_errorText(error, 'Could not withdraw. Try again.'));
      }
      return false;
    }
    back();
    return true;
  }

  // --------------------------------------------------------------------------
  // UI (same style as the other profile buttons)
  // --------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final String volunteerLabel;
    if (_isVolunteer) {
      volunteerLabel = 'Switch to Volunteer';
    } else if (_hasPendingApplication) {
      volunteerLabel = 'Volunteer application pending';
    } else {
      volunteerLabel = 'Become a Volunteer';
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _button(
          icon: Icons.favorite_border_rounded,
          label: _isDonor ? 'Switch to Donor' : 'Become a Donor',
          onPressed: _onDonorPressed,
        ),
        const SizedBox(height: 12),
        _button(
          icon: _hasPendingApplication
              ? Icons.hourglass_top_rounded
              : Icons.volunteer_activism_outlined,
          label: volunteerLabel,
          onPressed: _onVolunteerPressed,
        ),
      ],
    );
  }

  Widget _button({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 50,
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _busy ? null : onPressed,
        icon: Icon(icon, size: 20, color: RescueLinkColors.darkTeal),
        label: Text(
          label,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: RescueLinkColors.navy,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: RescueLinkColors.darkTeal),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          backgroundColor: Colors.white,
        ),
      ),
    );
  }
}
