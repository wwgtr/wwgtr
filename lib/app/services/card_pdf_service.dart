import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/widgets.dart' show Color;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:my_quran/app/models/share_card.dart';

/// Builds a printable PDF version of an export card.
///
/// The layout mirrors the image cards closely enough for printing and archiving
/// while keeping the same theme colours and the bundled Amiri font (which also
/// provides Arabic shaping).
class CardPdfService {
  const CardPdfService();

  static const String _regularFont = 'assets/fonts/Amiri-Regular.ttf';
  static const String _boldFont = 'assets/fonts/Amiri-Bold.ttf';

  Future<Uint8List> build({
    required ShareCardSize size,
    required List<Color> colors,
    required Color textColor,
    required Color accentColor,
    required String title,
    required String body,
    String? subtitle,
    String? footer,
    bool ornament = false,
  }) async {
    final regular = pw.Font.ttf(await rootBundle.load(_regularFont));
    final bold = pw.Font.ttf(await rootBundle.load(_boldFont));

    final doc = pw.Document();
    final format = PdfPageFormat(size.width * 3, size.height * 3, marginAll: 0);

    doc.addPage(
      pw.Page(
        pageFormat: format,
        build: (context) => pw.Container(
          decoration: pw.BoxDecoration(
            gradient: pw.LinearGradient(
              begin: pw.Alignment.topRight,
              end: pw.Alignment.bottomLeft,
              colors: colors.isEmpty
                  ? [PdfColors.white]
                  : [for (final c in colors) PdfColor.fromInt(c.toARGB32())],
            ),
          ),
          padding: const pw.EdgeInsets.all(40),
          child: pw.Directionality(
            textDirection: pw.TextDirection.rtl,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                if (title.isNotEmpty)
                  pw.Text(
                    title,
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                      font: bold,
                      fontSize: 22,
                      color: PdfColor.fromInt(accentColor.toARGB32()),
                    ),
                  ),
                pw.Spacer(),
                pw.Center(
                  child: pw.Text(
                    body,
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                      font: regular,
                      fontSize: 30,
                      lineSpacing: 6,
                      color: PdfColor.fromInt(textColor.toARGB32()),
                    ),
                  ),
                ),
                if (subtitle != null && subtitle.isNotEmpty) ...[
                  pw.SizedBox(height: 14),
                  pw.Text(
                    subtitle,
                    textAlign: pw.TextAlign.center,
                    style: pw.TextStyle(
                      font: regular,
                      fontSize: 15,
                      color: PdfColor.fromInt(
                        textColor.withValues(alpha: 0.85).toARGB32(),
                      ),
                    ),
                  ),
                ],
                pw.Spacer(),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      ornament ? '﷽' : '',
                      style: pw.TextStyle(
                        font: regular,
                        fontSize: 14,
                        color: PdfColor.fromInt(accentColor.toARGB32()),
                      ),
                    ),
                    if (footer != null && footer.isNotEmpty)
                      pw.Text(
                        footer,
                        style: pw.TextStyle(
                          font: regular,
                          fontSize: 12,
                          color: PdfColor.fromInt(
                            textColor.withValues(alpha: 0.6).toARGB32(),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return doc.save();
  }

  /// Wraps a captured card image into a single-page PDF that matches the exact
  /// target dimensions of [size]. Used for the stats summary export.
  Future<Uint8List> buildImageCard(
    Uint8List imageBytes,
    ShareCardSize size,
  ) async {
    final doc = pw.Document();
    final image = pw.MemoryImage(imageBytes);
    final format = PdfPageFormat(size.width * 3, size.height * 3, marginAll: 0);
    doc.addPage(
      pw.Page(
        pageFormat: format,
        build: (context) => pw.Image(image, fit: pw.BoxFit.cover),
      ),
    );
    return doc.save();
  }
}
