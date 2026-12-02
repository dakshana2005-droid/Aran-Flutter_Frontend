import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../l10n/volunteer_registration_l10n.dart';
import '../models/volunteer_registration_models.dart';
import 'volunteer_registration_chrome.dart';

/// Optional async camera discovery hook for testing.
typedef VolunteerAvailableCamerasLoader = Future<List<CameraDescription>>
    Function();

/// Optional controller factory hook for testing.
typedef VolunteerCameraControllerFactory = CameraController Function(
  CameraDescription description,
);

/// Live camera capture screen supporting both:
/// - Front-facing live face photo (`strictFrontCamera: true`, no gallery fallback)
/// - Rear-facing identity document photo (`VolunteerFaceCameraScreen.document`, no gallery fallback)
///
/// Enforces a capture -> preview -> confirm / retake flow before returning a
/// [VolunteerPickedImage]. Cancelling at any point pops `null`.
class VolunteerFaceCameraScreen extends StatefulWidget {
  final VolunteerRegistrationL10n l10n;
  final String? title;
  final String? instruction;
  final String fileNamePrefix;
  final CameraLensDirection preferredLensDirection;
  final bool strictFrontCamera;
  final bool isDocumentFrame;
  final VolunteerAvailableCamerasLoader? availableCamerasLoader;
  final VolunteerCameraControllerFactory? controllerFactory;

  const VolunteerFaceCameraScreen({
    super.key,
    required this.l10n,
    this.title,
    this.instruction,
    this.fileNamePrefix = 'face_photo',
    this.preferredLensDirection = CameraLensDirection.front,
    this.strictFrontCamera = true,
    this.isDocumentFrame = false,
    this.availableCamerasLoader,
    this.controllerFactory,
  });

  const VolunteerFaceCameraScreen.document({
    super.key,
    required this.l10n,
    required String this.title,
    required this.fileNamePrefix,
    this.availableCamerasLoader,
    this.controllerFactory,
  })  : instruction = null,
        preferredLensDirection = CameraLensDirection.back,
        strictFrontCamera = false,
        isDocumentFrame = true;

  @override
  State<VolunteerFaceCameraScreen> createState() =>
      _VolunteerFaceCameraScreenState();
}

class _VolunteerFaceCameraScreenState extends State<VolunteerFaceCameraScreen> {
  static const double _faceOvalWidth = 210;
  static const double _faceOvalHeight = 270;
  static const double _faceOvalRadius = 120;
  static const double _docFrameWidth = 290;
  static const double _docFrameHeight = 185;

  CameraController? _controller;
  bool _isInitializing = true;
  bool _isCapturing = false;
  bool _isDisposed = false;
  int _cameraSessionToken = 0;
  Uint8List? _capturedBytes;
  String? _errorMessage;

  bool get _isCameraReady {
    final controller = _controller;
    return !_isInitializing &&
        _errorMessage == null &&
        controller != null &&
        controller.value.isInitialized;
  }

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    final sessionToken = ++_cameraSessionToken;
    CameraController? controller;

    try {
      final loader = widget.availableCamerasLoader ?? availableCameras;
      final cameras = await loader();
      if (_isDisposed || !mounted || sessionToken != _cameraSessionToken) {
        return;
      }

      final selectedCamera = _selectCamera(cameras);
      if (selectedCamera == null) {
        setState(() {
          _isInitializing = false;
          _errorMessage = widget.strictFrontCamera
              ? widget.l10n.cameraFrontUnavailableError
              : widget.l10n.cameraDocumentUnavailableError;
        });
        return;
      }

      controller = widget.controllerFactory != null
          ? widget.controllerFactory!(selectedCamera)
          : CameraController(
              selectedCamera,
              ResolutionPreset.medium,
              enableAudio: false,
            );
      await controller.initialize();

      if (_isDisposed || !mounted || sessionToken != _cameraSessionToken) {
        await controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _isInitializing = false;
        _errorMessage = null;
      });
    } on CameraException catch (e) {
      await controller?.dispose();
      if (_isDisposed || !mounted || sessionToken != _cameraSessionToken) {
        return;
      }
      final isPermission = _isPermissionError(e.code, e.description);
      setState(() {
        _controller = null;
        _isInitializing = false;
        _errorMessage = isPermission
            ? (widget.strictFrontCamera
                ? widget.l10n.cameraPermissionDeniedError
                : widget.l10n.cameraDocumentPermissionDeniedError)
            : widget.l10n.cameraCaptureFailedError;
      });
    } catch (_) {
      await controller?.dispose();
      if (_isDisposed || !mounted || sessionToken != _cameraSessionToken) {
        return;
      }
      setState(() {
        _controller = null;
        _isInitializing = false;
        _errorMessage = widget.l10n.cameraCaptureFailedError;
      });
    }
  }

  CameraDescription? _selectCamera(List<CameraDescription> cameras) {
    if (cameras.isEmpty) return null;

    if (widget.strictFrontCamera) {
      for (final cam in cameras) {
        if (cam.lensDirection == CameraLensDirection.front) {
          return cam;
        }
      }
      // On desktop Web browsers (e.g. Edge), integrated webcams often report
      // `external` instead of `front`; reject `back` cameras while allowing `external` on Web.
      if (kIsWeb) {
        for (final cam in cameras) {
          if (cam.lensDirection == CameraLensDirection.external) {
            return cam;
          }
        }
      }
      return null;
    }

    for (final cam in cameras) {
      if (cam.lensDirection == widget.preferredLensDirection) {
        return cam;
      }
    }
    return cameras.first;
  }

  bool _isPermissionError(String code, [String? description]) {
    final text = '$code ${description ?? ''}'.toLowerCase();
    return text.contains('access') ||
        text.contains('permission') ||
        text.contains('denied') ||
        text.contains('notallowed');
  }

  @override
  void dispose() {
    _isDisposed = true;
    _cameraSessionToken++;
    final controller = _controller;
    _controller = null;
    controller?.dispose();
    super.dispose();
  }

  Future<void> _capturePhoto() async {
    final controller = _controller;
    if (_isCapturing ||
        _isInitializing ||
        controller == null ||
        !controller.value.isInitialized) {
      return;
    }

    setState(() {
      _isCapturing = true;
    });

    try {
      final file = await controller.takePicture();
      final bytes = await file.readAsBytes();
      if (!mounted || _isDisposed) return;
      if (bytes.isEmpty) {
        setState(() {
          _isCapturing = false;
          _errorMessage = widget.l10n.cameraCaptureFailedError;
        });
        return;
      }

      setState(() {
        _isCapturing = false;
        _capturedBytes = bytes;
      });
    } on CameraException catch (e) {
      if (!mounted || _isDisposed) return;
      final isPermission = _isPermissionError(e.code, e.description);
      setState(() {
        _isCapturing = false;
        _errorMessage = isPermission
            ? (widget.strictFrontCamera
                ? widget.l10n.cameraPermissionDeniedError
                : widget.l10n.cameraDocumentPermissionDeniedError)
            : widget.l10n.cameraCaptureFailedError;
      });
    } catch (_) {
      if (!mounted || _isDisposed) return;
      setState(() {
        _isCapturing = false;
        _errorMessage = widget.l10n.cameraCaptureFailedError;
      });
    }
  }

  Future<void> _handleRetake() async {
    if (_isInitializing || _isCapturing || _isDisposed) return;

    final previousController = _controller;
    setState(() {
      _capturedBytes = null;
      _controller = null;
      _isInitializing = true;
      _errorMessage = null;
    });

    // Dispose and reinitialize the camera so Flutter Web / mobile resume live
    // preview reliably across repeated retakes.
    await previousController?.dispose();
    if (_isDisposed || !mounted) return;
    await _initCamera();
  }

  void _handleConfirm() {
    final bytes = _capturedBytes;
    if (bytes == null || bytes.isEmpty) return;

    // Return the full uncropped captured image bytes; oval clipping is purely
    // for UI presentation on this screen.
    Navigator.of(context).pop(
      VolunteerPickedImage(
        bytes: bytes,
        fileName:
            '${widget.fileNamePrefix}_${DateTime.now().millisecondsSinceEpoch}.jpg',
        mimeType: 'image/jpeg',
      ),
    );
  }

  double _resolveLiveAspectRatio(
    BuildContext context,
    CameraController controller,
  ) {
    final raw = controller.value.aspectRatio;
    if (raw <= 0) {
      return widget.isDocumentFrame ? (4 / 3) : (3 / 4);
    }
    if (kIsWeb) {
      // camera_web reports display aspectRatio directly (width / height).
      return raw;
    }
    final isPortrait =
        MediaQuery.orientationOf(context) == Orientation.portrait;
    if (isPortrait && raw > 1.0) {
      return 1 / raw;
    }
    return raw;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = widget.l10n;
    final headerTitle = widget.title ?? l10n.liveFacePhotoTitle;
    final instructionText = widget.instruction ??
        (widget.isDocumentFrame
            ? l10n.cameraDocumentCaptureSubtitle
            : l10n.cameraCaptureSubtitle);
    final isPreviewing = _capturedBytes != null;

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
                    key: const Key('volunteer_camera_close_button'),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    tooltip: l10n.closeTooltip,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: Text(
                      headerTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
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
                child: _buildBody(context, l10n),
              ),
            ),
            if (_errorMessage == null)
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 192),
                child: isPreviewing
                    ? _buildPreviewControls(l10n)
                    : _buildShutterControls(l10n, instructionText),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildShutterControls(
    VolunteerRegistrationL10n l10n,
    String instructionText,
  ) {
    final canCapture = _isCameraReady && !_isCapturing;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            instructionText,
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
            onTap: canCapture ? _capturePhoto : null,
            child: Opacity(
              opacity: _isCameraReady ? 1.0 : 0.45,
              child: Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white,
                    width: 4,
                  ),
                  color: _isCapturing || !_isCameraReady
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
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewControls(VolunteerRegistrationL10n l10n) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Text(
            l10n.cameraPreviewInstruction,
            textAlign: TextAlign.center,
            style: l10n.applyStyle(
              const TextStyle(
                color: Color(0xFFD6E0EC),
                fontSize: 13.5,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton.icon(
                    key: const Key('volunteer_camera_retake_button'),
                    onPressed: _handleRetake,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(
                      l10n.retakeCameraPhotoButton,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white54),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: ElevatedButton.icon(
                    key: const Key('volunteer_camera_confirm_button'),
                    onPressed: _handleConfirm,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text(
                      l10n.confirmCameraPhotoButton,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: l10n.applyStyle(
                        const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: VolunteerRegPalette.brandTeal,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, VolunteerRegistrationL10n l10n) {
    if (_isInitializing) {
      return const CircularProgressIndicator(
        key: Key('volunteer_camera_loading_indicator'),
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
                key: const Key('volunteer_camera_error_text'),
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

    final capturedBytes = _capturedBytes;
    if (capturedBytes != null) {
      if (widget.isDocumentFrame) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: ClipRRect(
            key: const Key('volunteer_camera_captured_preview'),
            borderRadius: BorderRadius.circular(20),
            child: Image.memory(
              capturedBytes,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Container(
                width: 260,
                height: 220,
                color: const Color(0xFF132238),
                child: const Icon(
                  Icons.photo_camera_back_rounded,
                  color: VolunteerRegPalette.brandTeal,
                  size: 56,
                ),
              ),
            ),
          ),
        );
      }

      // Live Face Photo preview uses the exact same oval frame (210x270, radius 120,
      // teal border) and centered position as the live capture guide.
      return Container(
        key: const Key('volunteer_camera_captured_preview'),
        width: _faceOvalWidth,
        height: _faceOvalHeight,
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_faceOvalRadius),
          border: Border.all(
            color: VolunteerRegPalette.brandTeal.withValues(alpha: 0.85),
            width: 2.5,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_faceOvalRadius),
          child: Image.memory(
            capturedBytes,
            width: _faceOvalWidth,
            height: _faceOvalHeight,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            errorBuilder: (_, _, _) => Container(
              width: _faceOvalWidth,
              height: _faceOvalHeight,
              color: const Color(0xFF132238),
              child: const Icon(
                Icons.face_retouching_natural_rounded,
                color: VolunteerRegPalette.brandTeal,
                size: 56,
              ),
            ),
          ),
        ),
      );
    }

    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) {
      return const CircularProgressIndicator(
        key: Key('volunteer_camera_loading_indicator'),
        color: VolunteerRegPalette.brandTeal,
      );
    }

    // Avoid ClipRRect directly around CameraPreview on Flutter Web, as browser
    // HtmlElementView (<video>) clipping can render black frames in CanvasKit.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Stack(
        alignment: Alignment.center,
        children: [
          AspectRatio(
            aspectRatio: _resolveLiveAspectRatio(context, controller),
            child: KeyedSubtree(
              key: ValueKey<int>(_cameraSessionToken),
              child: CameraPreview(controller),
            ),
          ),
          IgnorePointer(
            child: Container(
              key: const Key('volunteer_camera_guide_frame'),
              width: widget.isDocumentFrame ? _docFrameWidth : _faceOvalWidth,
              height:
                  widget.isDocumentFrame ? _docFrameHeight : _faceOvalHeight,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(
                  widget.isDocumentFrame ? 16 : _faceOvalRadius,
                ),
                border: Border.all(
                  color: VolunteerRegPalette.brandTeal.withValues(alpha: 0.85),
                  width: 2.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
