import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/app_colors.dart';

/// Toolbar for the rich text editor
/// Contains formatting buttons (bold, italic, underline, color, size, alignment)
/// This is a Phase One component but created as placeholder for Phase Zero
class EditorToolbar extends StatelessWidget {
  final bool isBold;
  final bool isItalic;
  final bool isUnderline;
  final VoidCallback onBoldPressed;
  final VoidCallback onItalicPressed;
  final VoidCallback onUnderlinePressed;
  final VoidCallback onFontColorPressed;
  final VoidCallback onFontSizePressed;
  final VoidCallback onAlignLeftPressed;
  final VoidCallback onAlignCenterPressed;
  final VoidCallback onAlignRightPressed;
  final VoidCallback onAlignJustifyPressed;

  const EditorToolbar({
    Key? key,
    this.isBold = false,
    this.isItalic = false,
    this.isUnderline = false,
    required this.onBoldPressed,
    required this.onItalicPressed,
    required this.onUnderlinePressed,
    required this.onFontColorPressed,
    required this.onFontSizePressed,
    required this.onAlignLeftPressed,
    required this.onAlignCenterPressed,
    required this.onAlignRightPressed,
    required this.onAlignJustifyPressed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingMedium,
        vertical: AppConstants.paddingSmall,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        border: Border(
          bottom: BorderSide(color: AppColors.borderColor, width: 1.0),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            // ============ TEXT FORMATTING ============
            _ToolbarButton(
              icon: Icons.format_bold,
              isActive: isBold,
              onPressed: onBoldPressed,
              tooltip: 'Bold',
            ),
            const SizedBox(width: AppConstants.paddingSmall),
            _ToolbarButton(
              icon: Icons.format_italic,
              isActive: isItalic,
              onPressed: onItalicPressed,
              tooltip: 'Italic',
            ),
            const SizedBox(width: AppConstants.paddingSmall),
            _ToolbarButton(
              icon: Icons.format_underlined,
              isActive: isUnderline,
              onPressed: onUnderlinePressed,
              tooltip: 'Underline',
            ),
            const SizedBox(width: AppConstants.paddingSmall),
            _Separator(),
            const SizedBox(width: AppConstants.paddingSmall),

            // ============ TEXT STYLING ============
            _ToolbarButton(
              icon: Icons.palette,
              onPressed: onFontColorPressed,
              tooltip: 'Font Color',
            ),
            const SizedBox(width: AppConstants.paddingSmall),
            _ToolbarButton(
              icon: Icons.text_fields,
              onPressed: onFontSizePressed,
              tooltip: 'Font Size',
            ),
            const SizedBox(width: AppConstants.paddingSmall),
            _Separator(),
            const SizedBox(width: AppConstants.paddingSmall),

            // ============ ALIGNMENT ============
            _ToolbarButton(
              icon: Icons.format_align_left,
              onPressed: onAlignLeftPressed,
              tooltip: 'Align Left',
            ),
            const SizedBox(width: AppConstants.paddingSmall),
            _ToolbarButton(
              icon: Icons.format_align_center,
              onPressed: onAlignCenterPressed,
              tooltip: 'Align Center',
            ),
            const SizedBox(width: AppConstants.paddingSmall),
            _ToolbarButton(
              icon: Icons.format_align_right,
              onPressed: onAlignRightPressed,
              tooltip: 'Align Right',
            ),
            const SizedBox(width: AppConstants.paddingSmall),
            _ToolbarButton(
              icon: Icons.format_align_justify,
              onPressed: onAlignJustifyPressed,
              tooltip: 'Justify',
            ),
          ],
        ),
      ),
    );
  }
}

/// Individual toolbar button
class _ToolbarButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;
  final String tooltip;
  final bool isActive;

  const _ToolbarButton({
    Key? key,
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.isActive = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.primaryLight.withOpacity(0.2)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(AppConstants.radiusSmall),
        ),
        child: IconButton(
          icon: Icon(icon),
          onPressed: onPressed,
          color: isActive ? AppColors.primaryColor : AppColors.textSecondary,
          splashRadius: AppConstants.paddingMedium,
          tooltip: tooltip,
        ),
      ),
    );
  }
}

/// Visual separator for toolbar sections
class _Separator extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1.0,
      height: 24,
      color: AppColors.borderColor,
      margin: const EdgeInsets.symmetric(horizontal: AppConstants.paddingSmall),
    );
  }
}

/// Floating action toolbar (compact version for mobile)
class FloatingEditorToolbar extends StatelessWidget {
  final List<FloatingToolbarAction> actions;
  final VoidCallback? onMorePressed;

  const FloatingEditorToolbar({
    Key? key,
    required this.actions,
    this.onMorePressed,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingMedium,
        vertical: AppConstants.paddingSmall,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(AppConstants.radiusMedium),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowColor,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ...actions.map((action) {
              return Row(
                children: [
                  Tooltip(
                    message: action.tooltip,
                    child: IconButton(
                      icon: Icon(action.icon),
                      onPressed: action.onPressed,
                      color: action.isActive
                          ? AppColors.primaryColor
                          : AppColors.textSecondary,
                      splashRadius: AppConstants.paddingMedium,
                    ),
                  ),
                  if (action != actions.last)
                    SizedBox(width: AppConstants.paddingSmall),
                ],
              );
            }).toList(),
            if (onMorePressed != null) ...[
              const SizedBox(width: AppConstants.paddingSmall),
              IconButton(
                icon: const Icon(Icons.more_horiz),
                onPressed: onMorePressed,
                color: AppColors.textSecondary,
                splashRadius: AppConstants.paddingMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Action item for floating toolbar
class FloatingToolbarAction {
  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool isActive;

  FloatingToolbarAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.isActive = false,
  });
}
