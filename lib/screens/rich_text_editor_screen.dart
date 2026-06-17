import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_quill/flutter_quill.dart' hide Document;
import 'package:flutter_quill/flutter_quill.dart' as quill;
import '../models/document.dart';
import '../widgets/rich_text_editor_toolbar.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/responsive_helper.dart';
import '../viewmodels/editor_viewmodel.dart';
import '../services/share_service.dart';
import '../services/ocr_service.dart';
import 'export_screen.dart';

/// Rich Text Editor Screen with flutter_quill Integration
/// Phase Two - Week 1 Implementation
/// Supports both plain text and formatted rich text editing
class RichTextEditorScreen extends StatefulWidget {
  final Document? document;
  final bool enableRichText;

  const RichTextEditorScreen({
    Key? key,
    this.document,
    this.enableRichText = true,
  }) : super(key: key);

  @override
  State<RichTextEditorScreen> createState() => _RichTextEditorScreenState();
}

class _RichTextEditorScreenState extends State<RichTextEditorScreen> {
  late EditorViewModel _editorViewModel;
  late QuillController _quillController;
  late TextEditingController _plainTextController;
  bool _useRichText = false;
  Color _textColor = Colors.black;
  bool _loadedFormattedContent = false;

  @override
  void initState() {
    super.initState();
    _useRichText = widget.enableRichText;
    _editorViewModel = EditorViewModel();

    // Initialize controllers
    _plainTextController = TextEditingController();
    _quillController = QuillController.basic();

    // Initialize with document if provided
    if (widget.document != null) {
      _editorViewModel.initializeWithDocument(widget.document!);
      _plainTextController.text = _editorViewModel.editedText;

      // If document has formatted content, load it
      if (widget.document!.formattedDelta != null) {
        try {
          final delta = widget.document!.formattedDelta;
          if (delta != null) {
            final newDoc = quill.Document.fromJson(delta as List<dynamic>);
            // Replace the controller's document with the loaded one
            _quillController = quill.QuillController(
              document: newDoc,
              selection: const TextSelection.collapsed(offset: 0),
            );
            _useRichText = true;
            _loadedFormattedContent = true;
          }
        } catch (e) {
          debugPrint('Error loading formatted content: $e');
          _useRichText = false;
        }
      }
    }

    // For newly OCR-processed documents without formatted delta,
    // preload the recognized text into the rich editor so exports/save start
    // with actual content.
    if (_useRichText && !_loadedFormattedContent) {
      final seedText = _plainTextController.text;
      if (seedText.trim().isNotEmpty) {
        _insertPlainTextToRichEditor(seedText);
      }
    }

    // Setup auto-save listener (debounced in ViewModel)
    _editorViewModel.enableAutoSave();

    // Add listeners
    _plainTextController.addListener(_onPlainTextChanged);
    _quillController.changes.listen(_onRichTextChanged);
  }

  void _onPlainTextChanged() {
    _editorViewModel.updateText(_plainTextController.text);
  }

  void _onRichTextChanged(dynamic event) {
    // Get plain text from rich text for auto-save
    final plainText = _quillController.document.toPlainText();
    _editorViewModel.updateText(plainText);
  }

  void _toggleRichTextMode() {
    if (!_useRichText) {
      // Convert plain text to rich text
      _editorViewModel.enableRichTextEditing();
      _quillController.clear();
      _insertPlainTextToRichEditor(_plainTextController.text);
      setState(() => _useRichText = true);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Rich text mode enabled'),
          duration: Duration(seconds: 1),
        ),
      );
    } else {
      // Convert rich text to plain text
      _editorViewModel.disableRichTextEditing();
      final plainText = _quillController.document.toPlainText();
      _plainTextController.text = plainText;
      _quillController.clear();
      setState(() => _useRichText = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Switched to plain text mode'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  void _insertPlainTextToRichEditor(String plainText) {
    _quillController.document.insert(0, plainText);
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

  @override
  void dispose() {
    _plainTextController.dispose();
    _quillController.dispose();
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
            // Rich text mode toggle
            Tooltip(
              message:
                  _useRichText ? 'Switch to plain text' : 'Enable rich text',
              child: IconButton(
                icon: Icon(
                  _useRichText ? Icons.text_fields : Icons.format_bold,
                  color: _useRichText
                      ? AppColors.primaryColor
                      : AppColors.textSecondary,
                ),
                onPressed: _toggleRichTextMode,
              ),
            ),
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
                  // Rich text toolbar (only shown in rich text mode)
                  if (_useRichText)
                    RichTextEditorToolbar(
                      controller: _quillController,
                      onBoldPressed: () => _updateFormatState(),
                      onItalicPressed: () => _updateFormatState(),
                      onUnderlinePressed: () => _updateFormatState(),
                      onColorPressed: _showColorPickerDialog,
                      onFontSizePressed: _showFontSizeDialog,
                      onAlignLeftPressed: () => _updateFormatState(),
                      onAlignCenterPressed: () => _updateFormatState(),
                      onAlignRightPressed: () => _updateFormatState(),
                      onClearFormatPressed: () => _updateFormatState(),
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
                    child: Padding(
                      padding: ResponsiveHelper.getResponsivePadding(context),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1100),
                          child: _useRichText
                              ? _buildRichTextEditor(viewModel)
                              : _buildPlainTextEditor(viewModel),
                        ),
                      ),
                    ),
                  ),
                  // Statistics bar
                  if (_useRichText) ...[
                    Divider(color: AppColors.borderColor),
                    TextStatisticsBar(
                      characters: _quillController.document.length - 1,
                      words: _getWordCount(
                        _quillController.document.toPlainText(),
                      ),
                      lines: _getLineCount(
                        _quillController.document.toPlainText(),
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildRichTextEditor(EditorViewModel viewModel) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.borderColor, width: 1),
        borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
      ),
      child: QuillEditor.basic(
        configurations: QuillEditorConfigurations(
          controller: _quillController,
        ),
      ),
    );
  }

  Widget _buildPlainTextEditor(EditorViewModel viewModel) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.borderColor, width: 1),
        borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
      ),
      child: TextField(
        controller: _plainTextController,
        minLines: 15,
        maxLines: null,
        enabled: !viewModel.isProcessing,
        decoration: const InputDecoration(
          hintText:
              'Start editing your document here...\n\nYour extracted text will appear automatically.',
          border: InputBorder.none,
          contentPadding: EdgeInsets.all(AppConstants.paddingMedium),
          hintStyle: TextStyle(
            color: AppColors.textTertiary,
            fontSize: AppConstants.fontSizeMedium,
          ),
        ),
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
  }

  void _updateFormatState() {
    setState(() {
      // Format state will be updated by the toolbar
    });
  }

  void _showColorPickerDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose Text Color'),
        content: SingleChildScrollView(
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              Colors.black,
              Colors.red,
              Colors.green,
              Colors.blue,
              Colors.orange,
              Colors.purple,
              Colors.pink,
              Colors.grey,
            ]
                .map(
                  (color) => GestureDetector(
                    onTap: () {
                      _applyTextColor(color);
                      Navigator.pop(context);
                    },
                    child: Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: color,
                        border: Border.all(
                          color: _textColor == color
                              ? Colors.white
                              : Colors.transparent,
                          width: 2,
                        ),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  void _applyTextColor(Color color) {
    final selection = _quillController.selection;
    if (selection.start < 0) return;

    _quillController.formatText(
      selection.start,
      selection.end - selection.start,
      ColorAttribute(color.value.toRadixString(16).padLeft(8, '0')),
    );

    setState(() => _textColor = color);
  }

  void _showFontSizeDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Choose Font Size'),
        content: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [10, 12, 14, 16, 18, 20, 24, 28, 32]
              .map(
                (size) => ActionChip(
                  label: Text('$size pt'),
                  onPressed: () {
                    _applyFontSize(size.toDouble());
                    Navigator.pop(context);
                  },
                ),
              )
              .toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _applyFontSize(double size) {
    final selection = _quillController.selection;
    if (selection.start < 0) return;

    final length = selection.end - selection.start;
    _quillController.formatText(
      selection.start,
      length,
      quill.SizeAttribute(size.toInt().toString()),
    );
  }

  int _getWordCount(String text) {
    return text.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
  }

  int _getLineCount(String text) {
    return text.split('\n').length;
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

  Future<void> _showMoreOptions() async {
    await showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        color: AppColors.cardColor,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.download),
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
    if (currentDoc == null) return;

    final liveText = _useRichText
        ? _quillController.document.toPlainText()
        : _plainTextController.text;
    final exportText = liveText.trim().isNotEmpty
        ? liveText
        : (currentDoc.editedText ?? currentDoc.extractedText ?? '');

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ExportScreen(
          document: currentDoc.copyWith(editedText: exportText),
        ),
      ),
    );
  }

  void _resetToOriginal() {
    _editorViewModel.resetToOriginal();
    _plainTextController.text = _editorViewModel.editedText;
    _quillController.clear();
    _insertPlainTextToRichEditor(_editorViewModel.editedText);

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
                _plainTextController.text = extracted;

                if (_useRichText) {
                  _quillController.clear();
                  _insertPlainTextToRichEditor(extracted);
                }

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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Document shared successfully'
                : 'Failed to share document',
          ),
          backgroundColor:
              success ? AppColors.successColor : AppColors.errorColor,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}
