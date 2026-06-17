import 'package:flutter/material.dart';
import '../models/document.dart';
import '../services/formatted_export_service.dart';
import '../services/docx_export_service.dart';
import '../services/share_service.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/responsive_helper.dart';

/// Enhanced Export Screen with Rich Text Support
/// Phase Two - Week 2 Implementation / Phase Three - Week 1 Enhancement
/// Supports: Formatted PDF, HTML, Markdown, JSON Delta, DOCX, Plain Text
enum ExportFormat { pdf, html, markdown, json, docx }

class EnhancedExportScreen extends StatefulWidget {
  final Document? document;

  const EnhancedExportScreen({Key? key, this.document}) : super(key: key);

  @override
  State<EnhancedExportScreen> createState() => _EnhancedExportScreenState();
}

class _EnhancedExportScreenState extends State<EnhancedExportScreen> {
  final FormattedExportService _exportService = FormattedExportService();
  final DocxExportService _docxExportService = DocxExportService();
  final ShareService _shareService = ShareService();

  ExportFormat _selectedFormat = ExportFormat.pdf;
  bool _preserveFormatting = true;
  bool _includeMetadata = true;
  bool _isExporting = false;
  String? _exportMessage;

  @override
  Widget build(BuildContext context) {
    final isFormatted = widget.document?.isFormattedContent ?? false;
    final outerPadding = ResponsiveHelper.getResponsivePadding(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Export Document'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: outerPadding,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Document info
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppConstants.paddingMedium),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Document: ${widget.document?.title ?? "Unknown"}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppConstants.paddingSmall),
                        Text(
                          isFormatted
                              ? '✓ Formatted Document (Rich Text)'
                              : '○ Plain Text Document',
                          style: TextStyle(
                            color: isFormatted
                                ? AppColors.successColor
                                : AppColors.textSecondary,
                            fontSize: AppConstants.fontSizeSmall,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppConstants.paddingMedium),

                // Format selection
                Text(
                  'Export Format',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppConstants.paddingSmall),
                _buildFormatSelector(isFormatted),
                const SizedBox(height: AppConstants.paddingMedium),

                // Export options
                if (isFormatted) ...[
                  Text(
                    'Export Options',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppConstants.paddingSmall),
                  CheckboxListTile(
                    title: const Text('Preserve Formatting'),
                    subtitle: const Text('Keep colors, fonts, and styles'),
                    value: _preserveFormatting,
                    onChanged: (value) {
                      setState(() => _preserveFormatting = value ?? true);
                    },
                  ),
                  CheckboxListTile(
                    title: const Text('Include Metadata'),
                    subtitle: const Text('Add document title and timestamps'),
                    value: _includeMetadata,
                    onChanged: (value) {
                      setState(() => _includeMetadata = value ?? true);
                    },
                  ),
                  const SizedBox(height: AppConstants.paddingMedium),
                ],

                // Status message
                if (_exportMessage != null)
                  Container(
                    decoration: BoxDecoration(
                      color: _exportMessage!.contains('successfully')
                          ? AppColors.successColor.withOpacity(0.1)
                          : AppColors.errorColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(
                        AppConstants.radiusMedium,
                      ),
                      border: Border.all(
                        color: _exportMessage!.contains('successfully')
                            ? AppColors.successColor
                            : AppColors.errorColor,
                      ),
                    ),
                    padding: const EdgeInsets.all(AppConstants.paddingSmall),
                    child: Text(
                      _exportMessage!,
                      style: TextStyle(
                        color: _exportMessage!.contains('successfully')
                            ? AppColors.successColor
                            : AppColors.errorColor,
                        fontSize: AppConstants.fontSizeSmall,
                      ),
                    ),
                  ),
                const SizedBox(height: AppConstants.paddingMedium),

                // Export button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: _isExporting
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.download),
                    label: Text(
                      _isExporting ? 'Exporting...' : 'Export Document',
                    ),
                    onPressed: _isExporting ? null : _performExport,
                  ),
                ),
                const SizedBox(height: AppConstants.paddingSmall),

                // Format info
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.backgroundColor,
                    borderRadius: BorderRadius.circular(
                      AppConstants.radiusMedium,
                    ),
                    border: Border.all(color: AppColors.borderColor),
                  ),
                  padding: const EdgeInsets.all(AppConstants.paddingMedium),
                  child: _buildFormatInfo(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormatSelector(bool isFormatted) {
    final formats = isFormatted
        ? [
            ExportFormat.pdf,
            ExportFormat.docx,
            ExportFormat.html,
            ExportFormat.markdown,
            ExportFormat.json,
          ]
        : [ExportFormat.pdf, ExportFormat.docx];

    return Wrap(
      spacing: AppConstants.paddingSmall,
      runSpacing: AppConstants.paddingSmall,
      children: formats
          .map(
            (format) => FilterChip(
              label: Text(_formatLabel(format)),
              selected: _selectedFormat == format,
              onSelected: (selected) {
                if (selected) {
                  setState(() => _selectedFormat = format);
                }
              },
            ),
          )
          .toList(),
    );
  }

  Widget _buildFormatInfo() {
    switch (_selectedFormat) {
      case ExportFormat.pdf:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PDF (Portable Document Format)',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Universal format compatible with all devices. Perfect for sharing and printing. '
              'Preserves formatting and layout.',
              style: TextStyle(fontSize: AppConstants.fontSizeSmall),
            ),
          ],
        );
      case ExportFormat.docx:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'DOCX (Microsoft Word)',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Professional Word document format. Fully editable in Microsoft Word, Google Docs. '
              'Best for continued editing and professional distribution.',
              style: TextStyle(fontSize: AppConstants.fontSizeSmall),
            ),
          ],
        );
      case ExportFormat.html:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'HTML (Web Format)',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Web-compatible format with embedded styles. Open in any browser. '
              'Best for online viewing and sharing.',
              style: TextStyle(fontSize: AppConstants.fontSizeSmall),
            ),
          ],
        );
      case ExportFormat.markdown:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Markdown (Text Format)',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Plain text with markdown syntax. Lightweight and editable. '
              'Great for documentation and version control.',
              style: TextStyle(fontSize: AppConstants.fontSizeSmall),
            ),
          ],
        );
      case ExportFormat.json:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'JSON Delta (Data Format)',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Quill Delta format with complete formatting data. For backup and '
              'reimport into rich text editors.',
              style: TextStyle(fontSize: AppConstants.fontSizeSmall),
            ),
          ],
        );
    }
  }

  String _formatLabel(ExportFormat format) {
    switch (format) {
      case ExportFormat.pdf:
        return 'PDF';
      case ExportFormat.docx:
        return 'Word (.docx)';
      case ExportFormat.html:
        return 'HTML';
      case ExportFormat.markdown:
        return 'Markdown';
      case ExportFormat.json:
        return 'JSON';
    }
  }

  Future<void> _performExport() async {
    if (widget.document == null) {
      _showErrorMessage('No document to export');
      return;
    }

    setState(() {
      _isExporting = true;
      _exportMessage = null;
    });

    try {
      var exportedFile;

      switch (_selectedFormat) {
        case ExportFormat.pdf:
          exportedFile = await _exportService.exportAsFormattedPDF(
            widget.document!,
            includeMetadata: _includeMetadata,
          );
          break;
        case ExportFormat.docx:
          exportedFile = await _docxExportService.exportAsDOCX(
            widget.document!,
            includeMetadata: _includeMetadata,
            preserveFormatting: _preserveFormatting,
          );
          break;
        case ExportFormat.html:
          exportedFile = await _exportService.exportAsHTML(
            widget.document!,
            includeStyles: _preserveFormatting,
            includeMetadata: _includeMetadata,
          );
          break;
        case ExportFormat.markdown:
          exportedFile = await _exportService.exportAsMarkdown(
            widget.document!,
            includeMetadata: _includeMetadata,
          );
          break;
        case ExportFormat.json:
          exportedFile = await _exportService.exportAsJSONDelta(
            widget.document!,
            includeMetadata: _includeMetadata,
          );
          break;
      }

      if (exportedFile != null) {
        _showSuccessMessage(
          'Exported successfully: ${exportedFile.path.split('/').last}',
        );

        // Offer to share
        _showShareDialog(exportedFile);
      } else {
        _showErrorMessage('Export failed. Please try again.');
      }
    } catch (e) {
      // Handle export error silently or show to user
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
      _showErrorMessage('Error during export: ${e.toString()}');
    } finally {
      setState(() => _isExporting = false);
    }
  }

  void _showSuccessMessage(String message) {
    setState(() => _exportMessage = '✓ $message');
  }

  void _showErrorMessage(String message) {
    setState(() => _exportMessage = '✗ $message');
  }

  Future<void> _showShareDialog(dynamic exportedFile) async {
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Export Successful'),
        content: const Text('Would you like to share this document?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context, true);
              await _shareService.shareFile(
                filePath: exportedFile.path,
                subject: 'Sharing: ${widget.document?.title}',
              );
            },
            child: const Text('Share'),
          ),
        ],
      ),
    );
  }
}
