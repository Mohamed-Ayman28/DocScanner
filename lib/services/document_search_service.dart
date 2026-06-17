import '../models/document.dart';
import '../models/sort_filter.dart';
import '../core/utils/logger.dart';

/// Service for searching and filtering documents
/// Phase Four - Week 1 Implementation
/// Provides fast search across document titles and content
class DocumentSearchService {
  static final DocumentSearchService _instance =
      DocumentSearchService._internal();

  factory DocumentSearchService() {
    return _instance;
  }

  factory DocumentSearchService.getInstance() {
    return _instance;
  }

  DocumentSearchService._internal();

  /// Search documents by title and content
  List<Document> searchDocuments(
    List<Document> documents,
    String query, {
    bool searchContent = false,
  }) {
    try {
      if (query.isEmpty) {
        return documents;
      }

      final lowerQuery = query.toLowerCase();

      return documents.where((doc) {
        // Search in title
        if (doc.title.toLowerCase().contains(lowerQuery)) {
          return true;
        }

        // Search in content if enabled
        if (searchContent) {
          if (doc.extractedText?.toLowerCase().contains(lowerQuery) ?? false) {
            return true;
          }
          if ((doc.editedText ?? '').toLowerCase().contains(lowerQuery)) {
            return true;
          }
        }

        return false;
      }).toList();
    } catch (e) {
      logger.e('Error searching documents: $e');
      return documents;
    }
  }

  /// Filter documents by formatting type
  List<Document> filterByFormatting(
    List<Document> documents, {
    bool showFormatted = true,
    bool showPlainText = true,
  }) {
    try {
      if (showFormatted && showPlainText) {
        return documents;
      }

      return documents.where((doc) {
        if (showFormatted && doc.isFormattedContent) return true;
        if (showPlainText && !doc.isFormattedContent) return true;
        return false;
      }).toList();
    } catch (e) {
      logger.e('Error filtering documents: $e');
      return documents;
    }
  }

  /// Sort documents by criteria
  List<Document> sortDocuments(
    List<Document> documents,
    SortCriteria criteria, {
    bool ascending = false,
  }) {
    try {
      final sorted = List<Document>.from(documents);

      switch (criteria) {
        case SortCriteria.dateModified:
          sorted.sort((a, b) {
            final comparison = b.lastEditedAt.compareTo(a.lastEditedAt);
            return ascending ? -comparison : comparison;
          });
          break;
        case SortCriteria.dateCreated:
          sorted.sort((a, b) {
            final comparison = b.createdAt.compareTo(a.createdAt);
            return ascending ? -comparison : comparison;
          });
          break;
        case SortCriteria.title:
          sorted.sort(
            (a, b) => ascending
                ? a.title.compareTo(b.title)
                : b.title.compareTo(a.title),
          );
          break;
        case SortCriteria.fileSize:
          sorted.sort((a, b) {
            final sizeA = _estimateDocumentSize(a);
            final sizeB = _estimateDocumentSize(b);
            final comparison = sizeB.compareTo(sizeA);
            return ascending ? -comparison : comparison;
          });
          break;
      }

      logger.i(
        'Sorted ${sorted.length} documents by ${criteria.toString()}',
      );
      return sorted;
    } catch (e) {
      logger.e('Error sorting documents: $e');
      return documents;
    }
  }

  /// Estimate document size in bytes
  int _estimateDocumentSize(Document doc) {
    try {
      int size = 0;

      // Estimate from title
      size += doc.title.length * 2;

      // Estimate from extracted text
      if (doc.extractedText != null) {
        size += doc.extractedText!.length * 2;
      }

      // Estimate from edited text
      size += (doc.editedText ?? '').length * 2;

      // Estimate from formatted content
      if (doc.formattedHtml != null) {
        size += doc.formattedHtml!.length * 2;
      }

      // Estimate from image (average 500KB per image)
      if (doc.imagePath != null && doc.imagePath!.isNotEmpty) {
        size += 500000;
      }

      return size;
    } catch (e) {
      logger.e('Error estimating document size: $e');
      return 0;
    }
  }

  /// Get quick statistics about documents
  DocumentStatistics getStatistics(List<Document> documents) {
    try {
      int formattedCount = 0;
      int plainTextCount = 0;
      int totalSize = 0;

      for (final doc in documents) {
        if (doc.isFormattedContent) {
          formattedCount++;
        } else {
          plainTextCount++;
        }
        totalSize += _estimateDocumentSize(doc);
      }

      return DocumentStatistics(
        totalDocuments: documents.length,
        formattedDocuments: formattedCount,
        plainTextDocuments: plainTextCount,
        totalSize: totalSize,
      );
    } catch (e) {
      logger.e('Error calculating statistics: $e');
      return DocumentStatistics(
        totalDocuments: documents.length,
        formattedDocuments: 0,
        plainTextDocuments: 0,
        totalSize: 0,
      );
    }
  }
}
