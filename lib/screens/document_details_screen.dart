import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/document.dart';
import '../viewmodels/document_viewmodel.dart';
import '../services/share_service.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/responsive_helper.dart';
import 'rich_text_editor_screen.dart';

/// Document Details Screen
/// Displays detailed document information and metadata
/// Implemented in Week 6 - MVP enhancement for document management
class DocumentDetailsScreen extends StatefulWidget {
  final Document document;

  const DocumentDetailsScreen({Key? key, required this.document})
      : super(key: key);

  @override
  State<DocumentDetailsScreen> createState() => _DocumentDetailsScreenState();
}

class _DocumentDetailsScreenState extends State<DocumentDetailsScreen> {
  late DocumentViewModel _viewModel;
  late ShareService _shareService;

  @override
  void initState() {
    super.initState();
    _viewModel = DocumentViewModel();
    _shareService = ShareService();
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final outerPadding = ResponsiveHelper.getResponsivePadding(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Document Details'),
        elevation: 0,
        actions: [
          if (widget.document.pdfPath != null)
            IconButton(
              icon: const Icon(Icons.share),
              tooltip: 'Share',
              onPressed: _shareDocument,
            ),
          IconButton(
            icon: const Icon(Icons.delete),
            tooltip: 'Delete',
            onPressed: _showDeleteConfirmation,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: outerPadding,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ============ DOCUMENT INFO CARD ============
                Container(
                  margin: const EdgeInsets.all(AppConstants.paddingSmall),
                  padding: const EdgeInsets.all(AppConstants.paddingLarge),
                  decoration: BoxDecoration(
                    color: AppColors.cardColor,
                    borderRadius:
                        BorderRadius.circular(AppConstants.radiusLarge),
                    border: Border.all(color: AppColors.borderColor, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Document Title
                      Text(
                        widget.document.title,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppConstants.paddingLarge),

                      // Info Grid
                      _buildInfoRow('ID', widget.document.id),
                      const SizedBox(height: AppConstants.paddingMedium),
                      _buildInfoRow(
                        'Created',
                        _formatDateTime(widget.document.createdAt),
                      ),
                      const SizedBox(height: AppConstants.paddingMedium),
                      _buildInfoRow(
                        'Last Edited',
                        _formatDateTime(widget.document.lastEditedAt),
                      ),
                      const SizedBox(height: AppConstants.paddingMedium),
                      _buildInfoRow(
                        'Characters',
                        '${widget.document.extractedText?.length ?? 0}',
                      ),
                      const SizedBox(height: AppConstants.paddingMedium),
                      _buildInfoRow(
                        'Words',
                        _countWords(widget.document.extractedText ?? ''),
                      ),
                    ],
                  ),
                ),

                // ============ EXTRACTED TEXT PREVIEW ============
                if (widget.document.extractedText != null &&
                    widget.document.extractedText!.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.all(AppConstants.paddingSmall),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Extracted Text Preview',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppConstants.paddingMedium),
                        Container(
                          padding:
                              const EdgeInsets.all(AppConstants.paddingMedium),
                          decoration: BoxDecoration(
                            color: AppColors.cardColor,
                            borderRadius: BorderRadius.circular(
                              AppConstants.radiusMedium,
                            ),
                            border: Border.all(
                              color: AppColors.borderColor,
                              width: 1,
                            ),
                          ),
                          child: Text(
                            widget.document.extractedText!,
                            maxLines: 8,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: AppConstants.fontSizeSmall,
                              height: 1.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // ============ DOCUMENT STATUS ============
                Container(
                  margin: const EdgeInsets.all(AppConstants.paddingSmall),
                  padding: const EdgeInsets.all(AppConstants.paddingMedium),
                  decoration: BoxDecoration(
                    color: AppColors.infoLight.withOpacity(0.1),
                    borderRadius:
                        BorderRadius.circular(AppConstants.radiusMedium),
                    border: Border.all(color: AppColors.infoLight, width: 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.check_circle,
                            color: AppColors.infoColor,
                          ),
                          const SizedBox(width: AppConstants.paddingMedium),
                          Text(
                            'Favorite: ${widget.document.isFavorite ? "Yes" : "No"}',
                            style: TextStyle(
                              color: AppColors.infoColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      if (widget.document.pdfPath != null) ...[
                        const SizedBox(height: AppConstants.paddingMedium),
                        Row(
                          children: [
                            const Icon(
                              Icons.picture_as_pdf,
                              color: AppColors.errorColor,
                            ),
                            const SizedBox(width: AppConstants.paddingMedium),
                            const Text(
                              'PDF Export Available',
                              style: TextStyle(
                                color: AppColors.errorColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                // ============ ACTION BUTTONS ============
                Padding(
                  padding: const EdgeInsets.all(AppConstants.paddingSmall),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Edit Button
                      ElevatedButton.icon(
                        icon: const Icon(Icons.edit),
                        label: const Text('Edit Document'),
                        onPressed: _editDocument,
                      ),
                      const SizedBox(height: AppConstants.paddingMedium),

                      // Toggle Favorite
                      OutlinedButton.icon(
                        icon: Icon(
                          widget.document.isFavorite
                              ? Icons.favorite
                              : Icons.favorite_border,
                        ),
                        label: Text(
                          widget.document.isFavorite
                              ? 'Remove from Favorites'
                              : 'Add to Favorites',
                        ),
                        onPressed: _toggleFavorite,
                      ),
                      const SizedBox(height: AppConstants.paddingMedium),

                      // View Full Text
                      OutlinedButton.icon(
                        icon: const Icon(Icons.text_fields),
                        label: const Text('View Full Text'),
                        onPressed: _viewFullText,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppConstants.paddingLarge),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    final labelWidth = ResponsiveHelper.isPhone(context) ? 88.0 : 120.0;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: labelWidth,
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: AppConstants.fontSizeSmall),
          ),
        ),
      ],
    );
  }

  String _formatDateTime(DateTime dateTime) {
    return DateFormat('MMM d, yyyy h:mm a').format(dateTime);
  }

  String _countWords(String text) {
    return text.trim().split(RegExp(r'\s+')).length.toString();
  }

  Future<void> _editDocument() async {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RichTextEditorScreen(document: widget.document),
      ),
    ).then((_) {
      // Refresh document details after editing
      setState(() {});
    });
  }

  Future<void> _shareDocument() async {
    if (widget.document.pdfPath == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please export document as PDF first'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final success = await _shareService.shareFile(
      filePath: widget.document.pdfPath!,
      subject: 'Sharing: ${widget.document.title}',
    );

    if (!success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Share cancelled or failed'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _toggleFavorite() async {
    final success = await _viewModel.toggleFavorite(widget.document.id);

    if (success && mounted) {
      setState(() {
        // Document favorite status will be updated by ViewModel
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.document.isFavorite
                ? 'Removed from favorites'
                : 'Added to favorites',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _viewFullText() {
    if (widget.document.extractedText == null ||
        widget.document.extractedText!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No text extracted'),
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Full Text'),
        content: SingleChildScrollView(
          child: Text(widget.document.extractedText!),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Document'),
        content: Text(
          'Are you sure you want to delete "${widget.document.title}"?\n\nThis action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: _deleteDocument,
            style: TextButton.styleFrom(foregroundColor: AppColors.errorColor),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteDocument() async {
    Navigator.pop(context); // Close dialog

    try {
      final success = await _viewModel.deleteDocument(widget.document.id);

      if (mounted) {
        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Document deleted successfully'),
              duration: Duration(seconds: 2),
              backgroundColor: AppColors.successColor,
            ),
          );

          // Return to home after deletion
          Navigator.pop(context, true); // true indicates deletion
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to delete document'),
              duration: Duration(seconds: 2),
              backgroundColor: AppColors.errorColor,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.errorColor,
          ),
        );
      }
    }
  }
}
