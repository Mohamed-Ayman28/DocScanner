import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Production-ready Analytics and Performance Monitoring Service
/// Tracks app usage, performance metrics, and user behavior for optimization
class AnalyticsService {
  static final AnalyticsService _instance = AnalyticsService._internal();
  final Logger _logger = Logger();
  
  final DeviceInfoPlugin _deviceInfo = DeviceInfoPlugin();
  final List<AnalyticsEvent> _eventQueue = [];
  final Map<String, dynamic> _sessionData = {};
  
  Timer? _flushTimer;
  DateTime? _sessionStartTime;
  String? _sessionId;
  bool _analyticsEnabled = true;
  
  // Performance tracking
  final Map<String, PerformanceMetric> _performanceMetrics = {};
  final List<OCRPerformanceData> _ocrMetrics = [];

  factory AnalyticsService() {
    return _instance;
  }

  AnalyticsService._internal();

  /// Initialize analytics service
  Future<void> initialize() async {
    try {
      await _loadAnalyticsSettings();
      await _initializeSession();
      _startPeriodicFlush();
      
      _logger.i('Analytics Service initialized');
    } catch (e) {
      _logger.e('Error initializing analytics: $e');
    }
  }

  /// Track app launch
  void trackAppLaunch() {
    if (!_analyticsEnabled) return;
    
    trackEvent('app_launch', parameters: {
      'session_id': _sessionId,
      'timestamp': DateTime.now().toIso8601String(),
    });
  }

  /// Track screen view
  void trackScreenView(String screenName, {Map<String, dynamic>? parameters}) {
    if (!_analyticsEnabled) return;
    
    trackEvent('screen_view', parameters: {
      'screen_name': screenName,
      'session_id': _sessionId,
      ...?parameters,
    });
  }

  /// Track user action
  void trackUserAction(String action, {Map<String, dynamic>? parameters}) {
    if (!_analyticsEnabled) return;
    
    trackEvent('user_action', parameters: {
      'action': action,
      'session_id': _sessionId,
      ...?parameters,
    });
  }

  /// Track document operations
  void trackDocumentOperation(DocumentOperation operation, {
    String? documentId,
    int? documentSize,
    String? documentType,
    bool? success,
    String? errorMessage,
  }) {
    if (!_analyticsEnabled) return;
    
    trackEvent('document_operation', parameters: {
      'operation': operation.name,
      'document_id': documentId,
      'document_size': documentSize,
      'document_type': documentType,
      'success': success,
      'error_message': errorMessage,
      'session_id': _sessionId,
    });
  }

  /// Track OCR performance
  void trackOCRPerformance({
    required Duration processingTime,
    required int imageSize,
    required int textLength,
    required double confidence,
    String? language,
    bool? success,
    String? errorMessage,
  }) {
    if (!_analyticsEnabled) return;
    
    final ocrData = OCRPerformanceData(
      processingTime: processingTime,
      imageSize: imageSize,
      textLength: textLength,
      confidence: confidence,
      language: language,
      success: success ?? true,
      errorMessage: errorMessage,
      timestamp: DateTime.now(),
    );
    
    _ocrMetrics.add(ocrData);
    
    trackEvent('ocr_performance', parameters: {
      'processing_time_ms': processingTime.inMilliseconds,
      'image_size_bytes': imageSize,
      'text_length': textLength,
      'confidence': confidence,
      'language': language,
      'success': success,
      'error_message': errorMessage,
      'session_id': _sessionId,
    });
  }

  /// Track export operations
  void trackExportOperation({
    required ExportFormat format,
    required Duration processingTime,
    required int documentSize,
    bool? success,
    String? errorMessage,
  }) {
    if (!_analyticsEnabled) return;
    
    trackEvent('export_operation', parameters: {
      'format': format.name,
      'processing_time_ms': processingTime.inMilliseconds,
      'document_size': documentSize,
      'success': success,
      'error_message': errorMessage,
      'session_id': _sessionId,
    });
  }

  /// Track app performance
  void trackPerformance(String operationName, Duration duration, {Map<String, dynamic>? metadata}) {
    if (!_analyticsEnabled) return;
    
    final metric = PerformanceMetric(
      operationName: operationName,
      duration: duration,
      timestamp: DateTime.now(),
      metadata: metadata ?? {},
    );
    
    _performanceMetrics[operationName] = metric;
    
    trackEvent('performance_metric', parameters: {
      'operation': operationName,
      'duration_ms': duration.inMilliseconds,
      'session_id': _sessionId,
      ...?metadata,
    });
  }

  /// Track errors and crashes
  void trackError({
    required String error,
    String? stackTrace,
    String? context,
    bool? isFatal,
  }) {
    if (!_analyticsEnabled) return;
    
    trackEvent('error_occurred', parameters: {
      'error': error,
      'stack_trace': stackTrace,
      'context': context,
      'is_fatal': isFatal ?? false,
      'session_id': _sessionId,
    });
    
    _logger.e('Analytics tracked error: $error');
  }

  /// Track feature usage
  void trackFeatureUsage(String featureName, {Map<String, dynamic>? parameters}) {
    if (!_analyticsEnabled) return;
    
    trackEvent('feature_usage', parameters: {
      'feature': featureName,
      'session_id': _sessionId,
      ...?parameters,
    });
  }

  /// Track user preferences
  void trackUserPreference(String preference, dynamic value) {
    if (!_analyticsEnabled) return;
    
    trackEvent('user_preference', parameters: {
      'preference': preference,
      'value': value.toString(),
      'session_id': _sessionId,
    });
  }

  /// Generic event tracking
  void trackEvent(String eventName, {Map<String, dynamic>? parameters}) {
    if (!_analyticsEnabled) return;
    
    final event = AnalyticsEvent(
      name: eventName,
      parameters: parameters ?? {},
      timestamp: DateTime.now(),
      sessionId: _sessionId ?? '',
    );
    
    _eventQueue.add(event);
    
    // Auto-flush if queue is getting large
    if (_eventQueue.length > 50) {
      _flushEvents();
    }
  }

  /// Get OCR performance statistics
  OCRPerformanceStats getOCRPerformanceStats() {
    if (_ocrMetrics.isEmpty) {
      return const OCRPerformanceStats();
    }
    
    final successfulMetrics = _ocrMetrics.where((m) => m.success).toList();
    final totalProcessingTime = _ocrMetrics.fold<Duration>(
      Duration.zero,
      (sum, metric) => sum + metric.processingTime,
    );
    
    final avgProcessingTime = Duration(
      milliseconds: totalProcessingTime.inMilliseconds ~/ _ocrMetrics.length,
    );
    
    final avgConfidence = _ocrMetrics.fold<double>(
      0.0,
      (sum, metric) => sum + metric.confidence,
    ) / _ocrMetrics.length;
    
    return OCRPerformanceStats(
      totalOperations: _ocrMetrics.length,
      successfulOperations: successfulMetrics.length,
      averageProcessingTime: avgProcessingTime,
      averageConfidence: avgConfidence,
      successRate: successfulMetrics.length / _ocrMetrics.length,
    );
  }

  /// Get app usage statistics
  AppUsageStats getAppUsageStats() {
    final sessionDuration = _sessionStartTime != null
        ? DateTime.now().difference(_sessionStartTime!)
        : Duration.zero;
        
    final documentOperations = _eventQueue
        .where((event) => event.name == 'document_operation')
        .length;
        
    final screenViews = _eventQueue
        .where((event) => event.name == 'screen_view')
        .length;
    
    return AppUsageStats(
      sessionDuration: sessionDuration,
      documentOperations: documentOperations,
      screenViews: screenViews,
      totalEvents: _eventQueue.length,
    );
  }

  /// Enable or disable analytics
  Future<void> setAnalyticsEnabled(bool enabled) async {
    _analyticsEnabled = enabled;
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('analytics_enabled', enabled);
    
    if (!enabled) {
      _eventQueue.clear();
      _performanceMetrics.clear();
      _ocrMetrics.clear();
    }
    
    _logger.i('Analytics ${enabled ? 'enabled' : 'disabled'}');
  }

  /// Initialize session
  Future<void> _initializeSession() async {
    _sessionId = _generateSessionId();
    _sessionStartTime = DateTime.now();
    
    // Collect device information
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final androidInfo = await _deviceInfo.androidInfo;
        _sessionData['device_model'] = androidInfo.model;
        _sessionData['device_manufacturer'] = androidInfo.manufacturer;
        _sessionData['os_version'] = androidInfo.version.release;
        _sessionData['platform'] = 'android';
      } else if (defaultTargetPlatform == TargetPlatform.iOS) {
        final iosInfo = await _deviceInfo.iosInfo;
        _sessionData['device_model'] = iosInfo.model;
        _sessionData['device_name'] = iosInfo.name;
        _sessionData['os_version'] = iosInfo.systemVersion;
        _sessionData['platform'] = 'ios';
      }
      
      final packageInfo = await PackageInfo.fromPlatform();
      _sessionData['app_version'] = packageInfo.version;
      _sessionData['build_number'] = packageInfo.buildNumber;
    } catch (e) {
      _logger.w('Failed to collect device info: $e');
    }
  }

  /// Load analytics settings
  Future<void> _loadAnalyticsSettings() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _analyticsEnabled = prefs.getBool('analytics_enabled') ?? true;
    } catch (e) {
      _logger.w('Failed to load analytics settings: $e');
      _analyticsEnabled = true;
    }
  }

  /// Start periodic event flushing
  void _startPeriodicFlush() {
    _flushTimer = Timer.periodic(const Duration(minutes: 5), (timer) {
      _flushEvents();
    });
  }

  /// Flush events to storage/server
  Future<void> _flushEvents() async {
    if (_eventQueue.isEmpty) return;
    
    try {
      // In production, send to analytics server
      // For now, save to local storage for debugging
      await _saveEventsToStorage();
      
      _logger.i('Flushed ${_eventQueue.length} analytics events');
      _eventQueue.clear();
    } catch (e) {
      _logger.e('Failed to flush events: $e');
    }
  }

  /// Save events to local storage
  Future<void> _saveEventsToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final eventsJson = _eventQueue.map((event) => event.toJson()).toList();
      
      // Keep only last 1000 events to prevent storage bloat
      final existingEventsJson = prefs.getString('analytics_events');
      List<dynamic> allEvents = [];
      
      if (existingEventsJson != null) {
        allEvents = jsonDecode(existingEventsJson);
      }
      
      allEvents.addAll(eventsJson);
      
      // Keep only recent events
      if (allEvents.length > 1000) {
        allEvents = allEvents.sublist(allEvents.length - 1000);
      }
      
      await prefs.setString('analytics_events', jsonEncode(allEvents));
    } catch (e) {
      _logger.e('Error saving events to storage: $e');
    }
  }

  /// Generate unique session ID
  String _generateSessionId() {
    return 'session_${DateTime.now().millisecondsSinceEpoch}';
  }

  /// Dispose resources
  void dispose() {
    _flushTimer?.cancel();
    _flushEvents();
  }
}

/// Analytics event model
class AnalyticsEvent {
  final String name;
  final Map<String, dynamic> parameters;
  final DateTime timestamp;
  final String sessionId;

  const AnalyticsEvent({
    required this.name,
    required this.parameters,
    required this.timestamp,
    required this.sessionId,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'parameters': parameters,
      'timestamp': timestamp.toIso8601String(),
      'session_id': sessionId,
    };
  }

  factory AnalyticsEvent.fromJson(Map<String, dynamic> json) {
    return AnalyticsEvent(
      name: json['name'],
      parameters: Map<String, dynamic>.from(json['parameters']),
      timestamp: DateTime.parse(json['timestamp']),
      sessionId: json['session_id'],
    );
  }
}

/// Performance metric model
class PerformanceMetric {
  final String operationName;
  final Duration duration;
  final DateTime timestamp;
  final Map<String, dynamic> metadata;

  const PerformanceMetric({
    required this.operationName,
    required this.duration,
    required this.timestamp,
    this.metadata = const {},
  });
}

/// OCR performance data
class OCRPerformanceData {
  final Duration processingTime;
  final int imageSize;
  final int textLength;
  final double confidence;
  final String? language;
  final bool success;
  final String? errorMessage;
  final DateTime timestamp;

  const OCRPerformanceData({
    required this.processingTime,
    required this.imageSize,
    required this.textLength,
    required this.confidence,
    this.language,
    required this.success,
    this.errorMessage,
    required this.timestamp,
  });
}

/// OCR performance statistics
class OCRPerformanceStats {
  final int totalOperations;
  final int successfulOperations;
  final Duration averageProcessingTime;
  final double averageConfidence;
  final double successRate;

  const OCRPerformanceStats({
    this.totalOperations = 0,
    this.successfulOperations = 0,
    this.averageProcessingTime = Duration.zero,
    this.averageConfidence = 0.0,
    this.successRate = 0.0,
  });
}

/// App usage statistics
class AppUsageStats {
  final Duration sessionDuration;
  final int documentOperations;
  final int screenViews;
  final int totalEvents;

  const AppUsageStats({
    required this.sessionDuration,
    required this.documentOperations,
    required this.screenViews,
    required this.totalEvents,
  });
}

/// Document operations enum
enum DocumentOperation {
  create,
  edit,
  delete,
  export,
  import,
  ocr,
  share,
}

/// Export formats enum
enum ExportFormat {
  pdf,
  docx,
  txt,
  html,
  image,
}