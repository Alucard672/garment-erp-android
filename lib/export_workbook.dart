import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

const _sheet = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
const _office =
    'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
const _drawing =
    'http://schemas.openxmlformats.org/drawingml/2006/spreadsheetDrawing';
const _art = 'http://schemas.openxmlformats.org/drawingml/2006/main';

String _relationships(String entries) =>
    '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">$entries</Relationships>';

String _link(int id, String type, String target) =>
    '<Relationship Id="rId$id" Type="$_office/$type" Target="$target"/>';

final _invalidXml = RegExp(r'[\x00-\x08\x0b\x0c\x0e-\x1f\ufffe\uffff]');

String _row(int index, List<Object> values, {int style = 0, int height = 20}) {
  final cells = StringBuffer();
  for (final (column, value) in values.indexed) {
    final address = '${String.fromCharCode(65 + column)}$index';
    final cellStyle = style == 0 ? '' : ' s="$style"';
    if (value is num && value.isFinite) {
      cells.write('<c r="$address"$cellStyle><v>$value</v></c>');
    } else {
      final text = const HtmlEscape(
        HtmlEscapeMode.element,
      ).convert(value.toString().replaceAll(_invalidXml, ''));
      cells.write(
        '<c r="$address"$cellStyle t="inlineStr"><is><t xml:space="preserve">$text</t></is></c>',
      );
    }
  }
  return '<row r="$index" ht="$height" customHeight="1">$cells</row>';
}

/// Builds the fixed-header workbook used for tabular Android exports.
Uint8List buildExportWorkbook({
  required String name,
  required String title,
  required String subtitle,
  required List<String> columns,
  required List<int> widths,
  required List<({List<Object> values, Uint8List? photo})> entries,
  List<List<Object>> summary = const [],
}) {
  final archive = Archive();
  void xml(String path, String body) => archive.addFile(
    ArchiveFile.string(path, '<?xml version="1.0" encoding="UTF-8"?>$body'),
  );

  final imageLinks = StringBuffer();
  final anchors = StringBuffer();
  final rows = StringBuffer()
    ..write(_row(1, [title], style: 1, height: 28))
    ..write(_row(2, [subtitle]))
    ..write(_row(3, columns, style: 2));
  final imageIds = <Uint8List, int>{};
  var pictureCount = 0;
  for (final (offset, row) in entries.indexed) {
    final index = offset + 4;
    final photo = row.photo;
    rows.write(_row(index, row.values, height: photo == null ? 22 : 57));
    if (photo == null) continue;
    final imageId = imageIds.putIfAbsent(photo, () {
      final id = imageIds.length + 1;
      final name = 'image$id.png';
      archive.addFile(ArchiveFile.bytes('xl/media/$name', photo));
      imageLinks.write(_link(id, 'image', '../media/$name'));
      return id;
    });
    anchors.write(_picture(++pictureCount, imageId, index - 1));
  }
  final last = entries.length + 3;
  for (final (index, row) in summary.indexed) {
    rows.write(_row(last + index + 1, row, style: index == 0 ? 2 : 0));
  }
  final hasImages = anchors.isNotEmpty;

  xml('[Content_Types].xml', '''
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>
  <Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>
  <Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>
  ${hasImages ? '<Default Extension="png" ContentType="image/png"/><Override PartName="/xl/drawings/drawing1.xml" ContentType="application/vnd.openxmlformats-officedocument.drawing+xml"/>' : ''}
</Types>''');
  xml(
    '_rels/.rels',
    _relationships(_link(1, 'officeDocument', 'xl/workbook.xml')),
  );
  xml(
    'xl/_rels/workbook.xml.rels',
    _relationships(
      _link(1, 'worksheet', 'worksheets/sheet1.xml') +
          _link(2, 'styles', 'styles.xml'),
    ),
  );
  xml('xl/workbook.xml', '''
<workbook xmlns="$_sheet" xmlns:r="$_office">
  <sheets><sheet name="$name" sheetId="1" r:id="rId1"/></sheets>
</workbook>''');
  xml('xl/styles.xml', _styles);
  final finalColumn = String.fromCharCode(64 + columns.length);
  xml('xl/worksheets/sheet1.xml', '''
<worksheet xmlns="$_sheet" xmlns:r="$_office">
  <sheetViews><sheetView workbookViewId="0"><pane ySplit="3" topLeftCell="A4" activePane="bottomLeft" state="frozen"/><selection pane="bottomLeft" activeCell="A4" sqref="A4"/></sheetView></sheetViews>
  <cols>${widths.indexed.map((entry) => '<col min="${entry.$1 + 1}" max="${entry.$1 + 1}" width="${entry.$2}" customWidth="1"/>').join()}</cols>
  <sheetData>$rows</sheetData>
  <autoFilter ref="A3:$finalColumn$last"/>
  <mergeCells count="2"><mergeCell ref="A1:${finalColumn}1"/><mergeCell ref="A2:${finalColumn}2"/></mergeCells>
  ${hasImages ? '<drawing r:id="rId1"/>' : ''}
</worksheet>''');
  if (hasImages) {
    xml(
      'xl/worksheets/_rels/sheet1.xml.rels',
      _relationships(_link(1, 'drawing', '../drawings/drawing1.xml')),
    );
    xml(
      'xl/drawings/drawing1.xml',
      '<xdr:wsDr xmlns:xdr="$_drawing" xmlns:a="$_art" xmlns:r="$_office">$anchors</xdr:wsDr>',
    );
    xml(
      'xl/drawings/_rels/drawing1.xml.rels',
      _relationships(imageLinks.toString()),
    );
  }
  return ZipEncoder().encodeBytes(archive);
}

String _picture(int id, int imageId, int row) =>
    '''
<xdr:oneCellAnchor>
  <xdr:from><xdr:col>1</xdr:col><xdr:colOff>38100</xdr:colOff><xdr:row>$row</xdr:row><xdr:rowOff>38100</xdr:rowOff></xdr:from>
  <xdr:ext cx="647700" cy="647700"/>
  <xdr:pic>
    <xdr:nvPicPr><xdr:cNvPr id="$id" name="款式图片 $id"/><xdr:cNvPicPr/></xdr:nvPicPr>
    <xdr:blipFill><a:blip r:embed="rId$imageId"/><a:stretch><a:fillRect/></a:stretch></xdr:blipFill>
    <xdr:spPr><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></xdr:spPr>
  </xdr:pic>
  <xdr:clientData/>
</xdr:oneCellAnchor>''';

const _styles =
    '''
<styleSheet xmlns="$_sheet">
  <fonts count="3"><font><sz val="11"/><name val="Calibri"/></font><font><b/><sz val="16"/><color rgb="FF245344"/><name val="Calibri"/></font><font><b/><sz val="11"/><color rgb="FF245344"/><name val="Calibri"/></font></fonts>
  <fills count="3"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill><fill><patternFill patternType="solid"><fgColor rgb="FFE7EFEA"/><bgColor indexed="64"/></patternFill></fill></fills>
  <borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>
  <cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>
  <cellXfs count="3">
    <xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0" applyAlignment="1"><alignment vertical="center"/></xf>
    <xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1" applyAlignment="1"><alignment vertical="center"/></xf>
    <xf numFmtId="0" fontId="2" fillId="2" borderId="0" xfId="0" applyFont="1" applyFill="1" applyAlignment="1"><alignment vertical="center"/></xf>
  </cellXfs>
  <cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>
</styleSheet>''';
