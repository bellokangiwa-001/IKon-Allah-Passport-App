import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'pdf_processing_engine.dart';
import 'package:file_picker/file_picker.dart' as picker;

class NinIdCardScreen extends StatefulWidget {
  const NinIdCardScreen({super.key});

  @override
  State<NinIdCardScreen> createState() => _NinIdCardScreenState();
}

class _NinIdCardScreenState extends State<NinIdCardScreen> {
  final List<picker.PlatformFile> _selectedFiles = [];
  String _orientation = 'Portrait';
  String _paperSize = 'A4';
  double _spacing = 3;
  double _margin = 8;
  bool _isPicking = false;

  static const Color _green = Color(0xFF168447);
  static const Color _darkGreen = Color(0xFF0B5630);
  static const Color _background = Color(0xFFF5F7F5);

  Future<void> generatePdf() async {
  if (_selectedFiles.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Please select at least one PDF file.'),
      ),
    );
    return;
  }

  _showLoadingDialog();

  try {
    final inputs = <PdfInput>[];

    for (final file in _selectedFiles) {
      final bytes = await file.readAsBytes();

      if (bytes.isEmpty) {
        throw Exception('Could not read ${file.name}');
      }

      inputs.add(
        PdfInput(
          name: file.name,
          bytes: bytes,
        ),
      );
    }

    final result = await PdfProcessingEngine.buildSheets(
      inputs: inputs,
      settings: PdfSheetSettings(
        paper: _orientation == 'Landscape'
            ? PdfPageFormat(842, 595)
            : PdfPageFormat.a4,
        columns: 2,
        rows: 2,
        marginMm: _margin,
        gapMm: _spacing,
        dpi: 250,
      ),
    );

    if (!mounted) return;

    await PdfProcessingEngine.sharePdf(
      result.bytes,
      filename: 'ikon_allah_print.pdf',
    );

    debugPrint('Original pages: ${result.sourcePageCount}');
    debugPrint('Generated sheets: ${result.outputPageCount}');
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('PDF processing failed: $e')),
    );
  } finally {
    if (mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
  }
}
  
  Future<void> _pickPdfs() async {
    setState(() => _isPicking = true);
    try {
      final result = await picker.FilePicker.pickFiles(
        type: picker.FileType.custom,
        allowedExtensions: ['pdf'],
      );

      if (mounted && result.isNotEmpty) {
        final existingNames = _selectedFiles.map((e) => e.name).toSet();
        final newFiles = result
            .where((file) => !existingNames.contains(file.name))
            .toList();
        setState(() => _selectedFiles.addAll(newFiles));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not select PDF files: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }
 void _removeFile(int index) {
    setState(() => _selectedFiles.removeAt(index));
  }
  void _showLoadingDialog() {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      return const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(
              color: Color(0xFF168447),
            ),
            SizedBox(width: 20),
            Expanded(
              child: Text('Generating your PDF, please wait...'),
            ),
          ],
        ),
      );
    },
  );
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF183126),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PDF Print Studio',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            Text(
              'Arrange documents for printing',
              style: TextStyle(fontSize: 11, color: Colors.black54),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Help',
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('About PDF Print Studio'),
                content: const Text(
                  'Select PDF files, choose paper settings and review the '
                  'layout. The current screen handles file selection and '
                  'layout settings; PDF rearrangement and export must be '
                  'connected to a PDF processing implementation.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Got it'),
                  ),
                ],
              ),
            ),
            icon: const Icon(Icons.help_outline_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            _buildHeaderCard(),
            const SizedBox(height: 18),
            _sectionTitle('1. Import PDF documents', 'Select one or more PDF files'),
            const SizedBox(height: 10),
            _buildUploadCard(),
            if (_selectedFiles.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildSelectedFiles(),
            ],
            const SizedBox(height: 20),
            _sectionTitle('2. Paper settings', 'Choose your print page'),
            const SizedBox(height: 10),
            _buildPaperSettings(),
            const SizedBox(height: 20),
            _sectionTitle('3. Layout spacing', 'Fine-tune the page arrangement'),
            const SizedBox(height: 10),
            _buildSpacingSettings(),
            const SizedBox(height: 20),
            _sectionTitle('4. Print preview', 'A simple layout guide'),
            const SizedBox(height: 10),
            _buildPreviewCard(),
            const SizedBox(height: 22),
            SizedBox(
              height: 54,
              child: ElevatedButton.icon(
                onPressed: _selectedFiles.isEmpty ? null : generatePdf,
                icon: const Icon(Icons.picture_as_pdf_rounded),
                label: const Text(
                  'Generate print PDF',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _green,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade300,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Your selected files stay on this device. This screen does not '
              'alter document content or generate an exported PDF yet.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Colors.black54, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [_darkGreen, _green],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Print smarter.\\nSave time.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    height: 1.15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Prepare your PDF documents in one place.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: .86),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 13),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .16),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Text(
                    'A4  •  PDF  •  Print preview',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 82,
            height: 82,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: .13),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.dashboard_customize_rounded,
              color: Colors.white,
              size: 47,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Color(0xFF1B3025),
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(color: Colors.black54, fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildUploadCard() {
    return InkWell(
      onTap: _isPicking ? null : _pickPdfs,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _green.withValues(alpha: .35), width: 1.2),
        ),
        child: Column(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: const Color(0xFFEAF6EE),
                borderRadius: BorderRadius.circular(16),
              ),
              child: _isPicking
                  ? const Padding(
                      padding: EdgeInsets.all(15),
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : const Icon(
                      Icons.cloud_upload_outlined,
                      color: _green,
                      size: 30,
                    ),
            ),
            const SizedBox(height: 12),
            Text(
              _isPicking ? 'Opening files...' : 'Tap to upload PDF files',
              style: const TextStyle(
                color: Color(0xFF20382A),
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Choose multiple PDF documents from your device',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black54, fontSize: 11),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
              decoration: BoxDecoration(
                color: _green,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Choose PDF files',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedFiles() {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.folder_open_rounded, color: _green, size: 19),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Selected files (${_selectedFiles.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _selectedFiles.clear()),
                child: const Text(
                  'Clear all',
                  style: TextStyle(fontSize: 11, color: Colors.redAccent),
                ),
              ),
            ],
          ),
          const Divider(height: 12),
          ...List.generate(_selectedFiles.length, (index) {
            final file = _selectedFiles[index];
            final fileSize = file.lengthSync();
            final size = fileSize == null
                ? 'Size unavailable'
                : fileSize < 1024 * 1024
                    ? '${(fileSize / 1024).toStringAsFixed(0)} KB'
                    : '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  const Icon(
                    Icons.picture_as_pdf_rounded,
                    color: Colors.redAccent,
                    size: 23,
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          file.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          size,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.black45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _removeFile(index),
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: Colors.black45,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildPaperSettings() {
    return _whiteCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _dropdownField(
                  label: 'Paper size',
                  value: _paperSize,
                  items: const ['A4', 'A3', 'A5', 'Letter'],
                  onChanged: (value) => setState(() => _paperSize = value!),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _dropdownField(
                  label: 'Orientation',
                  value: _orientation,
                  items: const ['Portrait', 'Landscape'],
                  onChanged: (value) =>
                      setState(() => _orientation = value!),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.aspect_ratio_rounded, color: _green, size: 19),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Keep original proportions',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
              Switch.adaptive(
                value: true,
                onChanged: null,
                activeThumbColor: _green,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _dropdownField({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.black54),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
            filled: true,
            fillColor: const Color(0xFFF6F8F6),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: BorderSide.none,
            ),
          ),
          items: items
              .map((item) => DropdownMenuItem(
                    value: item,
                    child: Text(item, style: const TextStyle(fontSize: 12)),
                  ))
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildSpacingSettings() {
    return _whiteCard(
      child: Column(
        children: [
          _sliderSetting(
            title: 'Space between documents',
            value: _spacing,
            valueLabel: '${_spacing.toStringAsFixed(0)} mm',
            onChanged: (value) => setState(() => _spacing = value),
          ),
          const Divider(height: 22),
          _sliderSetting(
            title: 'Page margins',
            value: _margin,
            valueLabel: '${_margin.toStringAsFixed(0)} mm',
            onChanged: (value) => setState(() => _margin = value),
          ),
        ],
      ),
    );
  }

  Widget _sliderSetting({
    required String title,
    required double value,
    required String valueLabel,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              valueLabel,
              style: const TextStyle(
                color: _green,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        Slider(
          value: value,
          min: 0,
          max: 20,
          divisions: 20,
          activeColor: _green,
          onChanged: onChanged,
        ),
      ],
    );
  }

  Widget _buildPreviewCard() {
    final isLandscape = _orientation == 'Landscape';
    return _whiteCard(
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.preview_rounded, color: _green, size: 19),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'A4 page preview',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                '$_paperSize • $_orientation',
                style: const TextStyle(fontSize: 10, color: Colors.black54),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: isLandscape ? 250 : 178,
              height: isLandscape ? 178 : 250,
              padding: EdgeInsets.all(_margin.clamp(2, 15).toDouble()),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.black26),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .08),
                    blurRadius: 12,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: _selectedFiles.isEmpty
                  ? _emptyPreview()
                  : _documentPreview(),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Illustrative preview only — final placement will appear after '
            'the PDF processing engine is connected.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 10, color: Colors.black45, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _emptyPreview() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.black12, style: BorderStyle.solid),
        color: const Color(0xFFFAFBFA),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.insert_drive_file_outlined,
                color: Colors.black26, size: 30),
            SizedBox(height: 5),
            Text(
              'Your page preview',
              style: TextStyle(fontSize: 10, color: Colors.black45),
            ),
          ],
        ),
      ),
    );
  }

  Widget _documentPreview() {
    final count = _selectedFiles.length.clamp(1, 6).toInt();
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = _orientation == 'Landscape' ? 3 : 2;
        final rows = (count / columns).ceil();
        return Column(
          children: List.generate(rows, (row) {
            return Expanded(
              child: Row(
                children: List.generate(columns, (column) {
                  final index = row * columns + column;
                  if (index >= count) return const Expanded(child: SizedBox());
                  return Expanded(
                    child: Container(
                      margin: EdgeInsets.all(_spacing.clamp(0, 8).toDouble() / 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F6F2),
                        border: Border.all(color: _green.withValues(alpha: .35)),
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.picture_as_pdf_rounded,
                          color: _green,
                          size: 17,
                        ),
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
        );
      },
    );
  }

  Widget _whiteCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}
