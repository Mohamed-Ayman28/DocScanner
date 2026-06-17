import 'package:shared_preferences/shared_preferences.dart';
import 'package:logger/logger.dart';

/// PHASE FOUR - WEEK 2: ONBOARDING SERVICE
/// ========================================
/// Manages onboarding flow for first-time users.
/// Tracks which onboarding steps have been completed.
///
/// Features:
/// • First-time user detection
/// • Persistent onboarding state
/// • Step-by-step completion tracking
/// • Skip functionality support
/// • Customizable flow per feature

/// Service for managing onboarding state and flow
class OnboardingService {
  static final OnboardingService _instance = OnboardingService._internal();
  final Logger _logger = Logger();
  late SharedPreferences _prefs;
  bool _initialized = false;

  // Keys for SharedPreferences
  static const String _keyFirstLaunch = 'onboarding_first_launch';
  static const String _keyOnboardingComplete = 'onboarding_complete';
  static const String _keySkippedOnboarding = 'onboarding_skipped';
  static const String _keyCompletedSteps = 'onboarding_completed_steps';

  OnboardingService._internal() {
    _logger.i('OnboardingService created');
  }

  /// Singleton getter
  factory OnboardingService.getInstance() {
    return _instance;
  }

  /// Initialize service
  ///
  /// Must be called before first use
  Future<void> initialize() async {
    if (_initialized) return;

    try {
      _prefs = await SharedPreferences.getInstance();
      _initialized = true;
      _logger.i('OnboardingService initialized');
    } catch (e) {
      _logger.e('Error initializing OnboardingService: $e');
      rethrow;
    }
  }

  /// Check if this is first app launch
  ///
  /// Returns: true if app is being launched for the first time
  Future<bool> isFirstLaunch() async {
    try {
      bool isFirstLaunch = _prefs.getBool(_keyFirstLaunch) ?? true;
      if (isFirstLaunch) {
        await _prefs.setBool(_keyFirstLaunch, false);
        _logger.i('First launch detected');
      }
      return isFirstLaunch;
    } catch (e) {
      _logger.e('Error checking first launch: $e');
      return false;
    }
  }

  /// Check if user should see onboarding flow
  ///
  /// Returns: true if onboarding should be shown
  bool shouldShowOnboarding() {
    try {
      final complete = _prefs.getBool(_keyOnboardingComplete) ?? false;
      final skipped = _prefs.getBool(_keySkippedOnboarding) ?? false;
      final shouldShow = !complete && !skipped;
      _logger.d(
        'Should show onboarding: $shouldShow (complete: $complete, skipped: $skipped)',
      );
      return shouldShow;
    } catch (e) {
      _logger.e('Error checking if should show onboarding: $e');
      return false;
    }
  }

  /// Mark onboarding as completed
  ///
  /// Call this after user finishes all onboarding steps
  Future<void> completeOnboarding() async {
    try {
      await _prefs.setBool(_keyOnboardingComplete, true);
      await _prefs.setStringList(
        _keyCompletedSteps,
        OnboardingStep.values.map((s) => s.name).toList(),
      );
      _logger.i('Onboarding marked as complete');
    } catch (e) {
      _logger.e('Error completing onboarding: $e');
    }
  }

  /// Mark onboarding as skipped by user
  ///
  /// User can skip onboarding, but may see it again later if needed
  Future<void> skipOnboarding() async {
    try {
      await _prefs.setBool(_keySkippedOnboarding, true);
      _logger.i('Onboarding skipped by user');
    } catch (e) {
      _logger.e('Error skipping onboarding: $e');
    }
  }

  /// Reset onboarding (for testing or user preference)
  ///
  /// Allows user to see onboarding flow again
  Future<void> resetOnboarding() async {
    try {
      await _prefs.setBool(_keyOnboardingComplete, false);
      await _prefs.setBool(_keySkippedOnboarding, false);
      await _prefs.remove(_keyCompletedSteps);
      _logger.i('Onboarding reset');
    } catch (e) {
      _logger.e('Error resetting onboarding: $e');
    }
  }

  /// Mark individual onboarding step as completed
  ///
  /// Parameters:
  /// • [step]: The onboarding step to mark complete
  Future<void> completeStep(OnboardingStep step) async {
    try {
      final completedSteps = _prefs.getStringList(_keyCompletedSteps) ?? [];
      if (!completedSteps.contains(step.name)) {
        completedSteps.add(step.name);
        await _prefs.setStringList(_keyCompletedSteps, completedSteps);
        _logger.d('Step completed: ${step.name}');
      }
    } catch (e) {
      _logger.e('Error completing step ${step.name}: $e');
    }
  }

  /// Check if specific step is completed
  ///
  /// Parameters:
  /// • [step]: The step to check
  ///
  /// Returns: true if step has been completed
  bool isStepCompleted(OnboardingStep step) {
    try {
      final completedSteps = _prefs.getStringList(_keyCompletedSteps) ?? [];
      return completedSteps.contains(step.name);
    } catch (e) {
      _logger.e('Error checking step completion: $e');
      return false;
    }
  }

  /// Get next incomplete onboarding step
  ///
  /// Useful for resuming onboarding flow
  ///
  /// Returns: Next step to show, or null if all complete
  OnboardingStep? getNextIncompleteStep() {
    try {
      for (final step in OnboardingStep.values) {
        if (!isStepCompleted(step)) {
          _logger.d('Next incomplete step: ${step.name}');
          return step;
        }
      }
      return null;
    } catch (e) {
      _logger.e('Error getting next step: $e');
      return null;
    }
  }

  /// Get completion percentage for onboarding
  ///
  /// Useful for showing progress to user
  ///
  /// Returns: Percentage (0.0 to 1.0) of steps completed
  double getCompletionPercentage() {
    try {
      final completedSteps = _prefs.getStringList(_keyCompletedSteps) ?? [];
      return completedSteps.length / OnboardingStep.values.length;
    } catch (e) {
      _logger.e('Error calculating completion: $e');
      return 0.0;
    }
  }

  /// Get debugging information about onboarding state
  ///
  /// Useful for troubleshooting
  Future<Map<String, dynamic>> getDebugInfo() async {
    try {
      final isFirst = await isFirstLaunch();
      final complete = _prefs.getBool(_keyOnboardingComplete) ?? false;
      final skipped = _prefs.getBool(_keySkippedOnboarding) ?? false;
      final completedSteps = _prefs.getStringList(_keyCompletedSteps) ?? [];

      return {
        'initialized': _initialized,
        'first_launch': isFirst,
        'onboarding_complete': complete,
        'onboarding_skipped': skipped,
        'completed_steps': completedSteps,
        'completion_percentage': getCompletionPercentage(),
        'should_show': shouldShowOnboarding(),
      };
    } catch (e) {
      _logger.e('Error getting debug info: $e');
      return {};
    }
  }
}

/// Enum representing onboarding steps
enum OnboardingStep {
  /// Welcome screen and app overview
  welcome,

  /// How to capture documents with camera
  scanning,

  /// How to use OCR text extraction
  ocr,

  /// How to edit extracted text
  editing,

  /// How to export documents
  exporting,

  /// How to manage document library
  management,

  /// Settings and preferences
  settings,
}
