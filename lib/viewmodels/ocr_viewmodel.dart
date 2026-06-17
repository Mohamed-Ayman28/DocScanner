import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../services/ocr_service.dart' as ocr_svc;

/// Model for OCR results
class OCRResult {
  final String text;
  final bool isArabic;
  final double confidence;
  final int blockCount;

  OCRResult({
    required this.text,
    required this.isArabic,
    required this.confidence,
    required this.blockCount,
  });
}

/// ViewModel for managing OCR operations
/// Handles text recognition from images
class OCRViewModel extends ChangeNotifier {
  final ocr_svc.OCRService _ocrService = ocr_svc.OCRService();
  final Logger _logger = Logger();

  OCRResult? _lastResult;
  bool _isProcessing = false;
  String? _errorMessage;
  double _processingProgress = 0.0;

  // Getters
  OCRResult? get lastResult => _lastResult;
  bool get isProcessing => _isProcessing;
  String? get errorMessage => _errorMessage;
  double get processingProgress => _processingProgress;

  /// Process image and extract text
  Future<OCRResult?> processImage(File imageFile) async {
    try {
      _isProcessing = true;
      _errorMessage = null;
      _processingProgress = 0.0;
      notifyListeners();

      // Simulate progress updates
      _processingProgress = 0.2;
      notifyListeners();

      // Recognize text
      final ocrResult = await _ocrService.recognizeTextFromFile(imageFile);

      if (ocrResult.text.isEmpty) {
        _errorMessage = 'No text detected in image';
        _logger.w(_errorMessage);
        _isProcessing = false;
        notifyListeners();
        return null;
      }

      _processingProgress = 0.8;
      notifyListeners();

      // Create OCR result
      final textBlocks = await _ocrService.getTextBlocksFromFile(imageFile);
      final isArabic = _detectArabic(ocrResult.text);
      final confidence = _calculateConfidence(textBlocks);

      _lastResult = OCRResult(
        text: ocrResult.text,
        isArabic: isArabic,
        confidence: confidence,
        blockCount: textBlocks.length,
      );

      _processingProgress = 1.0;
      notifyListeners();

      _logger.i('OCR processing complete - Text length: ${ocrResult.text.length}');
      return _lastResult;
    } catch (e) {
      _errorMessage = 'Failed to process image: $e';
      _logger.e(_errorMessage);
    } finally {
      _isProcessing = false;
      _processingProgress = 0.0;
      notifyListeners();
    }

    return null;
  }

  /// Process image with language hint
  Future<OCRResult?> processImageWithLanguageHint(
    File imageFile, {
    required String languageHint,
  }) async {
    try {
      _isProcessing = true;
      _errorMessage = null;
      _processingProgress = 0.0;
      notifyListeners();

      _processingProgress = 0.2;
      notifyListeners();

      // Recognize text with language hint
      final result = await _ocrService.recognizeTextWithLanguageHint(
        imageFile,
        languageHint,
      );

      if (result.isEmpty) {
        _errorMessage = 'No text detected in image';
        _logger.w(_errorMessage);
        _isProcessing = false;
        notifyListeners();
        return null;
      }

      _processingProgress = 0.8;
      notifyListeners();

      final textBlocks = await _ocrService.getTextBlocksFromFile(imageFile);
      final isArabic =
          languageHint.toLowerCase().contains('ar') || _detectArabic(result);
      final confidence = _calculateConfidence(textBlocks);

      _lastResult = OCRResult(
        text: result,
        isArabic: isArabic,
        confidence: confidence,
        blockCount: textBlocks.length,
      );

      _processingProgress = 1.0;
      notifyListeners();

      _logger.i('OCR with language hint complete');
      return _lastResult;
    } catch (e) {
      _errorMessage = 'Failed to process image: $e';
      _logger.e(_errorMessage);
    } finally {
      _isProcessing = false;
      _processingProgress = 0.0;
      notifyListeners();
    }

    return null;
  }

  /// Detect if text is Arabic
  bool _detectArabic(String text) {
    // Arabic Unicode range: \u0600-\u06FF
    final arabicRegex = RegExp(r'[\u0600-\u06FF]');
    return arabicRegex.hasMatch(text);
  }

  /// Calculate confidence score based on text blocks
  double _calculateConfidence(List<TextBlock> blocks) {
    if (blocks.isEmpty) return 0.0;
    // ML Kit TextBlock doesn't expose confidence directly; estimate from block count
    return (blocks.length / (blocks.length + 1)).clamp(0.0, 1.0);
  }

  /// Clear last result
  void clearResult() {
    _lastResult = null;
    _processingProgress = 0.0;
    notifyListeners();
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Dispose OCR service
  void dispose() {
    _ocrService.dispose();
    super.dispose();
  }
}
