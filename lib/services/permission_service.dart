import 'dart:io';

import 'package:permission_handler/permission_handler.dart';
import '../core/utils/logger.dart';

/// Service for handling app permissions
/// Uses permission_handler for camera and media access.
class PermissionService {
  static final PermissionService _instance = PermissionService._internal();

  factory PermissionService() {
    return _instance;
  }

  PermissionService._internal();

  /// Request camera permission
  /// Returns true if permission is granted
  Future<bool> requestCameraPermission() async {
    try {
      final status = await Permission.camera.request();
      final granted = _isGranted(status);
      logger.i('Camera permission status: $status');
      return granted;
    } catch (e) {
      logger.e('Error requesting camera permission: $e');
      return false;
    }
  }

  /// Request photo library access permission
  /// Returns true if permission is granted
  Future<bool> requestPhotoLibraryPermission() async {
    try {
      // iOS/macOS uses photos permission. On Android this maps to media/photos.
      final photosStatus = await Permission.photos.request();

      // For older Android versions, fall back to storage permission.
      if (Platform.isAndroid && !_isGranted(photosStatus)) {
        final storageStatus = await Permission.storage.request();
        final granted = _isGranted(storageStatus);
        logger.i(
          'Photo permission fallback (storage) status: $storageStatus',
        );
        return granted;
      }

      final granted = _isGranted(photosStatus);
      logger.i('Photo library permission status: $photosStatus');
      return granted;
    } catch (e) {
      logger.e('Error requesting photo library permission: $e');
      return false;
    }
  }

  /// Request storage access permission
  /// Returns true if permission is granted
  Future<bool> requestStoragePermission() async {
    try {
      if (Platform.isIOS || Platform.isMacOS) {
        // iOS/macOS generally does not require app-wide storage permission for app sandbox.
        return true;
      }

      final status = await Permission.storage.request();
      final granted = _isGranted(status);
      logger.i('Storage permission status: $status');
      return granted;
    } catch (e) {
      logger.e('Error requesting storage permission: $e');
      return false;
    }
  }

  /// Check camera permission status
  Future<bool> isCameraPermissionGranted() async {
    try {
      final status = await Permission.camera.status;
      return _isGranted(status);
    } catch (e) {
      logger.e('Error checking camera permission: $e');
      return false;
    }
  }

  /// Check photo library permission status
  Future<bool> isPhotoLibraryPermissionGranted() async {
    try {
      final photosStatus = await Permission.photos.status;
      if (_isGranted(photosStatus)) {
        return true;
      }

      if (Platform.isAndroid) {
        final storageStatus = await Permission.storage.status;
        return _isGranted(storageStatus);
      }

      return false;
    } catch (e) {
      logger.e('Error checking photo library permission: $e');
      return false;
    }
  }

  /// Open app settings for permissions
  Future<void> openSettings() async {
    try {
      final opened = await openAppSettings();
      logger.i('Open app settings result: $opened');
    } catch (e) {
      logger.e('Error opening settings: $e');
    }
  }

  bool _isGranted(PermissionStatus status) {
    return status == PermissionStatus.granted ||
        status == PermissionStatus.limited ||
        status == PermissionStatus.provisional;
  }
}
