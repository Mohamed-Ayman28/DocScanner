import 'package:logger/logger.dart';
import '../models/document.dart';
import '../services/database_service.dart';

final _logger = Logger();

/// Repository pattern for document data management
/// Implemented in Week 5 - Provides abstraction over data sources
/// Centralizes document operations and persistence logic
class DocumentRepository {
  static final DocumentRepository _instance = DocumentRepository._internal();
  final DatabaseService _dbService = DatabaseService();

  factory DocumentRepository() {
    return _instance;
  }

  DocumentRepository._internal();

  /// Create a new document
  Future<Document> createDocument({
    required String title,
    required String extractedText,
    String? imagePath,
  }) async {
    try {
      final document = Document(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        extractedText: extractedText,
        imagePath: imagePath,
        createdAt: DateTime.now(),
        lastEditedAt: DateTime.now(),
      );

      await _dbService.createDocument(document);

      return document;
    } catch (e) {
      rethrow;
    }
  }

  /// Get document by ID
  Future<Document?> getDocumentById(String id) async {
    try {
      final document = await _dbService.getDocumentById(id);
      return document;
    } catch (e) {
      rethrow;
    }
  }

  /// Get all documents with optional filtering
  Future<List<Document>> getAllDocuments({
    String? searchQuery,
    bool favoritesOnly = false,
  }) async {
    try {
      List<Document> documents = await _dbService.getAllDocuments();

      // Filter by search query if provided
      if (searchQuery != null && searchQuery.isNotEmpty) {
        documents = documents
            .where(
              (doc) =>
                  doc.title.toLowerCase().contains(searchQuery.toLowerCase()) ||
                  (doc.extractedText?.toLowerCase().contains(
                            searchQuery.toLowerCase(),
                          ) ??
                      false),
            )
            .toList();
      }

      // Filter by favorites if specified
      if (favoritesOnly) {
        documents = documents.where((doc) => doc.isFavorite).toList();
      }

      return documents;
    } catch (e) {
      _logger.e('Error fetching documents: $e', error: e);
      rethrow;
    }
  }

  /// Update document
  Future<void> updateDocument(Document document) async {
    try {
      await _dbService.updateDocument(document);
    } catch (e) {
      rethrow;
    }
  }

  /// Delete document by ID
  Future<void> deleteDocument(String id) async {
    try {
      await _dbService.deleteDocument(id);
    } catch (e) {
      rethrow;
    }
  }

  /// Delete all documents
  Future<void> deleteAllDocuments() async {
    try {
      await _dbService.deleteAllDocuments();
    } catch (e) {
      rethrow;
    }
  }

  /// Toggle favorite status
  Future<void> toggleFavorite(String id, bool isFavorite) async {
    try {
      final document = await _dbService.getDocumentById(id);
      if (document != null) {
        final updatedDoc = document.copyWith(isFavorite: isFavorite);
        await _dbService.updateDocument(updatedDoc);
      }
    } catch (e) {
      rethrow;
    }
  }

  /// Get document count
  Future<int> getDocumentCount() async {
    try {
      final documents = await _dbService.getAllDocuments();
      return documents.length;
    } catch (e) {
      _logger.e('Error getting document count: $e', error: e);
      return 0;
    }
  }

  /// Get recent documents
  Future<List<Document>> getRecentDocuments({int limit = 5}) async {
    try {
      final documents = await _dbService.getAllDocuments();
      documents.sort((a, b) => b.lastEditedAt.compareTo(a.lastEditedAt));
      return documents.take(limit).toList();
    } catch (e) {
      _logger.e('Error fetching recent documents: $e', error: e);
      rethrow;
    }
  }

  /// Auto-save document changes
  /// Returns true if successfully saved, false otherwise
  Future<bool> autoSaveDocument(Document document) async {
    try {
      final updatedDoc = document.copyWith(lastEditedAt: DateTime.now());
      await _dbService.updateDocument(updatedDoc);
      return true;
    } catch (e) {
      _logger.e('Error auto-saving document: $e', error: e);
      return false;
    }
  }

  /// Search documents by title or content
  Future<List<Document>> searchDocuments(String query) async {
    try {
      final documents = await _dbService.getAllDocuments();
      final results = documents
          .where(
            (doc) =>
                doc.title.toLowerCase().contains(query.toLowerCase()) ||
                (doc.extractedText
                        ?.toLowerCase()
                        .contains(query.toLowerCase()) ??
                    false),
          )
          .toList();
      return results;
    } catch (e) {
      _logger.e('Error searching documents: $e', error: e);
      return [];
    }
  }

  /// Get documents sorted by creation date
  Future<List<Document>> getDocumentsSortedByDate({
    bool descending = true,
  }) async {
    try {
      final documents = await _dbService.getAllDocuments();
      documents.sort(
        (a, b) => descending
            ? b.createdAt.compareTo(a.createdAt)
            : a.createdAt.compareTo(b.createdAt),
      );
      return documents;
    } catch (e) {
      return [];
    }
  }

  /// Get formatted documents (Phase Two)
  Future<List<Document>> getFormattedDocuments() async {
    try {
      final documents = await _dbService.getFormattedDocuments();
      return documents;
    } catch (e) {
      return [];
    }
  }

  /// Get plain text documents (Phase Two)
  Future<List<Document>> getPlainTextDocuments() async {
    try {
      final documents = await _dbService.getPlainTextDocuments();
      return documents;
    } catch (e) {
      return [];
    }
  }

  /// Save formatted document with rich text content (Phase Two)
  Future<bool> saveFormattedDocument(
    Document document, {
    required dynamic formattedDelta,
    required String formattedHtml,
  }) async {
    try {
      final updatedDoc = document.copyWith(
        formattedDelta: formattedDelta,
        formattedHtml: formattedHtml,
        isFormattedContent: true,
        lastEditedAt: DateTime.now(),
      );

      await updateDocument(updatedDoc);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Convert plain text document to formatted document (Phase Two)
  Future<bool> convertToFormattedDocument(
    String documentId, {
    required dynamic formattedDelta,
    required String formattedHtml,
  }) async {
    try {
      final document = await _dbService.getDocumentById(documentId);
      if (document == null) {
        return false;
      }

      final updatedDoc = document.copyWith(
        formattedDelta: formattedDelta,
        formattedHtml: formattedHtml,
        isFormattedContent: true,
        lastEditedAt: DateTime.now(),
      );

      await updateDocument(updatedDoc);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Get formatted document count (Phase Two)
  Future<int> getFormattedDocumentCount() async {
    try {
      final documents = await getFormattedDocuments();
      return documents.length;
    } catch (e) {
      return 0;
    }
  }
}
