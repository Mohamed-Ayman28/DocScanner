import 'dart:io';
import 'package:flutter/material.dart';
import '../services/thumbnail_cache_service.dart';
import '../core/constants/app_colors.dart';

/// PHASE FOUR - WEEK 2: DOCUMENT THUMBNAIL WIDGET
/// ===============================================
/// Efficient thumbnail display with caching.
/// Prevents repeated image loading and reduces memory usage.
///
/// Features:
/// • Cached thumbnail loading
/// • Error handling with fallback
/// • Loading indicator
/// • Smooth transitions

/// Widget for displaying document thumbnails with caching
class DocumentThumbnailWidget extends StatefulWidget {
  final String imagePath;
  final String documentId;
  final double width;
  final double height;
  final BorderRadius borderRadius;

  const DocumentThumbnailWidget({
    Key? key,
    required this.imagePath,
    required this.documentId,
    this.width = 120,
    this.height = 120,
    this.borderRadius = const BorderRadius.all(Radius.circular(8)),
  }) : super(key: key);

  @override
  State<DocumentThumbnailWidget> createState() =>
      _DocumentThumbnailWidgetState();
}

class _DocumentThumbnailWidgetState extends State<DocumentThumbnailWidget> {
  late Future<String?> _thumbnailFuture;

  @override
  void initState() {
    super.initState();
    _thumbnailFuture = _loadThumbnail();
  }

  /// Load thumbnail using cache service
  Future<String?> _loadThumbnail() async {
    final cacheService = ThumbnailCacheService.getInstance();
    return cacheService.getThumbnail(widget.imagePath, widget.documentId);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: AppColors.backgroundColor,
        borderRadius: widget.borderRadius,
      ),
      child: ClipRRect(
        borderRadius: widget.borderRadius,
        child: FutureBuilder<String?>(
          future: _thumbnailFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(strokeWidth: 2),
              );
            }

            if (snapshot.hasError ||
                !snapshot.hasData ||
                snapshot.data == null) {
              return _buildErrorPlaceholder();
            }

            return _buildThumbnailImage(snapshot.data!);
          },
        ),
      ),
    );
  }

  /// Build placeholder for error state
  Widget _buildErrorPlaceholder() {
    return Container(
      color: AppColors.backgroundColor,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_not_supported,
              color: AppColors.primaryColor.withOpacity(0.3),
              size: 32,
            ),
            const SizedBox(height: 4),
            Text(
              'No preview',
              style: Theme.of(
                context,
              ).textTheme.labelSmall?.copyWith(color: Colors.grey[400]),
            ),
          ],
        ),
      ),
    );
  }

  /// Build thumbnail image from file
  Widget _buildThumbnailImage(String imagePath) {
    return Image.file(
      File(imagePath),
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return _buildErrorPlaceholder();
      },
    );
  }
}
