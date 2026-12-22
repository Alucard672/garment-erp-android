import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'dispatch_share_data.dart';
import 'sales_theme.dart';

const _rowsPerPage = 4;
const _width = 360.0;
const _margin = 16.0;
const _contentWidth = _width - _margin * 2;
const _scale = 3;
const _rowHeight = 108.0;
const _rowGap = 8.0;

List<List<DispatchShareRow>> paginateDispatchImageRows(
  List<DispatchShareRow> rows,
) => [
  for (var start = 0; start < rows.length; start += _rowsPerPage)
    rows.sublist(start, math.min(start + _rowsPerPage, rows.length)),
];

/// Uses the same selected rows and authorized thumbnails as the Excel preview.
Future<List<Uint8List>> renderDispatchShareImages(
  DispatchShareData data,
  Map<int, Uint8List> thumbnails,
) async {
  final pages = paginateDispatchImageRows(data.rows);
  final output = <Uint8List>[];
  for (final (index, rows) in pages.indexed) {
    final decoded = <Uint8List, ui.Image>{};
    try {
      for (final row in rows) {
        final bytes = thumbnails[row.line.orderLineId];
        if (bytes == null || decoded.containsKey(bytes)) continue;
        final codec = await ui.instantiateImageCodec(bytes);
        try {
          decoded[bytes] = (await codec.getNextFrame()).image;
        } finally {
          codec.dispose();
        }
      }

      final recorder = ui.PictureRecorder();
      final pen = _ImagePage(Canvas(recorder)..scale(_scale.toDouble()));
      var y = pen.header(data, index + 1, pages.length);
      for (final row in rows) {
        pen.detail(y, row, decoded[thumbnails[row.line.orderLineId]]);
        y += _rowHeight + _rowGap;
      }
      final footer = math.max(y + 2, 382.0);
      pen.footer(footer, index + 1, pages.length);
      final picture = recorder.endRecording();
      try {
        final image = await picture.toImage(
          (_width * _scale).round(),
          ((footer + 35) * _scale).ceil(),
        );
        try {
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          if (bytes == null) throw StateError('无法生成欠单图片');
          output.add(
            bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
          );
        } finally {
          image.dispose();
        }
      } finally {
        picture.dispose();
      }
    } finally {
      for (final image in decoded.values) {
        image.dispose();
      }
    }
  }
  return output;
}

class _ImagePage {
  _ImagePage(this.canvas) {
    canvas.drawColor(salesCanvas, BlendMode.src);
  }

  final Canvas canvas;

  double header(DispatchShareData data, int page, int pageCount) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, _width, 4),
      Paint()..color = salesPrimary,
    );
    _text(
      '欠单明细',
      _margin,
      12,
      _contentWidth,
      size: 13,
      color: salesPrimary,
      bold: true,
    );
    _text(
      '第 $page / $pageCount 张',
      _margin,
      13,
      _contentWidth,
      size: 11,
      color: salesMuted,
      align: TextAlign.right,
    );
    final titleHeight = _text(
      data.customer,
      _margin,
      31,
      _contentWidth,
      size: 21,
      bold: true,
      maxLines: 2,
    );
    final meta = 34 + titleHeight;
    _text(
      '明细查询  ${data.queriedText}  ·  共 ${data.rows.length} 行',
      _margin,
      meta,
      _contentWidth,
      size: 11,
      color: salesMuted,
    );
    final totals = meta + 23;
    _box(Rect.fromLTWH(_margin, totals, _contentWidth, 46), salesTableHeader);
    _quantities(totals + 5, data.ordered, data.pending, data.packed);
    if (data.needsReview) {
      _text(
        '有明细的已加入配货数超过未发数，请核对。',
        _margin,
        totals + 49,
        _contentWidth,
        size: 10,
        color: const Color(0xff963a2b),
      );
    }
    return totals + (data.needsReview ? 68 : 56);
  }

  void detail(double y, DispatchShareRow row, ui.Image? photo) {
    final line = row.line;
    _box(Rect.fromLTWH(_margin, y, _contentWidth, _rowHeight), salesPaper);
    final thumb = Rect.fromLTWH(_margin + 9, y + 8, 55, 55);
    _box(thumb, salesTableHeader);
    if (photo == null) {
      _text(
        '暂无款图',
        thumb.left,
        y + 27,
        thumb.width,
        size: 10,
        color: salesMuted,
        align: TextAlign.center,
      );
    } else {
      canvas.save();
      canvas.clipRRect(
        RRect.fromRectAndRadius(thumb, const Radius.circular(7)),
      );
      canvas.drawImageRect(
        photo,
        Rect.fromLTWH(0, 0, photo.width.toDouble(), photo.height.toDouble()),
        thumb,
        Paint()..filterQuality = FilterQuality.medium,
      );
      canvas.restore();
    }

    const left = _margin + 75;
    const rightWidth = _width - _margin - left - 8;
    _text(
      line.styleCode.isEmpty ? '—' : line.styleCode,
      left,
      y + 7,
      rightWidth,
      size: 16,
      bold: true,
    );
    _text(
      '${line.color.isEmpty ? '—' : line.color}  /  ${line.size.isEmpty ? '—' : line.size}',
      left,
      y + 29,
      rightWidth,
      size: 12,
      color: salesInk,
    );
    _text(
      '订货 ${line.orderDate}   ·   交货 ${line.dueDate ?? '—'}',
      left,
      y + 48,
      rightWidth,
      size: 10.5,
      color: salesMuted,
    );
    _rule(y + 67);
    _quantities(y + 71, line.quantity, line.pending, row.packed);
  }

  void footer(double y, int page, int total) {
    _rule(y);
    if (page < total) {
      _text('下张继续', _margin, y + 9, _contentWidth, size: 11, color: salesMuted);
    }
    _text(
      '$page / $total',
      _margin,
      y + 9,
      _contentWidth,
      size: 11,
      color: salesMuted,
      align: TextAlign.right,
    );
  }

  void _quantities(double y, int ordered, int pending, int packed) {
    const width = _contentWidth / 3;
    for (final (index, metric) in [
      ('订货数', ordered),
      ('未发数', pending),
      ('已加入配货数', packed),
    ].indexed) {
      final x = _margin + index * width;
      final ink = index == 1 ? salesPrimary : salesInk;
      _text(
        '${metric.$2}',
        x,
        y,
        width,
        size: 16,
        color: ink,
        bold: true,
        align: TextAlign.center,
      );
      _text(
        metric.$1,
        x,
        y + 21,
        width,
        size: 10.5,
        color: salesMuted,
        align: TextAlign.center,
      );
    }
  }

  void _rule(double y) => canvas.drawLine(
    Offset(_margin + 8, y),
    Offset(_width - _margin - 8, y),
    Paint()..color = salesLine,
  );

  void _box(Rect rect, Color color) => canvas.drawRRect(
    RRect.fromRectAndRadius(rect, const Radius.circular(8)),
    Paint()..color = color,
  );

  double _text(
    String value,
    double x,
    double y,
    double width, {
    required double size,
    Color color = salesInk,
    bool bold = false,
    int maxLines = 1,
    TextAlign align = TextAlign.left,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          color: color,
          fontFamily: 'Noto Sans SC',
          fontSize: size,
          height: 1.27,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
          fontFeatures: const [ui.FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
      maxLines: maxLines,
      ellipsis: '…',
    )..layout(minWidth: width, maxWidth: width);
    final height = painter.height;
    painter.paint(canvas, Offset(x, y));
    painter.dispose();
    return height;
  }
}
