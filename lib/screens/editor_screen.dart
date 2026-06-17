import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/document.dart';
import '../widgets/editor_toolbar.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/responsive_helper.dart';

import '../viewmodels/editor_viewmodel.dart';
import '../services/ocr_service.dart';
import '../services/share_service.dart';
import 'export_screen.dart';

/// Rich Text Editor Screen
/// Allows users to edit extracted text with formatting options
/// Phase One implementation with OCR integration
class EditorScreen extends StatefulWidget {
  final Document? document;

  const EditorScreen({Key? key, this.document}) : super(key: key);

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late EditorViewModel _editorViewModel;
  final TextEditingController _textController = TextEditingController();
  bool _isBold = false;
  bool _isItalic = false;
  bool _isUnderline = false;

  @override
  void initState() {
    super.initState();
    _editorViewModel = EditorViewModel();

    // Initialize with document if provided
    if (widget.document != null) {
      _editorViewModel.initializeWithDocument(widget.document!);
      _textController.text = _editorViewModel.editedText;
    }

    // Setup auto-save listener (debounced in ViewModel)
    _editorViewModel.enableAutoSave();
    _textController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    // ViewModel handles auto-save debouncing
    _editorViewModel.updateText(_textController.text);
  }

  @override
  void dispose() {
    _textController.dispose();
    _editorViewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final compactAppBar = ResponsiveHelper.getWidth(context) < 430;

    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _editorViewModel.currentDocument?.title ?? 'New Document',
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _handleBackPress,
          ),
          actions: [
            // Auto-save indicator
            if (_editorViewModel.isSaving)
              Padding(
                padding: const EdgeInsets.only(
                  right: AppConstants.paddingMedium,
                ),
                child: Center(
                  child: Row(
                    children: [
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            AppColors.primaryColor,
                          ),
                        ),
                      ),
                      if (!compactAppBar) ...[
                        const SizedBox(width: 6),
                        Text(
                          'Saving...',
                          style: TextStyle(
                            fontSize: AppConstants.fontSizeSmall,
                            color: AppColors.primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              )
            else if (_editorViewModel.hasUnsavedChanges)
              Padding(
                padding: const EdgeInsets.only(
                  right: AppConstants.paddingMedium,
                ),
                child: Center(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.edit,
                        size: 14,
                        color: AppColors.warningColor,
                      ),
                      if (!compactAppBar) ...[
                        const SizedBox(width: 6),
                        Text(
                          'Unsaved',
                          style: TextStyle(
                            fontSize: AppConstants.fontSizeSmall,
                            color: AppColors.warningColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.only(
                  right: AppConstants.paddingMedium,
                ),
                child: Center(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle,
                        size: 14,
                        color: AppColors.successColor,
                      ),
                      if (!compactAppBar) ...[
                        const SizedBox(width: 6),
                        Text(
                          'Saved',
                          style: TextStyle(
                            fontSize: AppConstants.fontSizeSmall,
                            color: AppColors.successColor,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _saveDocument,
              tooltip: 'Save',
            ),
            IconButton(
              icon: const Icon(Icons.more_vert),
              onPressed: _showMoreOptions,
            ),
          ],
        ),
        body: ChangeNotifierProvider<EditorViewModel>.value(
          value: _editorViewModel,
          child: Consumer<EditorViewModel>(
            builder: (context, viewModel, _) {
              return Column(
                children: [
                  // Editor Toolbar
                  EditorToolbar(
                    isBold: _isBold,
                    isItalic: _isItalic,
                    isUnderline: _isUnderline,
                    onBoldPressed: () => setState(() => _isBold = !_isBold),
                    onItalicPressed: () =>
                        setState(() => _isItalic = !_isItalic),
                    onUnderlinePressed: () =>
                        setState(() => _isUnderline = !_isUnderline),
                    onFontColorPressed: _showColorPicker,
                    onFontSizePressed: _showFontSizeDialog,
                    onAlignLeftPressed: () => _showAlignment('left'),
                    onAlignCenterPressed: () => _showAlignment('center'),
                    onAlignRightPressed: () => _showAlignment('right'),
                    onAlignJustifyPressed: () => _showAlignment('justify'),
                  ),
                  // Error message if any
                  if (viewModel.errorMessage != null)
                    Container(
                      color: AppColors.errorColor.withOpacity(0.1),
                      padding: const EdgeInsets.all(AppConstants.paddingSmall),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline,
                            color: AppColors.errorColor,
                            size: 18,
                          ),
                          const SizedBox(width: AppConstants.paddingSmall),
                          Expanded(
                            child: Text(
                              viewModel.errorMessage ?? '',
                              style: const TextStyle(
                                color: AppColors.errorColor,
                                fontSize: AppConstants.fontSizeSmall,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: viewModel.clearError,
                            padding: const EdgeInsets.all(
                              AppConstants.paddingXSmall,
                            ),
                          ),
                        ],
                      ),
                    ),
                  // Editor content area
                  Expanded(
                    child: SingleChildScrollView(
                      padding: ResponsiveHelper.getResponsivePadding(context),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1000),
                          child: Column(
                            children: [
                              // Text input field
                              Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: AppColors.borderColor,
                                    width: 1,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppConstants.radiusMedium,
                                  ),
                                ),
                                child: TextField(
                                  controller: _textController,
                                  minLines: ResponsiveHelper.isPhone(context)
                                      ? 15
                                      : 18,
                                  maxLines: null,
                                  enabled: !viewModel.isProcessing,
                                  decoration: const InputDecoration(
                                    hintText:
                                        'Start editing your document here...\n\nYour extracted text will appear automatically.',
                                    border: InputBorder.none,
                                    contentPadding: EdgeInsets.all(
                                      AppConstants.paddingMedium,
                                    ),
                                    hintStyle: TextStyle(
                                      color: AppColors.textTertiary,
                                      fontSize: AppConstants.fontSizeMedium,
                                    ),
                                  ),
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Future<bool> _onWillPop() async {
    if (!_editorViewModel.hasUnsavedChanges) {
      return true;
    }

    final shouldPop = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Unsaved Changes'),
        content: const Text(
          'You have unsaved changes. Do you want to save them?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Discard'),
          ),
          TextButton(
            onPressed: () async {
              await _editorViewModel.saveDocument();
              if (mounted) {
                Navigator.pop(context, true);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    return shouldPop ?? false;
  }

  void _handleBackPress() {
    if (_editorViewModel.hasUnsavedChanges) {
      _onWillPop();
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _saveDocument() async {
    final success = await _editorViewModel.saveDocument();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(success ? 'Document saved' : 'Failed to save document'),
          backgroundColor:
              success ? AppColors.successColor : AppColors.errorColor,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _showColorPicker() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Color picker - Phase Two feature'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  void _showFontSizeDialog() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Font size picker - Phase Two feature'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  void _showAlignment(String alignment) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Align $alignment - Phase Two feature'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  Future<void> _showMoreOptions() async {
    await showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        color: AppColors.cardColor,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.share),
              title: const Text('Export Document'),
              onTap: () {
                Navigator.pop(context);
                _navigateToExport();
              },
            ),
            ListTile(
              leading: const Icon(Icons.undo),
              title: const Text('Reset to Original'),
              onTap: () {
                Navigator.pop(context);
                _resetToOriginal();
              },
            ),
            ListTile(
              leading: const Icon(Icons.refresh),
              title: const Text('Re-extract Text'),
              enabled: _editorViewModel.currentDocument?.imagePath != null,
              onTap: _editorViewModel.currentDocument?.imagePath != null
                  ? () {
                      Navigator.pop(context);
                      _reextractText();
                    }
                  : null,
            ),
            ListTile(
              leading: const Icon(Icons.share),
              title: const Text('Share Document'),
              enabled: _editorViewModel.currentDocument?.pdfPath != null,
              onTap: _editorViewModel.currentDocument?.pdfPath != null
                  ? () {
                      Navigator.pop(context);
                      _shareDocument();
                    }
                  : null,
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Close'),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  void _navigateToExport() {
    final currentDoc = _editorViewModel.currentDocument;
    if (currentDoc != null) {
      final liveText = _textController.text;
      final exportText = liveText.trim().isNotEmpty
          ? liveText
          : (currentDoc.editedText ?? currentDoc.extractedText ?? '');

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ExportScreen(
              document: currentDoc.copyWith(editedText: exportText)),
        ),
      );
    }
  }

  void _resetToOriginal() {
    _editorViewModel.resetToOriginal();
    _textController.text = _editorViewModel.editedText;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Text reset to original'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _reextractText() async {
    final imagePath = _editorViewModel.currentDocument?.imagePath;
    if (imagePath == null) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Re-extract Text'),
        content: const Text(
          'This will replace current text with newly extracted text. Continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              try {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Re-extracting text...'),
                      duration: Duration(seconds: 1),
                    ),
                  );
                }

                final ocrResult =
                    await OCRService().recognizeTextFromPath(imagePath);
                final extracted = ocrResult.text.trim();

                if (extracted.isEmpty) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('No text detected in image'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                  return;
                }

                _editorViewModel.updateText(extracted);
                _textController.text = extracted;
                await _editorViewModel.saveDocument();

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Text re-extracted successfully'),
                      duration: Duration(seconds: 2),
                      backgroundColor: AppColors.successColor,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to re-extract text: $e'),
                      duration: const Duration(seconds: 2),
                      backgroundColor: AppColors.errorColor,
                    ),
                  );
                }
              }
            },
            child: const Text('Extract'),
          ),
        ],
      ),
    );
  }

  Future<void> _shareDocument() async {
    final pdfPath = _editorViewModel.currentDocument?.pdfPath;
    if (pdfPath == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please export document as PDF first'),
            duration: Duration(seconds: 2),
          ),
        );
      }
      return;
    }

    final shareService = ShareService();
    final title = _editorViewModel.currentDocument?.title ?? 'Document';

    final success = await shareService.shareFile(
      filePath: pdfPath,
      subject: 'Sharing: $title',
    );

    if (mounted) {
      if (!success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Share cancelled or failed'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }
}
