import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/responsive_helper.dart';
import '../viewmodels/camera_viewmodel.dart';
import '../services/seamless_workflow_service.dart';
import 'image_preview_screen.dart';

/// Enhanced Camera/Image Capture Screen with Seamless OCR-to-Word Workflow
/// Allows users to capture document images and immediately convert to editable text
/// Production-ready with direct Word export capability
class CameraScreen extends StatefulWidget {
  const CameraScreen({Key? key}) : super(key: key);

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  late CameraViewModel _viewModel;
  final SeamlessWorkflowService _workflowService = SeamlessWorkflowService();
  
  // Workflow options
  bool _enableDirectToWord = false;
  bool _enableRichTextFormatting = true;
  bool _autoSaveDocument = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _viewModel = CameraViewModel();
    _initializeCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _viewModel.dispose();
    super.dispose();
  }

  Future<void> _initializeCamera() async {
    final success = await _viewModel.initializeCamera();
    if (!success && mounted && _viewModel.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_viewModel.errorMessage ?? 'Camera error'),
          backgroundColor: AppColors.errorColor,
        ),
      );
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_viewModel.isInitialized) return;

    if (state == AppLifecycleState.resumed) {
      _viewModel.resumePreview();
    } else if (state == AppLifecycleState.paused) {
      _viewModel.pausePreview();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan to Editable Text'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showWorkflowSettings,
          ),
        ],
      ),
      body: ChangeNotifierProvider<CameraViewModel>.value(
        value: _viewModel,
        child: Consumer<CameraViewModel>(
          builder: (context, viewModel, child) {
            if (!viewModel.isInitialized ||
                viewModel.cameraController == null) {
              return _buildUnavailableState(viewModel);
            }

            return Stack(
              children: [
                Column(
                  children: [
                    // Workflow options banner
                    _buildWorkflowBanner(),
                    Expanded(
                      child: _buildCameraPreview(viewModel.cameraController!),
                    ),
                    _buildControls(viewModel),
                  ],
                ),
                if (viewModel.errorMessage != null)
                  Positioned(
                    top: 12,
                    left: 12,
                    right: 12,
                    child: _buildErrorBanner(viewModel.errorMessage!),
                  ),
                if (viewModel.isProcessing)
                  Positioned.fill(
                    child: ColoredBox(
                      color: Colors.black.withOpacity(0.2),
                      child: const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircularProgressIndicator(color: Colors.white),
                            SizedBox(height: 16),
                            Text(
                              'Processing document...',
                              style: TextStyle(color: Colors.white, fontSize: 16),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildUnavailableState(CameraViewModel viewModel) {
    final isBusy = viewModel.isProcessing;

    return Center(
      child: Padding(
        padding: ResponsiveHelper.getResponsivePadding(context),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.camera_alt_outlined,
                size: 52,
                color: AppColors.textSecondary,
              ),
              const SizedBox(height: AppConstants.paddingMedium),
              Text(
                viewModel.errorMessage ?? 'Initializing camera...',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppConstants.paddingLarge),
              if (isBusy)
                const CircularProgressIndicator()
              else
                ElevatedButton.icon(
                  onPressed: _initializeCamera,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWorkflowBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryColor.withOpacity(0.1), AppColors.primaryColor.withOpacity(0.05)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        border: Border(bottom: BorderSide(color: AppColors.borderColor)),
      ),
      child: Row(
        children: [
          Icon(
            _enableDirectToWord ? Icons.description : Icons.edit_note,
            color: AppColors.primaryColor,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _enableDirectToWord 
                ? 'Direct to Word: Image → OCR → Word File' 
                : 'Scan to Editor: Image → OCR → Editable Text',
              style: TextStyle(
                color: AppColors.primaryColor,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          if (_enableRichTextFormatting)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primaryColor,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Rich Text',
                style: TextStyle(color: Colors.white, fontSize: 10),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildErrorBanner(String message) {
    return Material(
      elevation: 2,
      borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.paddingMedium,
          vertical: AppConstants.paddingSmall,
        ),
        decoration: BoxDecoration(
          color: AppColors.errorColor.withOpacity(0.95),
          borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
        ),
        child: Text(
          message,
          style: const TextStyle(color: Colors.white),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _buildCameraPreview(CameraController controller) {
    final isMobile = ResponsiveHelper.isPhone(context);
    final outerPadding =
        isMobile ? EdgeInsets.zero : const EdgeInsets.fromLTRB(16, 16, 16, 10);

    return Padding(
      padding: outerPadding,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(isMobile ? 0 : 16),
        child: ColoredBox(
          color: Colors.black,
          child: Stack(
            children: [
              Center(
                child: AspectRatio(
                  aspectRatio: controller.value.aspectRatio,
                  child: CameraPreview(controller),
                ),
              ),
              // Document detection overlay
              Positioned.fill(
                child: CustomPaint(
                  painter: DocumentOverlayPainter(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildControls(CameraViewModel viewModel) {
    final width = ResponsiveHelper.getWidth(context);
    final iconButtonSize = (width * 0.12).clamp(52.0, 72.0);
    final captureButtonSize = (width * 0.18).clamp(76.0, 106.0);
    final captureIconSize = (captureButtonSize * 0.4).clamp(28.0, 42.0);

    return Container(
      color: AppColors.cardColor,
      padding: ResponsiveHelper.getResponsivePadding(context),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  InkWell(
                    onTap: viewModel.isInitialized && !viewModel.isProcessing
                        ? viewModel.toggleFlash
                        : null,
                    child: Container(
                      width: iconButtonSize,
                      height: iconButtonSize,
                      decoration: BoxDecoration(
                        color: viewModel.isFlashEnabled
                            ? AppColors.primaryColor
                            : AppColors.backgroundColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.borderColor),
                      ),
                      child: Icon(
                        viewModel.isFlashEnabled
                            ? Icons.flash_on
                            : Icons.flash_off,
                        color: viewModel.isFlashEnabled
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                  Container(
                    width: captureButtonSize,
                    height: captureButtonSize,
                    decoration: BoxDecoration(
                      color: AppColors.primaryColor,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primaryColor.withOpacity(0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap:
                            viewModel.isInitialized && !viewModel.isProcessing
                                ? () => _captureWithWorkflow(viewModel)
                                : null,
                        borderRadius:
                            BorderRadius.circular(captureButtonSize / 2),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _enableDirectToWord ? Icons.description : Icons.camera,
                              color: Colors.white,
                              size: captureIconSize,
                            ),
                            if (_enableDirectToWord)
                              const Text(
                                'DOCX',
                                style: TextStyle(color: Colors.white, fontSize: 8),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: viewModel.isInitialized && !viewModel.isProcessing
                        ? _selectFromGallery
                        : null,
                    child: Container(
                      width: iconButtonSize,
                      height: iconButtonSize,
                      decoration: BoxDecoration(
                        color: AppColors.backgroundColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.borderColor),
                      ),
                      child: const Icon(
                        Icons.image_outlined,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppConstants.paddingMedium),
              Row(
                children: [
                  Text(
                    'Exposure:',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(width: AppConstants.paddingSmall),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _exposureButton(
                            viewModel,
                            ExposureMode.auto,
                            'Auto',
                          ),
                          const SizedBox(width: AppConstants.paddingSmall),
                          _exposureButton(
                            viewModel,
                            ExposureMode.locked,
                            'Locked',
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _exposureButton(
    CameraViewModel viewModel,
    ExposureMode mode,
    String label,
  ) {
    final isSelected = viewModel.exposureMode == mode;
    return InkWell(
      onTap: viewModel.isInitialized && !viewModel.isProcessing
          ? () => viewModel.setExposureMode(mode)
          : null,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.paddingMedium,
          vertical: AppConstants.paddingSmall,
        ),
        decoration: BoxDecoration(
          color:
              isSelected ? AppColors.primaryColor : AppColors.backgroundColor,
          border: Border.all(
            color: isSelected ? AppColors.primaryColor : AppColors.borderColor,
          ),
          borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.textSecondary,
            fontSize: AppConstants.fontSizeSmall,
          ),
        ),
      ),
    );
  }

  /// Enhanced capture with seamless workflow integration
  Future<void> _captureWithWorkflow(CameraViewModel viewModel) async {
    try {
      final image = await viewModel.takePicture();
      if (image == null || !mounted) return;

      if (_enableDirectToWord) {
        // Direct to Word workflow
        await _processDirectToWord(image);
      } else {
        // Standard workflow: preview → edit
        await _processToEditor(image);
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Processing failed: ${e.toString()}'),
            backgroundColor: AppColors.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _processDirectToWord(dynamic image) async {
    try {
      final result = await _workflowService.processImageDirectlyToWord(
        imageFile: image,
        preserveFormatting: _enableRichTextFormatting,
      );

      if (mounted) {
        // Show success dialog with export details
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Word Export Complete'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('File: ${result.fileName}'),
                Text('Size: ${(result.fileSize / 1024).toStringAsFixed(1)} KB'),
                const SizedBox(height: 16),
                const Text('Your document has been exported and is ready for editing in Word.'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Share'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.pop(context, result);
                },
                child: const Text('Done'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: ${e.toString()}'),
            backgroundColor: AppColors.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _processToEditor(dynamic image) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ImagePreviewScreen(
          imagePath: image.path,
          onConfirm: (croppedImage) async {
            // Process with seamless workflow
            try {
              final result = await _workflowService.processImageToEditableDocument(
                imageFile: croppedImage,
                autoSave: _autoSaveDocument,
                enableRichText: _enableRichTextFormatting,
              );
              
              Navigator.pop(context, result);
            } catch (e) {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Processing failed: ${e.toString()}'),
                    backgroundColor: AppColors.errorColor,
                  ),
                );
              }
            }
          },
        ),
      ),
    );
  }

  Future<void> _selectFromGallery() async {
    final image = await _viewModel.pickImageFromGallery();
    if (image == null || !mounted) {
      if (_viewModel.errorMessage != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_viewModel.errorMessage!),
            backgroundColor: AppColors.errorColor,
          ),
        );
      }
      return;
    }

    // Process selected image with workflow
    if (_enableDirectToWord) {
      await _processDirectToWord(image);
    } else {
      await _processToEditor(image);
    }
  }

  void _showWorkflowSettings() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.tune, color: AppColors.primaryColor),
                  const SizedBox(width: 8),
                  const Text('Workflow Settings', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              
              SwitchListTile(
                title: const Text('Direct to Word Export'),
                subtitle: const Text('Skip editing, export directly to Word file'),
                value: _enableDirectToWord,
                onChanged: (value) {
                  setModalState(() => _enableDirectToWord = value);
                  setState(() => _enableDirectToWord = value);
                },
              ),
              
              SwitchListTile(
                title: const Text('Rich Text Formatting'),
                subtitle: const Text('Preserve document structure and formatting'),
                value: _enableRichTextFormatting,
                onChanged: (value) {
                  setModalState(() => _enableRichTextFormatting = value);
                  setState(() => _enableRichTextFormatting = value);
                },
              ),
              
              if (!_enableDirectToWord)
                SwitchListTile(
                  title: const Text('Auto-save Documents'),
                  subtitle: const Text('Automatically save processed documents'),
                  value: _autoSaveDocument,
                  onChanged: (value) {
                    setModalState(() => _autoSaveDocument = value);
                    setState(() => _autoSaveDocument = value);
                  },
                ),
              
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Apply Settings'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Custom painter for document detection overlay
class DocumentOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primaryColor.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final rect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: size.width * 0.8,
      height: size.height * 0.6,
    );

    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(8)));

    canvas.drawPath(path, paint);

    // Corner markers
    final cornerPaint = Paint()
      ..color = AppColors.primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    final cornerSize = 20.0;
    
    // Top-left corner
    canvas.drawLine(
      Offset(rect.left, rect.top + cornerSize),
      Offset(rect.left, rect.top),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(rect.left, rect.top),
      Offset(rect.left + cornerSize, rect.top),
      cornerPaint,
    );

    // Top-right corner
    canvas.drawLine(
      Offset(rect.right - cornerSize, rect.top),
      Offset(rect.right, rect.top),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(rect.right, rect.top),
      Offset(rect.right, rect.top + cornerSize),
      cornerPaint,
    );

    // Bottom-left corner
    canvas.drawLine(
      Offset(rect.left, rect.bottom - cornerSize),
      Offset(rect.left, rect.bottom),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(rect.left, rect.bottom),
      Offset(rect.left + cornerSize, rect.bottom),
      cornerPaint,
    );

    // Bottom-right corner
    canvas.drawLine(
      Offset(rect.right - cornerSize, rect.bottom),
      Offset(rect.right, rect.bottom),
      cornerPaint,
    );
    canvas.drawLine(
      Offset(rect.right, rect.bottom - cornerSize),
      Offset(rect.right, rect.bottom),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}