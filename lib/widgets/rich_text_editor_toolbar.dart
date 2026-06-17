import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_quill/flutter_quill.dart';
import '../core/constants/app_constants.dart';
import '../core/constants/app_colors.dart';

/// Rich Text Editor Toolbar with flutter_quill
/// Implemented in Phase Two - Week 1
/// Provides comprehensive text formatting options
class RichTextEditorToolbar extends StatefulWidget {
  final QuillController controller;
  final VoidCallback? onBoldPressed;
  final VoidCallback? onItalicPressed;
  final VoidCallback? onUnderlinePressed;
  final VoidCallback? onFontSizePressed;
  final VoidCallback? onColorPressed;
  final VoidCallback? onAlignLeftPressed;
  final VoidCallback? onAlignCenterPressed;
  final VoidCallback? onAlignRightPressed;
  final VoidCallback? onClearFormatPressed;

  const RichTextEditorToolbar({
    Key? key,
    required this.controller,
    this.onBoldPressed,
    this.onItalicPressed,
    this.onUnderlinePressed,
    this.onFontSizePressed,
    this.onColorPressed,
    this.onAlignLeftPressed,
    this.onAlignCenterPressed,
    this.onAlignRightPressed,
    this.onClearFormatPressed,
  }) : super(key: key);

  @override
  State<RichTextEditorToolbar> createState() => _RichTextEditorToolbarState();
}

class _RichTextEditorToolbarState extends State<RichTextEditorToolbar> {
  bool _isBold = false;
  bool _isItalic = false;
  bool _isUnderline = false;
  bool _isBulletList = false;
  bool _isNumberedList = false;
  bool _isBlockquote = false;
  bool _isCodeBlock = false;
  int _headingLevel = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_updateToolbarState);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_updateToolbarState);
    super.dispose();
  }

  void _updateToolbarState() {
    final selection = widget.controller.selection;
    if (selection.start < 0) return;

    final attributes = widget.controller.getSelectionStyle().attributes;

    setState(() {
      _isBold = attributes.containsKey('bold');
      _isItalic = attributes.containsKey('italic');
      _isUnderline = attributes.containsKey('underline');

      // Check list types
      if (attributes.containsKey('list')) {
        final listType = attributes['list']?.value?.toString();
        _isBulletList = listType == 'bullet';
        _isNumberedList = listType == 'ordered';
      } else {
        _isBulletList = false;
        _isNumberedList = false;
      }

      // Check for blockquote and code block
      _isBlockquote = attributes.containsKey('blockquote');
      _isCodeBlock = attributes.containsKey('code-block');

      // Check heading level
      final headerValue = attributes['header']?.value;
      if (headerValue is int) {
        _headingLevel = headerValue;
      } else {
        _headingLevel = int.tryParse(headerValue?.toString() ?? '') ?? 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.cardColor,
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingSmall,
        vertical: AppConstants.paddingSmall,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            // ============ TEXT STYLE BUTTONS ============
            _buildToolButton(
              icon: Icons.format_bold,
              isActive: _isBold,
              tooltip: 'Bold (Ctrl+B)',
              onPressed: () {
                widget.controller.formatSelection(Attribute.bold);
                widget.onBoldPressed?.call();
              },
            ),
            const SizedBox(width: AppConstants.paddingSmall),
            _buildToolButton(
              icon: Icons.format_italic,
              isActive: _isItalic,
              tooltip: 'Italic (Ctrl+I)',
              onPressed: () {
                widget.controller.formatSelection(Attribute.italic);
                widget.onItalicPressed?.call();
              },
            ),
            const SizedBox(width: AppConstants.paddingSmall),
            _buildToolButton(
              icon: Icons.format_underlined,
              isActive: _isUnderline,
              tooltip: 'Underline (Ctrl+U)',
              onPressed: () {
                widget.controller.formatSelection(Attribute.underline);
                widget.onUnderlinePressed?.call();
              },
            ),
            const SizedBox(width: AppConstants.paddingSmall),
            _buildToolButton(
              icon: Icons.strikethrough_s,
              tooltip: 'Strikethrough',
              onPressed: () {
                widget.controller.formatSelection(Attribute.strikeThrough);
              },
            ),
            const SizedBox(width: AppConstants.paddingMedium),
            const VerticalDivider(width: 1, color: AppColors.borderColor),
            const SizedBox(width: AppConstants.paddingMedium),

            // ============ HEADING OPTIONS - Phase Two Week 3 ============
            _buildHeadingDropdown(),
            const SizedBox(width: AppConstants.paddingMedium),
            const VerticalDivider(width: 1, color: AppColors.borderColor),
            const SizedBox(width: AppConstants.paddingMedium),

            // ============ LIST OPTIONS - Phase Two Week 3 ============
            _buildToolButton(
              icon: Icons.format_list_bulleted,
              isActive: _isBulletList,
              tooltip: 'Bullet List',
              onPressed: () {
                final isActive = widget.controller
                    .getSelectionStyle()
                    .attributes
                    .containsKey('list');
                if (isActive) {
                  widget.controller.formatSelection(
                    quill.Attribute.clone(quill.Attribute.list, null),
                  );
                } else {
                  widget.controller.formatSelection(const quill.Attribute(
                      'list', quill.AttributeScope.block, 'bullet'));
                }
              },
            ),
            const SizedBox(width: AppConstants.paddingSmall),
            _buildToolButton(
              icon: Icons.format_list_numbered,
              isActive: _isNumberedList,
              tooltip: 'Numbered List',
              onPressed: () {
                final isActive = widget.controller
                    .getSelectionStyle()
                    .attributes
                    .containsKey('list');
                if (isActive) {
                  widget.controller.formatSelection(
                    quill.Attribute.clone(quill.Attribute.list, null),
                  );
                } else {
                  widget.controller.formatSelection(const quill.Attribute(
                      'list', quill.AttributeScope.block, 'ordered'));
                }
              },
            ),
            const SizedBox(width: AppConstants.paddingMedium),
            const VerticalDivider(width: 1, color: AppColors.borderColor),
            const SizedBox(width: AppConstants.paddingMedium),

            // ============ BLOCK FORMAT OPTIONS - Phase Two Week 3 ============
            _buildToolButton(
              icon: Icons.format_quote,
              isActive: _isBlockquote,
              tooltip: 'Blockquote',
              onPressed: () {
                widget.controller.formatSelection(Attribute.blockQuote);
              },
            ),
            const SizedBox(width: AppConstants.paddingSmall),
            _buildToolButton(
              icon: Icons.code,
              isActive: _isCodeBlock,
              tooltip: 'Code Block',
              onPressed: () {
                widget.controller.formatSelection(Attribute.codeBlock);
              },
            ),
            const SizedBox(width: AppConstants.paddingMedium),
            const VerticalDivider(width: 1, color: AppColors.borderColor),
            const SizedBox(width: AppConstants.paddingMedium),

            // ============ FORMATTING OPTIONS ============
            _buildToolButton(
              icon: Icons.palette_outlined,
              tooltip: 'Text Color',
              onPressed: widget.onColorPressed,
            ),
            const SizedBox(width: AppConstants.paddingSmall),
            _buildToolButton(
              icon: Icons.text_fields,
              tooltip: 'Font Size',
              onPressed: widget.onFontSizePressed,
            ),
            const SizedBox(width: AppConstants.paddingMedium),
            const VerticalDivider(width: 1, color: AppColors.borderColor),
            const SizedBox(width: AppConstants.paddingMedium),

            // ============ ALIGNMENT OPTIONS ============
            _buildToolButton(
              icon: Icons.format_align_left,
              tooltip: 'Align Left',
              onPressed: () {
                widget.controller.formatSelection(
                  const Attribute('align', AttributeScope.block, 'left'),
                );
                widget.onAlignLeftPressed?.call();
              },
            ),
            const SizedBox(width: AppConstants.paddingSmall),
            _buildToolButton(
              icon: Icons.format_align_center,
              tooltip: 'Align Center',
              onPressed: () {
                widget.controller.formatSelection(
                  const Attribute('align', AttributeScope.block, 'center'),
                );
                widget.onAlignCenterPressed?.call();
              },
            ),
            const SizedBox(width: AppConstants.paddingSmall),
            _buildToolButton(
              icon: Icons.format_align_right,
              tooltip: 'Align Right',
              onPressed: () {
                widget.controller.formatSelection(
                  const Attribute('align', AttributeScope.block, 'right'),
                );
                widget.onAlignRightPressed?.call();
              },
            ),
            const SizedBox(width: AppConstants.paddingMedium),
            const VerticalDivider(width: 1, color: AppColors.borderColor),
            const SizedBox(width: AppConstants.paddingMedium),

            // ============ INDENT OPTIONS - Phase Two Week 3 ============
            _buildToolButton(
              icon: Icons.format_indent_decrease,
              tooltip: 'Decrease Indent',
              onPressed: () {
                widget.controller.formatSelection(Attribute.indent);
              },
            ),
            const SizedBox(width: AppConstants.paddingSmall),
            _buildToolButton(
              icon: Icons.format_indent_increase,
              tooltip: 'Increase Indent',
              onPressed: () {
                widget.controller.formatSelection(Attribute.indent);
              },
            ),
            const SizedBox(width: AppConstants.paddingMedium),
            const VerticalDivider(width: 1, color: AppColors.borderColor),
            const SizedBox(width: AppConstants.paddingMedium),

            // ============ UTILITY BUTTONS ============
            _buildToolButton(
              icon: Icons.clear_all,
              tooltip: 'Clear Formatting',
              onPressed: () {
                widget.controller.formatSelection(
                  Attribute.clone(Attribute.bold, null),
                );
                widget.onClearFormatPressed?.call();
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Build heading level dropdown menu
  Widget _buildHeadingDropdown() {
    return Container(
      decoration: BoxDecoration(
        color: _headingLevel > 0
            ? AppColors.primaryColor.withOpacity(0.2)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(AppConstants.radiusSmall),
      ),
      child: PopupMenuButton<int>(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppConstants.paddingSmall,
          ),
          child: Row(
            children: [
              Text(
                _headingLevel == 0 ? 'Heading' : 'H${_headingLevel}',
                style: TextStyle(
                  color: _headingLevel > 0
                      ? AppColors.primaryColor
                      : AppColors.textSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.arrow_drop_down,
                color: _headingLevel > 0
                    ? AppColors.primaryColor
                    : AppColors.textSecondary,
              ),
            ],
          ),
        ),
        itemBuilder: (BuildContext context) => [
          PopupMenuItem<int>(value: 0, child: const Text('Normal')),
          PopupMenuItem<int>(value: 1, child: const Text('Heading 1')),
          PopupMenuItem<int>(value: 2, child: const Text('Heading 2')),
          PopupMenuItem<int>(value: 3, child: const Text('Heading 3')),
        ],
        onSelected: (int level) {
          if (level == 0) {
            // Clear heading formatting
            widget.controller.formatSelection(
              Attribute.clone(Attribute.header, null),
            );
          } else {
            widget.controller.formatSelection(
              quill.Attribute('header', quill.AttributeScope.block, level),
            );
          }
        },
      ),
    );
  }

  Widget _buildToolButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
    bool isActive = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: Container(
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primaryColor.withOpacity(0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(AppConstants.radiusSmall),
        ),
        child: IconButton(
          icon: Icon(icon),
          onPressed: onPressed,
          iconSize: 20,
          padding: const EdgeInsets.all(8),
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          color: isActive ? AppColors.primaryColor : AppColors.textSecondary,
        ),
      ),
    );
  }
}

/// QuillEditor with integrated toolbar
class RichTextEditorPanel extends StatefulWidget {
  final QuillController controller;
  final double minHeight;
  final double maxHeight;
  final bool showToolbar;

  const RichTextEditorPanel({
    Key? key,
    required this.controller,
    this.minHeight = 200,
    this.maxHeight = 400,
    this.showToolbar = true,
  }) : super(key: key);

  @override
  State<RichTextEditorPanel> createState() => _RichTextEditorPanelState();
}

class _RichTextEditorPanelState extends State<RichTextEditorPanel> {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (widget.showToolbar)
          RichTextEditorToolbar(controller: widget.controller),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.borderColor, width: 1),
              borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
            ),
            child: QuillEditor.basic(
              configurations: QuillEditorConfigurations(
                controller: widget.controller,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Statistics Display for Rich Text Editor
class TextStatisticsBar extends StatelessWidget {
  final int characters;
  final int words;
  final int lines;

  const TextStatisticsBar({
    Key? key,
    required this.characters,
    required this.words,
    required this.lines,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingMedium,
        vertical: AppConstants.paddingSmall,
      ),
      decoration: BoxDecoration(
        color: AppColors.backgroundColor,
        border: Border(top: BorderSide(color: AppColors.borderColor, width: 1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildStatItem(
            label: 'Characters',
            value: '$characters',
            icon: Icons.text_fields,
          ),
          _buildStatItem(
            label: 'Words',
            value: '$words',
            icon: Icons.description,
          ),
          _buildStatItem(
            label: 'Lines',
            value: '$lines',
            icon: Icons.format_list_numbered,
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 6),
        Text(
          '$label: $value',
          style: const TextStyle(
            fontSize: AppConstants.fontSizeSmall,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
