import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/responsive_helper.dart';
import '../models/document.dart';
import '../viewmodels/ocr_viewmodel.dart';
import 'rich_text_editor_screen.dart';

/// OCR Processing Screen
/// Shows loading state while processing image and extracting text
/// Real implementation with Google ML Kit
class OCRProcessingScreen extends StatefulWidget {
  final File imageFile;
  final String? documentTitle;

  const OCRProcessingScreen({
    Key? key,
    required this.imageFile,
    this.documentTitle,
  }) : super(key: key);

  @override
  State<OCRProcessingScreen> createState() => _OCRProcessingScreenState();
}

class _OCRProcessingScreenState extends State<OCRProcessingScreen> {
  late OCRViewModel _ocrViewModel;
  bool _processingComplete = false;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _ocrViewModel = OCRViewModel();
    _processImage();
  }

  Future<void> _processImage() async {
    try {
      // Process image with OCR
      final result = await _ocrViewModel.processImage(widget.imageFile);

      if (!mounted) return;

      if (result == null) {
        setState(() {
          _hasError = true;
          _processingComplete = true;
        });
        return;
      }

      // Success - wait a moment to show completion
      await Future.delayed(const Duration(milliseconds: 500));

      if (!mounted) return;

      setState(() {
        _processingComplete = true;
      });

      // Navigate to editor with extracted text
      if (mounted) {
        final newDocument = Document(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          title: widget.documentTitle ?? 'New Document',
          imagePath: widget.imageFile.path,
          extractedText: result.text,
          editedText: result.text,
          createdAt: DateTime.now(),
          lastEditedAt: DateTime.now(),
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => RichTextEditorScreen(document: newDocument),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasError = true;
          _processingComplete = true;
        });
      }
    }
  }

  @override
  void dispose() {
    _ocrViewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = ResponsiveHelper.getWidth(context);
    final indicatorSize = (screenWidth * 0.26).clamp(96.0, 140.0);
    final centerIconSize = (indicatorSize * 0.4).clamp(40.0, 56.0);
    final previewSize = (screenWidth * 0.2).clamp(72.0, 104.0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Processing Document'),
        leading: _processingComplete
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        automaticallyImplyLeading: false,
      ),
      body: ChangeNotifierProvider<OCRViewModel>.value(
        value: _ocrViewModel,
        child: Consumer<OCRViewModel>(
          builder: (context, viewModel, _) {
            final padding = ResponsiveHelper.getResponsivePadding(context);

            return LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: padding,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight:
                          constraints.maxHeight - padding.top - padding.bottom,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 640),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (!_hasError) ...[
                              // Animated progress indicator
                              SizedBox(
                                width: indicatorSize,
                                height: indicatorSize,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // Background circle
                                    Container(
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: AppColors.primaryLight
                                            .withOpacity(0.1),
                                      ),
                                    ),
                                    // Rotating progress indicator
                                    CircularProgressIndicator(
                                      value: viewModel.processingProgress == 0.0
                                          ? null
                                          : viewModel.processingProgress,
                                      strokeWidth: 6,
                                      backgroundColor: AppColors.primaryLight
                                          .withOpacity(0.2),
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        AppColors.primaryColor,
                                      ),
                                    ),
                                    // Center icon
                                    if (_processingComplete)
                                      Icon(
                                        Icons.check_circle,
                                        size: centerIconSize,
                                        color: AppColors.successColor,
                                      )
                                    else
                                      Icon(
                                        Icons.document_scanner_outlined,
                                        size: centerIconSize,
                                        color: AppColors.primaryColor,
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(
                                  height: AppConstants.paddingXLarge),
                              // Status text
                              Text(
                                _processingComplete
                                    ? 'Complete!'
                                    : 'Processing Document',
                                style: Theme.of(context).textTheme.titleLarge,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: AppConstants.paddingSmall),
                              // Subtitle
                              Text(
                                _processingComplete
                                    ? 'Text extraction complete. Opening editor...'
                                    : 'Analyzing image and extracting text\nThis may take a few moments',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(color: AppColors.textSecondary),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: AppConstants.paddingLarge),
                              // Progress details
                              if (!_processingComplete)
                                Column(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(
                                        AppConstants.radiusSmall,
                                      ),
                                      child: LinearProgressIndicator(
                                        value:
                                            viewModel.processingProgress == 0.0
                                                ? null
                                                : viewModel.processingProgress,
                                        minHeight: 6,
                                        backgroundColor: AppColors.primaryLight
                                            .withOpacity(0.1),
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                          AppColors.primaryColor,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(
                                      height: AppConstants.paddingMedium,
                                    ),
                                    Text(
                                      '${(viewModel.processingProgress * 100).toStringAsFixed(0)}%',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: AppColors.textSecondary,
                                          ),
                                    ),
                                  ],
                                ),
                              const SizedBox(
                                  height: AppConstants.paddingXLarge),
                              // Image preview
                              Container(
                                width: previewSize,
                                height: previewSize,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    AppConstants.radiusMedium,
                                  ),
                                  border:
                                      Border.all(color: AppColors.borderColor),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    AppConstants.radiusMedium,
                                  ),
                                  child: Image.file(
                                    widget.imageFile,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                              ),
                            ] else ...[
                              // Error state
                              Icon(
                                Icons.error_outline,
                                size: (indicatorSize * 0.78).clamp(70.0, 108.0),
                                color: AppColors.errorColor.withOpacity(0.3),
                              ),
                              const SizedBox(
                                  height: AppConstants.paddingXLarge),
                              Text(
                                'Processing Failed',
                                style: Theme.of(context).textTheme.titleLarge,
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: AppConstants.paddingSmall),
                              Text(
                                viewModel.errorMessage ??
                                    'Unable to extract text from image.\nPlease try another image.',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(color: AppColors.textSecondary),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(
                                  height: AppConstants.paddingXLarge),
                              // Retry buttons
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: AppConstants.paddingMedium,
                                runSpacing: AppConstants.paddingSmall,
                                children: [
                                  ElevatedButton.icon(
                                    icon: const Icon(Icons.arrow_back),
                                    label: const Text('Go Back'),
                                    onPressed: () => Navigator.pop(context),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.cardColor,
                                      foregroundColor: AppColors.textPrimary,
                                    ),
                                  ),
                                  ElevatedButton.icon(
                                    icon: const Icon(Icons.refresh),
                                    label: const Text('Retry'),
                                    onPressed: () {
                                      setState(() {
                                        _hasError = false;
                                        _processingComplete = false;
                                        _ocrViewModel.clearError();
                                      });
                                      _processImage();
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
