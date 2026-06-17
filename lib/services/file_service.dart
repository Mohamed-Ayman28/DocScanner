import 'dart:io';
import 'package:path_provider/path_provider.dart' as path_provider;
import 'package:logger/logger.dart';

/// Service for managing file operations
/// Handles image storage, file paths, and file management
class FileService {
  static final FileService _instance = FileService._internal();
  final Logger _logger = Logger();

  factory FileService() {
    return _instance;
  }

  FileService._internal();

  /// Get documents directory
  Future<Directory> getDocumentsDirectory() async {
    try {
      final directory = await path_provider.getApplicationDocumentsDirectory();
      _logger.i('Documents directory: ${directory.path}');
      return directory;
    } catch (e) {
      _logger.e('Error getting documents directory: $e');
      rethrow;
    }
  }

  /// Get temporary directory for image processing
  Future<Directory> getTemporaryDirectory() async {
    try {
      final directory = await path_provider.getTemporaryDirectory();
      _logger.i('Temporary directory obtained');
      return directory;
    } catch (e) {
      _logger.e('Error getting temporary directory: $e');
      rethrow;
    }
  }

  /// Create documents subdirectory
  Future<Directory> createDocumentsSubdirectory(String folderName) async {
    try {
      final docDir = await getDocumentsDirectory();
      final dir = Directory('${docDir.path}/$folderName');

      if (!await dir.exists()) {
        await dir.create(recursive: true);
        _logger.i('Created directory: ${dir.path}');
      }

      return dir;
    } catch (e) {
      _logger.e('Error creating subdirectory: $e');
      rethrow;
    }
  }

  /// Save image to file
  Future<File> saveImageFile(File imageFile, String fileName) async {
    try {
      final dir = await createDocumentsSubdirectory('images');
      final file = File('${dir.path}/$fileName');
      await imageFile.copy(file.path);
      _logger.i('Image saved: ${file.path}');
      return file;
    } catch (e) {
      _logger.e('Error saving image: $e');
      rethrow;
    }
  }

  /// Save PDF file
  Future<File> savePdfFile(List<int> bytes, String fileName) async {
    try {
      final dir = await createDocumentsSubdirectory('pdfs');
      final file = File('${dir.path}/$fileName.pdf');
      await file.writeAsBytes(bytes);
      _logger.i('PDF saved: ${file.path}');
      return file;
    } catch (e) {
      _logger.e('Error saving PDF: $e');
      rethrow;
    }
  }

  /// Save DOCX file
  Future<File> saveDocxFile(List<int> bytes, String fileName) async {
    try {
      final dir = await createDocumentsSubdirectory('documents');
      final file = File('${dir.path}/$fileName.docx');
      await file.writeAsBytes(bytes);
      _logger.i('DOCX saved: ${file.path}');
      return file;
    } catch (e) {
      _logger.e('Error saving DOCX: $e');
      rethrow;
    }
  }

  /// Delete file
  Future<void> deleteFile(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        _logger.i('File deleted: $filePath');
      }
    } catch (e) {
      _logger.e('Error deleting file: $e');
      rethrow;
    }
  }

  /// Get file size in MB
  Future<double> getFileSizeMB(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        final bytes = await file.length();
        return bytes / (1024 * 1024);
      }
      return 0;
    } catch (e) {
      _logger.e('Error getting file size: $e');
      return 0;
    }
  }

  /// Check if file exists
  Future<bool> fileExists(String filePath) async {
    try {
      final file = File(filePath);
      return await file.exists();
    } catch (e) {
      _logger.e('Error checking file existence: $e');
      return false;
    }
  }

  /// Generate unique filename with timestamp
  String generateUniqueFileName(String prefix, String extension) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return '${prefix}_$timestamp.$extension';
  }

  /// Generate filename from date
  String generateFileNameFromDate(String prefix) {
    final now = DateTime.now();
    return '${prefix}_${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
  }
}
