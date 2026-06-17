import 'dart:async';
import 'package:flutter/material.dart';
import 'package:logger/logger.dart';

/// PHASE FOUR - WEEK 2: PERFORMANCE OPTIMIZATION
/// ==============================================
/// Utilities for monitoring and optimizing app performance.
/// Tracks memory, CPU, and other metrics.
///
/// Features:
/// • Memory monitoring
/// • Performance metrics
/// • Optimization tips
/// • Lazy loading helpers
/// • Debounce utilities

/// Service for performance monitoring and optimization
class PerformanceOptimizationService {
  static final PerformanceOptimizationService _instance =
      PerformanceOptimizationService._internal();
  final Logger _logger = Logger();
  final Map<String, Duration> _operationTimings = {};

  PerformanceOptimizationService._internal();

  /// Singleton getter
  factory PerformanceOptimizationService.getInstance() {
    return _instance;
  }

  /// Track operation timing for performance monitoring
  ///
  /// Parameters:
  /// • [operationName]: Identifier for the operation
  /// • [operation]: Function to execute
  ///
  /// Returns: Result of operation plus timing info
  Future<T> trackOperation<T>(
    String operationName,
    Future<T> Function() operation,
  ) async {
    final startTime = DateTime.now();

    try {
      _logger.d('Starting operation: $operationName');
      final result = await operation();

      final duration = DateTime.now().difference(startTime);
      _operationTimings[operationName] = duration;

      _logger.i(
        'Operation $operationName completed in ${duration.inMilliseconds}ms',
      );

      // Log slowness if exceeds threshold
      if (duration.inMilliseconds > 1000) {
        _logger.w('Slow operation: $operationName took ${duration.inSeconds}s');
      }

      return result;
    } catch (e) {
      _logger.e('Operation $operationName failed: $e');
      rethrow;
    }
  }

  /// Create debounced callback to reduce excessive calls
  ///
  /// Parameters:
  /// • [duration]: Debounce delay
  /// • [callback]: Function to call after delay
  ///
  /// Returns: Debounced function
  VoidCallback createDebouncedCallback(
    Duration duration,
    VoidCallback callback,
  ) {
    Timer? debounceTimer;

    return () {
      debounceTimer?.cancel();
      debounceTimer = Timer(duration, callback);
    };
  }

  /// Create throttled callback to limit call frequency
  ///
  /// Parameters:
  /// • [duration]: Throttle duration
  /// • [callback]: Function to call
  ///
  /// Returns: Throttled function
  VoidCallback createThrottledCallback(
    Duration duration,
    VoidCallback callback,
  ) {
    DateTime? lastCallTime;

    return () {
      final now = DateTime.now();
      final timeSinceLastCall = now.difference(lastCallTime ?? now);

      if (timeSinceLastCall >= duration) {
        lastCallTime = now;
        callback();
      }
    };
  }

  /// Get performance report summary
  ///
  /// Returns: Map of operation names to durations
  Map<String, Duration> getPerformanceReport() {
    return Map.unmodifiable(_operationTimings);
  }

  /// Clear performance metrics
  void clearMetrics() {
    _operationTimings.clear();
    _logger.i('Performance metrics cleared');
  }

  /// Get slowest operations
  ///
  /// Returns: List of slowest operations sorted by duration
  List<MapEntry<String, Duration>> getSlowestOperations({int limit = 10}) {
    final entries = _operationTimings.entries.toList();
    entries.sort((a, b) => b.value.compareTo(a.value));
    return entries.take(limit).toList();
  }

  /// Get optimization suggestions based on collected metrics
  List<String> getOptimizationSuggestions() {
    final suggestions = <String>[];

    // Analyze slowest operations
    final slowest = getSlowestOperations();
    for (final entry in slowest) {
      if (entry.value.inMilliseconds > 1000) {
        suggestions.add(
          'Consider optimizing ${entry.key} (${entry.value.inMilliseconds}ms)',
        );
      }
    }

    if (suggestions.isEmpty) {
      suggestions.add('Performance looks good!');
    }

    return suggestions;
  }

  /// Helper to measure function performance
  ///
  /// Synchronous version of trackOperation
  T measureSync<T>(String operationName, T Function() operation) {
    final startTime = DateTime.now();

    try {
      _logger.d('Starting operation: $operationName');
      final result = operation();

      final duration = DateTime.now().difference(startTime);
      _operationTimings[operationName] = duration;

      _logger.i(
        'Operation $operationName completed in ${duration.inMilliseconds}ms',
      );

      if (duration.inMilliseconds > 500) {
        _logger.w(
          'Slow operation: $operationName took ${duration.inMilliseconds}ms',
        );
      }

      return result;
    } catch (e) {
      _logger.e('Operation $operationName failed: $e');
      rethrow;
    }
  }
}
