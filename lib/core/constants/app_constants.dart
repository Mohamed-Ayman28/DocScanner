/// Application-wide constants for the Document Scanner & Editor App
class AppConstants {
  // App metadata
  static const String appName = 'DocScanner';
  static const String appVersion = '1.0.0';

  // Feature flags
  static const bool debugMode = true;

  // Sizing and spacing
  static const double paddingXSmall = 4.0;
  static const double paddingSmall = 8.0;
  static const double paddingMedium = 16.0;
  static const double paddingLarge = 24.0;
  static const double paddingXLarge = 32.0;

  // Border radius
  static const double radiusSmall = 4.0;
  static const double radiusMedium = 8.0;
  static const double radiusLarge = 12.0;
  static const double radiusXLarge = 16.0;

  // Font sizes
  static const double fontSizeXSmall = 10.0;
  static const double fontSizeSmall = 12.0;
  static const double fontSizeMedium = 14.0;
  static const double fontSizeLarge = 16.0;
  static const double fontSizeXLarge = 20.0;
  static const double fontSizeTitle = 24.0;
  static const double fontSizeHeading = 28.0;

  // Animation durations (in milliseconds)
  static const Duration animationDurationFast = Duration(milliseconds: 200);
  static const Duration animationDurationMedium = Duration(milliseconds: 300);
  static const Duration animationDurationSlow = Duration(milliseconds: 500);

  // Button sizing
  static const double buttonHeightSmall = 40.0;
  static const double buttonHeightMedium = 48.0;
  static const double buttonHeightLarge = 56.0;

  // Elevation levels
  static const double elevationLow = 2.0;
  static const double elevationMedium = 4.0;
  static const double elevationHigh = 8.0;

  // Icon sizes
  static const double iconSizeSmall = 16.0;
  static const double iconSizeMedium = 24.0;
  static const double iconSizeLarge = 32.0;
  static const double iconSizeXLarge = 48.0;

  // String messages
  static const String appTitle = 'Document Scanner & Editor';
  static const String appSubtitle = 'Scan, Edit & Export Documents Easily';

  // Placeholder text
  static const String placeholderText = 'Placeholder content for Phase Zero';

  // Error messages
  static const String errorGeneric = 'An error occurred. Please try again.';
  static const String errorNoDocuments =
      'No documents found. Create a new scan!';
  static const String errorNetworkConnection = 'No internet connection';
  static const String errorPermissionDenied =
      'Permission denied. Please enable in settings.';
  static const String errorCameraUnavailable = 'Camera is not available.';
  static const String errorGalleryUnavailable =
      'Gallery access is not available.';

  // Success messages
  static const String successDocumentSaved = 'Document saved successfully!';
  static const String successDocumentExported =
      'Document exported successfully!';
  static const String successDocumentDeleted = 'Document deleted successfully!';

  // Validation messages
  static const String validationEmptyField = 'This field cannot be empty';
  static const String validationInvalidEmail = 'Please enter a valid email';
  static const String validationPasswordTooShort =
      'Password must be at least 6 characters';

  // Database and storage
  static const String hiveBoxName = 'documents_box';
  static const String hiveSettingsBoxName = 'settings_box';

  // API and network (for future use)
  static const String apiBaseUrl = 'https://api.example.com';
  static const Duration networkTimeout = Duration(seconds: 30);

  // File naming patterns
  static const String documentFilePrefix = 'document_';
  static const String pdfFileExtension = '.pdf';
  static const String docxFileExtension = '.docx';
  static const String imageFileExtension = '.jpg';

  // Regex patterns
  static const String emailRegex =
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$';

  // OCR and ML Kit settings (for Phase One)
  static const String ocrLanguageEnglish = 'en';
  static const String ocrLanguageArabic = 'ar';

  // Performance thresholds
  static const int maxDocumentsDisplayed = 500;
  static const int documentThumbnailWidth = 150;
  static const int documentThumbnailHeight = 200;
  static const int maxImageWidth = 1920;
  static const int maxImageHeight = 2560;
  static const int maxFileSizeMB = 50;
}
