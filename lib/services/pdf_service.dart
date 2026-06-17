import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:logger/logger.dart';
import 'file_service.dart';

/// Service for PDF generation and export
/// Converts text content to formatted PDF files
class PDFService {
  static final PDFService _instance = PDFService._internal();
  final Logger _logger = Logger();
  final FileService _fileService = FileService();

  factory PDFService() {
    return _instance;
  }

  PDFService._internal();

  /// Generate PDF from text
  /// Returns PDF document bytes
  Future<Uint8List> generatePDFFromText(
    String title,
    String content, {
    String? author,
  }) async {
    try {
      _logger.i('Generating PDF: $title');

      final pdf = pw.Document();

      // Add page with content
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(50),
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Title
                pw.Text(
                  title,
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 20),

                // Author (if provided)
                if (author != null) ...[
                  pw.Text(
                    'Author: $author',
                    style: const pw.TextStyle(fontSize: 12),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Divider(),
                  pw.SizedBox(height: 10),
                ],

                // Content
                pw.Text(
                  content,
                  style: const pw.TextStyle(fontSize: 12, height: 1.5),
                  textAlign: pw.TextAlign.left,
                ),

                pw.Spacer(),

                // Footer with date
                pw.Divider(),
                pw.Text(
                  'Generated: ${DateTime.now().toString()}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ],
            );
          },
        ),
      );

      // Save and return bytes
      final bytes = await pdf.save();
      _logger.i('PDF generated successfully (${bytes.length} bytes)');
      return bytes;
    } catch (e) {
      _logger.e('Error generating PDF: $e');
      rethrow;
    }
  }

  /// Generate PDF with formatted text (bold, size, etc.)
  /// For Phase Two/Three - rich formatting support
  Future<Uint8List> generateFormattedPDF(
    String title,
    Map<String, dynamic> formattedContent, {
    String? author,
  }) async {
    try {
      _logger.i('Generating formatted PDF: $title');

      final pdf = pw.Document();

      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(50),
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Title
                pw.Text(
                  title,
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 20),

                if (author != null) ...[
                  pw.Text(
                    'Author: $author',
                    style: const pw.TextStyle(fontSize: 12),
                  ),
                  pw.SizedBox(height: 10),
                  pw.Divider(),
                  pw.SizedBox(height: 10),
                ],

                // Content will be populated with formatting
                pw.Text(
                  formattedContent['text'] ?? '',
                  style: const pw.TextStyle(fontSize: 12, height: 1.5),
                ),

                pw.Spacer(),

                pw.Divider(),
                pw.Text(
                  'Generated: ${DateTime.now().toString()}',
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ],
            );
          },
        ),
      );

      final bytes = await pdf.save();
      _logger.i('Formatted PDF generated (${bytes.length} bytes)');
      return bytes;
    } catch (e) {
      _logger.e('Error generating formatted PDF: $e');
      rethrow;
    }
  }

  /// Export PDF to file
  Future<String> exportPDFToFile(
    String title,
    String content, {
    String? author,
  }) async {
    try {
      // Generate PDF
      final bytes = await generatePDFFromText(title, content, author: author);

      // Generate filename
      final fileName = _fileService.generateFileNameFromDate('document');

      // Save to file
      final file = await _fileService.savePdfFile(bytes, fileName);

      _logger.i('PDF exported to: ${file.path}');
      return file.path;
    } catch (e) {
      _logger.e('Error exporting PDF: $e');
      rethrow;
    }
  }

  /// Get PDF file size in MB
  Future<double> getPDFSize(String filePath) async {
    try {
      return await _fileService.getFileSizeMB(filePath);
    } catch (e) {
      _logger.e('Error getting PDF size: $e');
      return 0;
    }
  }

  /// Merge multiple PDFs (Phase Two+)
  /// For multi-page document support
  Future<Uint8List> mergePDFs(List<Uint8List> pdfBytes) async {
    try {
      if (pdfBytes.isEmpty) {
        throw Exception('No PDFs to merge');
      }

      if (pdfBytes.length == 1) {
        return pdfBytes.first;
      }

      // For MVP, just return first PDF
      // Full merge implementation in Phase Two
      _logger.w('PDF merging not yet implemented');
      return pdfBytes.first;
    } catch (e) {
      _logger.e('Error merging PDFs: $e');
      rethrow;
    }
  }
}
