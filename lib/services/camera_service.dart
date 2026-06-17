import 'dart:io';
import 'package:camera/camera.dart';
import 'package:camera/camera.dart' as cam;
import '../core/utils/logger.dart';
import 'permission_service.dart';

/// Service for camera operations
/// Handles camera initialization, capture, and cleanup
class CameraService {
  static final CameraService _instance = CameraService._internal();
  final PermissionService _permissionService = PermissionService();

  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _isInitialized = false;

  factory CameraService() {
    return _instance;
  }

  CameraService._internal();

  /// Initialize camera
  /// Returns true if successful, false otherwise
  Future<bool> initialize() async {
    try {
      // Check permission
      final hasPermission = await _permissionService.requestCameraPermission();
      if (!hasPermission) {
        logger.w('Camera permission denied');
        return false;
      }

      // Get available cameras
      try {
        final cameraInfo = await cam.availableCameras();
        _cameras = cameraInfo;
        if (_cameras == null || _cameras!.isEmpty) {
          logger.e('No cameras available');
          return false;
        }
      } catch (e) {
        logger.e('Error getting available cameras: $e');
        return false;
      }

      // Initialize with back camera
      final backCamera = _cameras!.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => _cameras!.first,
      );

      _controller = CameraController(
        backCamera,
        ResolutionPreset.high,
        enableAudio: false,
      );

      await _controller!.initialize();
      _isInitialized = true;
      logger.i('Camera initialized successfully');
      return true;
    } catch (e) {
      logger.e('Error initializing camera: $e');
      return false;
    }
  }

  /// Get camera controller
  CameraController? get controller {
    if (!_isInitialized || _controller == null) {
      logger.w('Camera not initialized');
      return null;
    }
    return _controller!;
  }

  /// Check if camera is initialized
  bool get isInitialized => _isInitialized && _controller != null;

  /// Get available cameras
  List<CameraDescription>? get availableCameras => _cameras;

  /// Enable flash
  Future<void> enableFlash() async {
    try {
      if (_controller != null) {
        await _controller!.setFlashMode(FlashMode.always);
        logger.i('Flash enabled');
      }
    } catch (e) {
      logger.e('Error enabling flash: $e');
    }
  }

  /// Disable flash
  Future<void> disableFlash() async {
    try {
      if (_controller != null) {
        await _controller!.setFlashMode(FlashMode.off);
        logger.i('Flash disabled');
      }
    } catch (e) {
      logger.e('Error disabling flash: $e');
    }
  }

  /// Take picture and save to file
  Future<File?> takePicture(String outputPath) async {
    try {
      if (_controller == null || !_isInitialized) {
        logger.e('Camera not initialized');
        return null;
      }

      final image = await _controller!.takePicture();
      final file = File(image.path);

      // Copy to output path if different
      if (image.path != outputPath) {
        await file.copy(outputPath);
      }

      logger.i('Picture taken and saved to: $outputPath');
      return File(outputPath);
    } catch (e) {
      logger.e('Error taking picture: $e');
      return null;
    }
  }

  /// Set flash mode
  Future<void> setFlashMode(FlashMode mode) async {
    try {
      if (_controller != null) {
        await _controller!.setFlashMode(mode);
        logger.i('Flash mode set to: $mode');
      }
    } catch (e) {
      logger.e('Error setting flash mode: $e');
    }
  }

  /// Set exposure mode
  Future<void> setExposureMode(ExposureMode mode) async {
    try {
      if (_controller != null) {
        await _controller!.setExposureMode(mode);
        logger.i('Exposure mode set to: $mode');
      }
    } catch (e) {
      logger.e('Error setting exposure mode: $e');
    }
  }

  /// Set focus mode
  Future<void> setFocusMode(FocusMode mode) async {
    try {
      if (_controller != null) {
        await _controller!.setFocusMode(mode);
        logger.i('Focus mode set to: $mode');
      }
    } catch (e) {
      logger.e('Error setting focus mode: $e');
    }
  }

  /// Pause camera preview
  Future<void> pausePreview() async {
    try {
      if (_controller != null) {
        await _controller!.pausePreview();
        logger.i('Camera preview paused');
      }
    } catch (e) {
      logger.e('Error pausing preview: $e');
    }
  }

  /// Resume camera preview
  Future<void> resumePreview() async {
    try {
      if (_controller != null) {
        await _controller!.resumePreview();
        logger.i('Camera preview resumed');
      }
    } catch (e) {
      logger.e('Error resuming preview: $e');
    }
  }

  /// Dispose camera resources
  Future<void> dispose() async {
    try {
      if (_controller != null) {
        await _controller!.dispose();
        _controller = null;
        _isInitialized = false;
        logger.i('Camera disposed');
      }
    } catch (e) {
      logger.e('Error disposing camera: $e');
    }
  }
}
