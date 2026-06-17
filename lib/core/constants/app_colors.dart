import 'package:flutter/material.dart';

/// Color palette for the application
/// Uses a modern, clean design with blue primary colors
class AppColors {
  // Private constructor to prevent instantiation
  AppColors._();

  // ============== PRIMARY COLORS ==============
  static const Color primaryColor = Color(0xFF2196F3); // Material Blue
  static const Color primaryLight = Color(0xFF64B5F6); // Light Blue
  static const Color primaryDark = Color(0xFF1564BF); // Dark Blue

  // ============== SECONDARY COLORS ==============
  static const Color secondaryColor = Color(0xFF00BCD4); // Cyan
  static const Color secondaryLight = Color(0xFF4DD0E1); // Light Cyan
  static const Color secondaryDark = Color(0xFF00838F); // Dark Cyan

  // ============== ACCENT COLORS ==============
  static const Color accentColor = Color(0xFF00E676); // Green
  static const Color accentLight = Color(0xFF69F0AE); // Light Green
  static const Color accentDark = Color(0xFF00C853); // Dark Green

  // ============== NEUTRAL COLORS ==============
  // Light theme neutrals
  static const Color backgroundColor = Color(0xFFFAFAFA); // Off-white
  static const Color surfaceColor = Color(0xFFFFFFFF); // Pure white
  static const Color cardColor = Color(0xFFF5F5F5); // Light gray

  // Dark theme neutrals
  static const Color darkBackgroundColor = Color(0xFF121212);
  static const Color darkSurfaceColor = Color(0xFF1E1E1E);
  static const Color darkCardColor = Color(0xFF252525);

  // Text colors
  static const Color textPrimary = Color(0xFF212121); // Dark gray
  static const Color textSecondary = Color(0xFF757575); // Medium gray
  static const Color textTertiary = Color(0xFFBDBDBD); // Light gray
  static const Color textOnPrimary = Color(0xFFFFFFFF); // White
  static const Color textOnSecondary = Color(0xFFFFFFFF); // White

  // Dark theme text colors
  static const Color darkTextPrimary = Color(0xFFFFFFFF); // White
  static const Color darkTextSecondary = Color(0xFFBDBDBD); // Light gray
  static const Color darkTextTertiary = Color(0xFF757575); // Medium gray

  // ============== SEMANTIC COLORS ==============
  static const Color successColor = Color(0xFF4CAF50); // Green
  static const Color successLight = Color(0xFF81C784); // Light green
  static const Color errorColor = Color(0xFFF44336); // Red
  static const Color errorLight = Color(0xFFEF5350); // Light red
  static const Color warningColor = Color(0xFFFFC107); // Amber
  static const Color warningLight = Color(0xFFFFD54F); // Light amber
  static const Color infoColor = Color(0xFF2196F3); // Blue
  static const Color infoLight = Color(0xFF64B5F6); // Light blue

  // ============== FUNCTIONAL COLORS ==============
  static const Color borderColor = Color(0xFFE0E0E0); // Light border
  static const Color dividerColor = Color(0xFFEEEEEE); // Divider
  static const Color disabledColor = Color(0xFFBDBDBD); // Disabled state
  static const Color hintColor = Color(0xFF9E9E9E); // Hint/placeholder

  // Dark theme functional colors
  static const Color darkBorderColor = Color(0xFF424242);
  static const Color darkDividerColor = Color(0xFF303030);
  static const Color darkDisabledColor = Color(0xFF616161);
  static const Color darkHintColor = Color(0xFF757575);

  // ============== SHADOW COLORS ==============
  static const Color shadowColor = Color(0x1F000000); // Black with opacity
  static const Color shadowColorDark = Color(0x3F000000); // Darker shadow

  // ============== SEMI-TRANSPARENT COLORS ==============
  static const Color scrimColor = Color(0x1A000000); // 10% black overlay
  static Color scrimColorDark = Colors.black.withOpacity(0.3);

  // ============== UTILITY METHODS ==============

  /// Get a color with modified opacity
  /// Example: `AppColors.withOpacity(AppColors.primaryColor, 0.5)`
  static Color withOpacity(Color color, double opacity) {
    return color.withOpacity(opacity);
  }

  /// Blend two colors
  static Color blend(Color color1, Color color2, double ratio) {
    return Color.fromARGB(
      (color1.alpha * (1 - ratio) + color2.alpha * ratio).toInt(),
      (color1.red * (1 - ratio) + color2.red * ratio).toInt(),
      (color1.green * (1 - ratio) + color2.green * ratio).toInt(),
      (color1.blue * (1 - ratio) + color2.blue * ratio).toInt(),
    );
  }
}

/// Light theme color scheme
class LightColorScheme {
  static const ColorScheme colorScheme = ColorScheme.light(
    primary: AppColors.primaryColor,
    onPrimary: AppColors.textOnPrimary,
    secondary: AppColors.secondaryColor,
    onSecondary: AppColors.textOnSecondary,
    surface: AppColors.surfaceColor,
    error: AppColors.errorColor,
    onError: Colors.white,
    brightness: Brightness.light,
    outline: AppColors.borderColor,
  );
}

/// Dark theme color scheme
class DarkColorScheme {
  static const ColorScheme colorScheme = ColorScheme.dark(
    primary: AppColors.primaryLight,
    onPrimary: AppColors.darkTextPrimary,
    secondary: AppColors.secondaryLight,
    onSecondary: AppColors.darkTextPrimary,
    surface: AppColors.darkSurfaceColor,
    error: AppColors.errorLight,
    onError: Colors.black,
    brightness: Brightness.dark,
    outline: AppColors.darkBorderColor,
  );
}
