import 'dart:io';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import '../models/document.dart';
import '../models/text_formatting.dart';
import '../services/ocr_service.dart';
import '../services/pdf_service.dart';
import '../services/docx_export_service.dart';
import '../services/database_service.dart';
import '../services/rich_text_service.dart';
import '../services/seamless_workflow_service.dart';
import '../services/batch_processing_service.dart';
import '../services/advanced_image_processing_service.dart';
import '../services/cloud_sync_service.dart';
import '../services/document_templates_service.dart';
import '../services/analytics_service.dart';
import '../repositories/document_repository.dart';
import '../core/utils/logger.dart';

/// Enhanced ViewModel for managing editor operations with production features
/// Handles text editing, OCR integration, export functionality, templates, and cloud sync
/// Production-ready with advanced features and analytics
class EditorViewModel extends ChangeNotifier {
  final OCRService _ocrService = OCRService();
  final PDFService _pdfService = PDFService();
  final DocxExportService _docxExportService = DocxExportService();
  final DatabaseService _dbService = DatabaseService();
  final DocumentRepository _repository = DocumentRepository();
  final RichTextService _richTextService = RichTextService();
  final SeamlessWorkflowService _workflowService = SeamlessWorkflowService();
  final BatchProcessingService _batchService = BatchProcessingService();
  final AdvancedImageProcessingService _imageService = AdvancedImageProcessingService();
  final CloudSyncService _cloudSyncService = CloudSyncService();
  final DocumentTemplatesService _templatesService = DocumentTemplatesService();
  final AnalyticsService _analyticsService = AnalyticsService();

  Document? _currentDocument;
  String _editedText = '';
  bool _isProcessing = false;
  String? _errorMessage;
  bool _hasUnsavedChanges = false;

  // Auto-save properties
  Timer? _autoSaveTimer;
  static const Duration _autoSaveDuration = Duration(seconds: 15);
  bool _isSaving = false;
  DateTime? _lastAutoSaveTime;
  bool _autoSaveEnabled = true;

  // Rich text properties
  RichTextDocument? _richTextDocument;
  TextFormatting _currentFormatting = const TextFormatting();
  bool _useRichTextEditing = false;
  
  // Production features
  bool _isCloudSyncEnabled = false;
  String? _currentTemplate;
  ProcessedImageResult? _lastImageProcessingResult;

  // Getters
  Document? get currentDocument => _currentDocument;
  String get editedText => _editedText;
  bool get isProcessing => _isProcessing;
  String? get errorMessage => _errorMessage;
  bool get hasUnsavedChanges => _hasUnsavedChanges;
  bool get isSaving => _isSaving;
  bool get autoSaveEnabled => _autoSaveEnabled;
  DateTime? get lastAutoSaveTime => _lastAutoSaveTime;

  // Rich text getters
  RichTextDocument? get richTextDocument => _richTextDocument;
  TextFormatting get currentFormatting => _currentFormatting;
  bool get useRichTextEditing => _useRichTextEditing;
  
  // Production features getters
  bool get isCloudSyncEnabled => _isCloudSyncEnabled;
  String? get currentTemplate => _currentTemplate;
  ProcessedImageResult? get lastImageProcessingResult => _lastImageProcessingResult;

  String _preferNonEmptyText(String? primary, String? fallback) {
    final primaryText = primary?.trim() ?? '';
    if (primaryText.isNotEmpty) {
      return primary!;
    }

    return fallback ?? '';
  }

  /// Initialize editor with document
  void initializeWithDocument(Document document) {
    _currentDocument = document;
    _editedText = _preferNonEmptyText(
      document.editedText,
      document.extractedText,
    );
    _hasUnsavedChanges = false;
    
    // Track document opened
    _analyticsService.trackDocumentOperation(
      DocumentOperation.edit,
      documentId: document.id,
      documentType: document.isFormattedContent ? 'formatted' : 'plain',
    );
    
    notifyListeners();
  }

  /// Update edited text and schedule auto-save
  void updateText(String text) {
    _editedText = text;
    _hasUnsavedChanges = true;
    notifyListeners();

    // Debounce auto-save
    _scheduleAutoSave();
  }

  /// Schedule auto-save with debouncing
  void _scheduleAutoSave() {
    if (!_autoSaveEnabled) return;

    // Cancel existing timer
    _autoSaveTimer?.cancel();

    // Schedule new auto-save
    _autoSaveTimer = Timer(_autoSaveDuration, () async {
      if (_hasUnsavedChanges && _currentDocument != null && !_isSaving) {
        await _performAutoSave();
      }
    });
  }

  /// Perform auto-save operation (supports both plain and formatted text)
  Future<void> _performAutoSave() async {
    if (_currentDocument == null || !_hasUnsavedChanges) return;

    try {
      _isSaving = true;
      notifyListeners();

      if (_useRichTextEditing && _richTextDocument != null) {
        // Auto-save formatted document
        final delta = _richTextDocument!.getDelta();
        final html = _richTextService.toHtml(
            _richTextDocument!.document as quill.Document? ?? quill.Document());
        final plainText = _richTextDocument!.getPlainText();

        final updatedDoc = _currentDocument!.copyWith(
          editedText: plainText,
          formattedDelta: delta,
          formattedHtml: html,
          isFormattedContent: true,
          lastEditedAt: DateTime.now(),
        );

        await _repository.autoSaveDocument(updatedDoc);
        _currentDocument = updatedDoc;
      } else {
        // Auto-save plain text document
        final updatedDoc = _currentDocument!.copyWith(
          editedText: _editedText,
          lastEditedAt: DateTime.now(),
        );

        await _repository.autoSaveDocument(updatedDoc);
        _currentDocument = updatedDoc;
      }

      _hasUnsavedChanges = false;
      _lastAutoSaveTime = DateTime.now();

      logger.i('Auto-save completed at $_lastAutoSaveTime');
    } catch (e) {
      logger.e('Auto-save failed: $e');
      // Don't clear unsaved changes on error
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  /// Disable auto-save temporarily
  void disableAutoSave() {
    _autoSaveEnabled = false;
    _autoSaveTimer?.cancel();
  }

  /// Enable auto-save
  void enableAutoSave() {
    _autoSaveEnabled = true;
  }

  /// Save document changes (supports both plain and formatted text)
  Future<bool> saveDocument() async {
    if (_currentDocument == null) {
      _errorMessage = 'No document loaded';
      logger.w(_errorMessage);
      notifyListeners();
      return false;
    }

    try {
      _isProcessing = true;
      _errorMessage = null;
      notifyListeners();

      if (_useRichTextEditing && _richTextDocument != null) {
        // Save formatted document
        return await _saveFormattedDocument();
      } else {
        // Save plain text document
        final updatedDoc = _currentDocument!.copyWith(
          editedText: _editedText,
          lastEditedAt: DateTime.now(),
        );

        await _dbService.updateDocument(updatedDoc);
        _currentDocument = updatedDoc;
        _hasUnsavedChanges = false;

        logger.i('Document saved: ${updatedDoc.id}');
        return true;
      }
    } catch (e) {
      _errorMessage = 'Failed to save document: $e';
      logger.e(_errorMessage);
    } finally {
      _isProcessing = false;
      notifyListeners();
    }

    return false;
  }

  /// Save formatted document with rich text content (Phase Two)
  Future<bool> _saveFormattedDocument() async {
    if (_currentDocument == null || _richTextDocument == null) {
      _errorMessage = 'Cannot save formatted document - missing data';
      logger.e(_errorMessage);
      return false;
    }

    try {
      logger.i('Saving formatted document: ${_currentDocument!.id}');

      final delta = _richTextDocument!.getDelta();
      final html = _richTextService.toHtml(
          _richTextDocument!.document as quill.Document? ?? quill.Document());
      final plainText = _richTextDocument!.getPlainText();

      final updatedDoc = _currentDocument!.copyWith(
        editedText: plainText,
        formattedDelta: delta,
        formattedHtml: html,
        isFormattedContent: true,
        lastEditedAt: DateTime.now(),
      );

      await _repository.saveFormattedDocument(
        updatedDoc,
        formattedDelta: delta,
        formattedHtml: html,
      );

      _currentDocument = updatedDoc;
      _editedText = plainText;
      _hasUnsavedChanges = false;

      logger.i('Formatted document saved successfully');
      return true;
    } catch (e) {
      _errorMessage = 'Failed to save formatted document: $e';
      logger.e(_errorMessage);
      return false;
    }
  }

  /// Extract text from image file with advanced processing
  Future<bool> extractTextFromImageAdvanced({
    required File imageFile,
    bool enableImageProcessing = true,
    ProcessingOptions? processingOptions,
  }) async {
    final startTime = DateTime.now();
    
    try {
      _isProcessing = true;
      _errorMessage = null;
      notifyListeners();

      File processedImage = imageFile;
      
      // Step 1: Advanced image processing if enabled
      if (enableImageProcessing) {
        final processingResult = await _imageService.processDocumentImage(
          inputImage: imageFile,
          options: processingOptions ?? const ProcessingOptions(),
        );
        
        processedImage = processingResult.processedFile;
        _lastImageProcessingResult = processingResult;
        
        logger.i('Image processing completed: Quality ${processingResult.qualityScore}, OCR Readiness: ${processingResult.ocrReadiness.overall}');
      }

      // Step 2: Enhanced OCR processing
      final result = await _ocrService.processDocumentForEditableText(processedImage);

      if (result.text.isEmpty) {
        _errorMessage = 'No text detected in image';
        
        // Track OCR failure
        _analyticsService.trackOCRPerformance(
          processingTime: DateTime.now().difference(startTime),
          imageSize: await imageFile.length(),
          textLength: 0,
          confidence: 0.0,
          success: false,
          errorMessage: _errorMessage,
        );
        
        logger.w(_errorMessage);
        notifyListeners();
        return false;
      }

      // Step 3: Update document with OCR results
      _editedText = result.text;
      _hasUnsavedChanges = true;

      // Step 4: Auto-enable rich text if structured content detected
      if (result.formattedDocument != null && result.structuredData['hasTitle'] == true) {
        _richTextDocument = RichTextDocument(
          document: result.formattedDocument,
          defaultFormatting: const TextFormatting(),
        );
        _useRichTextEditing = true;
      }

      // Step 5: Track OCR performance
      _analyticsService.trackOCRPerformance(
        processingTime: DateTime.now().difference(startTime),
        imageSize: await imageFile.length(),
        textLength: result.text.length,
        confidence: result.confidence,
        language: result.isArabic ? 'ar' : 'en',
        success: true,
      );

      logger.i('Enhanced OCR completed: ${result.text.length} characters, confidence: ${result.confidence}');
      return true;
    } catch (e) {
      _errorMessage = 'Failed to extract text: $e';
      
      // Track OCR error
      _analyticsService.trackOCRPerformance(
        processingTime: DateTime.now().difference(startTime),
        imageSize: await imageFile.length(),
        textLength: 0,
        confidence: 0.0,
        success: false,
        errorMessage: e.toString(),
      );
      
      logger.e(_errorMessage);
    } finally {
      _isProcessing = false;
      notifyListeners();
    }

    return false;
  }

  /// Export document as PDF
  Future<String?> exportAsPDF() async {
    if (_currentDocument == null) {
      _errorMessage = 'No document loaded';
      logger.w(_errorMessage);
      notifyListeners();
      return null;
    }

    try {
      _isProcessing = true;
      _errorMessage = null;
      notifyListeners();

      final pdfPath = await _pdfService.exportPDFToFile(
        _currentDocument!.title,
        _editedText,
      );

      // Update document with PDF path
      final updatedDoc = _currentDocument!.copyWith(pdfPath: pdfPath);
      await _dbService.updateDocument(updatedDoc);
      _currentDocument = updatedDoc;

      logger.i('PDF exported: $pdfPath');
      return pdfPath;
    } catch (e) {
      _errorMessage = 'Failed to export PDF: $e';
      logger.e(_errorMessage);
    } finally {
      _isProcessing = false;
      notifyListeners();
    }

    return null;
  }

  /// Export document as DOCX
  Future<String?> exportAsDOCX() async {
    if (_currentDocument == null) {
      _errorMessage = 'No document loaded';
      logger.w(_errorMessage);
      notifyListeners();
      return null;
    }

    try {
      _isProcessing = true;
      _errorMessage = null;
      notifyListeners();

      final exportDocument = _currentDocument!.copyWith(
        editedText: _editedText,
        lastEditedAt: DateTime.now(),
      );

      final exportedFile = await _docxExportService.exportAsDOCX(
        exportDocument,
        includeMetadata: true,
        preserveFormatting: exportDocument.isFormattedContent,
      );

      if (exportedFile == null) {
        _errorMessage = 'Failed to export DOCX';
        notifyListeners();
        return null;
      }

      final updatedDoc = exportDocument.copyWith(docxPath: exportedFile.path);
      await _dbService.updateDocument(updatedDoc);
      _currentDocument = updatedDoc;

      logger.i('DOCX exported: ${exportedFile.path}');
      return exportedFile.path;
    } catch (e) {
      _errorMessage = 'Failed to export DOCX: $e';
      logger.e(_errorMessage);
      return null;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// Discarding changes
  bool canDiscard() {
    if (!_hasUnsavedChanges) return true;

    return false;
  }

  /// Reset to original text
  void resetToOriginal() {
    if (_currentDocument == null) return;

    _editedText = _preferNonEmptyText(
      _currentDocument!.editedText,
      _currentDocument!.extractedText,
    );
    _hasUnsavedChanges = false;
    notifyListeners();
  }

  /// Enable rich text editing for the document
  void enableRichTextEditing() {
    try {
      logger.i('Enabling rich text editing');

      final doc = _richTextService.createFromPlainText(_editedText);
      _richTextDocument = RichTextDocument(
        document: doc,
        defaultFormatting: const TextFormatting(),
      );
      _useRichTextEditing = true;

      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error enabling rich text: $e';
      logger.e(_errorMessage);
      notifyListeners();
    }
  }

  /// Disable rich text editing and return to plain text
  void disableRichTextEditing() {
    if (_richTextDocument != null) {
      logger.i('Disabling rich text editing');

      _editedText = _richTextDocument!.getPlainText();
      _richTextDocument = null;
      _useRichTextEditing = false;

      notifyListeners();
    }
  }

  /// Apply formatting to selected text
  void applyFormatting(int start, int length, TextFormatting formatting) {
    if (_richTextDocument == null) return;

    try {
      _richTextService.applyFormatting(
        _richTextDocument!,
        start,
        length,
        formatting,
      );

      _currentFormatting = formatting;
      _hasUnsavedChanges = true;

      notifyListeners();
    } catch (e) {
      _errorMessage = 'Error applying formatting: $e';
      logger.e(_errorMessage);
      notifyListeners();
    }
  }

  /// Toggle bold formatting
  void toggleBold(int start, int length) {
    if (_richTextDocument == null) return;

    try {
      _richTextService.toggleBold(_richTextDocument!, start, length);
      _hasUnsavedChanges = true;
      notifyListeners();
    } catch (e) {
      logger.e('Error toggling bold: $e');
    }
  }

  /// Toggle italic formatting
  void toggleItalic(int start, int length) {
    if (_richTextDocument == null) return;

    try {
      _richTextService.toggleItalic(_richTextDocument!, start, length);
      _hasUnsavedChanges = true;
      notifyListeners();
    } catch (e) {
      logger.e('Error toggling italic: $e');
    }
  }

  /// Toggle underline formatting
  void toggleUnderline(int start, int length) {
    if (_richTextDocument == null) return;

    try {
      _richTextService.toggleUnderline(_richTextDocument!, start, length);
      _hasUnsavedChanges = true;
      notifyListeners();
    } catch (e) {
      logger.e('Error toggling underline: $e');
    }
  }

  /// Set text color
  void setTextColor(int start, int length, String hexColor) {
    if (_richTextDocument == null) return;

    try {
      _richTextService.setTextColor(
        _richTextDocument!,
        start,
        length,
        hexColor,
      );

      _hasUnsavedChanges = true;
      notifyListeners();
    } catch (e) {
      logger.e('Error setting text color: $e');
    }
  }

  /// Set font size
  void setFontSize(int start, int length, int fontSize) {
    if (_richTextDocument == null) return;

    try {
      _richTextService.setFontSize(_richTextDocument!, start, length, fontSize);

      _hasUnsavedChanges = true;
      notifyListeners();
    } catch (e) {
      logger.e('Error setting font size: $e');
    }
  }

  /// Set text alignment
  void setAlignment(int start, int length, TextAlignment alignment) {
    if (_richTextDocument == null) return;

    try {
      _richTextService.setAlignment(
        _richTextDocument!,
        start,
        length,
        alignment.toString().split('.').last,
      );

      _hasUnsavedChanges = true;
      notifyListeners();
    } catch (e) {
      logger.e('Error setting alignment: $e');
    }
  }

  /// Get text statistics
  Map<String, int> getTextStatistics() {
    if (_richTextDocument != null) {
      return _richTextService.getTextStatistics(_richTextDocument!);
    }

    // Fallback for plain text
    final words = _editedText.trim().split(RegExp(r'\s+')).length;
    final lines = _editedText.split('\n').length;

    return {'characters': _editedText.length, 'words': words, 'lines': lines};
  }

  /// Apply document template
  Future<bool> applyTemplate(String templateId, {Map<String, dynamic>? variables}) async {
    if (_currentDocument == null) return false;

    try {
      _isProcessing = true;
      notifyListeners();

      await _templatesService.initialize();
      final updatedDocument = _templatesService.applyTemplate(
        _currentDocument!,
        templateId,
        variables: variables,
      );

      _editedText = updatedDocument.editedText ?? '';
      _currentTemplate = templateId;
      _hasUnsavedChanges = true;

      _analyticsService.trackFeatureUsage('template_applied', parameters: {
        'template_id': templateId,
        'has_variables': variables?.isNotEmpty ?? false,
      });

      logger.i('Template applied: $templateId');
      return true;
    } catch (e) {
      _errorMessage = 'Failed to apply template: $e';
      logger.e(_errorMessage);
      return false;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  /// Enable cloud sync for this document
  Future<void> enableCloudSync() async {
    if (_currentDocument == null) return;

    try {
      _isCloudSyncEnabled = true;
      _cloudSyncService.queueDocumentForSync(_currentDocument!.id);
      
      _analyticsService.trackFeatureUsage('cloud_sync_enabled');
      logger.i('Cloud sync enabled for document: ${_currentDocument!.id}');
      
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to enable cloud sync: $e';
      logger.e(_errorMessage);
    }
  }

  /// Export with advanced options
  Future<String?> exportWithAdvancedOptions({
    required ExportFormat format,
    String? templateId,
    Map<String, dynamic>? templateVariables,
    bool includeMetadata = true,
  }) async {
    if (_currentDocument == null) return null;

    final startTime = DateTime.now();

    try {
      _isProcessing = true;
      _errorMessage = null;
      notifyListeners();

      Document exportDocument = _currentDocument!;

      // Apply template if specified
      if (templateId != null) {
        await _templatesService.initialize();
        exportDocument = _templatesService.applyTemplate(
          exportDocument,
          templateId,
          variables: templateVariables,
        );
      }

      // Update with current edits
      exportDocument = exportDocument.copyWith(
        editedText: _editedText,
        lastEditedAt: DateTime.now(),
      );

      String? exportPath;

      switch (format) {
        case ExportFormat.pdf:
          exportPath = await _pdfService.exportPDFToFile(
            exportDocument.title,
            _editedText,
          );
          break;
        case ExportFormat.docx:
          final exportedFile = await _docxExportService.exportAsDOCX(
            exportDocument,
            includeMetadata: includeMetadata,
            preserveFormatting: exportDocument.isFormattedContent,
          );
          exportPath = exportedFile?.path;
          break;
        case ExportFormat.html:
          if (_richTextDocument != null) {
            exportPath = await _exportAsHTML(exportDocument);
          }
          break;
        default:
          throw UnsupportedError('Export format not supported: $format');
      }

      if (exportPath != null) {
        // Update document with export path
        final updatedDoc = exportDocument.copyWith(
          pdfPath: format == ExportFormat.pdf ? exportPath : exportDocument.pdfPath,
          docxPath: format == ExportFormat.docx ? exportPath : exportDocument.docxPath,
        );
        
        await _dbService.updateDocument(updatedDoc);
        _currentDocument = updatedDoc;

        // Track export
        _analyticsService.trackExportOperation(
          format: format,
          processingTime: DateTime.now().difference(startTime),
          documentSize: _editedText.length,
          success: true,
        );

        logger.i('Advanced export completed: $exportPath');
        return exportPath;
      }

      return null;
    } catch (e) {
      _errorMessage = 'Failed to export: $e';
      
      // Track export error
      _analyticsService.trackExportOperation(
        format: format,
        processingTime: DateTime.now().difference(startTime),
        documentSize: _editedText.length,
        success: false,
        errorMessage: e.toString(),
      );
      
      logger.e(_errorMessage);
      return null;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  /// Export as HTML (for rich text documents)
  Future<String?> _exportAsHTML(Document document) async {
    // Implementation for HTML export
    return null; // Placeholder
  }

  /// Batch process multiple images
  Future<bool> batchProcessImages(List<File> imageFiles) async {
    try {
      _isProcessing = true;
      notifyListeners();

      final batchId = await _batchService.queueBatchProcessing(
        imageFiles: imageFiles,
        options: const BatchProcessingOptions(
          autoSave: true,
          enableRichText: true,
        ),
      );

      _analyticsService.trackFeatureUsage('batch_processing', parameters: {
        'batch_id': batchId,
        'image_count': imageFiles.length,
      });

      logger.i('Batch processing started: $batchId');
      return true;
    } catch (e) {
      _errorMessage = 'Failed to start batch processing: $e';
      logger.e(_errorMessage);
      return false;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  /// Dispose resources
  void dispose() {
    _autoSaveTimer?.cancel();
    _ocrService.dispose();
    super.dispose();
  }
}
