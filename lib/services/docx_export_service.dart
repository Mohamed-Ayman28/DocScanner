import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../models/document.dart';
import '../core/utils/logger.dart';
import 'file_service.dart';

/// Service for exporting formatted documents to DOCX (Word) format
/// Generates a valid OOXML DOCX file with basic rich-text preservation.
class DocxExportService {
  static final DocxExportService _instance = DocxExportService._internal();
  final FileService _fileService = FileService();

  static final HtmlEscape _xmlEscape = HtmlEscape(HtmlEscapeMode.element);

  factory DocxExportService() {
    return _instance;
  }

  DocxExportService._internal();

  /// Export formatted document to DOCX format with full formatting preservation
  Future<File?> exportAsDOCX(
    Document document, {
    bool includeMetadata = true,
    bool preserveFormatting = true,
  }) async {
    try {
      final plainText =
          (document.editedText ?? document.extractedText ?? '').trimRight();

      final bytes = _buildDocxBytes(
        title: document.title,
        plainText: plainText,
        formattedDelta: document.formattedDelta,
        includeMetadata: includeMetadata,
        preserveFormatting: preserveFormatting,
      );

      final fileName =
          '${_sanitizeFileName(document.title)}_${DateTime.now().millisecondsSinceEpoch}';
      final file = await _fileService.saveDocxFile(bytes, fileName);

      logger.i('DOCX exported successfully: ${file.path}');
      return file;
    } catch (e) {
      logger.e('Error exporting DOCX: $e');
      return null;
    }
  }

  /// Export plain text document to DOCX.
  Future<File?> exportPlainTextAsDOCX(
    Document document, {
    bool includeMetadata = true,
  }) async {
    return exportAsDOCX(
      document,
      includeMetadata: includeMetadata,
      preserveFormatting: false,
    );
  }

  Uint8List _buildDocxBytes({
    required String title,
    required String plainText,
    required dynamic formattedDelta,
    required bool includeMetadata,
    required bool preserveFormatting,
  }) {
    final paragraphs = preserveFormatting
        ? _buildParagraphsFromDelta(formattedDelta, plainText)
        : _buildParagraphsFromPlainText(plainText);

    final documentXml = _buildDocumentXml(paragraphs);
    final contentTypesXml = _buildContentTypesXml();
    final relsXml = _buildRootRelationshipsXml();
    final docRelsXml = _buildDocumentRelationshipsXml();
    final stylesXml = _buildStylesXml();
    final coreXml = _buildCorePropertiesXml(title, includeMetadata);
    final appXml = _buildAppPropertiesXml();

    final archive = Archive()
      ..addFile(
        ArchiveFile('[Content_Types].xml', contentTypesXml.length,
            utf8.encode(contentTypesXml)),
      )
      ..addFile(
        ArchiveFile('_rels/.rels', relsXml.length, utf8.encode(relsXml)),
      )
      ..addFile(
        ArchiveFile(
            'word/document.xml', documentXml.length, utf8.encode(documentXml)),
      )
      ..addFile(
        ArchiveFile('word/_rels/document.xml.rels', docRelsXml.length,
            utf8.encode(docRelsXml)),
      )
      ..addFile(
        ArchiveFile(
            'word/styles.xml', stylesXml.length, utf8.encode(stylesXml)),
      )
      ..addFile(
        ArchiveFile('docProps/core.xml', coreXml.length, utf8.encode(coreXml)),
      )
      ..addFile(
        ArchiveFile('docProps/app.xml', appXml.length, utf8.encode(appXml)),
      );

    final zipBytes = ZipEncoder().encode(archive);
    if (zipBytes == null) {
      throw StateError('Failed to encode DOCX archive');
    }

    return Uint8List.fromList(zipBytes);
  }

  List<_DocxParagraph> _buildParagraphsFromDelta(
    dynamic formattedDelta,
    String fallbackText,
  ) {
    final ops = _normalizeDeltaOps(formattedDelta);
    if (ops.isEmpty) {
      return _buildParagraphsFromPlainText(fallbackText);
    }

    final paragraphs = <_DocxParagraph>[];
    final runs = <_DocxRun>[];

    for (final op in ops) {
      final insert = op['insert'];
      final attributes = _normalizeAttributes(op['attributes']);

      if (insert is! String) {
        continue;
      }

      final parts = insert.split('\n');
      for (var i = 0; i < parts.length; i++) {
        final part = parts[i];
        if (part.isNotEmpty) {
          runs.add(_DocxRun(text: part, attributes: attributes));
        }

        final isLineBreak = i < parts.length - 1;
        if (isLineBreak) {
          paragraphs.add(
            _DocxParagraph(
              runs: List<_DocxRun>.from(runs),
              lineAttributes: _extractLineAttributes(attributes),
            ),
          );
          runs.clear();
        }
      }
    }

    if (runs.isNotEmpty) {
      paragraphs.add(_DocxParagraph(runs: List<_DocxRun>.from(runs)));
    }

    if (paragraphs.isEmpty) {
      return _buildParagraphsFromPlainText(fallbackText);
    }

    return paragraphs;
  }

  List<_DocxParagraph> _buildParagraphsFromPlainText(String text) {
    final lines = text.split('\n');
    return lines
        .map(
          (line) => _DocxParagraph(
            runs: [
              _DocxRun(text: line, attributes: const <String, dynamic>{}),
            ],
          ),
        )
        .toList(growable: false);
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
        normalized.add(
          op.map((key, value) => MapEntry(key.toString(), value)),
        );
      }
    }

    return normalized;
  }

  Map<String, dynamic> _normalizeAttributes(dynamic attributes) {
    if (attributes is! Map) {
      return const <String, dynamic>{};
    }

    return attributes.map((key, value) => MapEntry(key.toString(), value));
  }

  Map<String, dynamic> _extractLineAttributes(Map<String, dynamic> attributes) {
    final line = <String, dynamic>{};

    if (attributes.containsKey('align')) {
      line['align'] = attributes['align'];
    }
    if (attributes.containsKey('header')) {
      line['header'] = attributes['header'];
    }

    return line;
  }

  String _buildDocumentXml(List<_DocxParagraph> paragraphs) {
    final body = StringBuffer();
    for (final paragraph in paragraphs) {
      body.write(_buildParagraphXml(paragraph));
    }

    body.write('''
      <w:sectPr>
        <w:pgSz w:w="11906" w:h="16838"/>
        <w:pgMar w:top="1440" w:right="1440" w:bottom="1440" w:left="1440" w:header="720" w:footer="720" w:gutter="0"/>
      </w:sectPr>
    ''');

    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:body>
    ${body.toString()}
  </w:body>
</w:document>
''';
  }

  String _buildParagraphXml(_DocxParagraph paragraph) {
    final paragraphProps = StringBuffer();

    final headerLevel = _headerLevel(paragraph.lineAttributes['header']);
    if (headerLevel != null && headerLevel > 0) {
      final style = switch (headerLevel) {
        1 => 'Heading1',
        2 => 'Heading2',
        _ => 'Heading3',
      };
      paragraphProps.write('<w:pStyle w:val="$style"/>');
    }

    final alignment = _mapAlignment(paragraph.lineAttributes['align']);
    if (alignment != null) {
      paragraphProps.write('<w:jc w:val="$alignment"/>');
    }

    if (paragraph.runs.any((run) => _containsArabic(run.text))) {
      paragraphProps.write('<w:bidi/>');
    }

    final runsXml = paragraph.runs.isEmpty
        ? '<w:r><w:t xml:space="preserve"></w:t></w:r>'
        : paragraph.runs.map(_buildRunXml).join();

    final pPr = paragraphProps.isEmpty
        ? ''
        : '<w:pPr>${paragraphProps.toString()}</w:pPr>';

    return '<w:p>$pPr$runsXml</w:p>';
  }

  String _buildRunXml(_DocxRun run) {
    final runProps = StringBuffer();
    final attrs = run.attributes;

    if (attrs['bold'] == true) {
      runProps.write('<w:b/>');
    }
    if (attrs['italic'] == true) {
      runProps.write('<w:i/>');
    }
    if (attrs['underline'] == true) {
      runProps.write('<w:u w:val="single"/>');
    }

    final color = _normalizeColor(attrs['color']);
    if (color != null) {
      runProps.write('<w:color w:val="$color"/>');
    }

    final size = _normalizeFontSize(attrs['size']);
    if (size != null) {
      runProps.write('<w:sz w:val="$size"/>');
    }

    if (_containsArabic(run.text)) {
      runProps.write('<w:rtl/>');
    }

    final rPr = runProps.isEmpty ? '' : '<w:rPr>${runProps.toString()}</w:rPr>';
    final escapedText = _xmlEscape.convert(run.text);

    return '<w:r>$rPr<w:t xml:space="preserve">$escapedText</w:t></w:r>';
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

  String? _mapAlignment(dynamic rawAlign) {
    if (rawAlign == null) {
      return null;
    }

    final normalized = rawAlign.toString().toLowerCase();
    switch (normalized) {
      case 'left':
      case 'center':
      case 'right':
        return normalized;
      case 'justify':
        return 'both';
      default:
        return null;
    }
  }

  bool _containsArabic(String text) {
    return RegExp(r'[\u0600-\u06FF]').hasMatch(text);
  }

  String? _normalizeColor(dynamic rawColor) {
    if (rawColor == null) {
      return null;
    }

    String hex;
    if (rawColor is int) {
      hex = rawColor.toRadixString(16).padLeft(8, '0');
    } else {
      hex = rawColor.toString().replaceAll('#', '').trim();
    }

    if (hex.length == 8) {
      // ARGB -> RGB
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
      return (rawSize * 2).round();
    }

    final value = rawSize.toString().toLowerCase().trim();
    switch (value) {
      case 'small':
        return 20;
      case 'large':
        return 30;
      case 'huge':
        return 36;
    }

    final parsed = double.tryParse(value);
    if (parsed == null) {
      return null;
    }

    return (parsed * 2).round();
  }

  String _buildContentTypesXml() {
    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
  <Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>
  <Override PartName="/docProps/core.xml" ContentType="application/vnd.openxmlformats-package.core-properties+xml"/>
  <Override PartName="/docProps/app.xml" ContentType="application/vnd.openxmlformats-officedocument.extended-properties+xml"/>
</Types>
''';
  }

  String _buildRootRelationshipsXml() {
    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties" Target="docProps/core.xml"/>
  <Relationship Id="rId3" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/extended-properties" Target="docProps/app.xml"/>
</Relationships>
''';
  }

  String _buildDocumentRelationshipsXml() {
    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"/>
''';
  }

  String _buildStylesXml() {
    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:style w:type="paragraph" w:default="1" w:styleId="Normal">
    <w:name w:val="Normal"/>
    <w:qFormat/>
  </w:style>
  <w:style w:type="paragraph" w:styleId="Heading1">
    <w:name w:val="heading 1"/>
    <w:basedOn w:val="Normal"/>
    <w:next w:val="Normal"/>
    <w:qFormat/>
    <w:rPr><w:b/><w:sz w:val="32"/></w:rPr>
  </w:style>
  <w:style w:type="paragraph" w:styleId="Heading2">
    <w:name w:val="heading 2"/>
    <w:basedOn w:val="Normal"/>
    <w:next w:val="Normal"/>
    <w:qFormat/>
    <w:rPr><w:b/><w:sz w:val="28"/></w:rPr>
  </w:style>
  <w:style w:type="paragraph" w:styleId="Heading3">
    <w:name w:val="heading 3"/>
    <w:basedOn w:val="Normal"/>
    <w:next w:val="Normal"/>
    <w:qFormat/>
    <w:rPr><w:b/><w:sz w:val="24"/></w:rPr>
  </w:style>
</w:styles>
''';
  }

  String _buildCorePropertiesXml(String title, bool includeMetadata) {
    final now = DateTime.now().toUtc().toIso8601String();
    final escapedTitle = _xmlEscape.convert(title);
    final description =
        includeMetadata ? _xmlEscape.convert('Exported by DocScanner') : '';

    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<cp:coreProperties xmlns:cp="http://schemas.openxmlformats.org/package/2006/metadata/core-properties" xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:dcterms="http://purl.org/dc/terms/" xmlns:dcmitype="http://purl.org/dc/dcmitype/" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance">
  <dc:title>$escapedTitle</dc:title>
  <dc:creator>DocScanner</dc:creator>
  <cp:lastModifiedBy>DocScanner</cp:lastModifiedBy>
  <cp:description>$description</cp:description>
  <dcterms:created xsi:type="dcterms:W3CDTF">$now</dcterms:created>
  <dcterms:modified xsi:type="dcterms:W3CDTF">$now</dcterms:modified>
</cp:coreProperties>
''';
  }

  String _buildAppPropertiesXml() {
    return '''<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Properties xmlns="http://schemas.openxmlformats.org/officeDocument/2006/extended-properties" xmlns:vt="http://schemas.openxmlformats.org/officeDocument/2006/docPropsVTypes">
  <Application>DocScanner</Application>
  <DocSecurity>0</DocSecurity>
  <ScaleCrop>false</ScaleCrop>
  <SharedDoc>false</SharedDoc>
  <HyperlinksChanged>false</HyperlinksChanged>
  <AppVersion>1.0</AppVersion>
</Properties>
''';
  }

  String _sanitizeFileName(String fileName) {
    final normalized = fileName
        .trim()
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\s+'), '_');

    if (normalized.isEmpty) {
      return 'document';
    }

    return normalized;
  }
}

class _DocxParagraph {
  final List<_DocxRun> runs;
  final Map<String, dynamic> lineAttributes;

  const _DocxParagraph({
    required this.runs,
    this.lineAttributes = const <String, dynamic>{},
  });
}

class _DocxRun {
  final String text;
  final Map<String, dynamic> attributes;

  const _DocxRun({
    required this.text,
    required this.attributes,
  });
}
