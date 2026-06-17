import 'package:flutter_quill/flutter_quill.dart' as quill;
import '../models/text_formatting.dart';
import '../core/utils/logger.dart';

/// Service for managing rich text documents and formatting
/// Phase Two - Week 1 Implementation
/// Handles conversion between plain text, formatted text, and storage formats
class RichTextService {
  static final RichTextService _instance = RichTextService._internal();

  factory RichTextService() {
    return _instance;
  }

  RichTextService._internal();

  /// Create a simple rich text document from plain text
  /// Returns a Quill document
  quill.Document createFromPlainText(
    String plainText, {
    TextFormatting? defaultFormatting,
  }) {
    try {
      logger.i('Creating rich text document from plain text');

      // Create a Quill document from plain text
      final doc = quill.Document();
      doc.insert(0, plainText);

      logger.i('Rich text document created successfully');
      return doc;
    } catch (e) {
      logger.e('Error creating rich text document: $e');
      rethrow;
    }
  }

  /// Create from Delta JSON
  quill.Document createFromDelta(Map<String, dynamic> deltaJson) {
    try {
      logger.i('Creating rich text document from delta');

      // Try to convert map to list format expected by flutter_quill
      final deltaList = (deltaJson['ops'] as List<dynamic>?) ?? [];
      final doc = quill.Document.fromJson(deltaList);

      logger.i('Rich text document created from delta');
      return doc;
    } catch (e) {
      logger.e('Error creating from delta: $e');
      // Return empty document on error
      return quill.Document();
    }
  }

  /// Convert Quill document to plain text
  String getPlainText(quill.Document document) {
    try {
      return document.toPlainText();
    } catch (e) {
      logger.e('Error converting to plain text: $e');
      return '';
    }
  }

  /// Convert Quill document to Delta JSON
  List<dynamic> toDelta(quill.Document document) {
    try {
      return document.toDelta().toJson();
    } catch (e) {
      logger.e('Error converting to delta: $e');
      return [];
    }
  }

  /// Apply text formatting from RichTextDocument or Document
  void applyFormatting(
    dynamic documentOrRichText,
    int startIndex,
    int length,
    TextFormatting formatting,
  ) {
    try {
      // Extract document if it's a RichTextDocument, otherwise use as-is
      final doc = documentOrRichText is quill.Document
          ? documentOrRichText
          : (documentOrRichText.document ?? quill.Document());

      if (formatting.isBold) {
        doc.formatText(startIndex, length, quill.Attribute.bold);
      }
      if (formatting.isItalic) {
        doc.formatText(startIndex, length, quill.Attribute.italic);
      }
      if (formatting.isUnderline) {
        doc.formatText(startIndex, length, quill.Attribute.underline);
      }
      logger.i('Formatting applied successfully');
    } catch (e) {
      logger.e('Error applying formatting: $e');
    }
  }

  /// Convert Quill document to HTML
  String toHtml(quill.Document document) {
    try {
      logger.i('Converting document to HTML');
      // Baseline HTML conversion for export and autosave use-cases.
      return '<html><body>${document.toPlainText()}</body></html>';
    } catch (e) {
      logger.e('Error converting to HTML: $e');
      return '';
    }
  }

  /// Toggle bold formatting for selection
  void toggleBold(dynamic documentOrRichText, int index, int length) {
    try {
      final doc = documentOrRichText is quill.Document
          ? documentOrRichText
          : (documentOrRichText.document ?? quill.Document());

      doc.formatText(index, length, quill.Attribute.bold);
      logger.i('Bold toggled');
    } catch (e) {
      logger.e('Error toggling bold: $e');
    }
  }

  /// Toggle italic formatting for selection
  void toggleItalic(dynamic documentOrRichText, int index, int length) {
    try {
      final doc = documentOrRichText is quill.Document
          ? documentOrRichText
          : (documentOrRichText.document ?? quill.Document());

      doc.formatText(index, length, quill.Attribute.italic);
      logger.i('Italic toggled');
    } catch (e) {
      logger.e('Error toggling italic: $e');
    }
  }

  /// Toggle underline formatting for selection
  void toggleUnderline(dynamic documentOrRichText, int index, int length) {
    try {
      final doc = documentOrRichText is quill.Document
          ? documentOrRichText
          : (documentOrRichText.document ?? quill.Document());

      doc.formatText(index, length, quill.Attribute.underline);
      logger.i('Underline toggled');
    } catch (e) {
      logger.e('Error toggling underline: $e');
    }
  }

  /// Set text color for selection
  void setTextColor(
      dynamic documentOrRichText, int index, int length, String color) {
    try {
      final doc = documentOrRichText is quill.Document
          ? documentOrRichText
          : (documentOrRichText.document ?? quill.Document());

      doc.formatText(index, length, quill.ColorAttribute(color));
      logger.i('Text color set to: $color');
    } catch (e) {
      logger.e('Error setting text color: $e');
    }
  }

  /// Set font size for selection
  void setFontSize(
      dynamic documentOrRichText, int index, int length, int fontSize) {
    try {
      final doc = documentOrRichText is quill.Document
          ? documentOrRichText
          : (documentOrRichText.document ?? quill.Document());

      doc.formatText(index, length, quill.SizeAttribute(fontSize.toString()));
      logger.i('Font size set to: $fontSize');
    } catch (e) {
      logger.e('Error setting font size: $e');
    }
  }

  /// Set text alignment
  void setAlignment(
      dynamic documentOrRichText, int index, int length, dynamic alignment) {
    try {
      final doc = documentOrRichText is quill.Document
          ? documentOrRichText
          : (documentOrRichText.document ?? quill.Document());

      // Handle both String and TextAlignment enum
      final alignStr = alignment is String
          ? alignment
          : alignment.toString().split('.').last;

      final attr = quill.Attribute(
        'align',
        quill.AttributeScope.block,
        alignStr.toLowerCase(),
      );
      doc.formatText(index, length, attr);
      logger.i('Alignment set to: $alignStr');
    } catch (e) {
      logger.e('Error setting alignment: $e');
    }
  }

  /// Get text statistics
  Map<String, int> getTextStatistics(dynamic documentOrRichText) {
    try {
      // Extract document if it's a RichTextDocument
      final doc = documentOrRichText is quill.Document
          ? documentOrRichText
          : documentOrRichText.document as quill.Document;

      final plainText = doc.toPlainText();
      final words =
          plainText.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;

      return {
        'characters': plainText.length,
        'words': words,
        'lines': '\n'.allMatches(plainText).length + 1,
      };
    } catch (e) {
      logger.e('Error getting text statistics: $e');
      return {'characters': 0, 'words': 0, 'lines': 0};
    }
  }
}
