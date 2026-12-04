import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:transwallet/products/Recharge%20and%20Bills/theme.dart';
import 'package:transwallet/services/file_download_service.dart';
import 'package:transwallet/widgets/app_bar_back_button.dart';
import 'package:transwallet/widgets/app_snackbar.dart';
import 'package:transwallet/widgets/constsize.dart';

class CsvStatementViewerScreen extends StatefulWidget {
  final String filePath;
  final String fileName;
  final String mimeType;
  final String csvContent;

  const CsvStatementViewerScreen({
    super.key,
    required this.filePath,
    required this.fileName,
    required this.mimeType,
    required this.csvContent,
  });

  @override
  State<CsvStatementViewerScreen> createState() =>
      _CsvStatementViewerScreenState();
}

class _CsvStatementViewerScreenState extends State<CsvStatementViewerScreen> {
  late final List<List<String>> _rows = _parseCsv(widget.csvContent);

  List<List<String>> _parseCsv(String input) {
    final List<List<String>> rows = [];
    List<String> currentRow = [];
    final StringBuffer cell = StringBuffer();
    bool inQuotes = false;

    for (int i = 0; i < input.length; i++) {
      final char = input[i];
      if (inQuotes) {
        if (char == '"') {
          if (i + 1 < input.length && input[i + 1] == '"') {
            cell.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          cell.write(char);
        }
      } else {
        if (char == '"') {
          inQuotes = true;
        } else if (char == ',') {
          currentRow.add(cell.toString().trim());
          cell.clear();
        } else if (char == '\r') {
          if (i + 1 < input.length && input[i + 1] == '\n') {
            i++;
          }
          currentRow.add(cell.toString().trim());
          cell.clear();
          if (currentRow.any((c) => c.isNotEmpty)) {
            rows.add(currentRow);
          }
          currentRow = [];
        } else if (char == '\n') {
          currentRow.add(cell.toString().trim());
          cell.clear();
          if (currentRow.any((c) => c.isNotEmpty)) {
            rows.add(currentRow);
          }
          currentRow = [];
        } else {
          cell.write(char);
        }
      }
    }

    if (cell.isNotEmpty || currentRow.isNotEmpty) {
      currentRow.add(cell.toString().trim());
      if (currentRow.any((c) => c.isNotEmpty)) {
        rows.add(currentRow);
      }
    }

    return rows;
  }

  Future<void> _saveToFiles() async {
    final service = FileDownloadService.to;
    final res = await service.saveTextContent(
      content: widget.csvContent,
      fileName: widget.fileName,
      mimeType: widget.mimeType,
      useSaveAsOnAndroid: true,
    );
    if (res.isCancelled) return;
    if (res.isSuccess) {
      AppSnackbar.success(
        'Saved to ${res.displayLocation ?? widget.fileName}',
      );
    } else {
      AppSnackbar.error(res.errorMessage ?? 'Unable to save file.');
    }
  }

  Future<void> _shareFile() async {
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            widget.filePath,
            mimeType: widget.mimeType,
            name: widget.fileName,
          ),
        ],
        subject: widget.fileName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = FileDownloadService.to;
    final headers = _rows.isNotEmpty ? _rows.first : <String>[];
    final dataRows = _rows.length > 1 ? _rows.sublist(1) : <List<String>>[];
    final colCount = headers.length;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        flexibleSpace: Container(
          decoration: const BoxDecoration(gradient: appBarGradient),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leadingWidth: context.responsive(60),
        leading: const AppBarBackButton(),
        centerTitle: true,
        title: Text(
          widget.fileName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w700,
            fontSize: context.responsive(15),
          ),
        ),
        actions: [
          Obx(
            () => IconButton(
              icon: const Icon(Icons.save_alt_rounded, color: Colors.black),
              tooltip: 'Save to Files',
              onPressed: service.isSaving.value ? null : _saveToFiles,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.share_rounded, color: Colors.black),
            tooltip: 'Share CSV',
            onPressed: _shareFile,
          ),
        ],
      ),
      body: _rows.isEmpty
          ? const Center(
              child: Text(
                'No statement rows found.',
                style: TextStyle(
                  color: Color(0xFF6B7280),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            )
          : SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(
                    const Color(0xFFF3F4F6),
                  ),
                  dataRowMinHeight: 44,
                  dataRowMaxHeight: 64,
                  columnSpacing: 20,
                  horizontalMargin: 16,
                  columns: [
                    for (int i = 0; i < colCount; i++)
                      DataColumn(
                        label: Text(
                          headers[i],
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                            color: Color(0xFF111111),
                          ),
                        ),
                      ),
                  ],
                  rows: [
                    for (final row in dataRows)
                      DataRow(
                        cells: [
                          for (int i = 0; i < colCount; i++)
                            DataCell(
                              Text(
                                i < row.length ? row[i] : '',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: Color(0xFF374151),
                                ),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            context.responsive(20),
            context.responsive(10),
            context.responsive(20),
            context.responsive(16),
          ),
          child: SizedBox(
            width: double.infinity,
            child: Obx(() {
              final isSaving = service.isSaving.value;
              return ElevatedButton.icon(
                onPressed: isSaving ? null : _saveToFiles,
                icon: isSaving
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_alt_rounded, size: 20),
                label: Text(
                  isSaving ? 'Saving...' : 'Save to Files',
                  style: TextStyle(
                    fontSize: context.responsive(15),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: EdgeInsets.symmetric(
                    vertical: context.responsive(14),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
