import 'package:uuid/uuid.dart';

/// Document model representing a scanned document
/// This is a basic model for Phase Zero
/// Will be expanded with more fields and database integration in Phase One
/// Phase Two: Added support for rich text formatting (flutter_quill)
class Document {
  final String id;
  final String title;
  final String? imagePath;
  final String? extractedText;
  final String? editedText;
  final DateTime createdAt;
  final DateTime lastEditedAt;
  final String? pdfPath;
  final String? docxPath;
  final bool isFavorite;

  // Phase Two - Rich Text Support
  final dynamic formattedDelta; // QuillDocument delta for flutter_quill
  final String? formattedHtml; // HTML representation of formatted content
  final bool isFormattedContent; // Whether document uses rich text

  Document({
    String? id,
    required this.title,
    this.imagePath,
    this.extractedText,
    this.editedText,
    DateTime? createdAt,
    DateTime? lastEditedAt,
    this.pdfPath,
    this.docxPath,
    this.isFavorite = false,

    // Phase Two parameters
    this.formattedDelta,
    this.formattedHtml,
    this.isFormattedContent = false,
  })  : id = id ?? const Uuid().v4(),
        createdAt = createdAt ?? DateTime.now(),
        lastEditedAt = lastEditedAt ?? DateTime.now();

  /// Create a copy of this document with modified fields
  Document copyWith({
    String? id,
    String? title,
    String? imagePath,
    String? extractedText,
    String? editedText,
    DateTime? createdAt,
    DateTime? lastEditedAt,
    String? pdfPath,
    String? docxPath,
    bool? isFavorite,

    // Phase Two parameters
    dynamic formattedDelta,
    String? formattedHtml,
    bool? isFormattedContent,
  }) {
    return Document(
      id: id ?? this.id,
      title: title ?? this.title,
      imagePath: imagePath ?? this.imagePath,
      extractedText: extractedText ?? this.extractedText,
      editedText: editedText ?? this.editedText,
      createdAt: createdAt ?? this.createdAt,
      lastEditedAt: lastEditedAt ?? this.lastEditedAt,
      pdfPath: pdfPath ?? this.pdfPath,
      docxPath: docxPath ?? this.docxPath,
      isFavorite: isFavorite ?? this.isFavorite,

      // Phase Two fields
      formattedDelta: formattedDelta ?? this.formattedDelta,
      formattedHtml: formattedHtml ?? this.formattedHtml,
      isFormattedContent: isFormattedContent ?? this.isFormattedContent,
    );
  }

  /// Convert to JSON (for future serialization)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'imagePath': imagePath,
      'extractedText': extractedText,
      'editedText': editedText,
      'createdAt': createdAt.toIso8601String(),
      'lastEditedAt': lastEditedAt.toIso8601String(),
      'pdfPath': pdfPath,
      'docxPath': docxPath,
      'isFavorite': isFavorite,

      // Phase Two fields
      'formattedDelta': formattedDelta,
      'formattedHtml': formattedHtml,
      'isFormattedContent': isFormattedContent,
    };
  }

  /// Create from JSON (for future deserialization)
  factory Document.fromJson(Map<String, dynamic> json) {
    return Document(
      id: json['id'],
      title: json['title'],
      imagePath: json['imagePath'],
      extractedText: json['extractedText'],
      editedText: json['editedText'],
      createdAt: DateTime.parse(json['createdAt']),
      lastEditedAt: DateTime.parse(json['lastEditedAt']),
      pdfPath: json['pdfPath'],
      docxPath: json['docxPath'],
      isFavorite: json['isFavorite'] ?? false,

      // Phase Two fields
      formattedDelta: json['formattedDelta'],
      formattedHtml: json['formattedHtml'],
      isFormattedContent: json['isFormattedContent'] ?? false,
    );
  }

  @override
  String toString() {
    return 'Document(id: $id, title: $title, createdAt: $createdAt, lastEditedAt: $lastEditedAt)';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Document && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
