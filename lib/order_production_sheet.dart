import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'document_share_data.dart' show sharedOrderMeasurements;
import 'generated/api_schema.dart';
import 'label_requirement.dart';

class OrderProductionStyle {
  OrderProductionStyle(this.lines);

  final List<OrderLineRead> lines;
  int? get id => lines.map((line) => line.styleId).nonNulls.firstOrNull;
  String get code => lines.first.styleCode;
  String get name => lines.first.styleName;

  static List<OrderProductionStyle> fromOrder(OrderRead order) {
    if (order.isVoid == true) return [];
    final lines = order.lines.where(
      (line) =>
          line.specialName?.isNotEmpty != true && line.styleCode.isNotEmpty,
    );
    final styleIds = {
      for (final line in lines)
        if (line.styleId != null) line.styleCode: line.styleId!,
    };
    final styles = <Object, List<OrderLineRead>>{};
    for (final line in lines) {
      final key = line.styleId ?? styleIds[line.styleCode] ?? line.styleCode;
      styles.putIfAbsent(key, () => []).add(line);
    }
    return styles.values.map(OrderProductionStyle.new).toList();
  }
}

typedef _Table = ({
  String title,
  List<String> headings,
  List<double> weights,
  List<List<String>> rows,
  List<Set<int>>? revised,
});

String _value(String? value) =>
    value == null || value.trim().isEmpty ? '—' : value.trim();

String _decimal(String? value) {
  final formatted = _value(value);
  return formatted.contains('.')
      ? formatted
            .replaceFirst(RegExp(r'0+$'), '')
            .replaceFirst(RegExp(r'\.$'), '')
      : formatted;
}

String _day(String timestamp) {
  final date = DateTime.tryParse(timestamp);
  if (date == null || !date.isUtc) return timestamp.split('T').first;
  return date.add(const Duration(hours: 8)).toIso8601String().split('T').first;
}

Iterable<List<T>> _chunks<T>(List<T> items, int count) sync* {
  for (var index = 0; index < items.length; index += count) {
    yield items.sublist(index, math.min(index + count, items.length));
  }
}

/// The sheet contains ordered quantities and production instructions only.
class OrderProductionSheet {
  OrderProductionSheet({
    required this.order,
    required this.style,
    this.specification,
    this.photo,
  });

  final OrderRead order;
  final OrderProductionStyle style;
  final StyleSpecificationRead? specification;
  final Uint8List? photo;

  static const double _width = 1600;
  static const double _margin = 25;
  static const double _pageHeight = 1550;
  static const double _bodyWidth = _width - 2 * _margin;

  Map<String, Map<String, int>> get quantities {
    final byColor = <String, Map<String, int>>{};
    for (final line in style.lines) {
      final bySize = byColor.putIfAbsent(line.color, () => {});
      bySize.update(
        line.size,
        (count) => count + line.quantity,
        ifAbsent: () => line.quantity,
      );
    }
    return byColor;
  }

  List<_Table> _quantityTables(Map<String, Map<String, int>> quantities) {
    final sizes = {
      for (final bySize in quantities.values) ...bySize.keys,
    }.toList();
    int total(Iterable<int> values) =>
        values.fold(0, (sum, value) => sum + value);
    final tables = <_Table>[];
    for (final columns in _chunks(sizes, 5)) {
      for (final colors in _chunks(quantities.keys.toList(), 10)) {
        tables.add((
          title: '下单数量',
          revised: null,
          headings: [
            '颜色',
            ...columns.map(_value),
            if (sizes.length == columns.length) '合计' else '所列合计',
          ],
          weights: [1.45, for (final _ in columns) 1, 1.35],
          rows: [
            for (final color in colors)
              [
                _value(color),
                for (final size in columns)
                  quantities[color]![size]?.toString() ?? '—',
                total(
                  columns.map((size) => quantities[color]![size] ?? 0),
                ).toString(),
              ],
            [
              colors.length == quantities.length &&
                      sizes.length == columns.length
                  ? '统计'
                  : '小计',
              for (final size in columns)
                total(
                  colors.map((color) => quantities[color]![size] ?? 0),
                ).toString(),
              total(
                colors.expand(
                  (color) =>
                      columns.map((size) => quantities[color]![size] ?? 0),
                ),
              ).toString(),
            ],
          ],
        ));
      }
    }
    return tables;
  }

  List<_Table> _dimensionTables() {
    final snapshots = sharedOrderMeasurements(style.lines);
    if (snapshots.isNotEmpty) {
      return [
        for (final snapshot in snapshots)
          ..._savedDimensions(snapshot.table, snapshot.variants),
      ];
    }
    final spec = specification;
    final modern = spec?.sizeTable ?? const [];
    final legacy = spec?.measurements ?? const [];
    final ordered = {for (final line in style.lines) line.size};
    final points =
        <
          ({
            String name,
            String? method,
            String Function(List<String>) tolerance,
            Map<String, String> values,
          })
        >[];
    var stage = '';
    var sizeUnit = spec?.sizeOptions?.unit ?? 'cm';
    if (modern.isNotEmpty) {
      final cells = modern.expand((row) => row.values);
      final before = cells.any((cell) => cell.beforeWash != null);
      final after = cells.any((cell) => cell.afterWash != null);
      stage = before && after
          ? ' · 洗前 / 洗后'
          : before
          ? ' · 洗前'
          : after
          ? ' · 洗后'
          : '';
      for (final row in modern) {
        points.add((
          name: row.point,
          method: row.method,
          tolerance: (_) =>
              row.tolerance == null ? '—' : '±${_decimal(row.tolerance)}',
          values: {
            for (final cell in row.values)
              cell.size: before && after
                  ? '${_decimal(cell.beforeWash)} / ${_decimal(cell.afterWash)}'
                  : _decimal(before ? cell.beforeWash : cell.afterWash),
          },
        ));
      }
    } else {
      sizeUnit = 'cm';
      for (final point in legacy.map((row) => row.point).toSet()) {
        final rows = legacy.where((row) => row.point == point);
        points.add((
          name: point,
          method: null,
          tolerance: (sizes) {
            final measured = rows.where((row) => sizes.contains(row.size));
            final recorded = measured.where((row) => row.tolerance != null);
            final values = recorded
                .map((row) => _decimal(row.tolerance))
                .toSet();
            if (values.isEmpty) return '—';
            if (values.length == 1 && measured.length == recorded.length) {
              return '±${values.single}';
            }
            return recorded
                .map((row) => '${row.size} ±${_decimal(row.tolerance)}')
                .join('\n');
          },
          values: {for (final row in rows) row.size: _decimal(row.value)},
        ));
      }
    }
    final sizes = {
      for (final point in points) ...point.values.keys,
      ...ordered,
    }.toList();
    return [
      for (final columns in _chunks(sizes, 5))
        for (final rows in _chunks(points, 11))
          (
            title: '尺寸表（$sizeUnit$stage）',
            revised: null,
            headings: ['部位名称', '测量方法', ...columns.map(_value), '公差'],
            weights: [1.45, 2.2, for (final _ in columns) 1.05, 1.2],
            rows: [
              for (final point in rows)
                [
                  point.name,
                  _value(point.method),
                  for (final size in columns) point.values[size] ?? '—',
                  point.tolerance(columns),
                ],
            ],
          ),
    ];
  }

  List<_Table> _savedDimensions(
    OrderMeasurementTable table,
    List<String> variants,
  ) {
    final measures = table.editableColumns.toSet();
    final captions = [
      for (final (index, _) in table.headings.indexed)
        if (!measures.contains(index)) index,
    ];
    final scope = variants.take(3).join('、');
    final suffix = variants.length > 3 ? ' 等 ${variants.length} 个规格' : '';
    final result = <_Table>[];
    for (final band in _chunks(table.editableColumns, 4)) {
      final columns = [...captions.take(2), ...band]..sort();
      final values = [
        for (final row in table.rows)
          {for (final edit in row.edits) edit.column: edit.value},
      ];
      result.add((
        title: scope.isEmpty ? table.title : '${table.title} · $scope$suffix',
        headings: [for (final col in columns) table.headings[col]],
        weights: [
          for (final col in columns) measures.contains(col) ? 1.0 : 1.4,
        ],
        rows: [
          for (final (index, row) in table.rows.indexed)
            [
              for (final col in columns)
                _value(values[index][col] ?? row.values[col]),
            ],
        ],
        revised: [
          for (final row in values)
            {
              for (final (index, col) in columns.indexed)
                if (row.containsKey(col)) index,
            },
        ],
      ));
    }
    return result;
  }

  String _accessories(Set<String> colors) {
    final accessories = specification?.bom.where(
      (line) =>
          (line.usageCategory == 'accessory' ||
              (line.usageCategory?.isNotEmpty != true &&
                  line.materialType == 'accessory')) &&
          (line.garmentColor?.isNotEmpty != true ||
              colors.contains(line.garmentColor)),
    );
    return accessories?.map((line) => line.materialName).toSet().join('、') ??
        '';
  }

  List<String> _requirements(String accessories) {
    final labels = {
      for (final line in style.lines)
        _value(line.labelOverride ?? order.labelRequirement),
    };
    final label = labels.length > 1 ? '按规格' : labels.single;
    final statuses = labels
        .map(
          (value) => switch (value) {
            '—' => '—',
            defaultLabelRequirement => '否',
            _ => '是',
          },
        )
        .toSet();
    return [
      statuses.length > 1 ? '按规格' : statuses.single,
      label,
      style.lines.first.independentPackaging == true ? '是' : '否',
      '—',
      '—',
      '—',
      accessories.characters.length > 40 ? '见生产备注' : _value(accessories),
      '—',
    ];
  }

  List<List<String>> _notes(String accessories) {
    final profile = specification?.profile;
    final care = specification?.careLabel;
    final notes = <List<String>>[];
    void add(String label, String? note) {
      if (note?.trim().isNotEmpty != true) return;
      final lines = note!.trim().split(String.fromCharCode(10));
      for (final (index, part)
          in _chunks(lines, 12)
              .expand(
                (lines) => _chunks(
                  lines.join(String.fromCharCode(10)).characters.toList(),
                  325,
                ),
              )
              .indexed) {
        notes.add([index == 0 ? label : '$label（续）', part.join()]);
      }
    }

    add('整单备注', order.notes);
    if (accessories.characters.length > 40) add('辅料', accessories);
    for (final field in [
      (
        name: '定标要求',
        get: (OrderLineRead line) =>
            line.labelOverride ?? order.labelRequirement,
      ),
      (
        name: '踩洗唛',
        get: (OrderLineRead line) =>
            line.sewWashLabel == null ? null : (line.sewWashLabel! ? '是' : '否'),
      ),
      (name: '本款类型', get: (OrderLineRead line) => line.orderType?.label),
      (name: '尺寸要求', get: (OrderLineRead line) => line.sizeRequirements),
      (name: '本款要求', get: (OrderLineRead line) => line.otherRequirements),
      (name: '明细备注', get: (OrderLineRead line) => line.notes),
    ]) {
      final specifications = <String, Set<String>>{};
      for (final line in style.lines) {
        final value = field.get(line)?.trim();
        if (value == null || value.isEmpty) continue;
        specifications
            .putIfAbsent(value, () => {})
            .add('${line.color} / ${line.size}');
      }
      if (field.name == '定标要求' && specifications.length <= 1) continue;
      for (final entry in specifications.entries) {
        add(field.name, '${entry.value.join('、')}\n${entry.key}');
      }
    }
    add('工艺要求', profile?.processInstructions);
    add('洗水工艺', profile?.washProcess);
    add('注意事项', profile?.precautions);
    add('款式备注', profile?.remark);
    add('洗唛内容', care?.care);
    add('洗唛备注', care?.remark);
    return notes;
  }

  Future<List<Uint8List>> render() async {
    if (style.lines.isEmpty) throw StateError('没有可导出的成衣明细。');
    ui.Image? styleImage;
    if (photo != null) {
      final codec = await ui.instantiateImageCodec(
        photo!,
        targetWidth: 480,
        allowUpscaling: false,
      );
      try {
        styleImage = (await codec.getNextFrame()).image;
      } finally {
        codec.dispose();
      }
    }
    try {
      final quantities = this.quantities;
      final quantityTables = _quantityTables(quantities);
      final dimensions = _dimensionTables();
      final accessories = _accessories(quantities.keys.toSet());
      final requirementTable = (
        title: '定标包装及工艺要求',
        revised: null,
        headings: ['是否定标', '定标要求', '件包', '洗唛客供', '车标方式', '整烫要求', '辅料', '检测织片'],
        weights: [1.0, 1.4, 0.7, 1.0, 1.0, 1.0, 1.6, 1.0],
        rows: [_requirements(accessories)],
      );
      const start = 144.0;
      const productX = 276.0;
      const productWidth = 518.0;
      const dimensionX = 810.0;
      const dimensionWidth = _width - dimensionX - _margin;
      final measure = _SheetCanvas(null);
      double product(_SheetCanvas page) => page.product(
        productX,
        start,
        productWidth,
        style.name,
        quantities.keys.toList(),
        styleImage,
      );
      final quantityTop = product(measure) + 16;
      final (firstQuantity, moreQuantity) = measure.split(
        quantityTables.first,
        productWidth,
        1120 - quantityTop,
      );
      final (firstDimensions, moreDimensions) = dimensions.isEmpty
          ? (null, null)
          : measure.split(dimensions.first, dimensionWidth, 1120 - start);
      double drawOverview(_SheetCanvas page) {
        final factsBottom = page.facts(_margin, start, 235, {
          '款号': style.code,
          '客户': order.customerName,
          '下单日期': _day(order.confirmedAt),
          '交货日期': style.lines.first.styleDueDate ?? order.dueDate,
          '订货总数':
              '${style.lines.fold(0, (count, line) => count + line.quantity)} 件',
        });
        product(page);
        final quantitiesBottom = page.table(
          productX,
          quantityTop,
          productWidth,
          firstQuantity,
        );
        final dimensionsBottom = firstDimensions == null
            ? page.emptyPanel(
                dimensionX,
                start,
                dimensionWidth,
                '尺寸表',
                '款式档案未录入尺寸',
              )
            : page.table(dimensionX, start, dimensionWidth, firstDimensions);
        return [
          factsBottom,
          quantitiesBottom,
          dimensionsBottom,
        ].reduce(math.max);
      }

      final overviewBottom = drawOverview(measure);
      final firstLimit = math.max(_pageHeight, overviewBottom + 48);
      final pages = <List<({double y, _Table table})>>[[]];
      var top = overviewBottom + 22;
      void addTable(_Table table) {
        var remaining = table.rows;
        var revised = table.revised;
        while (remaining.isNotEmpty) {
          final height = pages.length == 1 ? firstLimit : _pageHeight;
          final available = height - 48 - top;
          var space = measure.table(0, 0, _bodyWidth, (
            title: table.title,
            headings: table.headings,
            weights: table.weights,
            rows: <List<String>>[],
            revised: null,
          ));
          var count = 0;
          for (final row in remaining) {
            space += measure.row(0, 0, _bodyWidth, table.weights, row);
            if (space > available) break;
            count++;
          }
          if (count == 0 && top != start) {
            pages.add([]);
            top = start;
            continue;
          }
          // A single very tall row gets its own image without cropping.
          if (count == 0) count = 1;
          final part = (
            title: table.title,
            headings: table.headings,
            weights: table.weights,
            rows: remaining.take(count).toList(),
            revised: revised?.take(count).toList(),
          );
          pages.last.add((y: top, table: part));
          top = measure.table(0, top, _bodyWidth, part) + 16;
          remaining = remaining.skip(count).toList();
          revised = revised?.skip(count).toList();
        }
      }

      addTable(requirementTable);
      final notes = _notes(accessories);
      addTable((
        title: '生产备注',
        revised: null,
        headings: ['项目', '内容'],
        weights: [1.0, 5.2],
        rows: notes.isEmpty
            ? [
                ['备注', '—'],
              ]
            : notes,
      ));
      for (final table in [
        ?moreQuantity,
        ...quantityTables.skip(1),
        ?moreDimensions,
        ...dimensions.skip(1),
      ]) {
        addTable(table);
      }

      final images = <Uint8List>[];
      for (final (index, tables) in pages.indexed) {
        final end = tables.isEmpty
            ? overviewBottom
            : measure.table(0, tables.last.y, _bodyWidth, tables.last.table);
        final height = math.max(index == 0 ? 1128 : 500, (end + 58).ceil());
        final recorder = ui.PictureRecorder();
        final page = _SheetCanvas(
          Canvas(recorder)..drawColor(Colors.white, BlendMode.src),
        );
        page.header(_width, order.code, style.code);
        if (index == 0) drawOverview(page);
        for (final item in tables) {
          page.table(_margin, item.y, _bodyWidth, item.table);
        }
        if (pages.length > 1) {
          page.text(
            '${index + 1} / ${pages.length}',
            _margin,
            height - 36,
            _bodyWidth,
            size: 19,
            align: TextAlign.right,
          );
        }
        final picture = recorder.endRecording();
        try {
          final image = await picture.toImage(_width.toInt(), height);
          try {
            final png = await image.toByteData(format: ui.ImageByteFormat.png);
            if (png == null) throw StateError('无法生成工艺单图片。');
            images.add(
              png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes),
            );
          } finally {
            image.dispose();
          }
        } finally {
          picture.dispose();
        }
      }
      return images;
    } finally {
      styleImage?.dispose();
    }
  }
}

class _SheetCanvas {
  _SheetCanvas(this.canvas);
  final Canvas? canvas;

  static const _ink = Color(0xff181b1d);
  static const _banner = Color(0xff303438);
  static const _edge = Color(0xffc2c6ca);
  static const _muted = Color(0xff575c61);
  static const _shade = Color(0xfff0f1f3);
  static const _red = Color(0xffb92823);

  void block(
    double x,
    double y,
    double width,
    double height,
    Color fill, {
    bool stroke = false,
    double radius = 0,
  }) {
    final box = RRect.fromRectAndRadius(
      Rect.fromLTWH(x, y, width, height),
      Radius.circular(radius),
    );
    final paint = Paint()..color = fill;
    canvas?.drawRRect(box, paint);
    if (stroke) {
      canvas?.drawRRect(
        box,
        paint
          ..color = _edge
          ..style = PaintingStyle.stroke,
      );
    }
  }

  TextPainter _layout(
    String value,
    double width,
    double size,
    bool bold,
    Color ink,
    TextAlign align,
  ) => TextPainter(
    text: TextSpan(
      text: value,
      style: TextStyle(
        fontFamily: 'Noto Sans SC',
        fontSize: size,
        color: ink,
        height: 1.24,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      ),
    ),
    textDirection: TextDirection.ltr,
    textAlign: align,
  )..layout(minWidth: width, maxWidth: width);

  double measureText(
    String value,
    double width, {
    double size = 21,
    bool bold = false,
  }) {
    final painter = _layout(value, width, size, bold, _ink, TextAlign.left);
    final height = painter.height;
    painter.dispose();
    return height;
  }

  void text(
    String value,
    double x,
    double y,
    double width, {
    double size = 21,
    bool bold = false,
    Color ink = _ink,
    TextAlign align = TextAlign.left,
    double? centerIn,
  }) {
    final surface = canvas;
    if (surface == null) return;
    final painter = _layout(value, width, size, bold, ink, align);
    final top = centerIn == null ? y : y + (centerIn - painter.height) / 2;
    painter.paint(surface, Offset(x, top));
    painter.dispose();
  }

  void header(double width, String order, String style) {
    final center = width / 2;
    block(151, 56, 220, 1.5, _edge);
    block(width - 371, 56, 220, 1.5, _edge);
    text(
      '服装生产订单 / 尺寸工艺单',
      center - 435,
      15,
      870,
      size: 55,
      bold: true,
      align: TextAlign.center,
    );
    text(
      '客户订单 $order   ·   款号 $style',
      60,
      91,
      width - 120,
      size: 23,
      ink: _muted,
      align: TextAlign.center,
    );
  }

  void banner(String title, double x, double y, double width) {
    block(x, y, width, 46, _banner, radius: 7);
    text(
      title,
      x + 19,
      y,
      width - 38,
      size: 25,
      bold: true,
      ink: Colors.white,
      centerIn: 46,
    );
  }

  double facts(double x, double y, double width, Map<String, String?> values) {
    banner('基本信息', x, y, width);
    var top = y + 46;
    for (final entry in values.entries) {
      final labelHeight = measureText(entry.key, width - 38, size: 19);
      final valueHeight = measureText(
        _value(entry.value),
        width - 38,
        size: 30,
        bold: true,
      );
      final height = math.max(82.0, labelHeight + valueHeight + 24);
      final due = entry.key == '交货日期';
      block(
        x,
        top,
        width,
        height,
        due ? const Color(0xfffcf2f1) : Colors.white,
        stroke: true,
      );
      text(entry.key, x + 19, top + 9, width - 38, size: 19, ink: _muted);
      text(
        _value(entry.value),
        x + 19,
        top + labelHeight + 12,
        width - 38,
        size: 30,
        bold: true,
        ink: due ? _red : _ink,
      );
      top += height;
    }
    return top;
  }

  double product(
    double x,
    double y,
    double width,
    String name,
    List<String> colors,
    ui.Image? image,
  ) {
    banner('产品信息', x, y, width);
    const photoWidth = 285.0;
    const photoHeight = 220.0;
    final palette = [
      ...colors.take(6).map(_value),
      if (colors.length > 6) '其余颜色见数量表',
    ].join('\n');
    final nameHeight = math.max(
      33.0,
      measureText(_value(name), width - 24, size: 21, bold: true) + 8,
    );
    final top = y + 46;
    block(x, top, width, nameHeight, _shade, stroke: true);
    text(
      _value(name),
      x + 12,
      top,
      width - 24,
      size: 21,
      bold: true,
      centerIn: nameHeight,
    );
    final photoTop = top + nameHeight;
    final paletteWidth = width - photoWidth;
    final paletteHeight = measureText(palette, paletteWidth - 32, size: 20);
    final height = math.max(photoHeight, paletteHeight + 55);
    block(x, photoTop, photoWidth, height, Colors.white, stroke: true);
    block(
      x + photoWidth,
      photoTop,
      paletteWidth,
      height,
      Colors.white,
      stroke: true,
    );
    text(
      '颜色',
      x + photoWidth + 16,
      photoTop + 12,
      paletteWidth - 32,
      size: 21,
      bold: true,
    );
    text(
      palette,
      x + photoWidth + 16,
      photoTop + 46,
      paletteWidth - 32,
      size: 20,
    );
    if (image == null) {
      text(
        '暂无款式图',
        x + 12,
        photoTop,
        photoWidth - 24,
        ink: _muted,
        align: TextAlign.center,
        centerIn: height,
      );
    } else if (canvas case final c?) {
      final r = Rect.fromLTWH(
        x + 10,
        photoTop + 10,
        photoWidth - 20,
        height - 20,
      );
      final size = Size(image.width.toDouble(), image.height.toDouble());
      final fit = applyBoxFit(BoxFit.contain, size, r.size);
      c.drawImageRect(
        image,
        Offset.zero & size,
        Alignment.center.inscribe(fit.destination, r),
        Paint()..filterQuality = FilterQuality.medium,
      );
    }
    return photoTop + height;
  }

  double emptyPanel(
    double x,
    double y,
    double width,
    String title,
    String message,
  ) {
    banner(title, x, y, width);
    block(x, y + 46, width, 110, Colors.white, stroke: true);
    text(message, x + 20, y + 46, width - 40, ink: _muted, centerIn: 110);
    return y + 156;
  }

  (_Table, _Table?) split(_Table table, double width, double availableHeight) {
    if (this.table(0, 0, width, table) <= availableHeight) return (table, null);
    var used =
        46 + row(0, 0, width, table.weights, table.headings, heading: true);
    var count = 0;
    for (final values in table.rows) {
      used += row(0, 0, width, table.weights, values);
      if (count > 0 && used > availableHeight) break;
      count++;
    }
    _Table part(int start, int end) => (
      title: table.title,
      headings: table.headings,
      weights: table.weights,
      rows: table.rows.sublist(start, end),
      revised: table.revised?.sublist(start, end),
    );
    return (
      part(0, count),
      count == table.rows.length ? null : part(count, table.rows.length),
    );
  }

  double table(double x, double y, double width, _Table table) {
    banner(table.title, x, y, width);
    var top = y + 46;
    top += row(x, top, width, table.weights, table.headings, heading: true);
    for (final (index, values) in table.rows.indexed) {
      top += row(
        x,
        top,
        width,
        table.weights,
        values,
        shaded: index.isOdd,
        revised: table.revised?[index] ?? const {},
      );
    }
    return top;
  }

  double row(
    double x,
    double y,
    double width,
    List<double> weights,
    List<String> values, {
    bool heading = false,
    bool shaded = false,
    Set<int> revised = const {},
  }) {
    final sum = weights.reduce((a, b) => a + b);
    final widths = weights.map((weight) => width * weight / sum).toList();
    final heights = [
      for (final (index, value) in values.indexed)
        measureText(value, widths[index] - 18, bold: heading || index == 0),
    ];
    final height = math.max(42.0, heights.reduce(math.max) + 14);
    if (canvas == null) return height;
    var left = x;
    for (final (index, value) in values.indexed) {
      final cellWidth = widths[index];
      block(
        left,
        y,
        cellWidth,
        height,
        heading || shaded ? _shade : Colors.white,
        stroke: true,
      );
      text(
        value,
        left + 9,
        y,
        cellWidth - 18,
        bold: heading || index == 0,
        ink: revised.contains(index) ? _red : _ink,
        align: !heading && value.length > 18
            ? TextAlign.left
            : TextAlign.center,
        centerIn: height,
      );
      left += cellWidth;
    }
    return height;
  }
}
