import 'package:flutter/material.dart';
import '../services/performance_optimization_service.dart';

/// PHASE FOUR - WEEK 2: PERFORMANCE MONITORING WIDGET
/// ==================================================
/// Debug widget showing real-time performance metrics.
/// Displays memory, operation timings, and optimization suggestions.
///
/// Features:
/// • Real-time metrics display
/// • Slowest operations list
/// • Optimization suggestions
/// • Debug-only visibility
/// • Expandable panel

/// Debug widget for monitoring app performance
class PerformanceMonitoringWidget extends StatefulWidget {
  final bool visible;

  const PerformanceMonitoringWidget({Key? key, this.visible = true})
      : super(key: key);

  @override
  State<PerformanceMonitoringWidget> createState() =>
      _PerformanceMonitoringWidgetState();
}

class _PerformanceMonitoringWidgetState
    extends State<PerformanceMonitoringWidget> {
  bool _expanded = false;
  late PerformanceOptimizationService _perfService;

  @override
  void initState() {
    super.initState();
    _perfService = PerformanceOptimizationService.getInstance();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.visible) {
      return const SizedBox.shrink();
    }

    return Positioned(
      bottom: 16,
      right: 16,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        width: _expanded ? 300 : 60,
        height: _expanded ? 400 : 60,
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: _expanded ? _buildExpandedView() : _buildCollapsedView(),
      ),
    );
  }

  /// Build collapsed view (just button)
  Widget _buildCollapsedView() {
    return Center(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => setState(() => _expanded = true),
          borderRadius: BorderRadius.circular(12),
          child: _wrapWithTooltip(
            message: 'Performance Metrics',
            child: const Icon(Icons.speed, color: Colors.white, size: 32),
          ),
        ),
      ),
    );
  }

  /// Build expanded view with metrics
  Widget _buildExpandedView() {
    final slowest = _perfService.getSlowestOperations(limit: 5);
    final suggestions = _perfService.getOptimizationSuggestions();

    return Column(
      children: [
        // Header
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue.withOpacity(0.8),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(12),
              topRight: Radius.circular(12),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Performance',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              InkWell(
                onTap: () => setState(() => _expanded = false),
                child: const Icon(Icons.close, color: Colors.white, size: 16),
              ),
            ],
          ),
        ),

        // Content
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Slowest operations
                if (slowest.isNotEmpty) ...[
                  const Text(
                    'Slowest Operations:',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  for (final entry in slowest)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Text(
                        '${entry.key}\n${entry.value.inMilliseconds}ms',
                        style: TextStyle(
                          color: entry.value.inMilliseconds > 1000
                              ? Colors.red.shade300
                              : Colors.green.shade300,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                ],

                // Suggestions
                const Text(
                  'Suggestions:',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                for (final suggestion in suggestions)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      '• $suggestion',
                      style: const TextStyle(
                        color: Colors.yellow,
                        fontSize: 10,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),

        // Footer actions
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: Colors.white.withOpacity(0.1)),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _wrapWithTooltip(
                message: 'Clear Metrics',
                child: InkWell(
                  onTap: () {
                    _perfService.clearMetrics();
                    setState(() {});
                  },
                  child: const Icon(
                    Icons.refresh,
                    color: Colors.white70,
                    size: 16,
                  ),
                ),
              ),
              _wrapWithTooltip(
                message: 'Close',
                child: InkWell(
                  onTap: () => setState(() => _expanded = false),
                  child: const Icon(
                    Icons.close,
                    color: Colors.white70,
                    size: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _wrapWithTooltip({required String message, required Widget child}) {
    if (Overlay.maybeOf(context) == null) {
      return child;
    }

    return Tooltip(message: message, child: child);
  }
}
