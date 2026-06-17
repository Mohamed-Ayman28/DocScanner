import 'package:flutter/foundation.dart';
import '../models/document.dart';
import '../models/sort_filter.dart';
import '../repositories/document_repository.dart';
import '../services/document_search_service.dart';
import '../core/utils/logger.dart';

/// ViewModel for managing document operations
/// Handles CRUD operations and state management for documents
/// Week 5 enhancement: Uses DocumentRepository pattern for better data management
class DocumentViewModel extends ChangeNotifier {
  final DocumentRepository _repository = DocumentRepository();

  List<Document> _documents = [];
  List<Document> _filteredDocuments = [];
  Document? _currentDocument;
  bool _isLoading = false;
  String? _errorMessage;
  String _searchQuery = '';

  // Getters
  List<Document> get documents => _documents;
  List<Document> get filteredDocuments => _filteredDocuments;
  Document? get currentDocument => _currentDocument;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  int get documentCount => _documents.length;

  /// Initialize and load all documents from database
  Future<void> loadDocuments() async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      _documents = await _repository.getAllDocuments();
      _applySearchFilter();

      logger.i('Loaded ${_documents.length} documents');
    } catch (e) {
      _errorMessage = 'Failed to load documents: $e';
      logger.e(_errorMessage);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Search documents by title or content
  void searchDocuments(String query) {
    _searchQuery = query;
    _applySearchFilter();
    notifyListeners();
  }

  /// Apply search filter to documents
  void _applySearchFilter() {
    if (_searchQuery.isEmpty) {
      _filteredDocuments = List.from(_documents);
    } else {
      _filteredDocuments = _documents
          .where(
            (doc) =>
                doc.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                (doc.editedText ?? '').toLowerCase().contains(
                      _searchQuery.toLowerCase(),
                    ),
          )
          .toList();
    }
  }

  /// Get document by ID
  Future<Document?> getDocumentById(String id) async {
    try {
      return await _repository.getDocumentById(id);
    } catch (e) {
      _errorMessage = 'Failed to get document: $e';
      logger.e(_errorMessage);
      notifyListeners();
      return null;
    }
  }

  /// Save or update document
  Future<bool> saveDocument(Document document) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      // Update lastEditedAt timestamp
      final updatedDoc = document.copyWith(lastEditedAt: DateTime.now());

      await _repository.updateDocument(updatedDoc);
      _currentDocument = updatedDoc;

      // Reload documents
      await loadDocuments();

      logger.i('Document saved: ${updatedDoc.id}');
      return true;
    } catch (e) {
      _errorMessage = 'Failed to save document: $e';
      logger.e(_errorMessage);
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
    }
  }

  /// Update document
  Future<bool> updateDocument(Document document) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      final updatedDoc = document.copyWith(lastEditedAt: DateTime.now());

      await _repository.updateDocument(updatedDoc);
      _currentDocument = updatedDoc;

      // Reload documents
      await loadDocuments();

      logger.i('Document updated: ${updatedDoc.id}');
      return true;
    } catch (e) {
      _errorMessage = 'Failed to update document: $e';
      logger.e(_errorMessage);
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
    }
  }

  /// Delete document
  Future<bool> deleteDocument(String id) async {
    try {
      _isLoading = true;
      _errorMessage = null;
      notifyListeners();

      await _repository.deleteDocument(id);

      // Reload documents
      await loadDocuments();

      logger.i('Document deleted: $id');
      return true;
    } catch (e) {
      _errorMessage = 'Failed to delete document: $e';
      logger.e(_errorMessage);
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
    }
  }

  /// Toggle favorite status
  Future<bool> toggleFavorite(String documentId) async {
    try {
      final doc = await _repository.getDocumentById(documentId);
      if (doc == null) return false;

      final updated = doc.copyWith(isFavorite: !doc.isFavorite);
      await _repository.updateDocument(updated);

      // Reload documents
      await loadDocuments();

      logger.i('Toggle favorite for: $documentId');
      return true;
    } catch (e) {
      _errorMessage = 'Failed to toggle favorite: $e';
      logger.e(_errorMessage);
      notifyListeners();
      return false;
    }
  }

  /// Get favorite documents
  Future<List<Document>> getFavoriteDocuments() async {
    try {
      final allDocs = await _repository.getAllDocuments(favoritesOnly: true);
      return allDocs;
    } catch (e) {
      _errorMessage = 'Failed to get favorites: $e';
      logger.e(_errorMessage);
      notifyListeners();
      return [];
    }
  }

  /// Clear current document
  void clearCurrentDocument() {
    _currentDocument = null;
    notifyListeners();
  }

  /// Set current document
  void setCurrentDocument(Document document) {
    _currentDocument = document;
    notifyListeners();
  }

  /// Clear error message
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  /// PHASE FOUR - WEEK 2: SORTING & FILTERING ENHANCEMENTS
  /// =====================================================

  /// Sort filtered documents by criteria
  ///
  /// Parameters:
  /// • [criteria]: Sort criteria to apply
  /// • [ascending]: Sort direction (default: descending for dates, A-Z for titles)
  void sortDocuments(SortCriteria criteria, {bool ascending = false}) {
    try {
      final searchService = DocumentSearchService.getInstance();
      _filteredDocuments = searchService.sortDocuments(
        _filteredDocuments,
        criteria,
        ascending: ascending,
      );
      logger.i('Documents sorted by: ${criteria.name}');
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to sort documents: $e';
      logger.e(_errorMessage);
      notifyListeners();
    }
  }

  /// Filter documents by formatting type
  ///
  /// Parameters:
  /// • [showFormatted]: Include formatted documents
  /// • [showPlainText]: Include plain text documents
  void filterByFormat({bool showFormatted = true, bool showPlainText = true}) {
    try {
      final searchService = DocumentSearchService.getInstance();

      // Start with search results
      List<Document> baseList = _searchQuery.isEmpty
          ? List.from(_documents)
          : _documents
              .where(
                (doc) => doc.title.toLowerCase().contains(
                      _searchQuery.toLowerCase(),
                    ),
              )
              .toList();

      // Apply format filter
      if (!showFormatted || !showPlainText) {
        _filteredDocuments = searchService.filterByFormatting(
          baseList,
          showFormatted: showFormatted,
          showPlainText: showPlainText,
        );
      } else {
        _filteredDocuments = baseList;
      }

      logger.i(
        'Applied format filter: formatted=$showFormatted, plain=$showPlainText',
      );
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to filter documents: $e';
      logger.e(_errorMessage);
      notifyListeners();
    }
  }

  /// Get document collection statistics
  ///
  /// Returns: DocumentStatistics with count, types, and size info
  Future<DocumentStatistics?> getDocumentStats() async {
    try {
      final searchService = DocumentSearchService.getInstance();
      final stats = searchService.getStatistics(_documents);
      logger.i('Document stats retrieved');
      return stats;
    } catch (e) {
      _errorMessage = 'Failed to get statistics: $e';
      logger.e(_errorMessage);
      notifyListeners();
      return null;
    }
  }

  /// Apply combined search, sort, and filter
  ///
  /// Useful for updating all at once
  void applyFilterSortSearch({
    required String searchQuery,
    required SortCriteria sortCriteria,
    bool ascending = false,
    bool showFormatted = true,
    bool showPlainText = true,
  }) {
    try {
      _searchQuery = searchQuery;
      final searchService = DocumentSearchService.getInstance();

      // Apply search first
      List<Document> results = _searchQuery.isEmpty
          ? List.from(_documents)
          : searchService.searchDocuments(
              _documents,
              _searchQuery,
              searchContent: true,
            );

      // Apply format filter
      if (!showFormatted || !showPlainText) {
        results = searchService.filterByFormatting(
          results,
          showFormatted: showFormatted,
          showPlainText: showPlainText,
        );
      }

      // Apply sort
      results = searchService.sortDocuments(
        results,
        sortCriteria,
        ascending: ascending,
      );

      _filteredDocuments = results;
      logger.i('Applied combined filter/sort/search');
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to apply filters: $e';
      logger.e(_errorMessage);
      notifyListeners();
    }
  }
}
