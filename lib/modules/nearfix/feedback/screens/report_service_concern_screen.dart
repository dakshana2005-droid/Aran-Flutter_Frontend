import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/routes/app_router.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/nearfix_localizations.dart';
import '../../bookings/models/customer_chat.dart';
import '../../bookings/repositories/booking_repository.dart';
import '../../bookings/screens/booking_summary_screen.dart';
import '../../home/screens/nearfix_home_screen.dart';
import '../../home/widgets/customer_information_page.dart';
import '../models/service_concern.dart';
import '../repositories/service_concern_repository.dart';

typedef PickConcernPhotos = Future<List<XFile>> Function(
  ImageSource source,
  int remaining,
);

Future<List<XFile>> _pickPhotos(ImageSource source, int remaining) async {
  final picker = ImagePicker();
  if (!picker.supportsImageSource(source)) {
    throw UnsupportedError('Photo source');
  }
  if (source == ImageSource.gallery && remaining > 1) {
    return picker.pickMultiImage(limit: remaining, requestFullMetadata: false);
  }
  final photo = await picker.pickImage(
    source: source,
    requestFullMetadata: false,
  );
  return photo == null ? [] : [photo];
}

class ReportServiceConcernScreen extends StatefulWidget {
  const ReportServiceConcernScreen({
    super.key,
    required this.bookingId,
    required this.customerId,
    required this.providerId,
    this.pickPhotos = _pickPhotos,
  });

  final String bookingId;
  final String customerId;
  final String providerId;
  final PickConcernPhotos pickPhotos;

  @override
  State<ReportServiceConcernScreen> createState() =>
      _ReportServiceConcernScreenState();
}

class _ReportServiceConcernScreenState
    extends State<ReportServiceConcernScreen> {
  final _description = TextEditingController();
  final _draftId = ServiceConcernRepository.newDraftId();
  final _photos = <ConcernPhoto>[];
  ServiceConcernType? _type;
  bool _showErrors = false;
  bool _picking = false;
  bool _submitting = false;
  bool _confirmingExit = false;
  String? _attachmentError;
  String? _submissionError;

  bool get _dirty =>
      _type != null || _description.text.isNotEmpty || _photos.isNotEmpty;
  bool get _available {
    final booking = BookingRepository.getBookingById(widget.bookingId);
    return booking != null &&
        widget.customerId == CustomerChatSession.id &&
        booking.providerId == widget.providerId &&
        ServiceConcernRepository.canReport(booking);
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  void _returnToCompletion() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      GoRouter.maybeOf(context)?.go(
        '/nearfix/bookings/completion?id=${Uri.encodeComponent(widget.bookingId)}',
      );
    }
  }

  Future<void> _back() async {
    if (_confirmingExit || _submitting || _picking) return;
    if (!_dirty) {
      _returnToCompletion();
      return;
    }
    _confirmingExit = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const NearFixCustomerText('Discard Concern?'),
        content: const NearFixCustomerText(
          'Your unsaved concern details will be lost.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const NearFixCustomerText('Continue Editing'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const NearFixCustomerText('Discard'),
          ),
        ],
      ),
    );
    _confirmingExit = false;
    if (mounted && discard == true) _returnToCompletion();
  }

  Future<void> _choosePhotos() async {
    if (_picking ||
        _submitting ||
        _photos.length >= ConcernPhoto.maximumCount) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _picking = true;
      _attachmentError = null;
    });
    try {
      final source = await showModalBottomSheet<ImageSource>(
        context: context,
        showDragHandle: true,
        builder: (sheet) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const NearFixCustomerText('Take Photo'),
                onTap: () => Navigator.pop(sheet, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const NearFixCustomerText('Choose from Gallery'),
                onTap: () => Navigator.pop(sheet, ImageSource.gallery),
              ),
              TextButton(
                onPressed: () => Navigator.pop(sheet),
                child: const NearFixCustomerText('Cancel'),
              ),
            ],
          ),
        ),
      );
      if (!mounted || source == null) return;
      final remaining = ConcernPhoto.maximumCount - _photos.length;
      final files = await widget.pickPhotos(source, remaining);
      if (!mounted) return;
      final selected = <ConcernPhoto>[];
      String? error;
      for (final file in files) {
        if (selected.length >= remaining) {
          error = 'You can attach up to 5 photos.';
          break;
        }
        try {
          selected.add(await ConcernPhoto.fromFile(file));
        } on ConcernPhotoError catch (problem) {
          error = problem == ConcernPhotoError.tooLarge
              ? 'Each photo must be 5 MB or smaller.'
              : 'Choose a valid JPG, JPEG or PNG photo.';
        }
        if (!mounted) return;
      }
      setState(() {
        _photos.addAll(selected);
        _attachmentError = error;
      });
    } on UnsupportedError {
      if (mounted) {
        setState(
          () => _attachmentError =
              'This photo source is unavailable on this device.',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _attachmentError = 'Could not open photos. Check camera or gallery permissions and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _submit() async {
    if (_submitting || _picking) return;
    final type = _type;
    setState(() {
      _showErrors = true;
      _submissionError = null;
    });
    if (type == null || _description.text.trim().isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    if (!BookingRepository.isDemoMode) {
      try {
        final container = ProviderScope.containerOf(context, listen: false);
        final api = container.read(nearFixBookingApiRepositoryProvider);
        final jobs = await api.getJobs();
        final job = jobs
            .where((j) => j['bookingId']?.toString() == widget.bookingId)
            .firstOrNull;
        await api.submitComplaint(
          idempotencyKey: _draftId,
          category: type.name,
          description: _description.text.trim(),
          jobId: job?['jobId']?.toString(),
        );
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _submitting = false;
          _submissionError =
              'Could not submit the concern to the backend. Please try again.';
        });
        return;
      }
    }
    final saved = ServiceConcernRepository.save(
      draftId: _draftId,
      bookingId: widget.bookingId,
      customerId: widget.customerId,
      providerId: widget.providerId,
      type: type,
      description: _description.text,
      photos: _photos,
    );
    if (saved == null) {
      setState(() {
        _submitting = false;
        _submissionError =
            'Could not save the concern. Check the booking and try again.';
      });
      return;
    }
    if (!mounted) return;
    final viewBooking = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => PopScope(
        canPop: false,
        child: AlertDialog(
          title: const NearFixCustomerText('Concern Saved (Demo)'),
          content: const NearFixCustomerText(
            'Your concern has been saved locally. It has not been sent to the support team.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const NearFixCustomerText('View My Booking'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const NearFixCustomerText('Back to Home'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || viewBooking == null) return;
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(
        viewBooking
            ? '/nearfix/bookings/summary?id=${Uri.encodeComponent(saved.bookingId)}'
            : '/nearfix/home',
      );
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(
          builder: (_) => viewBooking
              ? BookingSummaryScreen(bookingId: saved.bookingId)
              : const NearfixHomeScreen(),
        ),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final available = _available;
    return PopScope(
      canPop: !_dirty && !_picking && !_submitting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: CustomerInformationPage(
        title: 'Report a Service Concern',
        onBack: _back,
        children: [
          if (!available)
            const NearFixCustomerText('Booking unavailable.')
          else ...[
            const Center(child: _ConcernEmblem()),
            const SizedBox(height: 6),
            const NearFixCustomerText(
              'Report a Concern',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppTheme.darkNavy,
              ),
            ),
            const SizedBox(height: 6),
            const NearFixCustomerText(
              'Having an issue with the service? Let us know by describing your concern below.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            const CustomerSectionTitle('Type of Concern'),
            RadioGroup<ServiceConcernType>(
              groupValue: _type,
              onChanged: (value) => setState(() => _type = value),
              child: Column(
                children: [
                  for (final type in ServiceConcernType.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: RadioListTile<ServiceConcernType>(
                        key: ValueKey('concern_type_${type.name}'),
                        value: type,
                        enabled: !_submitting,
                        selected: _type == type,
                        activeColor: AppTheme.primaryOrange,
                        fillColor: WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.selected)
                              ? AppTheme.primaryOrange
                              : const Color(0xFF64748B),
                        ),
                        tileColor: Colors.white,
                        selectedTileColor: const Color(0xFFFFEDD5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: BorderSide(
                            color: _type == type
                                ? AppTheme.primaryOrange
                                : const Color(0xFFE2E8F0),
                          ),
                        ),
                        title: NearFixCustomerText(
                          type.label,
                          style: TextStyle(
                            color: AppTheme.darkNavy,
                            fontWeight: _type == type
                                ? FontWeight.w800
                                : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (_showErrors && _type == null)
              const _ConcernError('Select a concern type.'),
            if (_type == ServiceConcernType.safety)
              const CustomerInfoCard(
                highlight: true,
                child: NearFixCustomerText(
                  'If anyone is in immediate danger, move to safety if you can and contact local emergency services now.',
                ),
              ),
            const CustomerSectionTitle('Describe the Issue'),
            TextField(
              key: const ValueKey('concern_description'),
              controller: _description,
              enabled: !_submitting,
              onChanged: (_) => setState(() {}),
              minLines: 3,
              maxLines: 6,
              maxLength: 500,
              style: const TextStyle(fontFamilyFallback: ['NearFixNotoTamil']),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                hintText: context.customerLabel(
                  'Please provide details about the issue...',
                ),
                errorText: _showErrors && _description.text.trim().isEmpty
                    ? context.customerLabel(
                        'Describe your concern before submitting.',
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const CustomerSectionTitle('Add Photos / Attachments (Optional)'),
            CustomPaint(
              foregroundPainter: const _DashedOutline(),
              child: Material(
                color: const Color(0xFFFFF7ED),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  key: const ValueKey('concern_add_photos'),
                  onTap:
                      _picking ||
                          _submitting ||
                          _photos.length == ConcernPhoto.maximumCount
                      ? null
                      : _choosePhotos,
                  borderRadius: BorderRadius.circular(12),
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Column(
                      children: [
                        CustomerInfoIcon(Icons.add_photo_alternate_outlined),
                        SizedBox(height: 6),
                        NearFixCustomerText(
                          'Tap to upload photos',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        NearFixCustomerText(
                          'JPG, PNG up to 5MB (Max 5 files)',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${context.customerLabel('Selected photos')}: ${_photos.length}/${ConcernPhoto.maximumCount}',
            ),
            if (_picking) const LinearProgressIndicator(),
            if (_attachmentError case final error?) _ConcernError(error),
            if (_photos.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final photo in _photos)
                      Stack(
                        alignment: Alignment.topRight,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.memory(
                              photo.bytes,
                              width: 80,
                              height: 80,
                              fit: BoxFit.cover,
                              cacheWidth: 160,
                              semanticLabel: context.customerLabel(
                                'Attached photo',
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: context.customerLabel('Remove photo'),
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.white,
                            ),
                            onPressed: _picking || _submitting
                                ? null
                                : () => setState(() {
                                    _photos.remove(photo);
                                    _attachmentError = null;
                                  }),
                            icon: const Icon(Icons.close, size: 18),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            if (_submissionError case final error?) _ConcernError(error),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                key: const ValueKey('submit_service_concern'),
                onPressed: _submitting || _picking ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  disabledBackgroundColor: Colors.transparent,
                  padding: EdgeInsets.zero,
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Ink(
                  height: 44,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFCD4100), Color(0xFFA76200)],
                    ),
                  ),
                  child: const Center(
                    child: NearFixCustomerText(
                      'Submit Concern',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ConcernError extends StatelessWidget {
  const _ConcernError(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: NearFixCustomerText(
        message,
        style: const TextStyle(color: Color(0xFFB91C1C)),
      ),
    ),
  );
}

class _ConcernEmblem extends StatelessWidget {
  const _ConcernEmblem();

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: SizedBox(
      width: 100,
      height: 66,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 8,
            left: 8,
            child: Icon(Icons.auto_awesome, color: Color(0xFFF59E0B), size: 16),
          ),
          Positioned(
            right: 6,
            bottom: 10,
            child: Icon(Icons.circle, color: AppTheme.primaryOrange, size: 6),
          ),
          CircleAvatar(
            radius: 28,
            backgroundColor: AppTheme.primaryOrange,
            foregroundColor: Colors.white,
            child: ServiceConcernShield(),
          ),
        ],
      ),
    ),
  );
}

class ServiceConcernShield extends StatelessWidget {
  const ServiceConcernShield({super.key});

  @override
  Widget build(BuildContext context) => const Stack(
    alignment: Alignment.center,
    children: [
      Icon(Icons.shield_outlined, size: 28),
      Icon(Icons.priority_high, size: 13),
    ],
  );
}

class _DashedOutline extends CustomPainter {
  const _DashedOutline();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          const Radius.circular(12),
        ),
      );
    final paint = Paint()
      ..color = AppTheme.primaryOrange
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final metric in path.computeMetrics()) {
      for (double offset = 0; offset < metric.length; offset += 10) {
        canvas.drawPath(metric.extractPath(offset, offset + 6), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutline oldDelegate) => false;
}

void openServiceConcern(
  BuildContext context,
  String bookingId,
  String providerId,
) {
  final page = ReportServiceConcernScreen(
    bookingId: bookingId,
    customerId: CustomerChatSession.id,
    providerId: providerId,
  );
  final router = GoRouter.maybeOf(context);
  if (router != null) {
    router.push<void>(
      '/nearfix/bookings/concern?id=${Uri.encodeComponent(bookingId)}',
      extra: (customerId: page.customerId, providerId: providerId),
    );
  } else {
    openCustomerPage<void>(context, page);
  }
}
