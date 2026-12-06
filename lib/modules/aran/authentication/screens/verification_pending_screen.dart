import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../models/registration_draft.dart';
import '../widgets/aran_logo.dart';
import '../../role_management/repositories/role_application_api_repository.dart';
import 'provider_approval_success_screen.dart';

/// Verification lifecycle states for an ARAN Service Provider application.
enum ProviderVerificationStatus {
  pending,
  approved,
  rejected;

  String get displayName {
    switch (this) {
      case ProviderVerificationStatus.pending:
        return 'Pending Approval';
      case ProviderVerificationStatus.approved:
        return 'Approved';
      case ProviderVerificationStatus.rejected:
        return 'Action Required';
    }
  }
}

/// Screen: Service Provider Admin Verification Pending Screen
///
/// Displays the post-registration verification pending state for Service Providers.
/// Prevents premature access to restricted provider features until genuine admin
/// review has confirmed identity documents (NIC) and specialization details.
///
/// Features:
/// - Official ARAN branding (Emblem and Tamil calligraphy wordmark).
/// - Top-left circular back navigation button.
/// - Professional document-review vector illustration with a clock indicator.
/// - Status pill badge reflecting actual server-confirmed status.
/// - Heading: "Verification in Progress" and supporting explanation.
/// - Rounded white Application Status card tracking 4 workflow stages:
///   1. Registration Submitted
///   2. Email Verification
///   3. Admin Verification
///   4. Account Activation
/// - Minimal non-intrusive debug preview label when backend API is pending.
class VerificationPendingScreen extends StatefulWidget {
  final RegistrationDraft? draft;
  final VoidCallback? onBackPressed;
  final VoidCallback? onCheckStatus;
  final VoidCallback? onBackToLogin;
  final VoidCallback? onResubmit;
  final VoidCallback? onActivateAccount;
  final VoidCallback? onPreviewApproved;
  final ProviderVerificationStatus initialStatus;
  final String? rejectionReason;
  final bool isGenuineVerification;
  final bool isEmailVerified;

  const VerificationPendingScreen({
    super.key,
    this.draft,
    this.onBackPressed,
    this.onCheckStatus,
    this.onBackToLogin,
    this.onResubmit,
    this.onActivateAccount,
    this.onPreviewApproved,
    this.initialStatus = ProviderVerificationStatus.pending,
    this.rejectionReason,
    this.isGenuineVerification = false,
    this.isEmailVerified = false,
  });

  @override
  State<VerificationPendingScreen> createState() =>
      _VerificationPendingScreenState();
}

class _VerificationPendingScreenState extends State<VerificationPendingScreen> {
  late ProviderVerificationStatus _status;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus;
    if (widget.isGenuineVerification) _loadStatus();
  }

  Future<void> _loadStatus() async {
    if (_checking) return;
    _checking = true;
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final repository = container.read(roleApplicationApiRepositoryProvider);
      final status = await repository.getProviderStatus();
      if (!mounted) return;
      if (status.applicationStatus == 'Approved') {
        final token = await container.read(authSessionServiceProvider).refreshSession();
        if (!mounted) return;
        if (token == null) {
          throw StateError('Unable to refresh the approved session.');
        }
      }
      if (status.applicationStatus == 'Approved' && !status.providerAccessEnabled && status.applicationId != null) {
        await _activateProvider(repository, status.applicationId!);
        return;
      }
      if (status.applicationId == null ||
          (status.applicationStatus == 'Rejected' &&
              status.identityVerificationStatus != 'Rejected')) {
        context.go(AppRoutes.aranHome);
        return;
      }
      setState(() {
        if (status.identityVerificationStatus == 'Rejected' ||
            status.identityVerificationStatus == 'CorrectionRequired') {
          _status = ProviderVerificationStatus.rejected;
        } else if (status.providerAccessEnabled) {
          _status = ProviderVerificationStatus.approved;
        } else {
          _status = ProviderVerificationStatus.pending;
        }
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Login could not be completed. Please try again.'),
      ));
    } finally {
      _checking = false;
    }
  }

  Future<void> _activateProvider(RoleApplicationApiRepository repository, String applicationId) async {
    RoleApplicationDto? application;
    for (var page = 1; page <= 100; page++) {
      final items = await repository.getMyApplications(page: page, pageSize: 100);
      for (final item in items) {
        if (item.applicationId == applicationId && item.roleCode == 'service_provider' && item.scope == 'nearfix' && item.status == 'Approved') application = item;
      }
      if (application != null || items.length < 100) break;
    }
    if (application?.experienceYears == null || application?.professionalDescription == null) throw StateError('Approved application details are unavailable.');
    final categories = await repository.getActiveProviderCategories();
    if (!mounted) return;
    final name = TextEditingController();
    final selected = <String>{};
    final choice = await showDialog<bool>(context: context, builder: (dialogContext) => StatefulBuilder(
      builder: (context, update) => AlertDialog(
        title: const Text('Activate provider profile'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, maxLength: 150, decoration: const InputDecoration(labelText: 'Display name')),
          const Text('Select active service categories:'),
          for (final category in categories) CheckboxListTile(
            title: Text(category['name']!), value: selected.contains(category['id']),
            onChanged: (checked) => update(() { if (checked == true) { selected.add(category['id']!); } else { selected.remove(category['id']); } }),
          ),
          if (categories.isEmpty) const Text('No active service categories are available.'),
        ])),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
          TextButton(onPressed: () { if (name.text.trim().isNotEmpty && selected.isNotEmpty) Navigator.pop(dialogContext, true); }, child: const Text('Activate'))],
      ),
    ));
    final displayName = name.text.trim();
    name.dispose();
    if (choice != true || !mounted) return;
    await repository.activateProvider(displayName: displayName, categoryIds: selected.toList(),
      experienceYears: application!.experienceYears!, description: application.professionalDescription!);
    final status = await repository.getProviderStatus();
    if (!mounted) return;
    if (!status.providerAccessEnabled) throw StateError('Provider activation was not confirmed.');
    setState(() => _status = ProviderVerificationStatus.approved);
  }

  void _handleBack() {
    if (widget.onBackPressed != null) {
      widget.onBackPressed!();
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go(AppRoutes.login);
      }
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _handlePreviewApproved() {
    if (!kDebugMode || widget.isGenuineVerification) return;
    if (widget.onPreviewApproved != null) {
      widget.onPreviewApproved!();
      return;
    }
    final session = ProviderApprovalSession.debugPreview(draft: widget.draft);
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(AppRoutes.providerApprovalSuccess, extra: session);
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => ProviderApprovalSuccessScreen(session: session),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppSpacing.maxContentWidth,
          ),
          child: Stack(
            children: [
              // 1. Background unified decoration
              Positioned.fill(
                child: Image.asset(
                  AppAssets.loginBackground,
                  fit: BoxFit.cover,
                  alignment: Alignment.center,
                  excludeFromSemantics: true,
                ),
              ),

              // 2. Main scrollable content
              SafeArea(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: AppSpacing.xs),

                      // Top-left circular Back button
                      Align(
                        alignment: Alignment.topLeft,
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.border.withValues(alpha: 0.8),
                              width: 1.2,
                            ),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x0C173B60),
                                blurRadius: 8,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: IconButton(
                            icon: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 18,
                              color: AppColors.darkNavy,
                            ),
                            tooltip: 'Back',
                            padding: EdgeInsets.zero,
                            onPressed: _handleBack,
                          ),
                        ),
                      ),

                      const SizedBox(height: 2.0),

                      // Official ARAN Emblem (No English ARAN wordmark)
                      const AranLogo(
                        height: 72.0,
                        fit: BoxFit.contain,
                        semanticLabel: 'ARAN Logo',
                      ),

                      const SizedBox(height: 4.0),

                      // Official Tamil Calligraphy Wordmark
                      Image.asset(
                        AppAssets.aranTamilWordmark,
                        width: 130.0,
                        fit: BoxFit.contain,
                        semanticLabel: 'அரண்',
                      ),

                      const SizedBox(height: AppSpacing.md),

                      // Document review illustration with clock indicator
                      _buildIllustration(),

                      const SizedBox(height: AppSpacing.md),

                      // Status Indicator Pill Badge
                      _buildStatusBadge(),

                      const SizedBox(height: AppSpacing.sm),

                      // Main Heading
                      Text(
                        _status == ProviderVerificationStatus.approved
                            ? 'Verification Approved'
                            : _status == ProviderVerificationStatus.rejected
                                ? 'Verification Requires Action'
                                : 'Verification in Progress',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.darkNavy,
                          fontSize: 24.0,
                          fontWeight: FontWeight.w800,
                          height: 1.2,
                          letterSpacing: -0.4,
                        ),
                      ),

                      const SizedBox(height: 8.0),

                      // Description
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12.0),
                        child: Text(
                          _status == ProviderVerificationStatus.approved
                              ? 'Your identity documents and service provider qualifications have been verified. Your account is ready for activation.'
                              : _status == ProviderVerificationStatus.rejected
                                  ? (widget.rejectionReason ??
                                      'Your application could not be approved with the provided documents. Please review the details and resubmit.')
                                  : 'Your application is awaiting review. Our admin team will review your identity documents and service provider details.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 14.0,
                            fontWeight: FontWeight.w400,
                            height: 1.4,
                          ),
                        ),
                      ),

                      const SizedBox(height: AppSpacing.lg),

                      // Application Status Card (Final main UI card on screen)
                      _buildApplicationStatusCard(),

                      if (widget.isGenuineVerification) ...[
                        const SizedBox(height: AppSpacing.lg),
                        ElevatedButton(onPressed: _status == ProviderVerificationStatus.approved
                          ? () => context.go(AppRoutes.nearfixProviderDashboard) : _loadStatus,
                          child: Text(_status == ProviderVerificationStatus.approved ? 'Open Provider Dashboard' : 'Check Status')),
                      ],

                      // Debug-only preview button and truthful notice when backend integration is unavailable
                      if (kDebugMode && !widget.isGenuineVerification) ...[
                        const SizedBox(height: AppSpacing.lg),
                        _buildDebugPreviewApprovedButton(),
                        const SizedBox(height: AppSpacing.sm),
                        const Text(
                          'Debug Preview • Backend verification pending integration — no real admin approval has occurred.',
                          key: Key('verification_pending_debug_notice'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.1,
                            height: 1.35,
                          ),
                        ),
                      ],

                      const SizedBox(height: AppSpacing.xl),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDebugPreviewApprovedButton() {
    return Semantics(
      button: true,
      label: 'Preview Approved Screen (Debug)',
      child: Container(
        width: double.infinity,
        height: 50.0,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14.0),
          gradient: const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [Color(0xFF397DBD), Color(0xFF28669E)],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x2828669E),
              blurRadius: 12.0,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: const Key('verification_pending_preview_approved_button'),
            onTap: _handlePreviewApproved,
            borderRadius: BorderRadius.circular(14.0),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0),
              child: Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        'Preview Approved Screen (Debug)',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15.0,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    SizedBox(width: 8.0),
                    Icon(
                      Icons.arrow_forward_rounded,
                      color: Colors.white,
                      size: 19.0,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Professional document-review vector illustration with a clock badge.
  Widget _buildIllustration() {
    return Container(
      width: 120.0,
      height: 120.0,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFF0F6FC),
        border: Border.all(
          color: const Color(0xFFD4DFEB),
          width: 2.0,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0C173B60),
            blurRadius: 14.0,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background soft document card
          Container(
            width: 58.0,
            height: 68.0,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8.0),
              border: Border.all(
                color: const Color(0xFFB0CBE5),
                width: 1.5,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0F173B60),
                  blurRadius: 6.0,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Top header bar (blue)
                Container(
                  height: 4.0,
                  width: 24.0,
                  decoration: BoxDecoration(
                    color: AppColors.actionBlue,
                    borderRadius: BorderRadius.circular(2.0),
                  ),
                ),
                // Text line 1
                Container(
                  height: 3.0,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD4DFEB),
                    borderRadius: BorderRadius.circular(2.0),
                  ),
                ),
                // Text line 2
                Container(
                  height: 3.0,
                  width: 32.0,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD4DFEB),
                    borderRadius: BorderRadius.circular(2.0),
                  ),
                ),
                // Text line 3 (badge area)
                Row(
                  children: [
                    Container(
                      width: 10.0,
                      height: 10.0,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE8F1FA),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.shield_outlined,
                        size: 7.0,
                        color: AppColors.actionBlue,
                      ),
                    ),
                    const SizedBox(width: 4.0),
                    Container(
                      height: 3.0,
                      width: 18.0,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD4DFEB),
                        borderRadius: BorderRadius.circular(2.0),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Clock indicator badge anchored on bottom right
          Positioned(
            right: 18.0,
            bottom: 18.0,
            child: Container(
              width: 32.0,
              height: 32.0,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _status == ProviderVerificationStatus.approved
                    ? AppColors.success
                    : _status == ProviderVerificationStatus.rejected
                        ? AppColors.error
                        : AppColors.orange,
                border: Border.all(
                  color: Colors.white,
                  width: 2.5,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x26173B60),
                    blurRadius: 6.0,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                _status == ProviderVerificationStatus.approved
                    ? Icons.check_rounded
                    : _status == ProviderVerificationStatus.rejected
                        ? Icons.close_rounded
                        : Icons.schedule_rounded,
                size: 18.0,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Status Pill Badge displaying current review stage.
  Widget _buildStatusBadge() {
    Color bgColor;
    Color borderColor;
    Color textColor;
    IconData icon;

    switch (_status) {
      case ProviderVerificationStatus.pending:
        bgColor = const Color(0xFFFFF4E5);
        borderColor = const Color(0xFFFFCC80);
        textColor = const Color(0xFFE65100);
        icon = Icons.hourglass_top_rounded;
        break;
      case ProviderVerificationStatus.approved:
        bgColor = const Color(0xFFE8F5E9);
        borderColor = const Color(0xFFA5D6A7);
        textColor = const Color(0xFF2E7D32);
        icon = Icons.check_circle_rounded;
        break;
      case ProviderVerificationStatus.rejected:
        bgColor = const Color(0xFFFFEBEE);
        borderColor = const Color(0xFFEF9A9A);
        textColor = const Color(0xFFC62828);
        icon = Icons.error_rounded;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999.0),
        border: Border.all(color: borderColor, width: 1.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15.0, color: textColor),
          const SizedBox(width: 6.0),
          Flexible(
            child: Text(
              _status.displayName,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: textColor,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Rounded white Application Status card containing the 4 review stages:
  /// 1. Registration Submitted
  /// 2. Email Verification
  /// 3. Admin Verification
  /// 4. Account Activation
  Widget _buildApplicationStatusCard() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: AppColors.border,
          width: 1.2,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A173B60),
            blurRadius: 10.0,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Application Status',
            style: TextStyle(
              color: AppColors.darkNavy,
              fontSize: 16.0,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 16.0),

          // Stage 1: Registration Submitted (Always completed once reaching here)
          _buildStageRow(
            stageNumber: 1,
            title: 'Registration Submitted',
            subtitle: 'Personal & specialization details submitted.',
            state: _StageState.completed,
            isLast: false,
          ),

          // Stage 2: Email Verification
          _buildStageRow(
            stageNumber: 2,
            title: 'Email Verification',
            subtitle: widget.isEmailVerified
                ? 'Email address verified successfully.'
                : (widget.isGenuineVerification
                    ? 'Email verification pending.'
                    : 'Email verification pending backend integration.'),
            state: widget.isEmailVerified
                ? _StageState.completed
                : _StageState.pending,
            isLast: false,
          ),

          // Stage 3: Admin Verification
          _buildStageRow(
            stageNumber: 3,
            title: 'Admin Verification',
            subtitle: _status == ProviderVerificationStatus.approved
                ? 'Identity documents and credentials verified.'
                : _status == ProviderVerificationStatus.rejected
                    ? 'Documents could not be verified by admin.'
                    : 'NIC identity documents & credentials under review.',
            state: _status == ProviderVerificationStatus.approved
                ? _StageState.completed
                : _status == ProviderVerificationStatus.rejected
                    ? _StageState.rejected
                    : _StageState.pending,
            isLast: false,
          ),

          // Stage 4: Account Activation
          _buildStageRow(
            stageNumber: 4,
            title: 'Account Activation',
            subtitle: _status == ProviderVerificationStatus.approved
                ? 'Account authorized for service provider requests.'
                : 'Pending admin document verification.',
            state: _status == ProviderVerificationStatus.approved
                ? _StageState.completed
                : _StageState.inactive,
            isLast: true,
          ),
        ],
      ),
    );
  }

  /// Single stage row within the application status tracker.
  Widget _buildStageRow({
    required int stageNumber,
    required String title,
    required String subtitle,
    required _StageState state,
    required bool isLast,
  }) {
    Widget indicator;
    Color titleColor = AppColors.darkNavy;
    FontWeight titleWeight = FontWeight.w600;

    switch (state) {
      case _StageState.completed:
        indicator = Container(
          width: 24.0,
          height: 24.0,
          decoration: const BoxDecoration(
            color: Color(0xFFE8F5E9),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.check_rounded,
            size: 16.0,
            color: AppColors.success,
          ),
        );
        break;
      case _StageState.pending:
        indicator = Container(
          width: 24.0,
          height: 24.0,
          decoration: const BoxDecoration(
            color: Color(0xFFFFF4E5),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.schedule_rounded,
            size: 15.0,
            color: AppColors.orange,
          ),
        );
        titleWeight = FontWeight.w700;
        break;
      case _StageState.rejected:
        indicator = Container(
          width: 24.0,
          height: 24.0,
          decoration: const BoxDecoration(
            color: Color(0xFFFFEBEE),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: const Icon(
            Icons.close_rounded,
            size: 16.0,
            color: AppColors.error,
          ),
        );
        titleColor = AppColors.error;
        titleWeight = FontWeight.w700;
        break;
      case _StageState.inactive:
        indicator = Container(
          width: 24.0,
          height: 24.0,
          decoration: BoxDecoration(
            color: Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFFC4D5E5),
              width: 1.5,
            ),
          ),
          alignment: Alignment.center,
          child: Container(
            width: 8.0,
            height: 8.0,
            decoration: const BoxDecoration(
              color: Color(0xFFC4D5E5),
              shape: BoxShape.circle,
            ),
          ),
        );
        titleColor = AppColors.secondaryText;
        break;
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Column with indicator and connector line
          Column(
            children: [
              indicator,
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2.0,
                    margin: const EdgeInsets.symmetric(vertical: 4.0),
                    color: state == _StageState.completed
                        ? const Color(0xFFA5D6A7)
                        : const Color(0xFFE2EAF2),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14.0),

          // Content
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0.0 : 18.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 14.5,
                      fontWeight: titleWeight,
                    ),
                  ),
                  const SizedBox(height: 2.0),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      color: AppColors.secondaryText,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _StageState { completed, pending, rejected, inactive }
