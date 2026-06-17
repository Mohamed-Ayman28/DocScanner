import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_cropper/image_cropper.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/responsive_helper.dart';
import '../widgets/custom_button.dart';

/// Image Crop Screen
/// Allows users to crop captured document images
/// Uses image_cropper package for built-in crop functionality
class ImageCropScreen extends StatefulWidget {
  final String imagePath;

  const ImageCropScreen({Key? key, required this.imagePath}) : super(key: key);

  @override
  State<ImageCropScreen> createState() => _ImageCropScreenState();
}

class _ImageCropScreenState extends State<ImageCropScreen> {
  late File _imageFile;
  File? _croppedImage;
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
        title: const Text('Crop Image'),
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
                      child: _buildControlPanel(),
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
                    child: _buildControlPanel(),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildImagePanel() {
    final displayImage = _croppedImage ?? _imageFile;

    return Container(
      color: AppColors.backgroundColor,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppConstants.paddingSmall),
          child: Image.file(displayImage, fit: BoxFit.contain),
        ),
      ),
    );
  }

  Widget _buildControlPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Tap "Crop" to use the image cropper tool',
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppConstants.paddingMedium),
        CustomButton(
          label: 'Open Crop Tool',
          onPressed: _isProcessing ? () {} : _openCropTool,
          icon: Icons.crop_rotate,
          isLoading: _isProcessing,
        ),
        const SizedBox(height: AppConstants.paddingMedium),
        CustomButton(
          label: _croppedImage != null ? 'Save Cropped Image' : 'Save Original',
          onPressed: _isProcessing ? () {} : _saveCroppedImage,
        ),
        const SizedBox(height: AppConstants.paddingSmall),
        OutlinedButton(
          onPressed: _isProcessing ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  Future<void> _openCropTool() async {
    try {
      setState(() => _isProcessing = true);

      final croppedFile = await ImageCropper().cropImage(
        sourcePath: (_croppedImage ?? _imageFile).path,
      );

      if (croppedFile != null && mounted) {
        setState(() {
          _croppedImage = File(croppedFile.path);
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
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Crop error: $e'),
            backgroundColor: AppColors.errorColor,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }

  Future<void> _saveCroppedImage() async {
    try {
      final imageToReturn = _croppedImage ?? _imageFile;

      if (!await imageToReturn.exists()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('Image file not found'),
              backgroundColor: AppColors.errorColor,
            ),
          );
        }
        return;
      }

      if (mounted) {
        Navigator.pop(context, imageToReturn);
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
