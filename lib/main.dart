import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'theme/app_theme.dart';
import 'services/app_router.dart';
import 'core/constants/app_constants.dart';
import 'services/app_initialization_service.dart';
import 'services/onboarding_service.dart';
import 'services/error_handling_service.dart';
import 'services/seamless_workflow_service.dart';
import 'services/batch_processing_service.dart';
import 'services/advanced_image_processing_service.dart';
import 'services/cloud_sync_service.dart';
import 'services/document_templates_service.dart';
import 'services/analytics_service.dart';
import 'screens/onboarding_screen.dart';
import 'screens/splash_screen.dart';
import 'widgets/performance_monitoring_widget.dart';

/// Application entry point
void main() {
  // Initialize app
  runApp(const DocScannerApp());
}

/// Root widget for the Document Scanner & Editor App
/// Provides theme, routing, and global state management
class DocScannerApp extends StatefulWidget {
  const DocScannerApp({Key? key}) : super(key: key);

  @override
  State<DocScannerApp> createState() => _DocScannerAppState();
}

class _DocScannerAppState extends State<DocScannerApp> {
  bool _isDarkMode = false;
  bool _initializing = true;
  bool _showOnboarding = false;

  @override
  void initState() {
    super.initState();
    _runInitialization();
  }

  Future<void> _runInitialization() async {
    try {
      // Initialize core services
      final isFirstLaunch = await initializeApp();
      
      // Initialize production services
      await _initializeProductionServices();
      
      final onboardingService = OnboardingService.getInstance();
      final shouldShowOnboarding =
          isFirstLaunch || onboardingService.shouldShowOnboarding();

      if (mounted) {
        setState(() {
          _initializing = false;
          _showOnboarding = shouldShowOnboarding;
        });
      }
    } catch (e, stackTrace) {
      ErrorHandlingService.getInstance().logError(
        e,
        stackTrace,
        context: 'App initialization',
      );

      if (mounted) {
        setState(() {
          _initializing = false;
          _showOnboarding = false;
        });
      }
    }
  }

  /// Initialize all production services
  Future<void> _initializeProductionServices() async {
    try {
      // Initialize analytics first
      await AnalyticsService().initialize();
      AnalyticsService().trackAppLaunch();

      // Initialize templates service
      await DocumentTemplatesService().initialize();

      // Initialize cloud sync (if user is signed in)
      // This would typically check for stored credentials
      // await CloudSyncService().configureCloudProvider(...);

      // Initialize batch processing
      BatchProcessingService(); // Initialize singleton

      // Initialize advanced image processing
      AdvancedImageProcessingService(); // Initialize singleton

      // Initialize seamless workflow
      SeamlessWorkflowService(); // Initialize singleton

      print('Production services initialized successfully');
    } catch (e) {
      print('Error initializing production services: $e');
      // Don't throw - app can still function with core features
    }
  }

  void _handleOnboardingCompleted() {
    setState(() {
      _showOnboarding = false;
    });
  }

  Widget _appBuilder(BuildContext context, Widget? child) {
    return Stack(
      children: [
        if (child != null) child,
        if (kDebugMode) const PerformanceMonitoringWidget(visible: true),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_initializing) {
      return MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
        builder: _appBuilder,
        home: SplashScreen(onComplete: () {}),
      );
    }

    if (_showOnboarding) {
      return MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,
        builder: _appBuilder,
        home: OnboardingScreen(onCompleted: _handleOnboardingCompleted),
      );
    }

    return MaterialApp.router(
      // ============== APP CONFIGURATION ==============
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,

      // ============== THEMING ==============
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _isDarkMode ? ThemeMode.dark : ThemeMode.light,

      // ============== ROUTING ==============
      routerConfig: AppRouter.router,

      // ============== LOCALIZATION ==============
      localizationsDelegates: const [
        // Add localization delegates if needed
      ],
      supportedLocales: const [
        Locale('en', 'US'),
        Locale('ar', 'SA'), // Arabic (Saudi Arabia)
      ],

      // ============== HIGH CONTRAST & ACCESSIBILITY ==============
      highContrastTheme: AppTheme.lightTheme,
      highContrastDarkTheme: AppTheme.darkTheme,
      builder: _appBuilder,
    );
  }
}
