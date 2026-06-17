import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/responsive_helper.dart';

import '../models/document.dart';
import '../services/pdf_service.dart';
import '../services/docx_export_service.dart';
import '../core/utils/logger.dart';

/// Export Screen for saving documents in various formats
/// Supports PDF and DOCX export
/// Production-ready export screen with direct file generation and status feedback
class ExportScreen extends StatefulWidget {
  final Document document;

  const ExportScreen({Key? key, required this.document}) : super(key: key);

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  String _selectedFormat = 'pdf';
  late String _fileName;
  late TextEditingController _fileNameController;
  bool _isExporting = false;
  String? _exportError;
  late PDFService _pdfService;
  late DocxExportService _docxExportService;

  String _resolveExportContent() {
    final edited = widget.document.editedText;
    if (edited != null && edited.trim().isNotEmpty) {
      return edited;
    }

    final extracted = widget.document.extractedText;
    if (extracted != null && extracted.trim().isNotEmpty) {
      return extracted;
    }

    return '';
  }

  @override
  void initState() {
    super.initState();
    _pdfService = PDFService();
    _docxExportService = DocxExportService();
    // Pre-populate filename from document title
    _fileName = widget.document.title
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .replaceAll(' ', '_')
        .toLowerCase();
    if (_fileName.isEmpty) {
      _fileName = 'document_${DateTime.now().millisecondsSinceEpoch}';
    }
    _fileNameController = TextEditingController(text: _fileName);
  }

  @override
  void dispose() {
    _fileNameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final outerPadding = ResponsiveHelper.getResponsivePadding(context);
    final stackButtons = ResponsiveHelper.getWidth(context) < 390;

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
                // ============ ERROR MESSAGE ============
                if (_exportError != null)
                  Padding(
                    padding: const EdgeInsets.only(
                      bottom: AppConstants.paddingMedium,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(AppConstants.paddingMedium),
                      decoration: BoxDecoration(
                        color: AppColors.errorColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusMedium,
                        ),
                        border: Border.all(
                          color: AppColors.errorColor,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: AppColors.errorColor,
                          ),
                          const SizedBox(width: AppConstants.paddingMedium),
                          Expanded(
                            child: Text(
                              _exportError!,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: AppColors.errorColor),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () =>
                                setState(() => _exportError = null),
                            iconSize: 20,
                          ),
                        ],
                      ),
                    ),
                  ),

                // ============ FILE NAME INPUT ============
                Text('File Name',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: AppConstants.paddingSmall),
                TextField(
                  controller: _fileNameController,
                  onChanged: (value) => _fileName = value,
                  decoration: InputDecoration(
                    hintText: 'Enter file name',
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _fileNameController.clear();
                        setState(() => _fileName = '');
                      },
                    ),
                  ),
                ),

                const SizedBox(height: AppConstants.paddingXLarge),

                // ============ FORMAT SELECTION ============
                Text(
                  'Export Format',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppConstants.paddingMedium),
                _buildFormatCard(
                  format: 'pdf',
                  icon: Icons.picture_as_pdf,
                  title: 'PDF Document',
                  description:
                      'Portable Document Format\nBest for sharing and printing',
                  isSelected: _selectedFormat == 'pdf',
                ),
                const SizedBox(height: AppConstants.paddingMedium),
                _buildFormatCard(
                  format: 'docx',
                  icon: Icons.description,
                  title: 'Word Document',
                  description: 'Microsoft Word Format\nEditable and compatible',
                  isSelected: _selectedFormat == 'docx',
                ),

                const SizedBox(height: AppConstants.paddingXLarge),

                // ============ OPTIONS ============
                Text(
                  'Export Options',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppConstants.paddingMedium),
                _buildOptionRow('Include Images', Icons.image, true),
                const SizedBox(height: AppConstants.paddingMedium),
                _buildOptionRow('Include Formatting', Icons.format_paint, true),
                const SizedBox(height: AppConstants.paddingMedium),
                _buildOptionRow(
                  'High Quality (Larger file)',
                  Icons.high_quality,
                  false,
                ),

                const SizedBox(height: AppConstants.paddingXLarge),

                // ============ EXPORT INFO ============
                Container(
                  padding: const EdgeInsets.all(AppConstants.paddingMedium),
                  decoration: BoxDecoration(
                    color: AppColors.infoLight.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(
                      AppConstants.radiusMedium,
                    ),
                    border: Border.all(color: AppColors.infoLight, width: 1.5),
                  ),
                  child: Text(
                    'Export as PDF for universal sharing or DOCX for continued editing in Word-compatible apps.',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: AppColors.infoColor),
                    textAlign: TextAlign.center,
                  ),
                ),

                const SizedBox(height: AppConstants.paddingLarge),

                // ============ ACTION BUTTONS ============
                if (stackButtons)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.arrow_back),
                        label: const Text('Cancel'),
                        onPressed: () => Navigator.pop(context),
                      ),
                      const SizedBox(height: AppConstants.paddingSmall),
                      ElevatedButton.icon(
                        icon: _isExporting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    Colors.white,
                                  ),
                                ),
                              )
                            : const Icon(Icons.download),
                        label: Text(_isExporting ? 'Exporting...' : 'Export'),
                        onPressed: _isExporting ? null : _performExport,
                      ),
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.arrow_back),
                          label: const Text('Cancel'),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                      const SizedBox(width: AppConstants.paddingMedium),
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: _isExporting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Colors.white,
                                    ),
                                  ),
                                )
                              : const Icon(Icons.download),
                          label: Text(_isExporting ? 'Exporting...' : 'Export'),
                          onPressed: _isExporting ? null : _performExport,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormatCard({
    required String format,
    required IconData icon,
    required String title,
    required String description,
    required bool isSelected,
    bool isDisabled = false,
  }) {
    return GestureDetector(
      onTap: isDisabled ? null : () => setState(() => _selectedFormat = format),
      child: Container(
        padding: const EdgeInsets.all(AppConstants.paddingMedium),
        decoration: BoxDecoration(
          color: isDisabled
              ? AppColors.textTertiary.withOpacity(0.05)
              : isSelected
                  ? AppColors.primaryLight.withOpacity(0.1)
                  : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(AppConstants.radiusLarge),
          border: Border.all(
            color: isDisabled
                ? AppColors.borderColor
                : isSelected
                    ? AppColors.primaryColor
                    : AppColors.borderColor,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 40,
              color: isDisabled
                  ? AppColors.textTertiary
                  : isSelected
                      ? AppColors.primaryColor
                      : AppColors.textSecondary,
            ),
            const SizedBox(width: AppConstants.paddingMedium),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        title,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: isDisabled ? AppColors.textTertiary : null,
                            ),
                      ),
                      if (isDisabled)
                        Padding(
                          padding: const EdgeInsets.only(
                            left: AppConstants.paddingSmall,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.warningLight.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'Phase 3',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: AppColors.warningColor,
                                    fontSize: 10,
                                  ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: isDisabled ? AppColors.textTertiary : null,
                        ),
                  ),
                ],
              ),
            ),
            if (isSelected && !isDisabled)
              Icon(Icons.check_circle, color: AppColors.primaryColor, size: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionRow(String label, IconData icon, bool value) {
    return Row(
      children: [
        Icon(icon, color: AppColors.textSecondary),
        const SizedBox(width: AppConstants.paddingMedium),
        Expanded(child: Text(label)),
        Switch(value: value, onChanged: (newValue) => setState(() {})),
      ],
    );
  }

  Future<void> _performExport() async {
    if (_fileName.trim().isEmpty) {
      setState(() => _exportError = 'Please enter a file name');
      return;
    }

    if (_resolveExportContent().trim().isEmpty) {
      setState(() {
        _exportError =
            'No text content found for export. Please run OCR again or edit the document text before exporting.';
      });
      return;
    }

    setState(() {
      _isExporting = true;
      _exportError = null;
    });

    try {
      switch (_selectedFormat) {
        case 'pdf':
          await _exportAsPDF();
          break;
        case 'docx':
          await _exportAsDOCX();
          break;
      }
    } catch (e) {
      logger.e('Export error: $e');
      setState(() => _exportError = 'Export failed: $e');
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Future<void> _exportAsPDF() async {
    try {
      // Generate PDF using PDFService
      final filePath = await _pdfService.exportPDFToFile(
        _fileName,
        _resolveExportContent(),
        author: 'DocScanner App',
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF exported successfully to:\n$filePath'),
            duration: const Duration(seconds: 3),
            backgroundColor: AppColors.successColor,
            action: SnackBarAction(
              label: 'OK',
              textColor: Colors.white,
              onPressed: () {
                Navigator.pop(context);
              },
            ),
          ),
        );
      }
    } catch (e) {
      logger.e('PDF export failed: $e');
      rethrow;
    }
  }

  Future<void> _exportAsDOCX() async {
    try {
      final content = _resolveExportContent();

      final file = await _docxExportService.exportAsDOCX(
        widget.document.copyWith(
          editedText: content,
        ),
        includeMetadata: true,
        preserveFormatting: true,
      );

      if (file == null) {
        setState(() => _exportError = 'DOCX export failed');
        return;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('DOCX exported successfully to:\n${file.path}'),
            duration: const Duration(seconds: 3),
            backgroundColor: AppColors.successColor,
            action: SnackBarAction(
              label: 'OK',
              textColor: Colors.white,
              onPressed: () {
                Navigator.pop(context);
              },
            ),
          ),
        );
      }
    } catch (e) {
      logger.e('DOCX export failed: $e');
      rethrow;
    }
  }
}
