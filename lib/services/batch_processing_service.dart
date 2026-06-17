import 'dart:io';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

import '../models/document.dart';
import '../services/ocr_service.dart';
import '../services/seamless_workflow_service.dart';
import '../services/docx_export_service.dart';
import '../repositories/document_repository.dart';

/// Advanced Batch Processing Service for Production Use
/// Handles multiple document processing, queue management, and background operations
class BatchProcessingService {
  static final BatchProcessingService _instance = BatchProcessingService._internal();
  final Logger _logger = Logger();
  
  final OCRService _ocrService = OCRService();
  final SeamlessWorkflowService _workflowService = SeamlessWorkflowService();
  final DocxExportService _docxService = DocxExportService();
  final DocumentRepository _repository = DocumentRepository();

  // Processing queue and status
  final List<BatchTask> _processingQueue = [];
  final StreamController<BatchProgress> _progressController = StreamController<BatchProgress>.broadcast();
  bool _isProcessing = false;
  int _maxConcurrentTasks = 3;

  factory BatchProcessingService() {
    return _instance;
  }

  BatchProcessingService._internal();

  /// Stream for batch processing progress
  Stream<BatchProgress> get progressStream => _progressController.stream;

  /// Queue multiple images for batch processing
  Future<String> queueBatchProcessing({
    required List<File> imageFiles,
    BatchProcessingOptions options = const BatchProcessingOptions(),
  }) async {
    try {
      if (imageFiles.isEmpty) {
        throw BatchException('No images provided for processing', 'EMPTY_BATCH');
      }

      final batchId = _generateBatchId();
      
      // Create batch tasks
      for (int i = 0; i < imageFiles.length; i++) {
        final task = BatchTask(
          id: '${batchId}_${i + 1}',
          batchId: batchId,
          imageFile: imageFiles[i],
          options: options,
          index: i,
          totalCount: imageFiles.length,
          status: BatchTaskStatus.queued,
        );
        _processingQueue.add(task);
      }

      _logger.i('Queued ${imageFiles.length} tasks for batch $batchId');

      // Start processing if not already running
      if (!_isProcessing) {
        _startBatchProcessing();
      }

      return batchId;
    } catch (e) {
      _logger.e('Error queuing batch processing: $e');
      rethrow;
    }
  }

  /// Process multiple images into a single document
  Future<Document> processMultipleImagesToSingleDocument({
    required List<File> imageFiles,
    String? documentTitle,
    bool enableRichText = true,
    bool autoSave = true,
  }) async {
    try {
      _logger.i('Processing ${imageFiles.length} images to single document');

      final result = await _workflowService.processMultipleImagesToDocument(
        imageFiles: imageFiles,
        customTitle: documentTitle,
        enableRichText: enableRichText,
        autoSave: autoSave,
      );

      return result.document;
    } catch (e) {
      _logger.e('Error processing multiple images to single document: $e');
      rethrow;
    }
  }

  /// Batch export multiple documents to Word format
  Future<List<ExportResult>> batchExportToWord({
    required List<Document> documents,
    bool preserveFormatting = true,
    String? templateName,
  }) async {
    try {
      _logger.i('Starting batch export of ${documents.length} documents');

      final results = <ExportResult>[];
      
      for (int i = 0; i < documents.length; i++) {
        final document = documents[i];
        
        try {
          final exportResult = templateName != null 
              ? await _workflowService.exportToWordWithTemplate(
                  document: document,
                  templateName: templateName,
                )
              : await _docxService.exportAsDOCX(
                  document,
                  preserveFormatting: preserveFormatting,
                ).then((file) => file != null 
                    ? ExportResult(
                        filePath: file.path,
                        fileName: file.path.split('/').last,
                        fileSize: file.lengthSync(),
                        document: document,
                        exportFormat: 'docx',
                        success: true,
                      )
                    : throw Exception('Export failed'));

          results.add(exportResult);
          
          // Update progress
          _progressController.add(BatchProgress(
            batchId: 'export_${DateTime.now().millisecondsSinceEpoch}',
            totalTasks: documents.length,
            completedTasks: i + 1,
            currentTask: 'Exported: ${document.title}',
            progress: (i + 1) / documents.length,
          ));

        } catch (e) {
          _logger.e('Error exporting document ${document.id}: $e');
          results.add(ExportResult(
            filePath: '',
            fileName: '',
            fileSize: 0,
            document: document,
            exportFormat: 'docx',
            success: false,
            error: e.toString(),
          ));
        }
      }

      _logger.i('Batch export completed: ${results.where((r) => r.success).length}/${documents.length} successful');
      return results;
    } catch (e) {
      _logger.e('Error in batch export: $e');
      rethrow;
    }
  }

  /// Start processing queued tasks
  void _startBatchProcessing() async {
    if (_isProcessing) return;

    _isProcessing = true;
    _logger.i('Starting batch processing with ${_processingQueue.length} tasks');

    try {
      final activeTasks = <Future<void>>[];
      int completedTasks = 0;

      while (_processingQueue.isNotEmpty) {
        // Start new tasks up to max concurrent limit
        while (activeTasks.length < _maxConcurrentTasks && _processingQueue.isNotEmpty) {
          final task = _processingQueue.removeAt(0);
          task.status = BatchTaskStatus.processing;

          final future = _processTask(task).then((_) {
            completedTasks++;
            _updateBatchProgress(task.batchId, task.totalCount, completedTasks, 'Processed: ${task.imageFile.path.split('/').last}');
          }).catchError((error) {
            _logger.e('Task ${task.id} failed: $error');
            task.status = BatchTaskStatus.failed;
            task.error = error.toString();
          });

          activeTasks.add(future);
        }

        // Wait for at least one task to complete
        if (activeTasks.isNotEmpty) {
          await Future.any(activeTasks);
          activeTasks.removeWhere((future) => future.isCompleted);
        }
      }

      // Wait for all remaining tasks to complete
      if (activeTasks.isNotEmpty) {
        await Future.wait(activeTasks);
      }

      _logger.i('Batch processing completed');
    } catch (e) {
      _logger.e('Error in batch processing: $e');
    } finally {
      _isProcessing = false;
    }
  }

  /// Process a single batch task
  Future<void> _processTask(BatchTask task) async {
    try {
      _logger.i('Processing task ${task.id}');

      final result = await _workflowService.processImageToEditableDocument(
        imageFile: task.imageFile,
        autoSave: task.options.autoSave,
        enableRichText: task.options.enableRichText,
      );

      task.result = result;
      task.status = BatchTaskStatus.completed;

      _logger.i('Task ${task.id} completed successfully');
    } catch (e) {
      _logger.e('Task ${task.id} failed: $e');
      task.status = BatchTaskStatus.failed;
      task.error = e.toString();
      rethrow;
    }
  }

  /// Update batch progress
  void _updateBatchProgress(String batchId, int totalTasks, int completedTasks, String currentTask) {
    final progress = BatchProgress(
      batchId: batchId,
      totalTasks: totalTasks,
      completedTasks: completedTasks,
      currentTask: currentTask,
      progress: completedTasks / totalTasks,
    );

    _progressController.add(progress);
  }

  /// Generate unique batch ID
  String _generateBatchId() {
    return 'batch_${DateTime.now().millisecondsSinceEpoch}';
  }

  /// Get current queue status
  BatchQueueStatus getQueueStatus() {
    final queuedTasks = _processingQueue.where((t) => t.status == BatchTaskStatus.queued).length;
    final processingTasks = _processingQueue.where((t) => t.status == BatchTaskStatus.processing).length;

    return BatchQueueStatus(
      queuedTasks: queuedTasks,
      processingTasks: processingTasks,
      isProcessing: _isProcessing,
      maxConcurrentTasks: _maxConcurrentTasks,
    );
  }

  /// Cancel batch processing
  void cancelBatch(String batchId) {
    _processingQueue.removeWhere((task) => task.batchId == batchId);
    _logger.i('Cancelled batch: $batchId');
  }

  /// Set max concurrent processing tasks
  void setMaxConcurrentTasks(int maxTasks) {
    _maxConcurrentTasks = maxTasks.clamp(1, 10);
    _logger.i('Max concurrent tasks set to: $_maxConcurrentTasks');
  }

  /// Dispose resources
  void dispose() {
    _progressController.close();
    _processingQueue.clear();
    _isProcessing = false;
  }
}

/// Batch processing options
class BatchProcessingOptions {
  final bool autoSave;
  final bool enableRichText;
  final bool exportToWord;
  final String? documentTemplate;
  final String? customPrefix;

  const BatchProcessingOptions({
    this.autoSave = true,
    this.enableRichText = true,
    this.exportToWord = false,
    this.documentTemplate,
    this.customPrefix,
  });
}

/// Batch task representation
class BatchTask {
  final String id;
  final String batchId;
  final File imageFile;
  final BatchProcessingOptions options;
  final int index;
  final int totalCount;

  BatchTaskStatus status;
  WorkflowResult? result;
  String? error;

  BatchTask({
    required this.id,
    required this.batchId,
    required this.imageFile,
    required this.options,
    required this.index,
    required this.totalCount,
    this.status = BatchTaskStatus.queued,
    this.result,
    this.error,
  });
}

/// Batch task status
enum BatchTaskStatus {
  queued,
  processing,
  completed,
  failed,
}

/// Batch progress information
class BatchProgress {
  final String batchId;
  final int totalTasks;
  final int completedTasks;
  final String currentTask;
  final double progress;

  const BatchProgress({
    required this.batchId,
    required this.totalTasks,
    required this.completedTasks,
    required this.currentTask,
    required this.progress,
  });
}

/// Queue status information
class BatchQueueStatus {
  final int queuedTasks;
  final int processingTasks;
  final bool isProcessing;
  final int maxConcurrentTasks;

  const BatchQueueStatus({
    required this.queuedTasks,
    required this.processingTasks,
    required this.isProcessing,
    required this.maxConcurrentTasks,
  });
}

/// Custom exception for batch processing
class BatchException implements Exception {
  final String message;
  final String code;

  const BatchException(this.message, this.code);

  @override
  String toString() => 'BatchException: $message (Code: $code)';
}