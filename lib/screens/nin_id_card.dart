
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
  bool _isGenerating = false;

  // IKon Allah brand colours.
  static const Color _red = Color(0xFF9E1725);
  static const Color _darkRed = Color(0xFF68101A);
  static const Color _gold = Color(0xFFD4AF37);
  static const Color _background = Color(0xFFFFF9ED);
  static const Color _cardBackground = Colors.white;
  static const Color _textColor = Color(0xFF321B1B);

  PdfPageFormat _getPaperFormat() {
    PdfPageFormat format;

    switch (_paperSize) {
      case 'A3':
        format = PdfPageFormat.a3;
        break;
      case 'A5':
        format = PdfPageFormat.a5;
        break;
      case 'Letter':
        format = PdfPageFormat.letter;
        break;
      case 'A4':
      default:
        format = PdfPageFormat.a4;
    }

    return _orientation == 'Landscape' ? format.landscape : format;
  }

  Future<void> generatePdf() async {
    if (_isGenerating || _selectedFiles.isEmpty) return;

    setState(() => _isGenerating = true);

    // Display the loading dialogue.
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: AlertDialog(
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(
                  color: _red,
                  strokeWidth: 3,
                ),
                const SizedBox(height: 20),
                const Text(
                  'Generating PDF...',
                  style: TextStyle(
                    color: _red,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Please wait while your documents are being processed.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: const LinearProgressIndicator(
                    color: _gold,
                    backgroundColor: Color(0xFFF5EBD0),
                    minHeight: 5,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    bool loadingDialogOpen = true;

    void closeLoadingDialog() {
      if (loadingDialogOpen && mounted) {
        loadingDialogOpen = false;
        Navigator.of(context, rootNavigator: true).pop();
      }
    }

    try {
      final inputs = <PdfInput>[];

      // Read all selected PDF files.
      for (final file in List<picker.PlatformFile>.from(_selectedFiles)) {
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

      if (!mounted) return;

      // Generate the print-ready PDF.
      final result = await PdfProcessingEngine.buildSheets(
        inputs: inputs,
        settings: PdfSheetSettings(
          paper: _getPaperFormat(),
          columns: 2,
          rows: 2,
          marginMm: _margin,
          gapMm: _spacing,
          dpi: 250,
        ),
      );

      if (!mounted) return;

      closeLoadingDialog();

      debugPrint('Original pages: ${result.sourcePageCount}');
      debugPrint('Generated sheets: ${result.outputPageCount}');

      // Share the generated PDF.
      await PdfProcessingEngine.sharePdf(
        result.bytes,
        filename: 'ikon_allah_print.pdf',
      );
    } catch (e) {
      closeLoadingDialog();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('PDF processing failed: $e'),
          backgroundColor: _darkRed,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isGenerating = false);
      }
    }
  }

  Future<void> _pickPdfs() async {
    if (_isPicking || _isGenerating) return;

    setState(() => _isPicking = true);

    try {
      final result = await picker.FilePicker.pickFiles(
        type: picker.FileType.custom,
        allowedExtensions: ['pdf'],
        allowMultiple: true,
      );

      if (mounted && result != null && result.files.isNotEmpty) {
        final existingNames = _selectedFiles.map((e) => e.name).toSet();

        final newFiles = result.files
            .where((file) => !existingNames.contains(file.name))
            .toList();

        setState(() => _selectedFiles.addAll(newFiles));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not select PDF files: $e'),
            backgroundColor: _darkRed,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPicking = false);
      }
    }
  }

  void _removeFile(int index) {
    if (_isGenerating) return;

    setState(() => _selectedFiles.removeAt(index));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: _red,
        foregroundColor: Colors.white,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PDF Print Studio',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              'Arrange documents for printing',
              style: TextStyle(
                fontSize: 11,
                color: Colors.white70,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Help',
            onPressed: () => showDialog<void>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                title: const Text(
                  'About PDF Print Studio',
                  style: TextStyle(
                    color: _red,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                content: const Text(
                  'Select your PDF documents, configure the paper size, '
                  'orientation, margins and spacing, then generate your '
                  'print-ready PDF using the integrated PDF processing engine.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: const Text(
                      'Got it',
                      style: TextStyle(color: _red),
                    ),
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

            _sectionTitle(
              '1. Import PDF documents',
              'Select one or more PDF files',
            ),

            const SizedBox(height: 10),

            _buildUploadCard(),

            if (_selectedFiles.isNotEmpty) ...[
              const SizedBox(height: 12),
              _buildSelectedFiles(),
            ],

            const SizedBox(height: 20),

            _sectionTitle(
              '2. Paper settings',
              'Choose your print page',
            ),

            const SizedBox(height: 10),

            _buildPaperSettings(),

            const SizedBox(height: 20),

            _sectionTitle(
              '3. Layout spacing',
              'Fine-tune the page arrangement',
            ),

            const SizedBox(height: 10),

            _buildSpacingSettings(),

            const SizedBox(height: 20),

            _sectionTitle(
              '4. Print preview',
              'A simple layout guide',
            ),

            const SizedBox(height: 10),

            _buildPreviewCard(),

            const SizedBox(height: 22),

            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _selectedFiles.isEmpty || _isGenerating
                    ? null
                    : generatePdf,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _red,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: Colors.grey.shade300,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                    side: const BorderSide(
                      color: _gold,
                      width: 1.2,
                    ),
                  ),
                ),
                child: _isGenerating
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 21,
                            height: 21,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(width: 12),
                          Text(
                            'Generating PDF...',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.picture_as_pdf_rounded),
                          SizedBox(width: 9),
                          Text(
                            'Generate print PDF',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
              ),
            ),

            const SizedBox(height: 12),

            const Text(
              'Your selected PDF files are processed on your device. '
              'Generate your print-ready document and share or print it.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: Colors.black54,
                height: 1.5,
              ),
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
          colors: [_darkRed, _red],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: _gold,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: _red.withValues(alpha: .15),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Print smarter.\nSave time.',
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
                    color: _gold,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Text(
                    'A4  •  PDF  •  Print preview',
                    style: TextStyle(
                      color: _darkRed,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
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
              border: Border.all(
                color: _gold.withValues(alpha: .8),
              ),
            ),
            child: const Icon(
              Icons.dashboard_customize_rounded,
              color: _gold,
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
            color: _darkRed,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),

        const SizedBox(height: 3),

        Text(
          subtitle,
          style: const TextStyle(
            color: Colors.black54,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildUploadCard() {
    return InkWell(
      onTap: _isPicking || _isGenerating ? null : _pickPdfs,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 22,
        ),
        decoration: BoxDecoration(
          color: _cardBackground,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _gold,
            width: 1.3,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF2D5),
                borderRadius: BorderRadius.circular(16),
              ),
              child: _isPicking
                  ? const Padding(
                      padding: EdgeInsets.all(15),
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: _red,
                      ),
                    )
                  : const Icon(
                      Icons.cloud_upload_outlined,
                      color: _red,
                      size: 30,
                    ),
            ),

            const SizedBox(height: 12),

            Text(
              _isPicking
                  ? 'Opening files...'
                  : 'Tap to upload PDF files',
              style: const TextStyle(
                color: _textColor,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),

            const SizedBox(height: 5),

            const Text(
              'Choose multiple PDF documents from your device',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.black54,
                fontSize: 11,
              ),
            ),

            const SizedBox(height: 12),

            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: _red,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _gold),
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
        border: Border.all(
          color: _gold.withValues(alpha: .65),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.folder_open_rounded,
                color: _red,
                size: 19,
              ),

              const SizedBox(width: 7),

              Expanded(
                child: Text(
                  'Selected files (${_selectedFiles.length})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: _darkRed,
                  ),
                ),
              ),

              TextButton(
                onPressed: _isGenerating
                    ? null
                    : () => setState(() => _selectedFiles.clear()),
                child: const Text(
                  'Clear all',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.redAccent,
                  ),
                ),
              ),
            ],
          ),

          const Divider(height: 12),

          ...List.generate(_selectedFiles.length, (index) {
            final file = _selectedFiles[index];
            final fileSize = file.size;

            final size = fileSize < 1024 * 1024
                ? '${(fileSize / 1024).toStringAsFixed(0)} KB'
                : '${(fileSize / (1024 * 1024)).toStringAsFixed(1)} MB';

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  const Icon(
                    Icons.picture_as_pdf_rounded,
                    color: _red,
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
                    onPressed: _isGenerating
                        ? null
                        : () => _removeFile(index),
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
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _paperSize = value);
                    }
                  },
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: _dropdownField(
                  label: 'Orientation',
                  value: _orientation,
                  items: const ['Portrait', 'Landscape'],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _orientation = value);
                    }
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              const Icon(
                Icons.aspect_ratio_rounded,
                color: _red,
                size: 19,
              ),

              const SizedBox(width: 8),

              const Expanded(
                child: Text(
                  'Keep original proportions',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),

              Switch.adaptive(
                value: true,
                onChanged: null,
                activeThumbColor: _red,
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
          style: const TextStyle(
            fontSize: 11,
            color: Colors.black54,
          ),
        ),

        const SizedBox(height: 6),

        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 10,
            ),
            filled: true,
            fillColor: const Color(0xFFFFF9ED),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(
                color: Color(0xFFE8D8A9),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(
                color: _red,
                width: 1.5,
              ),
            ),
          ),
          items: items
              .map(
                (item) => DropdownMenuItem(
                  value: item,
                  child: Text(
                    item,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              )
              .toList(),
          onChanged: _isGenerating ? null : onChanged,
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
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),

            Text(
              valueLabel,
              style: const TextStyle(
                color: _red,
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
          activeColor: _red,
          inactiveColor: const Color(0xFFE9DDBD),
          onChanged: _isGenerating ? null : onChanged,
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
              const Icon(
                Icons.preview_rounded,
                color: _red,
                size: 19,
              ),

              const SizedBox(width: 7),

              const Expanded(
                child: Text(
                  'Print page preview',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),

              Text(
                '$_paperSize • $_orientation',
                style: const TextStyle(
                  fontSize: 10,
                  color: Colors.black54,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: isLandscape ? 250 : 178,
              height: isLandscape ? 178 : 250,
              padding: EdgeInsets.all(
                _margin.clamp(2, 15).toDouble(),
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(
                  color: _gold,
                  width: 1.3,
                ),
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
            'This preview illustrates the selected layout settings. '
            'The generated PDF is produced by the PDF processing engine.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              color: Colors.black45,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyPreview() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(
          color: _gold.withValues(alpha: .6),
        ),
        color: const Color(0xFFFFFCF5),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.insert_drive_file_outlined,
              color: _red,
              size: 30,
            ),

            SizedBox(height: 5),

            Text(
              'Your page preview',
              style: TextStyle(
                fontSize: 10,
                color: Colors.black45,
              ),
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

                  if (index >= count) {
                    return const Expanded(
                      child: SizedBox(),
                    );
                  }

                  return Expanded(
                    child: Container(
                      margin: EdgeInsets.all(
                        _spacing.clamp(0, 8).toDouble() / 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF8E7),
                        border: Border.all(
                          color: _gold,
                          width: 1,
                        ),
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: const Center(
                        child: Icon(
                          Icons.picture_as_pdf_rounded,
                          color: _red,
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
        color: _cardBackground,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: _gold.withValues(alpha: .45),
        ),
        boxShadow: [
          BoxShadow(
            color: _red.withValues(alpha: .025),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: child,
    );
  }
}
