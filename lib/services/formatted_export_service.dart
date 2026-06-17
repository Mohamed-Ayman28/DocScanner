import 'dart:convert';
import 'dart:io';

import '../models/document.dart';
import '../core/utils/logger.dart';
import 'file_service.dart';
import 'pdf_service.dart';

/// Service for exporting formatted documents to multiple formats
/// Supports: Formatted PDF, HTML, Markdown, JSON Delta.
class FormattedExportService {
  static final FormattedExportService _instance =
      FormattedExportService._internal();
  final FileService _fileService = FileService();
  final PDFService _pdfService = PDFService();

  static final HtmlEscape _htmlEscape = HtmlEscape(HtmlEscapeMode.element);

  factory FormattedExportService() {
    return _instance;
  }

  FormattedExportService._internal();

  /// Export document as formatted PDF with styles
  Future<File?> exportAsFormattedPDF(
    Document document, {
    bool includeMetadata = true,
    bool includeStyles = true,
  }) async {
    try {
      final content = _extractPlainText(document);
      final pdfBytes = await _pdfService.generatePDFFromText(
        document.title,
        content,
        author: includeMetadata ? 'DocScanner' : null,
      );

      final fileName = _fileService.generateFileNameFromDate(
        _sanitizeFileName(document.title),
      );
      return await _fileService.savePdfFile(pdfBytes, fileName);
    } catch (e) {
      logger.e('Error exporting formatted PDF: $e');
      return null;
    }
  }

  /// Export document as HTML
  Future<File?> exportAsHTML(
    Document document, {
    bool includeMetadata = true,
    bool includeStyles = true,
  }) async {
    try {
      final body = _buildHtmlBody(document, includeStyles: includeStyles);
      final title = _htmlEscape.convert(document.title);

      final metadataBlock =
          includeMetadata ? '<meta name="generator" content="DocScanner">' : '';

      final html = '''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  $metadataBlock
  <title>$title</title>
  <style>
    body { font-family: Arial, sans-serif; line-height: 1.6; margin: 24px; }
    h1, h2, h3 { margin-top: 20px; }
    p { margin: 10px 0; }
  </style>
</head>
<body>
  $body
</body>
</html>
''';

      final dir = await _fileService.createDocumentsSubdirectory('exports');
      final fileName =
          '${_fileService.generateFileNameFromDate(_sanitizeFileName(document.title))}.html';
      final file = File('${dir.path}/$fileName');
      await file.writeAsString(html, encoding: utf8);
      return file;
    } catch (e) {
      logger.e('Error exporting as HTML: $e');
      return null;
    }
  }

  /// Export document as Markdown
  Future<File?> exportAsMarkdown(
    Document document, {
    bool includeMetadata = true,
  }) async {
    try {
      final markdown =
          _buildMarkdown(document, includeMetadata: includeMetadata);

      final dir = await _fileService.createDocumentsSubdirectory('exports');
      final fileName =
          '${_fileService.generateFileNameFromDate(_sanitizeFileName(document.title))}.md';
      final file = File('${dir.path}/$fileName');
      await file.writeAsString(markdown, encoding: utf8);
      return file;
    } catch (e) {
      logger.e('Error exporting as Markdown: $e');
      return null;
    }
  }

  /// Export document as JSON Delta format
  Future<File?> exportAsJSONDelta(
    Document document, {
    bool includeMetadata = true,
  }) async {
    try {
      final payload = includeMetadata
          ? {
              'title': document.title,
              'createdAt': document.createdAt.toIso8601String(),
              'lastEditedAt': document.lastEditedAt.toIso8601String(),
              'isFormattedContent': document.isFormattedContent,
              'formattedDelta': document.formattedDelta,
              'plainText': _extractPlainText(document),
            }
          : (document.formattedDelta ?? {'text': _extractPlainText(document)});

      final encoded = const JsonEncoder.withIndent('  ').convert(payload);
      final dir = await _fileService.createDocumentsSubdirectory('exports');
      final fileName =
          '${_fileService.generateFileNameFromDate(_sanitizeFileName(document.title))}.json';
      final file = File('${dir.path}/$fileName');
      await file.writeAsString(encoded, encoding: utf8);
      return file;
    } catch (e) {
      logger.e('Error exporting as JSON Delta: $e');
      return null;
    }
  }

  /// Export document as JSON (old name)
  Future<File?> exportAsJSON(Document document) async {
    return exportAsJSONDelta(document);
  }

  /// Convert HTML to plain text
  String htmlToPlainText(String html) {
    try {
      // Basic HTML stripping
      return html.replaceAll(RegExp(r'<[^>]*>'), '').trim();
    } catch (e) {
      logger.e('Error converting HTML to plain text: $e');
      return '';
    }
  }

  String _extractPlainText(Document document) {
    final text = document.editedText ?? document.extractedText ?? '';
    return text.trimRight();
  }

  String _sanitizeFileName(String fileName) {
    final sanitized = fileName
        .trim()
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\s+'), '_');
    return sanitized.isEmpty ? 'document' : sanitized;
  }

  String _buildHtmlBody(Document document, {required bool includeStyles}) {
    final ops = _normalizeDeltaOps(document.formattedDelta);
    if (ops.isEmpty) {
      return _extractPlainText(document)
          .split('\n')
          .map((line) => '<p>${_htmlEscape.convert(line)}</p>')
          .join('\n');
    }

    final paragraphs = <String>[];
    final lineBuffer = StringBuffer();

    for (final op in ops) {
      final insert = op['insert'];
      final attributes = _normalizeAttributes(op['attributes']);
      if (insert is! String) {
        continue;
      }

      final parts = insert.split('\n');
      for (var i = 0; i < parts.length; i++) {
        final segment = parts[i];
        if (segment.isNotEmpty) {
          lineBuffer.write(
            _formatHtmlInline(segment, attributes,
                includeStyles: includeStyles),
          );
        }

        final isLineBreak = i < parts.length - 1;
        if (isLineBreak) {
          paragraphs.add(
            _wrapHtmlParagraph(
              lineBuffer.toString(),
              attributes,
              includeStyles: includeStyles,
            ),
          );
          lineBuffer.clear();
        }
      }
    }

    if (lineBuffer.isNotEmpty) {
      paragraphs.add(_wrapHtmlParagraph(lineBuffer.toString(), const {}));
    }

    return paragraphs.join('\n');
  }

  String _formatHtmlInline(
    String text,
    Map<String, dynamic> attributes, {
    required bool includeStyles,
  }) {
    var value = _htmlEscape.convert(text);

    if (attributes['bold'] == true) {
      value = '<strong>$value</strong>';
    }
    if (attributes['italic'] == true) {
      value = '<em>$value</em>';
    }
    if (attributes['underline'] == true) {
      value = '<u>$value</u>';
    }

    if (!includeStyles) {
      return value;
    }

    final styles = <String>[];
    final color = _normalizeColor(attributes['color']);
    if (color != null) {
      styles.add('color: #$color');
    }

    final size = _normalizeFontSize(attributes['size']);
    if (size != null) {
      styles.add('font-size: ${size}px');
    }

    if (styles.isEmpty) {
      return value;
    }

    return '<span style="${styles.join('; ')}">$value</span>';
  }

  String _wrapHtmlParagraph(
    String html,
    Map<String, dynamic> lineAttributes, {
    bool includeStyles = true,
  }) {
    final content = html.isEmpty ? '<br />' : html;
    final headerLevel = _headerLevel(lineAttributes['header']);

    final align =
        includeStyles ? _mapHtmlAlignment(lineAttributes['align']) : null;
    final styleAttr = align == null ? '' : ' style="text-align: $align;"';

    if (headerLevel != null && headerLevel > 0 && headerLevel <= 3) {
      return '<h$headerLevel$styleAttr>$content</h$headerLevel>';
    }

    return '<p$styleAttr>$content</p>';
  }

  String _buildMarkdown(Document document, {required bool includeMetadata}) {
    final buffer = StringBuffer();

    if (includeMetadata) {
      buffer.writeln('# ${document.title}');
      buffer.writeln();
      buffer.writeln('- Exported by: DocScanner');
      buffer
          .writeln('- Last edited: ${document.lastEditedAt.toIso8601String()}');
      buffer.writeln();
    }

    final ops = _normalizeDeltaOps(document.formattedDelta);
    if (ops.isEmpty) {
      buffer.writeln(_extractPlainText(document));
      return buffer.toString();
    }

    final lineBuffer = StringBuffer();
    Map<String, dynamic> currentLineAttributes = const {};

    void flushLine() {
      final line = lineBuffer.toString();
      final headerLevel = _headerLevel(currentLineAttributes['header']);
      if (headerLevel != null && headerLevel > 0) {
        buffer.writeln('${'#' * headerLevel} $line');
      } else {
        buffer.writeln(line);
      }
      lineBuffer.clear();
      currentLineAttributes = const {};
    }

    for (final op in ops) {
      final insert = op['insert'];
      final attributes = _normalizeAttributes(op['attributes']);
      if (insert is! String) {
        continue;
      }

      final parts = insert.split('\n');
      for (var i = 0; i < parts.length; i++) {
        final segment = parts[i];
        if (segment.isNotEmpty) {
          lineBuffer.write(_formatMarkdownInline(segment, attributes));
        }

        final isLineBreak = i < parts.length - 1;
        if (isLineBreak) {
          currentLineAttributes = attributes;
          flushLine();
        }
      }
    }

    if (lineBuffer.isNotEmpty) {
      flushLine();
    }

    return buffer.toString().trimRight();
  }

  String _formatMarkdownInline(String text, Map<String, dynamic> attributes) {
    var value = text;

    if (attributes['bold'] == true) {
      value = '**$value**';
    }
    if (attributes['italic'] == true) {
      value = '_${value}_';
    }
    if (attributes['underline'] == true) {
      // Markdown has no native underline syntax; keep visible marker.
      value = '<u>$value</u>';
    }

    return value;
  }

  List<Map<String, dynamic>> _normalizeDeltaOps(dynamic formattedDelta) {
    dynamic parsed = formattedDelta;
    if (parsed == null) {
      return const [];
    }

    if (parsed is String) {
      try {
        parsed = jsonDecode(parsed);
      } catch (_) {
        return const [];
      }
    }

    if (parsed is Map && parsed['ops'] is List) {
      parsed = parsed['ops'];
    }

    if (parsed is! List) {
      return const [];
    }

    final normalized = <Map<String, dynamic>>[];
    for (final op in parsed) {
      if (op is Map) {
        normalized.add(op.map((k, v) => MapEntry(k.toString(), v)));
      }
    }
    return normalized;
  }

  Map<String, dynamic> _normalizeAttributes(dynamic attributes) {
    if (attributes is! Map) {
      return const <String, dynamic>{};
    }
    return attributes.map((k, v) => MapEntry(k.toString(), v));
  }

  int? _headerLevel(dynamic rawHeader) {
    if (rawHeader is int) {
      return rawHeader;
    }
    if (rawHeader is String) {
      return int.tryParse(rawHeader);
    }
    return null;
  }

  String? _normalizeColor(dynamic rawColor) {
    if (rawColor == null) {
      return null;
    }

    var hex = rawColor.toString().replaceAll('#', '').trim();
    if (hex.length == 8) {
      hex = hex.substring(2);
    }

    if (hex.length != 6 || !RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex)) {
      return null;
    }

    return hex.toUpperCase();
  }

  int? _normalizeFontSize(dynamic rawSize) {
    if (rawSize == null) {
      return null;
    }

    if (rawSize is num) {
      return rawSize.round();
    }

    final value = rawSize.toString().toLowerCase().trim();
    switch (value) {
      case 'small':
        return 12;
      case 'large':
        return 18;
      case 'huge':
        return 22;
    }

    return double.tryParse(value)?.round();
  }

  String? _mapHtmlAlignment(dynamic rawAlign) {
    if (rawAlign == null) {
      return null;
    }

    final normalized = rawAlign.toString().toLowerCase();
    switch (normalized) {
      case 'left':
      case 'center':
      case 'right':
      case 'justify':
        return normalized;
      default:
        return null;
    }
  }
}
