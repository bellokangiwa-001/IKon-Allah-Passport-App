
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart' show PdfPageFormat;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx/pdfrx.dart' as pdfrx;
import 'package:printing/printing.dart';

class PdfInput {
  const PdfInput({
    required this.name,
    required this.bytes,
  });

  final String name;
  final Uint8List bytes;
}

class PdfSheetSettings {
  const PdfSheetSettings({
    this.paper = PdfPageFormat.a4,
    this.columns = 2,
    this.rows = 2,
    this.marginMm = 8,
    this.gapMm = 5,
    this.dpi = 250,
  })  : assert(columns > 0),
        assert(rows > 0),
        assert(marginMm >= 0),
        assert(gapMm >= 0),
        assert(dpi >= 72 && dpi <= 300);

  final PdfPageFormat paper;

  // Retained for compatibility with the existing UI.
  // The new ID-card layout controls its own arrangement.
  final int columns;
  final int rows;

  final double marginMm;
  final double gapMm;
  final int dpi;

  int get slotsPerSheet => columns * rows;
}

class PdfSheetResult {
  const PdfSheetResult({
    required this.bytes,
    required this.sourcePageCount,
    required this.outputPageCount,
  });

  final Uint8List bytes;
  final int sourcePageCount;
  final int outputPageCount;
}

class PdfProcessingException implements Exception {
  const PdfProcessingException(this.message);

  final String message;

  @override
  String toString() => message;
}

class _IdCardPair {
  const _IdCardPair({
    required this.disclaimer,
    required this.ninCard,
  });

  final Uint8List disclaimer;
  final Uint8List ninCard;
}

class PdfProcessingEngine {
  PdfProcessingEngine._();

  static bool _initialized = false;

  // Standard CR80 plastic ID card dimensions.
  static const double cardWidthMm = 85.60;
  static const double cardHeightMm = 53.98;

  static Future<void> initialize() async {
    if (_initialized) return;

    await pdfrx.pdfrxFlutterInitialize();
    _initialized = true;
  }

  // Remove surrounding white space from a cropped image.
  static img.Image _trimWhiteSpace(img.Image source) {
    int minX = source.width;
    int minY = source.height;
    int maxX = -1;
    int maxY = -1;

    for (int y = 0; y < source.height; y++) {
      for (int x = 0; x < source.width; x++) {
        final pixel = source.getPixel(x, y);

        final r = pixel.r.toInt();
        final g = pixel.g.toInt();
        final b = pixel.b.toInt();

        // Ignore almost-white background pixels.
        final isWhite = r >= 245 && g >= 245 && b >= 245;

        if (!isWhite) {
          if (x < minX) minX = x;
          if (y < minY) minY = y;
          if (x > maxX) maxX = x;
          if (y > maxY) maxY = y;
        }
      }
    }

    if (maxX < minX || maxY < minY) {
      return source;
    }

    // Add a small safety border around the content.
    const padding = 8;

    minX = (minX - padding).clamp(0, source.width - 1);
    minY = (minY - padding).clamp(0, source.height - 1);
    maxX = (maxX + padding).clamp(0, source.width - 1);
    maxY = (maxY + padding).clamp(0, source.height - 1);

    return img.copyCrop(
      source,
      x: minX,
      y: minY,
      width: maxX - minX + 1,
      height: maxY - minY + 1,
    );
  }

  // Split one source page into its two sections:
  // Upper half = NIN card.
  // Lower half = Disclaimer.
  static _IdCardPair _splitSourcePage(img.Image source) {
    final middleY = source.height ~/ 2;

    if (middleY <= 0 || middleY >= source.height) {
      throw const PdfProcessingException(
        'The PDF page is too small to split.',
      );
    }

    final ninImage = img.copyCrop(
      source,
      x: 0,
      y: 0,
      width: source.width,
      height: middleY,
    );

    final disclaimerImage = img.copyCrop(
      source,
      x: 0,
      y: middleY,
      width: source.width,
      height: source.height - middleY,
    );

    final trimmedNin = _trimWhiteSpace(ninImage);
    final trimmedDisclaimer = _trimWhiteSpace(
      disclaimerImage,
    );

    // The original disclaimer is upside down.
    final uprightDisclaimer = img.copyRotate(
      trimmedDisclaimer,
      angle: 180,
    );

    return _IdCardPair(
      disclaimer: Uint8List.fromList(
        img.encodePng(uprightDisclaimer),
      ),
      ninCard: Uint8List.fromList(
        img.encodePng(trimmedNin),
      ),
    );
  }

  static Future<PdfSheetResult> buildSheets({
    required List<PdfInput> inputs,
    PdfSheetSettings settings = const PdfSheetSettings(),
    void Function(int completed, int total)? onProgress,
  }) async {
    if (inputs.isEmpty) {
      throw const PdfProcessingException(
        'Please select at least one PDF.',
      );
    }

    await initialize();

    var totalPages = 0;

    // STEP 1: Count all pages from uploaded PDFs.
    for (final input in inputs) {
      if (input.bytes.isEmpty) {
        throw PdfProcessingException(
          '${input.name} is empty.',
        );
      }

      pdfrx.PdfDocument? doc;

      try {
        doc = await pdfrx.PdfDocument.openData(
          input.bytes,
          sourceName: input.name,
        );

        totalPages += doc.pages.length;
      } catch (e) {
        throw PdfProcessingException(
          'Cannot read "${input.name}". '
          'The PDF may be damaged or password-protected. $e',
        );
      } finally {
        await doc?.dispose();
      }
    }

    if (totalPages == 0) {
      throw const PdfProcessingException(
        'The selected PDFs contain no pages.',
      );
    }

    // STEP 2: Render and separate each NIN page.
    final cardPairs = <_IdCardPair>[];

    var completed = 0;

    for (final input in inputs) {
      pdfrx.PdfDocument? doc;

      try {
        doc = await pdfrx.PdfDocument.openData(
          input.bytes,
          sourceName: input.name,
        );

        for (final page in doc.pages) {
          final renderWidth =
              (page.width * settings.dpi / 72)
                  .clamp(1.0, 5000.0)
                  .toDouble();

          final renderHeight =
              (page.height * settings.dpi / 72)
                  .clamp(1.0, 7000.0)
                  .toDouble();

          final rendered = await page.render(
            fullWidth: renderWidth,
            fullHeight: renderHeight,
          );

          if (rendered == null) {
            throw PdfProcessingException(
              'A page in "${input.name}" could not be rendered.',
            );
          }

          try {
            final decoded = rendered.createImageNF();

            final pair = _splitSourcePage(decoded);

            cardPairs.add(pair);
          } finally {
            rendered.dispose();
          }

          completed++;
          onProgress?.call(completed, totalPages);
        }
      } catch (e) {
        if (e is PdfProcessingException) rethrow;

        throw PdfProcessingException(
          'Error processing "${input.name}": $e',
        );
      } finally {
        await doc?.dispose();
      }
    }

    // STEP 3: Calculate how many complete ID-card pairs
    // can fit vertically on each A4 sheet.
    final paper = settings.paper;
    final margin = settings.marginMm * PdfPageFormat.mm;
    final gap = settings.gapMm * PdfPageFormat.mm;

    final usableWidth = paper.width - margin * 2;
    final usableHeight = paper.height - margin * 2;

    final cardWidth = cardWidthMm * PdfPageFormat.mm;
    final cardHeight = cardHeightMm * PdfPageFormat.mm;

    final pairWidth = cardWidth * 2;

    if (pairWidth > usableWidth) {
      throw const PdfProcessingException(
        'The selected paper is too narrow for two ID cards.',
      );
    }

    if (cardHeight > usableHeight) {
      throw const PdfProcessingException(
        'The selected paper is too short for an ID card.',
      );
    }

    final rowsPerSheet =
        ((usableHeight + gap) / (cardHeight + gap)).floor();

    if (rowsPerSheet < 1) {
      throw const PdfProcessingException(
        'No complete ID-card pair fits on this paper.',
      );
    }

    final pairsPerSheet = rowsPerSheet;
    final outputPages =
        (cardPairs.length / pairsPerSheet).ceil();

    // STEP 4: Generate the final A4 PDF.
    final output = pw.Document(
      compress: true,
      title: 'NIN ID Card Printing',
      creator: 'IKon Allah Passport Studio',
    );

    final startX = (paper.width - pairWidth) / 2;

    for (int sheet = 0; sheet < outputPages; sheet++) {
      final first = sheet * pairsPerSheet;

      final last = (first + pairsPerSheet)
          .clamp(0, cardPairs.length);

      final positioned = <pw.Widget>[];

      for (int index = first; index < last; index++) {
        final pairIndex = index - first;

        final row = pairIndex;
        final y = margin + row * (cardHeight + gap);

        final pair = cardPairs[index];

        // LEFT: Disclaimer.
        positioned.add(
          pw.Positioned(
            left: startX,
            top: y,
            child: pw.SizedBox(
              width: cardWidth,
              height: cardHeight,
              child: pw.Image(
                pw.MemoryImage(pair.disclaimer),
                fit: pw.BoxFit.contain,
              ),
            ),
          ),
        );

        // RIGHT: NIN card.
        positioned.add(
          pw.Positioned(
            left: startX + cardWidth,
            top: y,
            child: pw.SizedBox(
              width: cardWidth,
              height: cardHeight,
              child: pw.Image(
                pw.MemoryImage(pair.ninCard),
                fit: pw.BoxFit.contain,
              ),
            ),
          ),
        );
      }

      output.addPage(
        pw.Page(
          pageFormat: paper,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Stack(
            children: positioned,
          ),
        ),
      );
    }

    return PdfSheetResult(
      bytes: Uint8List.fromList(await output.save()),
      sourcePageCount: cardPairs.length,
      outputPageCount: outputPages,
    );
  }

  static Future<void> printPdf(Uint8List bytes) async {
    await Printing.layoutPdf(
      onLayout: (_) async => bytes,
      name: 'ikon_allah_nin_id_cards.pdf',
    );
  }

  static Future<void> sharePdf(
    Uint8List bytes, {
    String filename = 'ikon_allah_nin_id_cards.pdf',
  }) async {
    await Printing.sharePdf(
      bytes: bytes,
      filename: filename,
    );
  }
}
