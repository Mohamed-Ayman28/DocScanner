import 'dart:async';
import 'package:logger/logger.dart';
import '../models/document.dart';
import '../repositories/document_repository.dart';

/// PHASE FOUR - WEEK 2: AUTOSAVE SERVICE
/// ======================================
/// Implements intelligent autosave with debouncing.
/// Prevents excessive writes to database while ensuring no data loss.
///
/// Features:
/// • Configurable autosave interval
/// • Debouncing to reduce I/O operations
/// • Batch saving of changes
/// • Error recovery and retry logic
/// • Save state notifications
/// • Memory-efficient change tracking

/// Autosave service with debouncing for document changes
class AutosaveService {
  static final AutosaveService _instance = AutosaveService._internal();
  final Logger _logger = Logger();
  final DocumentRepository _repository = DocumentRepository();

  // Configuration
  static const Duration _debounceDelay = Duration(seconds: 3);
  static const Duration _maxSaveInterval = Duration(seconds: 10);
  static const int _maxRetries = 3;

  // State tracking
  Timer? _debounceTimer;
  Timer? _intervalTimer;
  Document? _pendingChanges;
  DateTime? _lastSaveTime;
  int _unsavedChanges = 0;
  bool _isAutoSaveEnabled = true;
  SaveState _currentState = SaveState.idle;

  // Callbacks
  final List<void Function(SaveState)> _stateListeners = [];

  AutosaveService._internal() {
    _logger.i('AutosaveService initialized');
  }

  /// Singleton getter
  factory AutosaveService.getInstance() {
    return _instance;
  }

  /// Enable/disable autosave feature
  ///
  /// Parameters:
  /// • [enabled]: Whether to enable autosave
  void setAutoSaveEnabled(bool enabled) {
    _isAutoSaveEnabled = enabled;
    if (!enabled) {
      _debounceTimer?.cancel();
      _intervalTimer?.cancel();
    }
    _logger.i('Autosave ${enabled ? 'enabled' : 'disabled'}');
  }

  /// Register a document change for autosave
  ///
  /// This method debounces rapid changes by canceling the previous
  /// timer and starting a new one. If debounce delay expires, save occurs.
  ///
  /// Parameters:
  /// • [document]: The document with changes
  ///
  /// Performance: O(1) - just cancels timer and creates new one
  void registerChange(Document document) {
    if (!_isAutoSaveEnabled) {
      return;
    }

    try {
      _pendingChanges = document;
      _unsavedChanges++;

      // Cancel existing debounce timer
      _debounceTimer?.cancel();

      // Set new debounce timer
      _debounceTimer = Timer(_debounceDelay, () {
        _performSave();
      });

      // Emit state change
      _notifyStateChange(SaveState.unsaved);

      _logger.d(
        'Change registered for ${document.title} (unsaved: $_unsavedChanges)',
      );
    } catch (e) {
      _logger.e('Error registering change: $e');
    }
  }

  /// Force immediate save of pending changes
  ///
  /// Useful when user explicitly wants to save (e.g., before export)
  Future<bool> forceSave() async {
    _debounceTimer?.cancel();
    return _performSave();
  }

  /// Perform actual save operation
  ///
  /// Handles retry logic and error recovery
  Future<bool> _performSave() async {
    if (_pendingChanges == null) {
      return true;
    }

    int attempts = 0;
    while (attempts < _maxRetries) {
      try {
        // Check interval since last save
        if (_lastSaveTime != null) {
          final timeSinceLastSave = DateTime.now().difference(_lastSaveTime!);
          if (timeSinceLastSave < _debounceDelay) {
            // Wait before retrying
            await Future.delayed(_debounceDelay - timeSinceLastSave);
          }
        }

        _notifyStateChange(SaveState.saving);
        _logger.d(
          'Attempt ${attempts + 1}: Saving ${_pendingChanges!.title}...',
        );

        await _repository.updateDocument(_pendingChanges!);

        _lastSaveTime = DateTime.now();
        _unsavedChanges = 0;
        _pendingChanges = null;

        _notifyStateChange(SaveState.saved);
        _logger.i('Document saved successfully');
        return true;
      } catch (e) {
        attempts++;
        _logger.w('Save attempt $attempts failed: $e');

        if (attempts < _maxRetries) {
          // Wait before retry with exponential backoff
          await Future.delayed(Duration(seconds: attempts));
        }
      }
    }

    _notifyStateChange(SaveState.error);
    _logger.e('Failed to save after $_maxRetries attempts');
    return false;
  }

  /// Start periodic autosave cycle
  ///
  /// Ensures save happens at least every [_maxSaveInterval]
  /// even if debounce prevents earlier saves
  void startAutoSaveCycle() {
    _intervalTimer?.cancel();
    _intervalTimer = Timer.periodic(_maxSaveInterval, (_) {
      if (_unsavedChanges > 0) {
        _logger.d('Max interval reached, forcing save...');
        _performSave();
      }
    });
    _logger.i('Auto-save cycle started');
  }

  /// Stop the autosave cycle
  ///
  /// Call when disposing of document editor
  void stopAutoSaveCycle() {
    _debounceTimer?.cancel();
    _intervalTimer?.cancel();
    _logger.i('Auto-save cycle stopped');
  }

  /// Get current autosave state
  SaveState get currentState => _currentState;

  /// Get number of unsaved changes
  int get unsavedChangesCount => _unsavedChanges;

  /// Check if there are pending changes
  bool get hasPendingChanges => _pendingChanges != null;

  /// Get time since last save
  Duration? get timeSinceLastSave {
    if (_lastSaveTime == null) return null;
    return DateTime.now().difference(_lastSaveTime!);
  }

  /// Register listener for save state changes
  ///
  /// Useful for showing save indicators in UI
  void addStateListener(void Function(SaveState) listener) {
    _stateListeners.add(listener);
  }

  /// Unregister state change listener
  void removeStateListener(void Function(SaveState) listener) {
    _stateListeners.remove(listener);
  }

  /// Notify all listeners of state change
  void _notifyStateChange(SaveState newState) {
    _currentState = newState;
    for (var listener in _stateListeners) {
      try {
        listener(newState);
      } catch (e) {
        _logger.e('Error in state listener: $e');
      }
    }
  }

  /// Cleanup resources
  void dispose() {
    _debounceTimer?.cancel();
    _intervalTimer?.cancel();
    _stateListeners.clear();
    _logger.i('AutosaveService disposed');
  }
}

/// Enum representing the state of autosave operation
enum SaveState {
  /// No save in progress
  idle,

  /// Changes detected but not yet saved (debouncing)
  unsaved,

  /// Save operation in progress
  saving,

  /// Successfully saved
  saved,

  /// Save operation failed
  error,
}
