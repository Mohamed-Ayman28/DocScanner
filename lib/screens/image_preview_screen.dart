import 'dart:io';
import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/responsive_helper.dart';
import '../widgets/custom_button.dart';
import 'image_crop_screen.dart';
import 'ocr_processing_screen.dart';

/// Image Preview Screen
/// Displays captured image with options to confirm, retake, or crop
class ImagePreviewScreen extends StatefulWidget {
  final String imagePath;
  final Function(File)? onConfirm;

  const ImagePreviewScreen({Key? key, required this.imagePath, this.onConfirm})
      : super(key: key);

  @override
  State<ImagePreviewScreen> createState() => _ImagePreviewScreenState();
}

class _ImagePreviewScreenState extends State<ImagePreviewScreen> {
  late File _imageFile;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();
    _imageFile = File(widget.imagePath);
  }

  @override
  Widget build(BuildContext context) {
    final isWideLayout = ResponsiveHelper.getWidth(context) >= 900;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Preview Image'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: isWideLayout
          ? Row(
              children: [
                Expanded(child: _buildImagePanel()),
                Container(
                  width: 360,
                  color: AppColors.cardColor,
                  child: SafeArea(
                    child: SingleChildScrollView(
                      padding: ResponsiveHelper.getResponsivePadding(context),
                      child: _buildActionContent(),
                    ),
                  ),
                ),
              ],
            )
          : Column(
              children: [
                Expanded(child: _buildImagePanel()),
                SafeArea(
                  top: false,
                  child: Container(
                    color: AppColors.cardColor,
                    padding: ResponsiveHelper.getResponsivePadding(context),
                    child: _buildActionContent(),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildImagePanel() {
    return Container(
      color: AppColors.backgroundColor,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.paddingSmall),
          child: Image.file(_imageFile, fit: BoxFit.contain),
        ),
      ),
    );
  }

  Widget _buildActionContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Image captured',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppConstants.paddingSmall),
        Text(
          'Review image quality and proceed to crop or edit',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: AppConstants.paddingMedium),
        CustomButton(
          label: 'Crop Image',
          onPressed: _isProcessing ? () {} : _goToCropScreen,
          icon: Icons.crop,
          isLoading: false,
        ),
        const SizedBox(height: AppConstants.paddingMedium),
        CustomButton(
          label: 'Use This Image',
          onPressed: _isProcessing ? () {} : _confirmImage,
          isLoading: _isProcessing,
        ),
        const SizedBox(height: AppConstants.paddingSmall),
        OutlinedButton(
          onPressed: _isProcessing ? null : () => Navigator.pop(context),
          child: const Text('Retake'),
        ),
      ],
    );
  }

  Future<void> _goToCropScreen() async {
    final croppedFile = await Navigator.push<File>(
      context,
      MaterialPageRoute(
        builder: (context) => ImageCropScreen(imagePath: _imageFile.path),
      ),
    );

    if (croppedFile != null) {
      setState(() {
        _imageFile = croppedFile;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Image cropped successfully'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _confirmImage() async {
    setState(() => _isProcessing = true);

    try {
      // Navigate to OCR processing screen
      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => OCRProcessingScreen(
            imageFile: _imageFile,
            documentTitle: 'Scanned Document',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }
}
