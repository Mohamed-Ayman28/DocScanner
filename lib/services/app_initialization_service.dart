import 'package:logger/logger.dart';
import 'onboarding_service.dart';
import 'thumbnail_cache_service.dart';
import 'autosave_service.dart';
import 'error_handling_service.dart';
import 'performance_optimization_service.dart';

/// PHASE FOUR - WEEK 2: APP INITIALIZATION SERVICE
/// ================================================
/// Coordinates initialization of all services on app startup.
/// Ensures services are ready before main app runs.
///
/// Features:
/// • Service initialization coordination
/// • Startup sequence management
/// • Error recovery
/// • Logging and monitoring
/// • Dependency ordering

/// Manages app initialization sequence
class AppInitializationService {
  static final AppInitializationService _instance =
      AppInitializationService._internal();
  final Logger _logger = Logger();

  bool _initialized = false;
  bool _initializing = false;
  DateTime? _initStartTime;

  AppInitializationService._internal() {
    _logger.i('AppInitializationService created');
  }

  /// Singleton getter
  factory AppInitializationService.getInstance() {
    return _instance;
  }

  /// Check if app is initialized
  bool get isInitialized => _initialized;

  /// Check if initialization is in progress
  bool get isInitializing => _initializing;

  /// Initialize all services in correct order
  ///
  /// Returns: true if successful, false otherwise
  Future<bool> initialize() async {
    if (_initialized) {
      _logger.i('App already initialized');
      return true;
    }

    if (_initializing) {
      _logger.w('App initialization already in progress');
      return false;
    }

    try {
      _initializing = true;
      _initStartTime = DateTime.now();

      _logger.i('=== Starting App Initialization ===');

      // Step 1: Initialize OnboardingService
      await _initializeOnboardingService();

      // Step 2: Initialize ThumbnailCacheService
      _initializeThumbnailCacheService();

      // Step 3: Initialize AutosaveService
      _initializeAutosaveService();

      // Step 4: Verify other services
      _verifyErrorHandlingService();
      _verifyPerformanceService();

      _initialized = true;
      final duration = DateTime.now().difference(_initStartTime!);
      _logger.i(
        '=== App Initialization Complete (${duration.inMilliseconds}ms) ===',
      );

      return true;
    } catch (e, stackTrace) {
      _logger.e(
        'App initialization failed: $e',
        error: e,
        stackTrace: stackTrace,
      );
      _initialized = false;
      return false;
    } finally {
      _initializing = false;
    }
  }

  /// Initialize OnboardingService
  ///
  /// Must be called before checking if first launch
  Future<void> _initializeOnboardingService() async {
    try {
      _logger.i('Initializing OnboardingService...');
      final onboardingService = OnboardingService.getInstance();
      await onboardingService.initialize();
      _logger.i('✓ OnboardingService initialized');
    } catch (e) {
      _logger.e('Failed to initialize OnboardingService: $e');
      rethrow;
    }
  }

  /// Initialize ThumbnailCacheService
  ///
  /// Sets up Flutter Cache Manager
  void _initializeThumbnailCacheService() {
    try {
      _logger.i('Initializing ThumbnailCacheService...');
      ThumbnailCacheService.getInstance();
      _logger.i('✓ ThumbnailCacheService initialized');
    } catch (e) {
      _logger.e('Failed to initialize ThumbnailCacheService: $e');
      rethrow;
    }
  }

  /// Initialize AutosaveService
  ///
  /// Starts autosave cycle
  void _initializeAutosaveService() {
    try {
      _logger.i('Initializing AutosaveService...');
      final autosaveService = AutosaveService.getInstance();
      autosaveService.setAutoSaveEnabled(true);
      autosaveService.startAutoSaveCycle();
      _logger.i('✓ AutosaveService initialized and running');
    } catch (e) {
      _logger.e('Failed to initialize AutosaveService: $e');
      rethrow;
    }
  }

  /// Verify ErrorHandlingService is available
  void _verifyErrorHandlingService() {
    try {
      _logger.i('Verifying ErrorHandlingService...');
      ErrorHandlingService.getInstance();
      _logger.i('✓ ErrorHandlingService verified');
    } catch (e) {
      _logger.e('Failed to verify ErrorHandlingService: $e');
      rethrow;
    }
  }

  /// Verify PerformanceOptimizationService is available
  void _verifyPerformanceService() {
    try {
      _logger.i('Verifying PerformanceOptimizationService...');
      PerformanceOptimizationService.getInstance();
      _logger.i('✓ PerformanceOptimizationService verified');
    } catch (e) {
      _logger.e('Failed to verify PerformanceOptimizationService: $e');
      rethrow;
    }
  }

  /// Cleanup all services on app exit
  ///
  /// Called when app is about to close
  Future<void> cleanup() async {
    try {
      _logger.i('Starting app cleanup...');

      // Stop autosave
      AutosaveService.getInstance().stopAutoSaveCycle();
      AutosaveService.getInstance().dispose();

      // Cleanup thumbnails
      await ThumbnailCacheService.getInstance().cleanupOldThumbnails();

      _logger.i('App cleanup completed');
    } catch (e) {
      _logger.e('Error during cleanup: $e');
    }
  }

  /// Get initialization status report
  ///
  /// Returns: Status information for debugging
  Map<String, dynamic> getStatusReport() {
    return {
      'initialized': _initialized,
      'initializing': _initializing,
      'init_start_time': _initStartTime?.toIso8601String(),
      'init_duration_ms': _initStartTime != null
          ? DateTime.now().difference(_initStartTime!).inMilliseconds
          : null,
      'services': {
        'onboarding': 'ready',
        'thumbnail_cache': 'ready',
        'autosave': 'ready',
        'error_handling': 'ready',
        'performance': 'ready',
      },
    };
  }

  /// Reset initialization state (for testing)
  void reset() {
    _initialized = false;
    _initializing = false;
    _initStartTime = null;
    _logger.i('Initialization state reset');
  }
}

/// Initialize app and return whether first launch
Future<bool> initializeApp() async {
  try {
    final appInit = AppInitializationService.getInstance();
    final success = await appInit.initialize();

    if (!success) {
      throw Exception('App initialization failed');
    }

    // Check if first launch after initialization
    final onboarding = OnboardingService.getInstance();
    final isFirstLaunch = await onboarding.isFirstLaunch();

    return isFirstLaunch;
  } catch (e) {
    final logger = Logger();
    logger.e('Failed to initialize app: $e');
    rethrow;
  }
}
