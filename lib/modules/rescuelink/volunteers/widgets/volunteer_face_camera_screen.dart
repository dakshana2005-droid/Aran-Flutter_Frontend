import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import 'volunteer_registration_chrome.dart';

/// Front-facing live camera capture screen for VOL-05 Live Face Photo.
/// Intentionally enforces front-camera-only capture with no gallery fallback.
class VolunteerFaceCameraScreen extends StatefulWidget {
  final VolunteerRegistrationL10n l10n;

  const VolunteerFaceCameraScreen({
    super.key,
    required this.l10n,
  });

  @override
  State<VolunteerFaceCameraScreen> createState() =>
      _VolunteerFaceCameraScreenState();
}

class _VolunteerFaceCameraScreenState extends State<VolunteerFaceCameraScreen> {
  CameraController? _controller;
  bool _isInitializing = true;
  bool _isCapturing = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initFrontCamera();
  }

  Future<void> _initFrontCamera() async {
    try {
      final cameras = await availableCameras();
      CameraDescription? frontCamera;
      for (final cam in cameras) {
        if (cam.lensDirection == CameraLensDirection.front) {
          frontCamera = cam;
          break;
        }
      }

      if (frontCamera == null) {
        if (!mounted) return;
        setState(() {
          _isInitializing = false;
          _errorMessage = widget.l10n.cameraFrontUnavailableError;
        });
        return;
      }

      final controller = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _isInitializing = false;
      });
    } on CameraException catch (e) {
      if (!mounted) return;
      final lowerCode = e.code.toLowerCase();
      final isPermission = lowerCode.contains('access') ||
          lowerCode.contains('permission') ||
          lowerCode.contains('denied');
      setState(() {
        _isInitializing = false;
        _errorMessage = isPermission
            ? widget.l10n.cameraPermissionDeniedError
            : widget.l10n.cameraCaptureFailedError;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = widget.l10n.cameraCaptureFailedError;
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _capturePhoto() async {
    final controller = _controller;
    if (_isCapturing || controller == null || !controller.value.isInitialized) {
      return;
    }

    setState(() {
      _isCapturing = true;
    });

    try {
      final file = await controller.takePicture();
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        setState(() {
          _isCapturing = false;
          _errorMessage = widget.l10n.cameraCaptureFailedError;
        });
        return;
      }

      Navigator.of(context).pop(
        VolunteerPickedImage(
          bytes: bytes,
          fileName:
              'face_photo_${DateTime.now().millisecondsSinceEpoch}.jpg',
          mimeType: 'image/jpeg',
        ),
      );
    } on CameraException catch (e) {
      if (!mounted) return;
      final isPermission = e.code.toLowerCase().contains('access') ||
          e.code.toLowerCase().contains('permission');
      setState(() {
        _isCapturing = false;
        _errorMessage = isPermission
            ? widget.l10n.cameraPermissionDeniedError
            : widget.l10n.cameraCaptureFailedError;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isCapturing = false;
        _errorMessage = widget.l10n.cameraCaptureFailedError;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    return Scaffold(
      backgroundColor: const Color(0xFF0A1424),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    tooltip: l10n.closeTooltip,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: Text(
                      l10n.liveFacePhotoTitle,
                      textAlign: TextAlign.center,
                      style: l10n.applyStyle(
                        const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: Center(
                child: _buildBody(l10n),
              ),
            ),
            if (_errorMessage == null && !_isInitializing)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.cameraCaptureSubtitle,
                      textAlign: TextAlign.center,
                      style: l10n.applyStyle(
                        const TextStyle(
                          color: Color(0xFFD6E0EC),
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    GestureDetector(
                      key: const Key('volunteer_camera_shutter_button'),
                      onTap: _isCapturing ? null : _capturePhoto,
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: 4,
                          ),
                          color: _isCapturing
                              ? Colors.white38
                              : VolunteerRegPalette.brandTeal,
                        ),
                        child: _isCapturing
                            ? const Padding(
                                padding: EdgeInsets.all(20),
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.camera_alt_rounded,
                                color: Colors.white,
                                size: 30,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(VolunteerRegistrationL10n l10n) {
    if (_isInitializing) {
      return const CircularProgressIndicator(
        color: VolunteerRegPalette.brandTeal,
      );
    }

    if (_errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF132238),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.no_photography_rounded,
                color: Color(0xFFFCA5A5),
                size: 42,
              ),
              const SizedBox(height: 14),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: l10n.applyStyle(
                  const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white38),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(l10n.closeDialogButton),
              ),
            ],
          ),
        ),
      );
    }

    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          alignment: Alignment.center,
          children: [
            AspectRatio(
              aspectRatio: controller.value.aspectRatio == 0
                  ? 3 / 4
                  : 1 / controller.value.aspectRatio,
              child: CameraPreview(controller),
            ),
            IgnorePointer(
              child: Container(
                width: 210,
                height: 270,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(120),
                  border: Border.all(
                    color: VolunteerRegPalette.brandTeal.withValues(alpha: 0.85),
                    width: 2.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
