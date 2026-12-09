import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _PassportCustomer {
  Uint8List? original;
  Uint8List? photo;
  int copies = 4;
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const Color red = Color(0xFF9E1725);
  static const Color gold = Color(0xFFD4AF37);
  static const Color background = Color(0xFFF8F5F0);

  final ImagePicker _picker = ImagePicker();
  final List<_PassportCustomer> customers = [
    _PassportCustomer(),
    _PassportCustomer(),
  ];
  int activeCustomerIndex = 0;

  static const List<int> availableCopyCounts = [4, 8, 12, 16, 20, 24];

  _PassportCustomer get activeCustomer => customers[activeCustomerIndex];

  Future<void> choosePhoto(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(source: source);
      if (picked == null) return;
      // Keep the picked image bytes as supplied. Do not resize or recompress.
      final Uint8List bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        activeCustomer.original = bytes;
        activeCustomer.photo = bytes;
      });
    } catch (_) {
      if (mounted) _showMessage('Unable to open photo. Please try again.');
    }
  }

  Future<void> chooseCustomerPhoto(int index, ImageSource source) async {
    setState(() => activeCustomerIndex = index);
    await choosePhoto(source);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  void _removeCustomerPhoto(int index) {
    setState(() {
      customers[index].original = null;
      customers[index].photo = null;
    });
  }

  Future<Uint8List?> _createCombinedPdf() async {
    final readyCustomers = customers.where((customer) => customer.photo != null).toList();
    if (readyCustomers.isEmpty) {
      _showMessage('Please upload at least one finished passport photo.');
      return null;
    }

    final pdf = pw.Document();
    final pdfRed = PdfColor.fromInt(0xFF9E1725);
    final pdfGold = PdfColor.fromInt(0xFFD4AF37);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(8 * PdfPageFormat.mm, 9 * PdfPageFormat.mm,
            8 * PdfPageFormat.mm, 9 * PdfPageFormat.mm),
        maxPages: 20,
        header: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 3 * PdfPageFormat.mm),
          decoration: pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: pdfGold, width: 1.2)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('IKON ALLAH PASSPORT STUDIO',
                  style: pw.TextStyle(color: pdfRed, fontSize: 10, fontWeight: pw.FontWeight.bold)),
              pw.Text('A4 PASSPORT SHEET',
                  style: pw.TextStyle(color: PdfColors.grey700, fontSize: 8)),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.center,
          padding: const pw.EdgeInsets.only(top: 3 * PdfPageFormat.mm),
          child: pw.Text('IKON ALLAH COMMUNICATION • KANGIWA',
              style: const pw.TextStyle(color: PdfColors.grey600, fontSize: 7)),
        ),
        build: (context) {
          final content = <pw.Widget>[];
          for (int customerIndex = 0; customerIndex < customers.length; customerIndex++) {
            final customer = customers[customerIndex];
            if (customer.photo == null) continue;

            final image = pw.MemoryImage(customer.photo!);
            content.add(
              pw.Padding(
                padding: const pw.EdgeInsets.only(top: 3 * PdfPageFormat.mm, bottom: 2 * PdfPageFormat.mm),
                child: pw.Text('CUSTOMER ${customerIndex + 1}',
                    style: pw.TextStyle(color: pdfRed, fontSize: 8, fontWeight: pw.FontWeight.bold)),
              ),
            );

            for (int start = 0; start < customer.copies; start += 4) {
              final countInRow = (customer.copies - start).clamp(0, 4);
              final rowChildren = <pw.Widget>[];
              for (int i = 0; i < countInRow; i++) {
                if (i > 0) rowChildren.add(pw.SizedBox(width: 2 * PdfPageFormat.mm));
                rowChildren.add(
                  pw.Container(
                    width: 35 * PdfPageFormat.mm,
                    height: 45 * PdfPageFormat.mm,
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.grey400, width: 0.35),
                    ),
                    child: pw.Image(image, fit: pw.BoxFit.contain),
                  ),
                );
              }
              content.add(
                pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 2 * PdfPageFormat.mm),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.center,
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: rowChildren,
                  ),
                ),
              );
            }
          }
          return content;
        },
      ),
    );
    return pdf.save();
  }

  Future<void> _previewAndPrintPdf() async {
    final bytes = await _createCombinedPdf();
    if (bytes == null || !mounted) return;
    try {
      await Printing.layoutPdf(
        name: 'ikon_allah_combined_passport_sheet.pdf',
        onLayout: (_) async => bytes,
      );
    } catch (_) {
      if (mounted) _showMessage('Could not open the PDF print preview.');
    }
  }

  Future<void> _sharePdf() async {
    final bytes = await _createCombinedPdf();
    if (bytes == null || !mounted) return;
    try {
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'ikon_allah_combined_passport_sheet.pdf',
      );
    } catch (_) {
      if (mounted) _showMessage('Could not share the PDF. Please try again.');
    }
  }

  Widget _sectionTitle(String title, {String? subtitle}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: red)),
        if (subtitle != null) ...[
          const SizedBox(height: 3),
          Text(subtitle, style: const TextStyle(fontSize: 12, color: Colors.black54)),
        ],
      ],
    );
  }

  Widget _customerCard(int index) {
    final customer = customers[index];
    final isActive = activeCustomerIndex == index;

    return InkWell(
      onTap: () => setState(() => activeCustomerIndex = index),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isActive ? red : const Color(0xFFE9DFD0), width: isActive ? 1.8 : 1),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.035), blurRadius: 14, offset: const Offset(0, 5)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(color: red.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.person_outline, color: red),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Customer ${index + 1}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      Text(customer.photo == null ? 'Waiting for photo' : '${customer.copies} copies selected',
                          style: const TextStyle(fontSize: 11, color: Colors.black54)),
                    ],
                  ),
                ),
                if (customer.photo != null)
                  const Icon(Icons.check_circle_rounded, color: Colors.green, size: 22),
                if (customer.photo != null)
                  IconButton(
                    tooltip: 'Remove photo',
                    onPressed: () => _removeCustomerPhoto(index),
                    icon: const Icon(Icons.delete_outline, color: red),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              height: 190,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFF5F2ED),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xFFEDE5D9)),
              ),
              child: customer.photo == null
                  ? const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.portrait_outlined, size: 42, color: Colors.black26),
                        SizedBox(height: 7),
                        Text('No photograph selected', style: TextStyle(color: Colors.black45, fontSize: 12)),
                      ],
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.memory(customer.photo!, fit: BoxFit.contain, filterQuality: FilterQuality.high),
                    ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => chooseCustomerPhoto(index, ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text('Upload edited'),
                    style: OutlinedButton.styleFrom(foregroundColor: red, side: const BorderSide(color: red),
                        padding: const EdgeInsets.symmetric(vertical: 12)),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => chooseCustomerPhoto(index, ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: const Text('Capture original'),
                    style: ElevatedButton.styleFrom(backgroundColor: red, foregroundColor: Colors.white,
                        elevation: 0, padding: const EdgeInsets.symmetric(vertical: 12)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            const Text('Capture the original, edit its background outside the app, then upload the finished photo.',
                style: TextStyle(fontSize: 11, height: 1.35, color: Colors.black54)),
            const SizedBox(height: 14),
            const Text('Number of passport copies', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 7),
            DropdownButtonFormField<int>(
              value: customer.copies,
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: const Color(0xFFFAF8F5),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
              items: availableCopyCounts.map((n) => DropdownMenuItem(value: n, child: Text('$n copies'))).toList(),
              onChanged: (n) {
                if (n != null) setState(() => customer.copies = n);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final readyCount = customers.where((c) => c.photo != null).length;
    final totalCopies = customers.fold<int>(0, (sum, c) => sum + (c.photo == null ? 0 : c.copies));

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: red,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('IKON ALLAH PASSPORT STUDIO',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, letterSpacing: 0.35)),
        actions: [
          IconButton(
            tooltip: 'PDF preview and print',
            onPressed: _previewAndPrintPdf,
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: red,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [BoxShadow(color: red.withOpacity(0.18), blurRadius: 18, offset: const Offset(0, 8))],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Welcome back', style: TextStyle(color: Colors.white70, fontSize: 12)),
                          const SizedBox(height: 5),
                          const Text('Passport Studio', style: TextStyle(color: Colors.white, fontSize: 23, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 7),
                          Text('Prepare two customers on one A4 sheet.',
                              style: TextStyle(color: Colors.white.withOpacity(0.86), fontSize: 12)),
                        ],
                      ),
                    ),
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(color: gold, borderRadius: BorderRadius.circular(18)),
                      child: const Icon(Icons.badge_outlined, color: Colors.white, size: 32),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: const Color(0xFFFFFBF0), borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: gold.withOpacity(0.65))),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: red, size: 20),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'WORKFLOW  •  Capture the original photo, edit the background outside this app, then upload the finished red- or white-background photo. This app arranges and prints; it does not remove backgrounds.',
                        style: TextStyle(fontSize: 12, height: 1.45, color: Color(0xFF51483E)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              _sectionTitle('Customer photographs', subtitle: 'Select each customer and set their own copy quantity.'),
              const SizedBox(height: 12),
              for (int i = 0; i < customers.length; i++) ...[
                _customerCard(i),
                const SizedBox(height: 14),
              ],
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE9DFD0))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Combined A4 sheet', style: TextStyle(color: red, fontSize: 17, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _summaryMetric('$readyCount/2', 'Customers ready'),
                        const SizedBox(width: 10),
                        _summaryMetric('$totalCopies', 'Total copies'),
                        const SizedBox(width: 10),
                        _summaryMetric('35×45', 'Photo size (mm)'),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text('Both customers are combined in one PDF. Four photos are placed in each row, with small cutting gaps. Extra A4 pages are added only when the selected copies cannot fit at the correct print size.',
                        style: TextStyle(fontSize: 11, height: 1.45, color: Colors.black54)),
                    const SizedBox(height: 15),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _previewAndPrintPdf,
                        icon: const Icon(Icons.print_outlined),
                        label: const Text('GENERATE PDF & PRINT'),
                        style: ElevatedButton.styleFrom(backgroundColor: red, foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 15), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
                      ),
                    ),
                    const SizedBox(height: 9),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _sharePdf,
                        icon: const Icon(Icons.share_outlined),
                        label: const Text('Generate & share PDF'),
                        style: OutlinedButton.styleFrom(foregroundColor: red, side: const BorderSide(color: red),
                            padding: const EdgeInsets.symmetric(vertical: 13), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              const Center(
                child: Column(
                  children: [
                    Text('IKON ALLAH COMMUNICATION', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: red, letterSpacing: 1)),
                    SizedBox(height: 4),
                    Text('Kangiwa, Shehu Kangiwa Road', style: TextStyle(fontSize: 11, color: Colors.black54)),
                    SizedBox(height: 7),
                    Text('Powered by IKon Allah', style: TextStyle(fontSize: 10, color: Colors.black45)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryMetric(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 5),
        decoration: BoxDecoration(color: const Color(0xFFFAF8F5), borderRadius: BorderRadius.circular(12)),
        child: Column(
          children: [
            Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: red)),
            const SizedBox(height: 3),
            Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 9, color: Colors.black54)),
          ],
        ),
      ),
    );
  }
}
