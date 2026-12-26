import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'display_decimal.dart';
import 'document_share_data.dart';
import 'generated/api_schema.dart';
import 'sales_theme.dart';

const _width = 360.0;
const _margin = 18.0;
const _bodyWidth = _width - 2 * _margin;
const _scale = 3.0;
const _maxHeight = 670.0;
const _minHeight = 450.0;
const _bottom = 18.0;
const _sizesPerBand = 5;
const _colorWidth = 74.0;

typedef _ItemSlice = ({
  ShareItem item,
  List<String> sizes,
  List<String> colors,
  bool continued,
  bool last,
});

class _Page {
  final parts = <_ItemSlice>[];
  double height = 0;
}

typedef _MeasurementPage = ({
  SharedMeasurements measurements,
  List<int> columns,
  List<OrderMeasurementRow> rows,
  double height,
});

extension PhoneShareImage on ShareSheet {
  /// The preview and WeChat use these same PNGs. Photos are borrowed until the
  /// page is encoded, so a long document need not keep every decoded image.
  Future<List<Uint8List>> render({
    Future<Map<ShareItem, ui.Image>> Function(Iterable<ShareItem>)? loadPhotos,
  }) async {
    final pages = _paginate(this);
    final measurements = _paginateMeasurements(this);
    final pageCount = pages.length + measurements.length;
    final result = <Uint8List>[];
    for (var index = 0; index < pageCount; index++) {
      final page = index < pages.length ? pages[index] : null;
      final measurement = page == null
          ? measurements[index - pages.length]
          : null;
      final photos = page == null
          ? null
          : await loadPhotos?.call(page.parts.map((p) => p.item).toSet());
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)..scale(_scale);
      canvas.drawColor(salesPaper, BlendMode.src);
      final pen = _SheetPainter(canvas);
      var y = pen.header(this, index + 1, pageCount);
      if (measurement != null) {
        y += pen.measurementHeader(
          y,
          measurement.measurements,
          measurement.columns,
        );
        for (final row in measurement.rows) {
          y += pen.measurementRow(y, measurement.columns, row);
        }
      } else if (page != null) {
        for (final part in page.parts) {
          y += pen.item(y, part, photos?[part.item]);
        }
        if (items.isEmpty) y += pen.empty(y);
        if (index == pages.length - 1) pen.summary(y, totals);
      }
      final picture = recorder.endRecording();
      try {
        final image = await picture.toImage(
          (_width * _scale).round(),
          ((page?.height ?? measurement!.height) * _scale).ceil(),
        );
        try {
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          if (bytes == null) throw StateError('无法生成单据图片');
          result.add(
            bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
          );
        } finally {
          image.dispose();
        }
      } finally {
        picture.dispose();
      }
    }
    return result;
  }
}

/// Size columns share the remaining width after the color label. Measure each
/// size heading and its longest quantity so an eight-digit count stays intact.
List<List<String>> shareSizeBands(ShareItem item) {
  final sizes = item.sizes;
  if (sizes.isEmpty) return [const []];
  final longest = <String, int>{};
  for (final row in item.quantities.values) {
    for (final entry in row.entries) {
      longest.update(
        entry.key,
        (n) => math.max(n, entry.value.toString().length),
        ifAbsent: () => entry.value.toString().length,
      );
    }
  }
  double widthOf(String label, double size, FontWeight weight) =>
      TextPainter.computeWidth(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontFamily: 'Noto Sans SC',
            fontSize: size,
            fontWeight: weight,
            fontFeatures: const [ui.FontFeature.tabularFigures()],
          ),
        ),
        textDirection: TextDirection.ltr,
      );
  final digit = widthOf('8', 14, FontWeight.w500);
  final bands = <List<String>>[];
  var band = <String>[];
  var widest = 0.0;
  for (final size in sizes) {
    final needed =
        math.max(
          widthOf(_visible(size), 12, FontWeight.w600),
          digit * (longest[size] ?? 1),
        ) +
        5;
    if (band.isNotEmpty &&
        (band.length == _sizesPerBand ||
            math.max(needed, widest) * (band.length + 1) >
                _bodyWidth - _colorWidth)) {
      bands.add(band);
      band = [];
      widest = 0;
    }
    band.add(size);
    widest = math.max(widest, needed);
  }
  return [...bands, band];
}

/// Keep ordinary styles together. Large matrices continue with their own
/// style, color and size headings. Only their final slice carries the subtotal.
List<_Page> _paginate(ShareSheet sheet) {
  const pen = _SheetPainter(null);
  final header = pen.header(sheet, 1, 1);
  final summary = pen.summary(0, sheet.totals);
  final capacity = _maxHeight - header - _bottom;
  final pages = [_Page()];
  var used = 0.0;
  void nextPage() {
    pages.last.height = math.max(_minHeight, header + used + _bottom);
    pages.add(_Page());
    used = 0;
  }

  for (final (index, item) in sheet.items.indexed) {
    final bands = shareSizeBands(item);
    var continued = false;
    for (final (bandIndex, band) in bands.indexed) {
      final colors = [
        for (final row in item.quantities.entries)
          if (band.any(row.value.containsKey)) row.key,
      ];
      final lastBand = bandIndex == bands.length - 1;
      final finalItem = index == sheet.items.length - 1 && lastBand;
      _ItemSlice slice(List<String> rows, bool last) => (
        item: item,
        sizes: band,
        colors: rows,
        continued: continued,
        last: last,
      );

      final full = slice(colors, lastBand);
      final height = pen.item(0, full, null);
      final required = height + (finalItem ? summary : 0);
      if (used > 0 && required > capacity - used && required <= capacity) {
        nextPage();
      }
      if (required <= capacity - used || colors.length <= 1) {
        if (used > 0 && required > capacity - used) nextPage();
        pages.last.parts.add(full);
        used += height;
        continued = true;
        continue;
      }

      var from = 0;
      while (from < colors.length) {
        final base = pen.item(0, slice(const [], false), null);
        var height = base;
        var to = from;
        while (to < colors.length) {
          final row = pen.quantityRow(
            0,
            band,
            item.quantities[colors[to]]!,
            colors[to],
          );
          final last = to == colors.length - 1;
          final tail = last && lastBand ? pen.itemTotal(0, item) : 0.0;
          final reserve = last && finalItem ? summary : 0.0;
          if (used + height + row + tail + reserve > capacity &&
              (to > from || used > 0)) {
            break;
          }
          height += row + tail;
          to++;
        }
        if (to > from) {
          pages.last.parts.add(
            slice(colors.sublist(from, to), lastBand && to == colors.length),
          );
          used += height;
          continued = true;
          from = to;
        }
        if (from < colors.length) nextPage();
      }
    }
  }
  if (sheet.items.isEmpty) used += pen.empty(0);
  pages.last.height = math.max(_minHeight, header + used + summary + _bottom);
  return pages;
}

List<_MeasurementPage> _paginateMeasurements(ShareSheet sheet) {
  const pen = _SheetPainter(null);
  final header = pen.header(sheet, 1, 1);
  final pages = <_MeasurementPage>[];
  for (final measurements in sheet.measurements) {
    final table = measurements.table;
    final identifiers = [
      for (final (index, _) in table.headings.indexed)
        if (!table.editableColumns.contains(index)) index,
    ];
    final values = [
      for (final (index, _) in table.headings.indexed)
        if (table.editableColumns.contains(index)) index,
    ];
    for (var start = 0; start < values.length; start += 3) {
      final columns = [...identifiers, ...values.skip(start).take(3)]..sort();
      final top = header + pen.measurementHeader(0, measurements, columns);
      var height = top;
      var visible = <OrderMeasurementRow>[];
      void finish() {
        if (visible.isEmpty) return;
        pages.add((
          measurements: measurements,
          columns: columns,
          rows: visible,
          height: math.max(_minHeight, height + _bottom),
        ));
        visible = [];
        height = top;
      }

      for (final row in table.rows) {
        final rowHeight = pen.measurementRow(0, columns, row);
        if (height + rowHeight + _bottom > _maxHeight) finish();
        visible.add(row);
        height += rowHeight;
      }
      finish();
    }
  }
  return pages;
}

String _visible(String value) => value.isEmpty ? '—' : value;
String _money(String value) => value == '—' ? value : '¥${displayDecimal(value)}';

class _SheetPainter {
  const _SheetPainter(this.canvas);
  final Canvas? canvas;

  double text(
    String value,
    double x,
    double y,
    double width, {
    double size = 13,
    FontWeight weight = FontWeight.w400,
    Color ink = salesInk,
    TextAlign align = TextAlign.left,
    double spacing = 0,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: 'Noto Sans SC',
          fontSize: size,
          height: 1.28,
          fontWeight: weight,
          color: ink,
          letterSpacing: spacing,
          fontFeatures: const [ui.FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout(minWidth: width, maxWidth: width);
    final h = painter.height;
    if (canvas != null) painter.paint(canvas!, Offset(x, y));
    painter.dispose();
    return h;
  }

  void fill(
    double x,
    double y,
    double width,
    double height,
    Color color, {
    double radius = 0,
  }) {
    canvas?.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, width, height),
        Radius.circular(radius),
      ),
      Paint()..color = color,
    );
  }

  double header(ShareSheet sheet, int page, int pages) {
    // Measure the variable-length document number before painting its background.
    final code = '单号  ${sheet.code}';
    final codeHeight = const _SheetPainter(
      null,
    ).text(code, 0, 0, _bodyWidth, size: 12);
    final bandHeight = 83 + codeHeight;
    fill(0, 0, _width, bandHeight, salesPrimaryPressed);
    fill(_margin, 19, 3, 11, const Color(0xffe1c392), radius: 1);
    text(
      brandName,
      _margin + 9,
      16,
      165,
      size: 12,
      weight: FontWeight.w600,
      ink: salesPaper,
      spacing: 2,
    );
    text(
      '$page / $pages',
      232,
      16,
      _width - 232 - _margin,
      size: 12,
      ink: salesRailForeground,
      align: TextAlign.right,
    );
    text(
      sheet.title,
      _margin,
      37,
      232,
      size: 25,
      weight: FontWeight.w700,
      ink: salesPaper,
    );
    if (sheet.voided) {
      fill(_width - _margin - 54, 43, 54, 22, salesDisabledRow, radius: 4);
      text(
        '已作废',
        _width - _margin - 54,
        46,
        54,
        size: 12,
        weight: FontWeight.w600,
        ink: salesWarning,
        align: TextAlign.center,
      );
    }
    text(code, _margin, 72, _bodyWidth, size: 12, ink: salesRailForeground);
    var y = bandHeight + 11;
    for (final entry in sheet.details.entries.where(
      (e) => e.value.isNotEmpty,
    )) {
      y += pair(y, entry.key, entry.value) + 4;
    }
    y += 7;
    fill(_margin, y, _bodyWidth, 1, salesLineStrong);
    return y + 5;
  }

  double pair(
    double y,
    String label,
    String value, {
    double inset = 0,
    bool strong = false,
  }) {
    final x = _margin + inset;
    final key = text(label, x, y, 74, size: 12, ink: salesMuted);
    final val = text(
      value,
      x + 78,
      y - (strong ? 2 : 0),
      _bodyWidth - 78 - 2 * inset,
      size: strong ? 16 : 13,
      weight: strong ? FontWeight.w700 : FontWeight.w500,
      ink: strong ? salesPrimaryPressed : salesInk,
      align: TextAlign.right,
    );
    return math.max(key, val);
  }

  double item(double y, _ItemSlice part, ui.Image? image) {
    final start = y;
    final item = part.item;
    y += 12;
    final picture = item.styleId != null || item.styleCode.isNotEmpty;
    final x = _margin + (picture ? 73 : 0);
    final w = _width - _margin - x;
    if (picture && canvas != null) photo(y, image);
    final title = _visible(item.title) + (part.continued ? '（续）' : '');
    var info = text(title, x, y, w, size: 18, weight: FontWeight.w700);
    if (item.subtitle.isNotEmpty) {
      info += 2 + text(item.subtitle, x, y + info + 2, w, size: 13);
    }
    if (item.unitPrice case final price?) {
      info +=
          4 +
          text(
            '单价  ${_money(price)}',
            x,
            y + info + 4,
            w,
            size: 12,
            ink: salesMuted,
          );
    }
    y += math.max(picture ? 64.0 : 0.0, info) + 8;
    for (final entry in item.details.entries) {
      y += pair(y, entry.key, entry.value) + 3;
    }
    if (part.sizes.isNotEmpty) {
      y += quantityRow(y, part.sizes, null, '颜色');
      for (final color in part.colors) {
        y += quantityRow(y, part.sizes, item.quantities[color]!, color);
      }
    }
    if (part.last) y += itemTotal(y, item);
    fill(_margin, y + 4, _bodyWidth, 0.7, salesLine);
    return y + 5 - start;
  }

  double measurementHeader(
    double y,
    SharedMeasurements data,
    List<int> columns,
  ) {
    final start = y;
    y += 12;
    y +=
        4 +
        text(
          '${data.styleCode} · ${data.table.title}',
          _margin,
          y,
          _bodyWidth,
          size: 16,
          weight: FontWeight.w700,
        );
    if (data.variants.isNotEmpty) {
      final scope = data.variants.take(4).join('、');
      final suffix = data.variants.length > 4
          ? ' 等 ${data.variants.length} 个规格'
          : '';
      y +=
          6 +
          text(
            '$scope$suffix',
            _margin,
            y,
            _bodyWidth,
            size: 11,
            ink: salesMuted,
          );
    }
    y += _measurementGridRow(y, [
      for (final col in columns)
        (value: data.table.headings[col], revised: false),
    ], heading: true);
    return y - start;
  }

  double measurementRow(double y, List<int> columns, OrderMeasurementRow row) {
    final edits = {for (final edit in row.edits) edit.column: edit.value};
    return _measurementGridRow(y, [
      for (final col in columns)
        (value: edits[col] ?? row.values[col], revised: edits.containsKey(col)),
    ]);
  }

  double _measurementGridRow(
    double y,
    List<({String value, bool revised})> cells, {
    bool heading = false,
  }) {
    final width = _bodyWidth / cells.length;
    final font = heading ? 12.0 : 13.0;
    final weight = heading ? FontWeight.w600 : FontWeight.w400;
    var height = 26.0;
    for (final cell in cells) {
      height = math.max(
        height,
        10 +
            const _SheetPainter(null).text(
              _visible(cell.value),
              0,
              0,
              width - 10,
              size: font,
              weight: weight,
            ),
      );
    }
    if (heading) fill(_margin, y, _bodyWidth, height, salesTableHeader);
    for (final (i, cell) in cells.indexed) {
      final x = _margin + i * width;
      text(
        _visible(cell.value),
        x + 5,
        y + 5,
        width - 10,
        size: font,
        weight: cell.revised ? FontWeight.w600 : weight,
        ink: cell.revised ? const Color(0xffb92823) : salesInk,
      );
      if (i > 0) fill(x, y, .6, height, salesLine);
    }
    fill(_margin, y + height - .7, _bodyWidth, .7, salesLine);
    return height;
  }

  void photo(double y, ui.Image? image) {
    final rect = Rect.fromLTWH(_margin, y, 64, 64);
    final clip = RRect.fromRectAndRadius(rect, const Radius.circular(6));
    canvas!.drawRRect(clip, Paint()..color = salesTableHeader);
    if (image == null) {
      // A simple picture icon is also legible on engines without icon fonts.
      final pen = Paint()
        ..color = salesInputOutline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3;
      final x = rect.center.dx;
      canvas!.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x - 10, y + 13, 20, 16),
          const Radius.circular(2),
        ),
        pen,
      );
      canvas!.drawPath(
        Path()
          ..moveTo(x - 9, y + 26)
          ..lineTo(x - 3, y + 20)
          ..lineTo(x + 1, y + 24)
          ..lineTo(x + 5, y + 21)
          ..lineTo(x + 9, y + 26),
        pen,
      );
      text(
        '暂无款图',
        _margin,
        y + 35,
        64,
        size: 10,
        ink: salesMuted,
        align: TextAlign.center,
      );
      return;
    }
    canvas!.save();
    canvas!.clipRRect(clip);
    paintImage(
      canvas: canvas!,
      rect: rect,
      image: image,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
    );
    canvas!.restore();
  }

  // null quantities denotes the size headings; absent SKU and actual zero
  // intentionally have different representations in the body.
  double quantityRow(
    double y,
    List<String> sizes,
    Map<String, int>? quantities,
    String color,
  ) {
    final heading = quantities == null;
    final cellWidth = (_bodyWidth - _colorWidth) / sizes.length;
    double cells(_SheetPainter pen, double top) {
      var h = pen.text(
        _visible(color),
        _margin + 8,
        top,
        _colorWidth - 12,
        size: 12,
        weight: heading ? FontWeight.w600 : FontWeight.w500,
        ink: heading ? salesPrimary : salesInk,
      );
      for (final (i, size) in sizes.indexed) {
        final label = heading
            ? _visible(size)
            : quantities[size]?.toString() ?? '—';
        h = math.max(
          h,
          pen.text(
            label,
            _margin + _colorWidth + i * cellWidth + 2,
            top,
            cellWidth - 4,
            size: heading ? 12 : 14,
            weight: heading ? FontWeight.w600 : FontWeight.w500,
            ink: heading
                ? salesPrimary
                : (quantities.containsKey(size) ? salesInk : salesPlaceholder),
            align: TextAlign.center,
          ),
        );
      }
      return h;
    }

    final height = cells(const _SheetPainter(null), 0) + 10;
    if (canvas != null) {
      if (heading) {
        fill(_margin, y, _bodyWidth, height, salesTableHeader, radius: 3);
      }
      cells(this, y + 5);
      if (!heading) fill(_margin, y + height - 0.6, _bodyWidth, 0.6, salesLine);
    }
    return height;
  }

  double itemTotal(double y, ShareItem item) {
    final subtotal = item.subtotal;
    final quantity = text(
      '数量  ${item.quantityText}',
      _margin,
      y + 5,
      subtotal == null ? _bodyWidth : 136,
      size: 13,
      weight: FontWeight.w500,
    );
    final amount = subtotal == null
        ? 0.0
        : text(
            '小计  ${_money(subtotal)}',
            _margin + 140,
            y + 4,
            _bodyWidth - 140,
            size: 14,
            weight: FontWeight.w600,
            ink: salesPrimaryPressed,
            align: TextAlign.right,
          );
    return 9 + math.max(quantity, amount);
  }

  double empty(double y) =>
      text(
        '暂无明细',
        _margin,
        y + 18,
        _bodyWidth,
        ink: salesMuted,
        align: TextAlign.center,
      ) +
      36;

  double summary(double y, Map<String, String> totals) {
    if (totals.isEmpty) return 0;
    double rows(_SheetPainter pen) {
      var top = y + 24;
      for (final entry in totals.entries) {
        final main =
            entry.key == '本单应收' ||
            (entry.key == totals.keys.first && !totals.containsKey('本单应收'));
        top +=
            pen.pair(top, entry.key, entry.value, inset: 12, strong: main) + 5;
      }
      return top - y + 4;
    }

    final height = rows(const _SheetPainter(null));
    if (canvas != null) {
      fill(
        _margin,
        y + 11,
        _bodyWidth,
        height - 11,
        salesTableHeader,
        radius: 6,
      );
      rows(this);
    }
    return height;
  }
}
