import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:ui' as ui;

import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:aran/core/constants/app_constants.dart';
import 'package:aran/l10n/rescuelink_localizations.dart';

import '../../../../app/routes/app_router.dart';
import '../../home/models/rescue_user_profile_model.dart';
import '../../home/repositories/rescue_profile_repository.dart';
import '../models/disaster_contact.dart';

// ============================================================================
// DISASTER UPDATES SCREEN
// ============================================================================

/// Screen displaying official Sri Lankan disaster management contacts,
/// national emergency hotlines, and links to verified government portals.
class DisasterUpdatesScreen extends StatefulWidget {
  const DisasterUpdatesScreen({super.key});

  @override
  State<DisasterUpdatesScreen> createState() => _DisasterUpdatesScreenState();
}

class _DisasterUpdatesScreenState extends State<DisasterUpdatesScreen> {
  List<Map<String, dynamic>> _records = const <Map<String, dynamic>>[];
  bool _loading = true;
  bool _loadFailed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadDisasters());
  }

  /// Loads published disasters. With [showSpinner] false (pull-to-refresh),
  /// the current list stays visible while the request runs.
  Future<void> _loadDisasters({bool showSpinner = true}) async {
    if (!mounted) return;
    setState(() {
      if (showSpinner) _loading = true;
      _loadFailed = false;
    });
    try {
      final container = ProviderScope.containerOf(context, listen: false);
      final records = await container
          .read(disasterInformationApiRepositoryProvider)
          .list();
      if (!mounted) return;
      setState(() {
        _records = records;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
      });
    }
  }
  // ==========================================================================
  // ACTION HANDLERS
  // ==========================================================================

  /// Opens the native platform dialer with the phone number pre-filled.
  /// Never places a call automatically; requires the user's manual device action.
  Future<void> _makePhoneCall(
    String phoneNumber,
    RescueLinkLocalizations l10n,
  ) async {
    final cleanPhone = phoneNumber.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri(scheme: 'tel', path: cleanPhone);

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        _showFeedback(l10n.couldNotLaunchDialer(phoneNumber), l10n);
      }
    } catch (error) {
      if (mounted) {
        _showFeedback(l10n.dialerUnavailable(phoneNumber), l10n);
      }
    }
  }

  /// Opens verified official government websites in the external browser.
  Future<void> _openWebsite(String url, RescueLinkLocalizations l10n) async {
    final uri = Uri.parse(url);

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        _showFeedback(l10n.couldNotOpenWebsite(url), l10n);
      }
    } catch (error) {
      if (mounted) {
        _showFeedback(l10n.unableToOpenLink(url), l10n);
      }
    }
  }

  void _showFeedback(String message, RescueLinkLocalizations l10n) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: l10n.applyLocalizedStyle(const TextStyle()),
        ),
        backgroundColor: RescueLinkColors.navy,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Widget _disasterRecords(RescueLinkLocalizations l10n) {
    final language = l10n.language;
    if (_loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: CircularProgressIndicator(color: RescueLinkColors.teal),
        ),
      );
    }
    if (_loadFailed) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4F4),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFFFCDD2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.disasterInfoUnavailableTitle,
              style: l10n.applyLocalizedStyle(
                const TextStyle(
                  color: RescueLinkColors.navy,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.disasterInfoLoadError,
              style: l10n.applyLocalizedStyle(
                const TextStyle(color: Color(0xFF5A6B82), height: 1.35),
              ),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              key: const Key('disaster_updates_retry'),
              onPressed: _loadDisasters,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(
                l10n.retryButton,
                style: l10n.applyLocalizedStyle(const TextStyle()),
              ),
            ),
          ],
        ),
      );
    }
    if (_records.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(
          l10n.noDisasterInfo,
          style: l10n.applyLocalizedStyle(
            const TextStyle(color: Color(0xFF5A6B82), height: 1.35),
          ),
        ),
      );
    }

    String field(Map<String, dynamic> record, String prefix) {
      final key =
          '$prefix${language == 'Sinhala'
              ? 'Sinhala'
              : language == 'Tamil'
              ? 'Tamil'
              : 'English'}';
      return record[key]?.toString() ??
          record['${prefix}English']?.toString() ??
          '';
    }

    return Column(
      children: _records.map((record) {
        final publishedAt = DateTime.tryParse(
          record['publishedAt']?.toString() ?? '',
        );
        final expiresAt = DateTime.tryParse(
          record['expiresAt']?.toString() ?? '',
        );
        final publishedLabel = l10n.disasterPublished(
          publishedAt == null
              ? null
              : DateFormat('d MMM yyyy, hh:mm a').format(publishedAt.toLocal()),
        );
        final expiryLabel = expiresAt == null
            ? null
            : l10n.disasterValidUntil(
                DateFormat('d MMM yyyy, hh:mm a').format(expiresAt.toLocal()),
              );
        final title = field(record, 'title');
        final content = field(record, 'content');
        final source = record['sourceAttribution']?.toString();
        final category = record['category']?.toString();

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E9F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title.isEmpty ? l10n.disasterInfoFallbackTitle : title,
                style: l10n.applyLocalizedStyle(
                  const TextStyle(
                    color: RescueLinkColors.navy,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (category != null && category.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  category,
                  style: const TextStyle(
                    color: RescueLinkColors.teal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              if (content.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  content,
                  style: l10n.applyLocalizedStyle(
                    const TextStyle(color: Color(0xFF5A6B82), height: 1.35),
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                l10n.disasterSource(source),
                style: l10n.applyLocalizedStyle(
                  const TextStyle(
                    color: RescueLinkColors.navy,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                publishedLabel,
                style: l10n.applyLocalizedStyle(
                  const TextStyle(color: Color(0xFF5A6B82), fontSize: 12),
                ),
              ),
              if (expiryLabel != null) ...[
                const SizedBox(height: 3),
                Text(
                  expiryLabel,
                  style: l10n.applyLocalizedStyle(
                    const TextStyle(color: Color(0xFF5A6B82), fontSize: 12),
                  ),
                ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }

  // ==========================================================================
  // BUILD METHOD
  // ==========================================================================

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
          body: SafeArea(
            bottom: false,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  children: [
                    _topHeader(l10n),
                    Expanded(
                      child: RefreshIndicator(
                        color: RescueLinkColors.teal,
                        onRefresh: () => _loadDisasters(showSpinner: false),
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _disasterBanner(l10n),
                              const SizedBox(height: 22),
                              _disasterRecords(l10n),
                              const SizedBox(height: 18),
                              _sectionHeader(l10n),
                              const SizedBox(height: 14),
                              ...DisasterContact.defaultContacts.map(
                                (contact) => Padding(
                                  padding: const EdgeInsets.only(bottom: 14),
                                  child: _contactCard(contact, l10n),
                                ),
                              ),
                            ],
                          ),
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

  // ==========================================================================
  // TOP NAVIGATION HEADER
  // ==========================================================================

  Widget _topHeader(RescueLinkLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // White rounded back button with teal arrow
          Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              button: true,
              label: l10n.back,
              child: Tooltip(
                message: l10n.back,
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  elevation: 0,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE2E9F0)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF071B4D)
                                .withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        color: RescueLinkColors.teal,
                        size: 24,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Refresh button (mirrors the back button) for reloading updates
          Align(
            alignment: Alignment.centerRight,
            child: Tooltip(
              message: l10n.refreshUpdates,
              child: Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  key: const Key('disaster_updates_refresh'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: _loading ? null : _loadDisasters,
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFE2E9F0)),
                    ),
                    child: const Icon(
                      Icons.refresh_rounded,
                      color: RescueLinkColors.teal,
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Centered RescueLink LK branding
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                RescueLinkAssets.logo,
                width: 38,
                height: 38,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(
                    Icons.health_and_safety_rounded,
                    size: 34,
                    color: RescueLinkColors.teal,
                  );
                },
              ),
              const SizedBox(width: 8),
              const Flexible(
                child: Text.rich(
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
                          color: RescueLinkColors.teal,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // DISASTER UPDATES BANNER
  // ==========================================================================

  Widget _disasterBanner(RescueLinkLocalizations l10n) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bannerWidth = constraints.maxWidth;
        final bannerHeight = (bannerWidth * 0.40).clamp(142.0, 154.0);
        final isCompact = bannerWidth < 360;

        return Container(
          height: bannerHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              colors: [
                Color(0xFF061845),
                Color(0xFF015F73),
                Color(0xFF00969A),
                Color(0xFF00A9A4),
              ],
              stops: [0.0, 0.45, 0.85, 1.0],
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF071B4D).withValues(alpha: 0.15),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Stack(
              children: [
                // Right region: Transparent PNG artwork aligned to bottom-right
                Positioned(
                  right: 0,
                  bottom: 0,
                  top: 0,
                  child: Image.asset(
                    RescueLinkAssets.disasterUpdatesBannerArt,
                    fit: BoxFit.contain,
                    alignment: Alignment.bottomRight,
                  ),
                ),

                // Left region: Constrained heading area ensuring zero overlap
                Positioned(
                  left: 20,
                  top: 0,
                  bottom: 0,
                  width: (bannerWidth * 0.45).clamp(120.0, 175.0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      l10n.disasterUpdatesBannerTitle,
                      style: l10n.applyLocalizedStyle(
                        TextStyle(
                          color: Colors.white,
                          fontSize: l10n.isEnglish
                              ? (isCompact ? 22 : 23.5)
                              : (isCompact ? 19 : 21),
                          fontWeight: FontWeight.w900,
                          height: 1.15,
                          letterSpacing: -0.3,
                        ),
                        englishLetterSpacing: -0.3,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ==========================================================================
  // SECTION HEADER
  // ==========================================================================

  Widget _sectionHeader(RescueLinkLocalizations l10n) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: RescueLinkColors.mint,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: RescueLinkColors.teal.withValues(alpha: 0.25),
            ),
          ),
          child: const Icon(
            Icons.account_balance_rounded,
            color: RescueLinkColors.teal,
            size: 21,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            l10n.officialDisasterContacts,
            style: l10n.applyLocalizedStyle(
              const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: RescueLinkColors.navy,
                letterSpacing: -0.2,
              ),
              englishLetterSpacing: -0.2,
            ),
          ),
        ),
      ],
    );
  }

  // ==========================================================================
  // CONTACT CARD WIDGET
  // ==========================================================================

  Widget _contactCard(DisasterContact contact, RescueLinkLocalizations l10n) {
    final localizedName = l10n.disasterContactName(contact.index, contact.name);
    final localizedDesc = l10n.disasterContactDesc(
      contact.index,
      contact.description,
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8EFF5), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF071B4D).withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top row: Emblem on left, divider, details on right
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Organization Emblem / Logo Box
              SizedBox(
                width: 74,
                height: 74,
                child: Center(child: _buildContactLogo(contact)),
              ),

              // Thin vertical divider line
              Container(
                width: 1,
                height: 74,
                margin: const EdgeInsets.symmetric(horizontal: 14),
                color: const Color(0xFFE2E9F0),
              ),

              // Title, description, and phone number
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${contact.index} $localizedName',
                      style: l10n.applyLocalizedStyle(
                        const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: RescueLinkColors.navy,
                          height: 1.25,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      localizedDesc,
                      style: l10n.applyLocalizedStyle(
                        const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF5A6B82),
                          height: 1.35,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Phone row with teal icon and bold number
                    Row(
                      children: [
                        const Icon(
                          Icons.phone_rounded,
                          size: 17,
                          color: RescueLinkColors.teal,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            contact.displayPhone,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: RescueLinkColors.navy,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (contact.note != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        l10n.disasterContactNote(contact.index, contact.note!),
                        style: l10n.applyLocalizedStyle(
                          const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: RescueLinkColors.teal,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Bottom action buttons: "Call" & "Open Official Website"
          Row(
            children: [
              // 1. Call Button (Filled Teal)
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: FilledButton(
                    onPressed: () => _makePhoneCall(contact.dialNumber, l10n),
                    style: FilledButton.styleFrom(
                      backgroundColor: RescueLinkColors.darkTeal,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.phone_rounded, size: 17),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            l10n.callButton,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: l10n.applyLocalizedStyle(
                              const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 10),

              // 2. Open Official Website Button (Outlined Teal)
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: OutlinedButton(
                    onPressed: () => _openWebsite(contact.websiteUrl, l10n),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: RescueLinkColors.teal,
                      backgroundColor: Colors.white,
                      side: const BorderSide(
                        color: RescueLinkColors.teal,
                        width: 1.5,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.open_in_new_rounded, size: 16),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            l10n.openOfficialWebsite,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: l10n.applyLocalizedStyle(
                              const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // LOGO & EMBLEM BUILDERS
  // ==========================================================================

  /// Builds the official organization logo image with BoxFit.contain.
  /// Falls back gracefully to the illustrative vector emblem if the asset file is pending.
  Widget _buildContactLogo(DisasterContact contact) {
    return Image.asset(
      contact.logoAsset,
      width: 70,
      height: 70,
      fit: BoxFit.contain,
      alignment: Alignment.center,
      errorBuilder: (context, error, stackTrace) {
        return _buildEmblem(contact.emblemType);
      },
    );
  }

  Widget _buildEmblem(DisasterEmblemType type) {
    switch (type) {
      case DisasterEmblemType.dmc:
        return CustomPaint(
          size: const Size(64, 68),
          painter: _DmcEmblemPainter(),
        );

      case DisasterEmblemType.meteorology:
        return CustomPaint(
          size: const Size(64, 60),
          painter: _MeteorologyEmblemPainter(),
        );

      case DisasterEmblemType.irrigation:
        return CustomPaint(
          size: const Size(64, 56),
          painter: _IrrigationEmblemPainter(),
        );
    }
  }
}

// ============================================================================
// CUSTOM VECTOR ARTWORK PAINTERS
// ============================================================================

/// Paints the DMC emblem artwork matching the reference design:
/// National Sri Lankan crest on top, circular laurel wreath, tri-color inner shield with Sri Lanka silhouette, and "DMC" badge.
class _DmcEmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 + 3;

    // 1. Golden crest on top
    final goldPaint = Paint()
      ..color = const Color(0xFFD4AF37)
      ..style = PaintingStyle.fill;

    final crestPath = Path()
      ..moveTo(cx, 4)
      ..quadraticBezierTo(cx + 9, 8, cx + 8, 16)
      ..lineTo(cx - 8, 16)
      ..quadraticBezierTo(cx - 9, 8, cx, 4);
    canvas.drawPath(crestPath, goldPaint);

    // Inner detail of top crest
    final redPaint = Paint()
      ..color = const Color(0xFFB71C1C)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(cx, 12), 3, redPaint);

    // 2. Outer circular Laurel wreath ring (dark navy / black with golden leaves)
    final wreathPaint = Paint()
      ..color = const Color(0xFF1B2838)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5;
    canvas.drawCircle(Offset(cx, cy), 22, wreathPaint);

    // Laurel leaf accents around the ring
    final leafPaint = Paint()
      ..color = const Color(0xFFE5B834)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    for (int i = 0; i < 8; i++) {
      final angle = (i * 0.785) - 1.57;
      final lx = cx + 22 * (0.95 * (angle % 2 == 0 ? 1 : 0.9));
      final ly = cy + 22 * (0.95 * (angle % 2 == 0 ? 1 : 0.9));
      canvas.drawCircle(Offset(lx, ly), 1.5, leafPaint);
    }

    // 3. Inner blue circle
    final bluePaint = Paint()
      ..color = const Color(0xFF0D47A1)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(cx, cy), 18, bluePaint);

    // 4. Central warning triangle (Yellow/Orange)
    final trianglePaint = Paint()
      ..color = const Color(0xFFFF9800)
      ..style = PaintingStyle.fill;

    final trianglePath = Path()
      ..moveTo(cx, cy - 12)
      ..lineTo(cx + 12, cy + 9)
      ..lineTo(cx - 12, cy + 9)
      ..close();
    canvas.drawPath(trianglePath, trianglePaint);

    // 5. Sri Lankan island silhouette (cyan/blue inside triangle)
    final islandPaint = Paint()
      ..color = const Color(0xFF003366)
      ..style = PaintingStyle.fill;

    final islandPath = Path()
      ..moveTo(cx, cy - 6)
      ..quadraticBezierTo(cx + 4, cy - 2, cx + 3, cy + 3)
      ..quadraticBezierTo(cx, cy + 6, cx - 3, cy + 2)
      ..quadraticBezierTo(cx - 3, cy - 2, cx, cy - 6);
    canvas.drawPath(islandPath, islandPaint);

    // 6. "DMC" label text banner at the base
    final textPainter = TextPainter(
      text: const TextSpan(
        text: 'DMC',
        style: TextStyle(
          color: Color(0xFF071B4D),
          fontSize: 9.5,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.8,
        ),
      ),
      textDirection: ui.TextDirection.ltr,
    )..layout();

    textPainter.paint(
      canvas,
      Offset(cx - textPainter.width / 2, size.height - 11),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Paints the Department of Meteorology weather emblem:
/// Blue outlined cloud, rain drops, and vibrant yellow lightning bolt.
class _MeteorologyEmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 - 4;

    // Cloud outline
    final cloudPaint = Paint()
      ..color = const Color(0xFF1565C0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final cloudPath = Path()
      ..moveTo(cx - 18, cy + 6)
      ..cubicTo(cx - 26, cy + 6, cx - 26, cy - 10, cx - 14, cy - 10)
      ..cubicTo(cx - 12, cy - 24, cx + 12, cy - 24, cx + 15, cy - 10)
      ..cubicTo(cx + 26, cy - 10, cx + 26, cy + 6, cx + 18, cy + 6)
      ..close();

    canvas.drawPath(cloudPath, cloudPaint);

    // Yellow Lightning bolt
    final boltPaint = Paint()
      ..color = const Color(0xFFFFB300)
      ..style = PaintingStyle.fill;

    final boltStroke = Paint()
      ..color = const Color(0xFFFFA000)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final boltPath = Path()
      ..moveTo(cx + 2, cy - 2)
      ..lineTo(cx - 5, cy + 12)
      ..lineTo(cx, cy + 12)
      ..lineTo(cx - 4, cy + 24)
      ..lineTo(cx + 8, cy + 8)
      ..lineTo(cx + 3, cy + 8)
      ..close();

    canvas.drawPath(boltPath, boltPaint);
    canvas.drawPath(boltPath, boltStroke);

    // Rain drops (three blue diagonal drops)
    final rainPaint = Paint()
      ..color = const Color(0xFF1E88E5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(cx - 15, cy + 13),
      Offset(cx - 18, cy + 20),
      rainPaint,
    );
    canvas.drawLine(
      Offset(cx - 9, cy + 16),
      Offset(cx - 12, cy + 23),
      rainPaint,
    );
    canvas.drawLine(
      Offset(cx - 3, cy + 18),
      Offset(cx - 6, cy + 25),
      rainPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Paints the Department of Irrigation emblem:
/// Hydro dam structure with barrier walls and flowing reservoir water waves.
class _IrrigationEmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2 - 6;

    // Dam pillars and top barrier
    final damPaint = Paint()
      ..color = const Color(0xFF1E88E5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Main top wall
    canvas.drawLine(Offset(cx - 24, cy - 4), Offset(cx + 24, cy - 4), damPaint);

    // Left and right abutments
    canvas.drawLine(
      Offset(cx - 22, cy - 4),
      Offset(cx - 25, cy + 14),
      damPaint,
    );
    canvas.drawLine(
      Offset(cx + 22, cy - 4),
      Offset(cx + 25, cy + 14),
      damPaint,
    );

    // Spillway pillars
    final pillarPaint = Paint()
      ..color = const Color(0xFF1565C0)
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx - 8, cy + 6), width: 5, height: 16),
        const Radius.circular(2),
      ),
      pillarPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy + 6), width: 5, height: 16),
        const Radius.circular(2),
      ),
      pillarPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx + 8, cy + 6), width: 5, height: 16),
        const Radius.circular(2),
      ),
      pillarPaint,
    );

    // Flowing water waves at base
    final wavePaint1 = Paint()
      ..color = const Color(0xFF03A9F4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    final wavePath1 = Path()
      ..moveTo(cx - 24, cy + 16)
      ..quadraticBezierTo(cx - 16, cy + 12, cx - 8, cy + 16)
      ..quadraticBezierTo(cx, cy + 20, cx + 8, cy + 16)
      ..quadraticBezierTo(cx + 16, cy + 12, cx + 24, cy + 16);
    canvas.drawPath(wavePath1, wavePaint1);

    final wavePaint2 = Paint()
      ..color = const Color(0xFF29B6F6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    final wavePath2 = Path()
      ..moveTo(cx - 22, cy + 22)
      ..quadraticBezierTo(cx - 14, cy + 18, cx - 6, cy + 22)
      ..quadraticBezierTo(cx + 2, cy + 26, cx + 10, cy + 22)
      ..quadraticBezierTo(cx + 18, cy + 18, cx + 22, cy + 22);
    canvas.drawPath(wavePath2, wavePaint2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
