import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';

/// Parses RFC-4180 CSV text and encodes it as a valid OpenXML `.xlsx` workbook.
Uint8List convertCsvToXlsxBytes(
  String csvContent, {
  String sheetName = 'Statement',
}) {
  final rows = _parseCsvRows(csvContent);
  final safeSheetName = _escapeXml(_sanitizeSheetName(sheetName));

  final contentTypesXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
      '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
      '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
      '</Types>';

  const rootRelsXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
      '</Relationships>';

  final workbookXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
      '<sheets><sheet name="$safeSheetName" sheetId="1" r:id="rId1"/></sheets>'
      '</workbook>';

  const workbookRelsXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
      '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
      '</Relationships>';

  const stylesXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
      '<fonts count="2">'
      '<font><sz val="11"/><name val="Calibri"/></font>'
      '<font><b/><sz val="11"/><name val="Calibri"/></font>'
      '</fonts>'
      '<fills count="2">'
      '<fill><patternFill patternType="none"/></fill>'
      '<fill><patternFill patternType="gray125"/></fill>'
      '</fills>'
      '<borders count="1">'
      '<border><left/><right/><top/><bottom/><diagonal/></border>'
      '</borders>'
      '<cellStyleXfs count="1">'
      '<xf numFmtId="0" fontId="0" fillId="0" borderId="0"/>'
      '</cellStyleXfs>'
      '<cellXfs count="2">'
      '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
      '<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/>'
      '</cellXfs>'
      '<cellStyles count="1">'
      '<cellStyle name="Normal" xfId="0" builtinId="0"/>'
      '</cellStyles>'
      '</styleSheet>';

  final sheetXml = _buildWorksheetXml(rows);

  final archive = Archive();
  void addEntry(String path, String xml) {
    final data = utf8.encode(xml);
    archive.addFile(ArchiveFile(path, data.length, data));
  }

  addEntry('[Content_Types].xml', contentTypesXml);
  addEntry('_rels/.rels', rootRelsXml);
  addEntry('xl/workbook.xml', workbookXml);
  addEntry('xl/_rels/workbook.xml.rels', workbookRelsXml);
  addEntry('xl/styles.xml', stylesXml);
  addEntry('xl/worksheets/sheet1.xml', sheetXml);

  final List<int>? encoded = ZipEncoder().encode(archive);
  if (encoded == null || encoded.isEmpty) {
    throw StateError('Failed to encode XLSX workbook.');
  }
  return Uint8List.fromList(encoded);
}

String _buildWorksheetXml(List<List<String>> rows) {
  final sb = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
    ..write(
      '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">',
    );

  int maxCols = 1;
  for (final row in rows) {
    if (row.length > maxCols) maxCols = row.length;
  }
  final maxRow = rows.isEmpty ? 1 : rows.length;
  final endRef = '${_colLetter(maxCols - 1)}$maxRow';
  sb.write('<dimension ref="A1:$endRef"/>');
  sb.write('<sheetData>');

  for (int r = 0; r < rows.length; r++) {
    final rowNum = r + 1;
    final row = rows[r];
    final styleAttr = r == 0 ? ' s="1"' : '';
    sb.write('<row r="$rowNum">');
    for (int c = 0; c < row.length; c++) {
      final cellRef = '${_colLetter(c)}$rowNum';
      final value = _escapeXml(row[c]);
      sb.write(
        '<c r="$cellRef"$styleAttr t="inlineStr"><is><t>$value</t></is></c>',
      );
    }
    sb.write('</row>');
  }

  sb.write('</sheetData></worksheet>');
  return sb.toString();
}

String _colLetter(int index) {
  var n = index;
  final buf = StringBuffer();
  while (n >= 0) {
    buf.writeCharCode(65 + (n % 26));
    n = (n ~/ 26) - 1;
  }
  return buf.toString().split('').reversed.join();
}

String _sanitizeSheetName(String name) {
  final cleaned = name.replaceAll(RegExp(r'[:\\/?*\[\]]'), ' ').trim();
  if (cleaned.isEmpty) return 'Statement';
  return cleaned.length > 31 ? cleaned.substring(0, 31) : cleaned;
}

String _escapeXml(String input) {
  final stripped = input.replaceAll(
    RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'),
    '',
  );
  return stripped
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');
}

List<List<String>> _parseCsvRows(String input) {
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
