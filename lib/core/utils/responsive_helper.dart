import 'package:flutter/material.dart';

/// RESPONSIVE DESIGN UTILITIES
/// ===========================
/// Provides device-aware layout information and helper methods
/// for creating responsive UIs across all screen sizes and orientations.

/// Screen size breakpoints
class ScreenBreakpoints {
  /// Extra small devices (phones < 360dp)
  static const double xs = 0;

  /// Small devices (phones, 360-480dp)
  static const double sm = 360;

  /// Medium devices (large phones, 480-600dp)
  static const double md = 480;

  /// Large devices (tablets, 600-840dp)
  static const double lg = 600;

  /// Extra large devices (tablets, > 840dp)
  static const double xl = 840;
}

/// Device type classification
enum DeviceType {
  phone, // < 600dp width
  tablet, // 600-840dp width
  desktop, // > 840dp width
}

/// Orientation type
enum OrientationType {
  portrait,
  landscape,
}

/// Responsive design helper class
class ResponsiveHelper {
  /// Get device width
  static double getWidth(BuildContext context) {
    return MediaQuery.of(context).size.width;
  }

  /// Get device height
  static double getHeight(BuildContext context) {
    return MediaQuery.of(context).size.height;
  }

  /// Get device type based on width
  static DeviceType getDeviceType(BuildContext context) {
    final width = getWidth(context);
    if (width < ScreenBreakpoints.lg) {
      return DeviceType.phone;
    } else if (width < ScreenBreakpoints.xl) {
      return DeviceType.tablet;
    } else {
      return DeviceType.desktop;
    }
  }

  /// Check if phone
  static bool isPhone(BuildContext context) {
    return getDeviceType(context) == DeviceType.phone;
  }

  /// Check if tablet
  static bool isTablet(BuildContext context) {
    return getDeviceType(context) == DeviceType.tablet;
  }

  /// Check if desktop/large tablet
  static bool isDesktop(BuildContext context) {
    return getDeviceType(context) == DeviceType.desktop;
  }

  /// Get orientation
  static OrientationType getOrientation(BuildContext context) {
    return MediaQuery.of(context).orientation == Orientation.portrait
        ? OrientationType.portrait
        : OrientationType.landscape;
  }

  /// Check if portrait
  static bool isPortrait(BuildContext context) {
    return getOrientation(context) == OrientationType.portrait;
  }

  /// Check if landscape
  static bool isLandscape(BuildContext context) {
    return getOrientation(context) == OrientationType.landscape;
  }

  /// Get responsive padding based on device size
  static EdgeInsets getResponsivePadding(BuildContext context) {
    final width = getWidth(context);

    if (width < ScreenBreakpoints.sm) {
      return const EdgeInsets.all(8);
    } else if (width < ScreenBreakpoints.md) {
      return const EdgeInsets.all(12);
    } else if (width < ScreenBreakpoints.lg) {
      return const EdgeInsets.all(16);
    } else {
      return const EdgeInsets.all(24);
    }
  }

  /// Get responsive font size
  static double getResponsiveFontSize(
    BuildContext context, {
    required double phoneSize,
    double? tabletSize,
    double? desktopSize,
  }) {
    final deviceType = getDeviceType(context);

    switch (deviceType) {
      case DeviceType.phone:
        return phoneSize;
      case DeviceType.tablet:
        return tabletSize ?? phoneSize * 1.2;
      case DeviceType.desktop:
        return desktopSize ?? phoneSize * 1.4;
    }
  }

  /// Get responsive icon size
  static double getResponsiveIconSize(BuildContext context) {
    final width = getWidth(context);

    if (width < ScreenBreakpoints.sm) {
      return 20;
    } else if (width < ScreenBreakpoints.md) {
      return 24;
    } else if (width < ScreenBreakpoints.lg) {
      return 28;
    } else {
      return 32;
    }
  }

  /// Get responsive button height
  static double getResponsiveButtonHeight(BuildContext context) {
    final width = getWidth(context);

    if (width < ScreenBreakpoints.sm) {
      return 44;
    } else if (width < ScreenBreakpoints.lg) {
      return 48;
    } else {
      return 56;
    }
  }

  /// Get responsive grid columns
  static int getGridColumns(BuildContext context) {
    final deviceType = getDeviceType(context);
    final orientation = getOrientation(context);

    switch (deviceType) {
      case DeviceType.phone:
        return orientation == OrientationType.portrait ? 2 : 3;
      case DeviceType.tablet:
        return orientation == OrientationType.portrait ? 3 : 4;
      case DeviceType.desktop:
        return 4;
    }
  }

  /// Get maximum width for content on larger screens
  static double getMaxContentWidth(BuildContext context) {
    final width = getWidth(context);

    if (isDesktop(context)) {
      return width * 0.8; // 80% for desktop
    } else if (isTablet(context)) {
      return width * 0.9; // 90% for tablet
    } else {
      return width; // Full width for phone
    }
  }

  /// Get responsive spacing multiplier
  static double getSpacingMultiplier(BuildContext context) {
    final deviceType = getDeviceType(context);

    switch (deviceType) {
      case DeviceType.phone:
        return 1.0;
      case DeviceType.tablet:
        return 1.5;
      case DeviceType.desktop:
        return 2.0;
    }
  }

  /// Get device-appropriate dialog width
  static double getDialogWidth(BuildContext context) {
    final width = getWidth(context);

    if (isPhone(context)) {
      return width * 0.85;
    } else if (isTablet(context)) {
      return width * 0.6;
    } else {
      return 500;
    }
  }

  /// Check if keyboard is visible
  static bool isKeyboardVisible(BuildContext context) {
    return MediaQuery.of(context).viewInsets.bottom > 0;
  }

  /// Get bottom padding accounting for keyboard
  static double getBottomPadding(BuildContext context) {
    return MediaQuery.of(context).viewInsets.bottom;
  }

  /// Get safe area top padding
  static double getSafeAreaTop(BuildContext context) {
    return MediaQuery.of(context).padding.top;
  }

  /// Get device pixel ratio for image scaling
  static double getDevicePixelRatio(BuildContext context) {
    return MediaQuery.of(context).devicePixelRatio;
  }
}

/// Responsive text widget
class ResponsiveText extends StatelessWidget {
  final String text;
  final TextStyle? baseStyle;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  const ResponsiveText(
    this.text, {
    Key? key,
    this.baseStyle,
    this.textAlign,
    this.maxLines,
    this.overflow,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Adjust font size based on available width
        double fontSize = baseStyle?.fontSize ?? 14;
        final multiplier = constraints.maxWidth / 400; // 400 is reference width
        fontSize = (fontSize * multiplier).clamp(10.0, 32.0);

        return Text(
          text,
          style: (baseStyle ?? const TextStyle()).copyWith(fontSize: fontSize),
          textAlign: textAlign,
          maxLines: maxLines,
          overflow: overflow,
        );
      },
    );
  }
}

/// Responsive grid view widget
class ResponsiveGridView extends StatelessWidget {
  final List<Widget> children;
  final EdgeInsets? padding;
  final double? childAspectRatio;
  final double? mainAxisSpacing;
  final double? crossAxisSpacing;

  const ResponsiveGridView({
    Key? key,
    required this.children,
    this.padding,
    this.childAspectRatio,
    this.mainAxisSpacing,
    this.crossAxisSpacing,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final columns = ResponsiveHelper.getGridColumns(context);
    final spacing = ResponsiveHelper.getSpacingMultiplier(context) * 8;

    return GridView.count(
      crossAxisCount: columns,
      padding: padding ?? EdgeInsets.all(spacing),
      mainAxisSpacing: mainAxisSpacing ?? spacing,
      crossAxisSpacing: crossAxisSpacing ?? spacing,
      childAspectRatio: childAspectRatio ?? 1.0,
      children: children,
    );
  }
}

/// Adaptive AppBar that adjusts for different screen sizes
class ResponsiveAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final List<Widget>? actions;
  final Widget? leading;
  final bool? centerTitle;
  final double? elevation;

  const ResponsiveAppBar({
    Key? key,
    required this.title,
    this.actions,
    this.leading,
    this.centerTitle,
    this.elevation,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final fontSize = ResponsiveHelper.getResponsiveFontSize(
      context,
      phoneSize: 18,
      tabletSize: 22,
      desktopSize: 24,
    );

    return AppBar(
      title: Text(
        title,
        style: TextStyle(fontSize: fontSize),
      ),
      leading: leading,
      actions: actions,
      centerTitle: centerTitle ?? ResponsiveHelper.isTablet(context),
      elevation: elevation ?? 2,
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(56);
}

/// Responsive layout wrapper
class ResponsiveLayout extends StatelessWidget {
  final Widget mobileLayout;
  final Widget? tabletLayout;
  final Widget? desktopLayout;

  const ResponsiveLayout({
    Key? key,
    required this.mobileLayout,
    this.tabletLayout,
    this.desktopLayout,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final deviceType = ResponsiveHelper.getDeviceType(context);

    switch (deviceType) {
      case DeviceType.phone:
        return mobileLayout;
      case DeviceType.tablet:
        return tabletLayout ?? mobileLayout;
      case DeviceType.desktop:
        return desktopLayout ?? tabletLayout ?? mobileLayout;
    }
  }
}

/// Handles responsive layout transitions
class ResponsiveBuilder extends StatelessWidget {
  final Widget Function(BuildContext, DeviceType, OrientationType) builder;

  const ResponsiveBuilder({
    Key? key,
    required this.builder,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final deviceType = ResponsiveHelper.getDeviceType(context);
    final orientation = ResponsiveHelper.getOrientation(context);

    return builder(context, deviceType, orientation);
  }
}
