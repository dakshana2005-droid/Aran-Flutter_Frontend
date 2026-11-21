
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

// =====================================
// RESCUELINK LK CAMERA SCREEN
// =====================================

class RescueCameraScreen extends StatefulWidget {
  const RescueCameraScreen({super.key});

  @override
  State<RescueCameraScreen> createState() =>
      _RescueCameraScreenState();
}

class _RescueCameraScreenState
    extends State<RescueCameraScreen> {
  CameraController? _controller;

  bool _takingPhoto = false;
  String? _errorMessage;

  static const Color teal = Color(0xFF00A0A0);
  static const Color navy = Color(0xFF002A50);

  @override
  void initState() {
    super.initState();
    _openCamera();
  }

  // =====================================
  // OPEN CAMERA AUTOMATICALLY
  // =====================================

  Future<void> _openCamera() async {
    CameraController? cameraController;

    try {
      final cameras = await availableCameras();

      if (cameras.isEmpty) {
        throw Exception(
          'No camera available on this device.',
        );
      }

      final selectedCamera = cameras.firstWhere(
        (camera) =>
            camera.lensDirection ==
            CameraLensDirection.back,
        orElse: () => cameras.first,
      );

      cameraController = CameraController(
        selectedCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await cameraController.initialize();

      if (!mounted) {
        await cameraController.dispose();
        return;
      }

      setState(() {
        _controller = cameraController;
        _errorMessage = null;
      });
    } catch (error) {
      await cameraController?.dispose();

      if (!mounted) return;

      setState(() {
        _errorMessage =
            'Unable to open camera.\n'
            'Please allow camera permission.\n$error';
      });
    }
  }

  // =====================================
  // CAPTURE PHOTO
  // =====================================

  Future<void> _capturePhoto() async {
    final controller = _controller;

    if (controller == null ||
        !controller.value.isInitialized ||
        _takingPhoto) {
      return;
    }

    setState(() {
      _takingPhoto = true;
    });

    try {
      final XFile photo =
          await controller.takePicture();

      final Uint8List imageBytes =
          await photo.readAsBytes();

      if (!mounted) return;

      // Return photo to Request Help screen.
      Navigator.of(context).pop(imageBytes);
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Photo capture failed: $error',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _takingPhoto = false;
        });
      }
    }
  }

  // =====================================
  // DISPOSE CAMERA
  // =====================================

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  // =====================================
  // CAMERA UI
  // =====================================

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    final isReady = controller != null &&
        controller.value.isInitialized;

    return Scaffold(
      backgroundColor: navy,
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        title: const Text(
          'Take a Photo',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: _errorMessage != null
                  ? Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        _errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                        ),
                      ),
                    )
                  : !isReady
                      ? const CircularProgressIndicator(
                          color: teal,
                        )
                      : AspectRatio(
                          aspectRatio:
                              controller.value.aspectRatio,
                          child: CameraPreview(
                            controller,
                          ),
                        ),
            ),
          ),

          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                height: 55,
                child: FilledButton.icon(
                  onPressed: isReady && !_takingPhoto
                      ? _capturePhoto
                      : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: teal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(14),
                    ),
                  ),
                  icon: _takingPhoto
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child:
                              CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(
                          Icons.camera_alt_rounded,
                          size: 26,
                        ),
                  label: const Text(
                    'Capture Photo',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
