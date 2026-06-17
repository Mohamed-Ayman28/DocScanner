// Quill classes will be used from flutter_quill when available
// For now, we use dynamic types to maintain compatibility

/// Rich text formatting model
/// Stores formatting information for preserved document styles
/// Implemented in Phase Two - Week 1
class TextFormatting {
  /// Font size in points
  final int fontSize;

  /// Is text bold
  final bool isBold;

  /// Is text italic
  final bool isItalic;

  /// Is text underlined
  final bool isUnderline;

  /// Text color (hex string format: #RRGGBB)
  final String? textColor;

  /// Background color (hex string format: #RRGGBB)
  final String? backgroundColor;

  /// Text alignment
  final TextAlignment alignment;

  /// List type (bullet, ordered, none)
  final TextListType listType;

  /// Line height (1.0 to 2.0)
  final double lineHeight;

  /// Font family name
  final String? fontFamily;

  /// Letter spacing
  final double letterSpacing;

  const TextFormatting({
    this.fontSize = 12,
    this.isBold = false,
    this.isItalic = false,
    this.isUnderline = false,
    this.textColor,
    this.backgroundColor,
    this.alignment = TextAlignment.left,
    this.listType = TextListType.none,
    this.lineHeight = 1.5,
    this.fontFamily,
    this.letterSpacing = 0.0,
  });

  /// Default formatting (reset to normal)
  factory TextFormatting.defaultFormat() {
    return const TextFormatting();
  }

  /// Create from JSON
  factory TextFormatting.fromJson(Map<String, dynamic> json) {
    return TextFormatting(
      fontSize: json['fontSize'] ?? 12,
      isBold: json['isBold'] ?? false,
      isItalic: json['isItalic'] ?? false,
      isUnderline: json['isUnderline'] ?? false,
      textColor: json['textColor'],
      backgroundColor: json['backgroundColor'],
      alignment: TextAlignment.values[json['alignment'] ?? 0],
      listType: TextListType.values[json['listType'] ?? 0],
      lineHeight: json['lineHeight'] ?? 1.5,
      fontFamily: json['fontFamily'],
      letterSpacing: json['letterSpacing'] ?? 0.0,
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'fontSize': fontSize,
      'isBold': isBold,
      'isItalic': isItalic,
      'isUnderline': isUnderline,
      'textColor': textColor,
      'backgroundColor': backgroundColor,
      'alignment': alignment.index,
      'listType': listType.index,
      'lineHeight': lineHeight,
      'fontFamily': fontFamily,
      'letterSpacing': letterSpacing,
    };
  }

  /// Create a copy with modifications
  TextFormatting copyWith({
    int? fontSize,
    bool? isBold,
    bool? isItalic,
    bool? isUnderline,
    String? textColor,
    String? backgroundColor,
    TextAlignment? alignment,
    TextListType? listType,
    double? lineHeight,
    String? fontFamily,
    double? letterSpacing,
  }) {
    return TextFormatting(
      fontSize: fontSize ?? this.fontSize,
      isBold: isBold ?? this.isBold,
      isItalic: isItalic ?? this.isItalic,
      isUnderline: isUnderline ?? this.isUnderline,
      textColor: textColor ?? this.textColor,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      alignment: alignment ?? this.alignment,
      listType: listType ?? this.listType,
      lineHeight: lineHeight ?? this.lineHeight,
      fontFamily: fontFamily ?? this.fontFamily,
      letterSpacing: letterSpacing ?? this.letterSpacing,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is TextFormatting &&
        other.fontSize == fontSize &&
        other.isBold == isBold &&
        other.isItalic == isItalic &&
        other.isUnderline == isUnderline &&
        other.textColor == textColor &&
        other.backgroundColor == backgroundColor &&
        other.alignment == alignment &&
        other.listType == listType &&
        other.lineHeight == lineHeight &&
        other.fontFamily == fontFamily &&
        other.letterSpacing == letterSpacing;
  }

  @override
  int get hashCode {
    return Object.hashAll([
      fontSize,
      isBold,
      isItalic,
      isUnderline,
      textColor,
      backgroundColor,
      alignment,
      listType,
      lineHeight,
      fontFamily,
      letterSpacing,
    ]);
  }
}

/// Text alignment options
enum TextAlignment { left, center, right, justify }

/// List formatting types
enum TextListType { none, bullet, ordered }

/// Rich text document with formatting
class RichTextDocument {
  /// Quill delta document (stored as dynamic for compatibility)
  final dynamic document;

  /// Document-level formatting defaults
  final TextFormatting defaultFormatting;

  /// Creation timestamp
  final DateTime createdAt;

  /// Last modification timestamp
  DateTime modifiedAt;

  RichTextDocument({
    required this.document,
    this.defaultFormatting = const TextFormatting(),
    DateTime? createdAt,
    DateTime? modifiedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        modifiedAt = modifiedAt ?? DateTime.now();

  /// Get plain text from document
  String getPlainText() {
    if (document == null) return '';
    try {
      // If document has toPlainText method, use it
      return document.toPlainText() ?? '';
    } catch (e) {
      return '';
    }
  }

  /// Get Delta JSON for storage
  List<Map<String, dynamic>> getDelta() {
    if (document == null) return [];
    try {
      // If document has toDelta method, use it
      return (document.toDelta()?.toJson() ?? []).cast<Map<String, dynamic>>();
    } catch (e) {
      return [];
    }
  }

  /// Create from Delta JSON
  factory RichTextDocument.fromDelta(List<dynamic> deltaJson) {
    // Create minimal document structure
    return RichTextDocument(document: deltaJson);
  }

  /// Export as HTML (Phase Two+)
  String toHtml() {
    final text = getPlainText();
    final lines = text.split('\n');
    return lines.map((line) => '<p>${_escapeHtml(line)}</p>').join();
  }

  /// Export as Markdown
  String toMarkdown() {
    return getPlainText().trimRight();
  }

  /// Update modification timestamp
  void markModified() {
    modifiedAt = DateTime.now();
  }

  String _escapeHtml(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }
}
