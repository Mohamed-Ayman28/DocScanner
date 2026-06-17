import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:camera/camera.dart';
import 'package:image_picker/image_picker.dart';
import 'package:logger/logger.dart';
import '../services/camera_service.dart';
import '../services/permission_service.dart';
import '../services/file_service.dart';

/// ViewModel for managing camera operations
/// Handles camera initialization, image capture, and preview management
class CameraViewModel extends ChangeNotifier {
  final CameraService _cameraService = CameraService();
  final PermissionService _permissionService = PermissionService();
  final FileService _fileService = FileService();
  final Logger _logger = Logger();
  final ImagePicker _imagePicker = ImagePicker();

  CameraController? _cameraController;
  bool _isInitialized = false;
  bool _isFlashEnabled = false;
  bool _isProcessing = false;
  String? _errorMessage;
  File? _capturedImage;
  FlashMode _flashMode = FlashMode.auto;
  ExposureMode _exposureMode = ExposureMode.auto;

  // Getters
  CameraController? get cameraController => _cameraController;
  bool get isInitialized => _isInitialized;
  bool get isFlashEnabled => _isFlashEnabled;
  bool get isProcessing => _isProcessing;
  String? get errorMessage => _errorMessage;
  File? get capturedImage => _capturedImage;
  FlashMode get flashMode => _flashMode;
  ExposureMode get exposureMode => _exposureMode;

  /// Initialize camera with permission checks
  Future<bool> initializeCamera() async {
    try {
      _errorMessage = null;
      _isProcessing = true;
      notifyListeners();

      // Request camera permission
      final hasPermission = await _permissionService.requestCameraPermission();
      if (!hasPermission) {
        _errorMessage = 'Camera permission denied';
        _logger.w(_errorMessage);
        _isProcessing = false;
        notifyListeners();
        return false;
      }

      // Initialize camera service
      await _cameraService.initialize();
      _cameraController = _cameraService.controller;
      _isInitialized = true;

      _logger.i('Camera initialized successfully');
      return true;
    } catch (e) {
      _errorMessage = 'Failed to initialize camera: $e';
      _logger.e(_errorMessage);
    } finally {
      _isProcessing = false;
      notifyListeners();
    }

    return false;
  }

  /// Take a picture and save it
  Future<File?> takePicture() async {
    try {
      if (!_isInitialized || _cameraController == null) {
        _errorMessage = 'Camera not initialized';
        _logger.w(_errorMessage);
        notifyListeners();
        return null;
      }

      _isProcessing = true;
      _errorMessage = null;
      notifyListeners();

      // Generate output path
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final outputPath =
          '${(await _fileService.getTemporaryDirectory()).path}/temp_$timestamp.jpg';

      // Capture image
      final image = await _cameraService.takePicture(outputPath);

      if (image == null || !await image.exists()) {
        _errorMessage = 'Failed to capture image';
        _logger.e(_errorMessage);
        notifyListeners();
        return null;
      }

      _capturedImage = image;
      _logger.i('Picture captured: ${image.path}');
      return image;
    } catch (e) {
      _errorMessage = 'Error taking picture: $e';
      _logger.e(_errorMessage);
    } finally {
      _isProcessing = false;
      notifyListeners();
    }

    return null;
  }

  /// Pick an image from gallery
  Future<File?> pickImageFromGallery() async {
    try {
      _errorMessage = null;
      _isProcessing = true;
      notifyListeners();

      final hasPermission =
          await _permissionService.requestPhotoLibraryPermission();
      if (!hasPermission) {
        _errorMessage = 'Photo library permission denied';
        _logger.w(_errorMessage);
        return null;
      }

      final XFile? selected = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 95,
      );

      if (selected == null) {
        _logger.i('Gallery selection canceled by user');
        return null;
      }

      final imageFile = File(selected.path);
      if (!await imageFile.exists()) {
        _errorMessage = 'Selected image no longer exists';
        _logger.w(_errorMessage);
        return null;
      }

      _capturedImage = imageFile;
      _logger.i('Image selected from gallery: ${imageFile.path}');
      return imageFile;
    } catch (e) {
      _errorMessage = 'Failed to select image: $e';
      _logger.e(_errorMessage);
      return null;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  /// Toggle flash mode
  Future<void> toggleFlash() async {
    try {
      if (!_isInitialized) return;

      _isFlashEnabled = !_isFlashEnabled;
      final mode = _isFlashEnabled ? FlashMode.always : FlashMode.off;

      await _cameraService.setFlashMode(mode);
      _flashMode = mode;

      _logger.i('Flash toggled: $_isFlashEnabled');
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to toggle flash: $e';
      _logger.e(_errorMessage);
      notifyListeners();
    }
  }

  /// Set flash mode
  Future<void> setFlashMode(FlashMode mode) async {
    try {
      if (!_isInitialized) return;

      await _cameraService.setFlashMode(mode);
      _flashMode = mode;
      _isFlashEnabled = (mode == FlashMode.always || mode == FlashMode.torch);

      _logger.i('Flash mode set to: $mode');
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to set flash mode: $e';
      _logger.e(_errorMessage);
      notifyListeners();
    }
  }

  /// Set exposure mode
  Future<void> setExposureMode(ExposureMode mode) async {
    try {
      if (!_isInitialized) return;

      await _cameraService.setExposureMode(mode);
      _exposureMode = mode;

      _logger.i('Exposure mode set to: $mode');
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to set exposure mode: $e';
      _logger.e(_errorMessage);
      notifyListeners();
    }
  }

  /// Pause camera preview
  Future<void> pausePreview() async {
    try {
      if (!_isInitialized) return;

      await _cameraService.pausePreview();
      _logger.i('Camera preview paused');
    } catch (e) {
      _logger.e('Failed to pause preview: $e');
    }
  }

  /// Resume camera preview
  Future<void> resumePreview() async {
    try {
      if (!_isInitialized) return;

      await _cameraService.resumePreview();
      _logger.i('Camera preview resumed');
    } catch (e) {
      _logger.e('Failed to resume preview: $e');
    }
  }

  /// Save captured image to documents
  Future<File?> saveCapturedImage(String fileName) async {
    try {
      if (_capturedImage == null) {
        _errorMessage = 'No image captured';
        _logger.w(_errorMessage);
        notifyListeners();
        return null;
      }

      _isProcessing = true;
      notifyListeners();

      final savedFile = await _fileService.saveImageFile(
        _capturedImage!,
        fileName,
      );

      _logger.i('Image saved: ${savedFile.path}');
      return savedFile;
    } catch (e) {
      _errorMessage = 'Failed to save image: $e';
      _logger.e(_errorMessage);
    } finally {
      _isProcessing = false;
      notifyListeners();
    }

    return null;
  }

  /// Clear captured image
  void clearCapturedImage() {
    _capturedImage = null;
    notifyListeners();
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Dispose camera resources
  @override
  Future<void> dispose() async {
    try {
      await _cameraService.dispose();
      _isInitialized = false;
      _cameraController = null;
      _logger.i('Camera resources disposed');
    } catch (e) {
      _logger.e('Error disposing camera: $e');
    }
    super.dispose();
  }
}
