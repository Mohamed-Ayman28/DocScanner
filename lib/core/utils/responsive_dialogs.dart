import 'package:flutter/material.dart';
import 'responsive_helper.dart';

/// RESPONSIVE DIALOGS & BOTTOM SHEETS
/// ===================================
/// Provides responsive alternatives for dialogs and bottom sheets
/// that adapt to device size and orientation.

/// Show a responsive dialog that adapts to screen size
Future<T?> showResponsiveDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  Color? barrierColor = Colors.black54,
  bool useSafeArea = true,
}) async {
  final deviceType = ResponsiveHelper.getDeviceType(context);
  final width = ResponsiveHelper.getWidth(context);

  if (deviceType == DeviceType.desktop) {
    // For desktop, show as smaller centered dialog
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      builder: (context) {
        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 600,
              maxHeight: ResponsiveHelper.getHeight(context) * 0.8,
            ),
            child: Dialog(
              child: builder(context),
            ),
          ),
        );
      },
    );
  } else if (deviceType == DeviceType.tablet) {
    // For tablet, show as medium dialog
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      builder: (context) {
        return Dialog(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: width * 0.6,
              maxHeight: ResponsiveHelper.getHeight(context) * 0.85,
            ),
            child: builder(context),
          ),
        );
      },
    );
  } else {
    // For phone, show as full-width dialog
    return showDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
      builder: (context) {
        return Dialog(
          insetPadding: EdgeInsets.symmetric(
            horizontal: ResponsiveHelper.getSpacingMultiplier(context) * 8,
            vertical: ResponsiveHelper.getSpacingMultiplier(context) * 16,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: ResponsiveHelper.getHeight(context) * 0.9,
            ),
            child: builder(context),
          ),
        );
      },
    );
  }
}

/// Show a responsive bottom sheet
Future<T?> showResponsiveBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool useSafeArea = true,
}) async {
  final height = ResponsiveHelper.getHeight(context);
  final deviceType = ResponsiveHelper.getDeviceType(context);

  double maxHeight;
  if (deviceType == DeviceType.phone) {
    maxHeight = height * 0.75;
  } else if (deviceType == DeviceType.tablet) {
    maxHeight = height * 0.6;
  } else {
    maxHeight = height * 0.5;
  }

  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: useSafeArea,
    constraints: BoxConstraints(maxHeight: maxHeight),
    builder: builder,
  );
}

/// Responsive alert dialog
Future<void> showResponsiveAlert({
  required BuildContext context,
  required String title,
  required String message,
  String okButtonText = 'OK',
  VoidCallback? onOkPressed,
}) async {
  return showResponsiveDialog<void>(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Text(message),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              onOkPressed?.call();
            },
            child: Text(okButtonText),
          ),
        ],
      );
    },
  );
}

/// Responsive confirmation dialog
Future<bool> showResponsiveConfirmation({
  required BuildContext context,
  required String title,
  required String message,
  String confirmText = 'Confirm',
  String cancelText = 'Cancel',
}) async {
  final result = await showResponsiveDialog<bool>(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Text(message),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(cancelText),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmText),
          ),
        ],
      );
    },
  );

  return result ?? false;
}

/// Create responsive padding based on device
EdgeInsets getResponsivePadding(
  BuildContext context, {
  double phoneMultiplier = 1.0,
  double tabletMultiplier = 1.5,
  double desktopMultiplier = 2.0,
}) {
  final deviceType = ResponsiveHelper.getDeviceType(context);
  final basePadding = 16.0;

  double multiplier;
  switch (deviceType) {
    case DeviceType.phone:
      multiplier = phoneMultiplier;
      break;
    case DeviceType.tablet:
      multiplier = tabletMultiplier;
      break;
    case DeviceType.desktop:
      multiplier = desktopMultiplier;
      break;
  }

  return EdgeInsets.all(basePadding * multiplier);
}

/// Responsive text field with adaptive height
class ResponsiveTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String? hintText;
  final String? labelText;
  final TextInputType keyboardType;
  final int? maxLines;
  final int? minLines;
  final ValueChanged<String>? onChanged;
  final TextInputAction? textInputAction;

  const ResponsiveTextField({
    Key? key,
    this.controller,
    this.hintText,
    this.labelText,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.minLines,
    this.onChanged,
    this.textInputAction,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final height = ResponsiveHelper.getResponsiveButtonHeight(context);

    return SizedBox(
      height: maxLines == 1 ? height : null,
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        minLines: minLines,
        textInputAction: textInputAction,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: hintText,
          labelText: labelText,
          isDense: true,
          contentPadding: EdgeInsets.symmetric(
            horizontal: ResponsiveHelper.getSpacingMultiplier(context) * 12,
            vertical: ResponsiveHelper.getSpacingMultiplier(context) * 8,
          ),
        ),
      ),
    );
  }
}

/// Responsive button with adaptive sizing
class ResponsiveButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;
  final double? width;

  const ResponsiveButton({
    Key? key,
    required this.label,
    this.onPressed,
    this.icon,
    this.isLoading = false,
    this.width,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final height = ResponsiveHelper.getResponsiveButtonHeight(context);
    final buttonWidth = width ?? ResponsiveHelper.getWidth(context);

    if (isLoading) {
      return SizedBox(
        height: height,
        width: buttonWidth,
        child: FilledButton(
          onPressed: null,
          child: const SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (icon != null) {
      return SizedBox(
        height: height,
        width: buttonWidth,
        child: FilledButton.icon(
          onPressed: onPressed,
          icon: Icon(icon),
          label: Text(label),
        ),
      );
    }

    return SizedBox(
      height: height,
      width: buttonWidth,
      child: FilledButton(
        onPressed: onPressed,
        child: Text(label),
      ),
    );
  }
}

/// Responsive card with adaptive padding
class ResponsiveCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final VoidCallback? onTap;
  final Color? color;
  final bool showShadow;

  const ResponsiveCard({
    Key? key,
    required this.child,
    this.padding,
    this.onTap,
    this.color,
    this.showShadow = true,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        color: color,
        elevation: showShadow ? 1 : 0,
        child: Padding(
          padding: padding ?? ResponsiveHelper.getResponsivePadding(context),
          child: child,
        ),
      ),
    );
  }
}
