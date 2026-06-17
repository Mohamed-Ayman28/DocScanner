import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:logger/logger.dart';

import '../models/document.dart';
import '../services/ocr_service.dart';
import '../services/docx_export_service.dart';
import '../services/rich_text_service.dart';
import '../repositories/document_repository.dart';
import 'file_service.dart';

/// Seamless OCR-to-Editable Text Workflow Service
/// Handles the complete pipeline: Image → OCR → Formatted Text → Editable Document → Word Export
/// This is the core service for the production-ready "scan to Word" feature
class SeamlessWorkflowService {
  static final SeamlessWorkflowService _instance = SeamlessWorkflowService._internal();
  final Logger _logger = Logger();
  
  final OCRService _ocrService = OCRService();
  final DocxExportService _docxService = DocxExportService();
  final RichTextService _richTextService = RichTextService();
  final DocumentRepository _repository = DocumentRepository();
  final FileService _fileService = FileService();

  factory SeamlessWorkflowService() {
    return _instance;
  }

  SeamlessWorkflowService._internal();

  /// Complete seamless workflow: Image → OCR → Formatted Document → Auto-save → Ready for editing
  /// This is the main entry point for "scan to editable text" functionality
  Future<WorkflowResult> processImageToEditableDocument({
    required File imageFile,
    String? customTitle,
    bool autoSave = true,
    bool enableRichText = true,
  }) async {
    try {
      _logger.i('Starting seamless workflow for: ${imageFile.path}');

      // Step 1: Enhanced OCR processing
      final ocrResult = await _ocrService.processDocumentForEditableText(imageFile);
      
      if (ocrResult.text.trim().isEmpty) {
        throw WorkflowException('No text detected in image', 'OCR_NO_TEXT');
      }

      // Step 2: Generate smart title
      final title = customTitle ?? _generateSmartTitle(ocrResult.text, ocrResult.structuredData);

      // Step 3: Create document with rich formatting
      final document = Document(
        title: title,
        imagePath: imageFile.path,
        extractedText: ocrResult.text,
        editedText: ocrResult.text,
        isFormattedContent: enableRichText,
        formattedDelta: enableRichText ? _richTextService.toDelta(ocrResult.formattedDocument!) : null,
        formattedHtml: enableRichText ? _richTextService.toHtml(ocrResult.formattedDocument!) : null,
        createdAt: DateTime.now(),
        lastEditedAt: DateTime.now(),
      );

      // Step 4: Auto-save if requested
      Document? savedDocument;
      if (autoSave) {
        savedDocument = await _repository.createDocument(
          title: document.title,
          extractedText: document.extractedText!,
          imagePath: document.imagePath,
        );
        
        // Update with formatting if enabled
        if (enableRichText) {
          await _repository.saveFormattedDocument(
            savedDocument,
            formattedDelta: document.formattedDelta,
            formattedHtml: document.formattedHtml!,
          );
        }
      }

      // Step 5: Create workflow result
      final result = WorkflowResult(
        document: savedDocument ?? document,
        ocrResult: ocrResult,
        isAutoSaved: autoSave,
        processingTime: DateTime.now().difference(DateTime.now()),
        readyForEditing: true,
      );

      _logger.i('Seamless workflow completed successfully');
      return result;

    } catch (e) {
      _logger.e('Error in seamless workflow: $e');
      if (e is WorkflowException) {
        rethrow;
      }
      throw WorkflowException('Workflow failed: ${e.toString()}', 'WORKFLOW_ERROR');
    }
  }

  /// Batch processing: Multiple images to single editable document
  Future<WorkflowResult> processMultipleImagesToDocument({
    required List<File> imageFiles,
    String? customTitle,
    bool autoSave = true,
    bool enableRichText = true,
  }) async {
    try {
      _logger.i('Starting batch workflow for ${imageFiles.length} images');

      if (imageFiles.isEmpty) {
        throw WorkflowException('No images provided', 'NO_IMAGES');
      }

      // Process all images
      String combinedText = '';
      final List<OCRResult> allResults = [];
      final structuredDataList = <Map<String, dynamic>>[];

      for (int i = 0; i < imageFiles.length; i++) {
        final result = await _ocrService.processDocumentForEditableText(imageFiles[i]);
        allResults.add(result);
        
        if (result.text.trim().isNotEmpty) {
          combinedText += '--- Page ${i + 1} ---\n${result.text}\n\n';
          structuredDataList.add(result.structuredData);
        }
      }

      if (combinedText.trim().isEmpty) {
        throw WorkflowException('No text detected in any image', 'BATCH_OCR_NO_TEXT');
      }

      // Create combined structured data
      final combinedStructuredData = _combineStructuredData(structuredDataList);

      // Generate title from combined content
      final title = customTitle ?? _generateSmartTitle(combinedText, combinedStructuredData);

      // Create formatted document
      quill.Document? formattedDoc;
      if (enableRichText) {
        formattedDoc = _richTextService.createFromPlainText(combinedText);
      }

      // Create document
      final document = Document(
        title: title,
        imagePath: imageFiles.first.path, // Use first image as primary
        extractedText: combinedText,
        editedText: combinedText,
        isFormattedContent: enableRichText,
        formattedDelta: enableRichText ? _richTextService.toDelta(formattedDoc!) : null,
        formattedHtml: enableRichText ? _richTextService.toHtml(formattedDoc!) : null,
      );

      // Auto-save if requested
      Document? savedDocument;
      if (autoSave) {
        savedDocument = await _repository.createDocument(
          title: document.title,
          extractedText: document.extractedText!,
          imagePath: document.imagePath,
        );
        
        if (enableRichText) {
          await _repository.saveFormattedDocument(
            savedDocument,
            formattedDelta: document.formattedDelta,
            formattedHtml: document.formattedHtml!,
          );
        }
      }

      return WorkflowResult(
        document: savedDocument ?? document,
        ocrResult: allResults.first, // Primary result
        batchResults: allResults,
        isAutoSaved: autoSave,
        processingTime: DateTime.now().difference(DateTime.now()),
        readyForEditing: true,
      );

    } catch (e) {
      _logger.e('Error in batch workflow: $e');
      if (e is WorkflowException) {
        rethrow;
      }
      throw WorkflowException('Batch workflow failed: ${e.toString()}', 'BATCH_WORKFLOW_ERROR');
    }
  }

  /// Direct export to Word: Image → OCR → Word file (bypass editing)
  Future<ExportResult> processImageDirectlyToWord({
    required File imageFile,
    String? customTitle,
    bool preserveFormatting = true,
  }) async {
    try {
      _logger.i('Starting direct image-to-Word workflow');

      // Step 1: Process image to editable document
      final workflowResult = await processImageToEditableDocument(
        imageFile: imageFile,
        customTitle: customTitle,
        autoSave: false, // Don't save intermediate document
        enableRichText: preserveFormatting,
      );

      // Step 2: Export directly to Word
      final exportedFile = await _docxService.exportAsDOCX(
        workflowResult.document,
        includeMetadata: true,
        preserveFormatting: preserveFormatting,
      );

      if (exportedFile == null) {
        throw WorkflowException('Failed to export to Word', 'EXPORT_FAILED');
      }

      return ExportResult(
        filePath: exportedFile.path,
        fileName: exportedFile.path.split('/').last,
        fileSize: await exportedFile.length(),
        document: workflowResult.document,
        exportFormat: 'docx',
        success: true,
      );

    } catch (e) {
      _logger.e('Error in direct image-to-Word workflow: $e');
      if (e is WorkflowException) {
        rethrow;
      }
      throw WorkflowException('Direct export failed: ${e.toString()}', 'DIRECT_EXPORT_ERROR');
    }
  }

  /// Enhanced Word export with template support
  Future<ExportResult> exportToWordWithTemplate({
    required Document document,
    String? templateName,
    Map<String, dynamic>? templateData,
  }) async {
    try {
      _logger.i('Exporting to Word with template: $templateName');

      // Apply template formatting if specified
      if (templateName != null) {
        document = _applyTemplate(document, templateName, templateData);
      }

      final exportedFile = await _docxService.exportAsDOCX(
        document,
        includeMetadata: true,
        preserveFormatting: document.isFormattedContent,
      );

      if (exportedFile == null) {
        throw WorkflowException('Template export failed', 'TEMPLATE_EXPORT_FAILED');
      }

      return ExportResult(
        filePath: exportedFile.path,
        fileName: exportedFile.path.split('/').last,
        fileSize: await exportedFile.length(),
        document: document,
        exportFormat: 'docx',
        success: true,
        templateUsed: templateName,
      );

    } catch (e) {
      _logger.e('Error in template export: $e');
      throw WorkflowException('Template export failed: ${e.toString()}', 'TEMPLATE_ERROR');
    }
  }

  /// Generate smart title from content
  String _generateSmartTitle(String text, Map<String, dynamic> structuredData) {
    try {
      // Try to use detected title from structure
      if (structuredData['hasTitle'] == true && structuredData['title'] != null) {
        final title = structuredData['title'] as String;
        if (title.isNotEmpty && title.length <= 50) {
          return title;
        }
      }

      // Use document type if detected
      final docType = structuredData['documentType'] as String? ?? 'general';
      if (docType != 'general') {
        return 'Scanned ${docType.capitalize()} - ${DateTime.now().toString().substring(0, 16)}';
      }

      // Extract first meaningful line
      final lines = text.split('\n').where((line) => line.trim().isNotEmpty).toList();
      if (lines.isNotEmpty) {
        final firstLine = lines.first.trim();
        if (firstLine.length <= 50 && firstLine.isNotEmpty) {
          return firstLine;
        }
        // Truncate if too long
        return '${firstLine.substring(0, 47)}...';
      }

      // Fallback
      return 'Scanned Document - ${DateTime.now().toString().substring(0, 16)}';
    } catch (e) {
      return 'Scanned Document - ${DateTime.now().toString().substring(0, 16)}';
    }
  }

  /// Combine structured data from multiple OCR results
  Map<String, dynamic> _combineStructuredData(List<Map<String, dynamic>> dataList) {
    if (dataList.isEmpty) return {};

    return {
      'documentType': 'multi-page',
      'pageCount': dataList.length,
      'hasTitle': dataList.any((data) => data['hasTitle'] == true),
      'hasSubheadings': dataList.any((data) => data['hasSubheadings'] == true),
      'hasParagraphs': dataList.any((data) => data['hasParagraphs'] == true),
      'hasBulletPoints': dataList.any((data) => data['hasBulletPoints'] == true),
      'hasNumbers': dataList.any((data) => data['hasNumbers'] == true),
      'layout': 'multi-page',
    };
  }

  /// Apply document template
  Document _applyTemplate(Document document, String templateName, Map<String, dynamic>? templateData) {
    // Basic template application - can be enhanced based on requirements
    switch (templateName.toLowerCase()) {
      case 'business_letter':
        return _applyBusinessLetterTemplate(document, templateData);
      case 'report':
        return _applyReportTemplate(document, templateData);
      case 'invoice':
        return _applyInvoiceTemplate(document, templateData);
      default:
        return document;
    }
  }

  Document _applyBusinessLetterTemplate(Document document, Map<String, dynamic>? data) {
    // Enhanced formatting for business letters
    final enhancedText = '''
${data?['sender_address'] ?? '[Sender Address]'}

${DateTime.now().toString().substring(0, 10)}

${data?['recipient_address'] ?? '[Recipient Address]'}

${data?['salutation'] ?? 'Dear Sir/Madam,'}

${document.extractedText ?? document.editedText ?? ''}

${data?['closing'] ?? 'Sincerely,'}

${data?['sender_name'] ?? '[Your Name]'}
''';

    return document.copyWith(
      editedText: enhancedText,
      title: data?['subject'] ?? 'Business Letter - ${DateTime.now().toString().substring(0, 10)}',
    );
  }

  Document _applyReportTemplate(Document document, Map<String, dynamic>? data) {
    final enhancedText = '''
# ${data?['title'] ?? 'Report'}

**Date:** ${DateTime.now().toString().substring(0, 10)}
**Author:** ${data?['author'] ?? '[Author Name]'}

## Executive Summary
${data?['summary'] ?? '[Executive Summary]'}

## Content
${document.extractedText ?? document.editedText ?? ''}

## Conclusion
${data?['conclusion'] ?? '[Conclusion]'}
''';

    return document.copyWith(
      editedText: enhancedText,
      title: data?['title'] ?? 'Report - ${DateTime.now().toString().substring(0, 10)}',
    );
  }

  Document _applyInvoiceTemplate(Document document, Map<String, dynamic>? data) {
    // Basic invoice formatting
    return document.copyWith(
      title: 'Invoice - ${data?['invoice_number'] ?? DateTime.now().millisecondsSinceEpoch}',
    );
  }
}

/// Result of the seamless workflow
class WorkflowResult {
  final Document document;
  final OCRResult ocrResult;
  final List<OCRResult>? batchResults;
  final bool isAutoSaved;
  final Duration processingTime;
  final bool readyForEditing;

  const WorkflowResult({
    required this.document,
    required this.ocrResult,
    this.batchResults,
    required this.isAutoSaved,
    required this.processingTime,
    required this.readyForEditing,
  });
}

/// Result of export operations
class ExportResult {
  final String filePath;
  final String fileName;
  final int fileSize;
  final Document document;
  final String exportFormat;
  final bool success;
  final String? templateUsed;
  final String? error;

  const ExportResult({
    required this.filePath,
    required this.fileName,
    required this.fileSize,
    required this.document,
    required this.exportFormat,
    required this.success,
    this.templateUsed,
    this.error,
  });
}

/// Custom exception for workflow errors
class WorkflowException implements Exception {
  final String message;
  final String code;

  const WorkflowException(this.message, this.code);

  @override
  String toString() => 'WorkflowException: $message (Code: $code)';
}

/// Extension for string capitalization
extension StringCapitalization on String {
  String capitalize() {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1)}';
  }
}