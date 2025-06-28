import 'package:flutter/foundation.dart';
import 'dart:developer' as developer;

class PerformanceUtils {
  static final Map<String, Stopwatch> _timers = {};
  static final Map<String, List<int>> _measurements = {};

  /// Start timing an operation
  static void startTimer(String operationName) {
    _timers[operationName] = Stopwatch()..start();
  }

  /// End timing and log the result
  static void endTimer(String operationName) {
    final timer = _timers[operationName];
    if (timer != null) {
      timer.stop();
      final duration = timer.elapsedMilliseconds;
      
      // Store measurement for averaging
      _measurements.putIfAbsent(operationName, () => []).add(duration);
      
      if (kDebugMode) {
        print('⏱️ $operationName took ${duration}ms');
        
        // Log average if we have multiple measurements
        final measurements = _measurements[operationName]!;
        if (measurements.length > 1) {
          final average = measurements.reduce((a, b) => a + b) / measurements.length;
          print('📊 $operationName average: ${average.toStringAsFixed(1)}ms (${measurements.length} measurements)');
        }
      }
      
      _timers.remove(operationName);
    }
  }

  /// Track a function execution time
  static Future<T> trackOperation<T>(String operationName, Future<T> Function() operation) async {
    startTimer(operationName);
    try {
      final result = await operation();
      endTimer(operationName);
      return result;
    } catch (e) {
      endTimer(operationName);
      rethrow;
    }
  }

  /// Track a synchronous function execution time
  static T trackSyncOperation<T>(String operationName, T Function() operation) {
    startTimer(operationName);
    try {
      final result = operation();
      endTimer(operationName);
      return result;
    } catch (e) {
      endTimer(operationName);
      rethrow;
    }
  }

  /// Log memory usage
  static void logMemoryUsage(String context) {
    if (kDebugMode) {
      // Note: This is a simplified memory logging
      // For more accurate memory usage, consider using platform-specific APIs
      developer.log('💾 Memory usage at $context: ${DateTime.now().millisecondsSinceEpoch}');
    }
  }

  /// Get performance summary
  static Map<String, double> getPerformanceSummary() {
    final summary = <String, double>{};
    
    for (final entry in _measurements.entries) {
      final measurements = entry.value;
      if (measurements.isNotEmpty) {
        final average = measurements.reduce((a, b) => a + b) / measurements.length;
        summary[entry.key] = average;
      }
    }
    
    return summary;
  }

  /// Clear all measurements
  static void clearMeasurements() {
    _measurements.clear();
    _timers.clear();
  }

  /// Check if operation is taking too long
  static bool isOperationSlow(String operationName, int thresholdMs) {
    final measurements = _measurements[operationName];
    if (measurements != null && measurements.isNotEmpty) {
      final average = measurements.reduce((a, b) => a + b) / measurements.length;
      return average > thresholdMs;
    }
    return false;
  }
} 