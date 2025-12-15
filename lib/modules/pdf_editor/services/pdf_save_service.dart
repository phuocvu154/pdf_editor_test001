import 'dart:typed_data';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

class PdfSaveService {
  /// Overlay a PNG image (annotations) on every page of inputPdfBytes and return new PDF bytes.
  Future<Uint8List> overlayPngOnPdf(
    Uint8List inputPdfBytes,
    Uint8List overlayPng,
  ) async {
    final doc = pw.Document();

    final pages = Printing.raster(inputPdfBytes, dpi: 144);

    await for (final page in pages) {
      // many printing/pdf versions provide toPng() on raster page
      Uint8List bgBytes;
      try {
        bgBytes = await (page as dynamic).toPng() as Uint8List;
      } catch (_) {
        // fallback: asImage().toPng()
        final pageImage = await (page as dynamic).asImage();
        bgBytes = await (pageImage as dynamic).toPng() as Uint8List;
      }

      final pwImageBg = pw.MemoryImage(bgBytes);
      final pwOverlay = pw.MemoryImage(overlayPng);

      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(
            page.width.toDouble(),
            page.height.toDouble(),
          ),
          build: (pw.Context ctx) {
            return pw.Stack(
              children: [
                pw.Positioned.fill(
                  child: pw.Image(pwImageBg, fit: pw.BoxFit.cover),
                ),
                pw.Positioned.fill(
                  child: pw.Image(pwOverlay, fit: pw.BoxFit.contain),
                ),
              ],
            );
          },
        ),
      );
    }

    return doc.save();
  }
}
