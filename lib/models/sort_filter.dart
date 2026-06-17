/// Sorting criteria for documents
enum SortCriteria {
  dateCreated,
  dateModified,
  title,
  fileSize,
}

/// Document statistics
class DocumentStatistics {
  final int totalDocuments;
  final int formattedDocuments;
  final int plainTextDocuments;
  final int totalSize; // in bytes

  DocumentStatistics({
    required this.totalDocuments,
    required this.formattedDocuments,
    required this.plainTextDocuments,
    required this.totalSize,
  });

  /// Get total size in MB
  double get totalSizeInMB => totalSize / (1024 * 1024);

  @override
  String toString() =>
      'DocumentStatistics(total: $totalDocuments, formatted: $formattedDocuments, plainText: $plainTextDocuments, size: ${totalSizeInMB.toStringAsFixed(1)}MB)';
}
