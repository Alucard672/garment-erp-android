import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'design_system/components/quantity_keys.dart';
import 'generated/api_schema.dart';
import 'sales_theme.dart';

/// Read-only axes stay in place while the editable SKU area scrolls.
class OrderSkuMatrix extends StatefulWidget {
  const OrderSkuMatrix({
    super.key,
    required this.skus,
    required this.quantities,
    required this.active,
    required this.onChanged,
    required this.onSelect,
    required this.onDone,
    this.onTouch,
    this.autofocus = false,
    this.compactAxes = false,
  });

  final List<Sku> skus;
  final Map<int, int> quantities;
  final Sku active;
  final void Function(int, int) onChanged;
  final ValueChanged<Sku> onSelect;
  final VoidCallback onDone;
  final VoidCallback? onTouch;
  final bool autofocus;
  final bool compactAxes;

  @override
  State<OrderSkuMatrix> createState() => OrderSkuMatrixState();
}

class OrderSkuMatrixState extends State<OrderSkuMatrix> {
  final _horizontal = ScrollController();
  final _fields = <int, TextEditingController>{};
  final _nodes = <int, FocusNode>{};
  late final _colors = widget.skus.map((sku) => sku.color).toSet().toList();
  late final _sizes = widget.skus.map((sku) => sku.size).toSet().toList();
  late final _cells = {
    for (final sku in widget.skus) (sku.color, sku.size): sku,
  };
  late final _sequence = [
    for (final color in _colors)
      for (final size in _sizes) ?_cells[(color, size)],
  ];
  bool _replace = true;
  bool isLast(Sku sku) => sku.id == _sequence.last.id;

  @override
  void dispose() {
    for (final node in _nodes.values) {
      node.dispose();
    }
    for (final field in _fields.values) {
      field.dispose();
    }
    _horizontal.dispose();
    super.dispose();
  }

  void _select(Sku sku) {
    _replace = true;
    final field = _fields[sku.id]!;
    field.selection = TextSelection(
      baseOffset: 0,
      extentOffset: field.text.length,
    );
    widget.onSelect(sku);
  }

  void focusActive() {
    _nodes[widget.active.id]?.requestFocus();
    _select(widget.active);
  }

  void _move(Sku sku, int step, {bool vertical = false}) {
    final sequence = vertical
        ? _sequence.where((s) => s.size == sku.size).toList()
        : _sequence;
    final next = sequence.indexWhere((s) => s.id == sku.id) + step;
    if (next >= 0 && next < sequence.length) {
      _nodes[sequence[next].id]?.requestFocus();
    } else if (!vertical && next >= sequence.length) {
      FocusScope.of(context).unfocus();
      widget.onDone();
    }
  }

  FocusNode _focusNode(Sku sku) => _nodes.putIfAbsent(sku.id, () {
    final node = FocusNode(
      onKeyEvent: (_, event) {
        if (event is KeyUpEvent) return KeyEventResult.ignored;
        switch (event.logicalKey) {
          case LogicalKeyboardKey.arrowRight:
          case LogicalKeyboardKey.enter:
          case LogicalKeyboardKey.numpadEnter:
            _move(sku, 1);
          case LogicalKeyboardKey.arrowLeft:
            _move(sku, -1);
          case LogicalKeyboardKey.arrowDown:
            _move(sku, 1, vertical: true);
          case LogicalKeyboardKey.arrowUp:
            _move(sku, -1, vertical: true);
          default:
            return KeyEventResult.ignored;
        }
        return KeyEventResult.handled;
      },
    );
    node.addListener(() {
      if (!mounted || !node.hasFocus) return;
      _select(sku);
      final target = node.context;
      if (target != null) Scrollable.ensureVisible(target, alignment: .5);
    });
    return node;
  });

  void press(String key) {
    final sku = widget.active;
    if (key == '下一格' || key == '完成') {
      _move(sku, 1);
      return;
    }
    final current = widget.quantities[sku.id] ?? 0;
    final next = switch (key) {
      '退格' => current ~/ 10,
      '清空' => 0,
      '-1' => math.max(0, current - 1),
      '+1' => current + 1,
      _ => (_replace ? 0 : current * 10) + int.parse(key),
    };
    if (next > 99999999) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('数量最多为 8 位。')));
      return;
    }
    final text = next == 0 ? '' : '$next';
    _fields[sku.id]!.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    _replace = false;
    widget.onChanged(sku.id, next);
  }

  Widget _quantity(Sku sku) {
    final selected = sku.id == widget.active.id;
    final quantity = widget.quantities[sku.id] ?? 0;
    final field = _fields.putIfAbsent(
      sku.id,
      () => TextEditingController(text: quantity == 0 ? '' : '$quantity'),
    );
    return Semantics(
      key: ValueKey(sku.id),
      label: '${sku.color} ${sku.size} 数量',
      selected: selected,
      child: Container(
        margin: const EdgeInsets.all(3),
        foregroundDecoration: selected
            ? BoxDecoration(
                borderRadius: BorderRadius.circular(salesControlRadius),
                border: Border.all(color: salesPrimary, width: 2),
              )
            : const BoxDecoration(),
        child: TextFormField(
          controller: field,
          autofocus: widget.autofocus && selected,
          focusNode: _focusNode(sku),
          keyboardType: widget.onTouch == null
              ? TextInputType.number
              : TextInputType.none,
          textInputAction: TextInputAction.next,
          onEditingComplete: () => _move(sku, 1),
          textAlign: TextAlign.center,
          textAlignVertical: TextAlignVertical.center,
          maxLines: 1,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(8),
          ],
          decoration: InputDecoration(
            filled: selected,
            fillColor: salesPaper,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 13),
            border: InputBorder.none,
            focusedBorder: InputBorder.none,
            enabledBorder: InputBorder.none,
          ),
          style: TextStyle(
            fontSize: TabletUi.title,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: selected ? salesPrimary : salesInk,
          ),
          onTap: () {
            _select(sku);
            widget.onTouch?.call();
          },
          onChanged: (value) {
            _replace = false;
            widget.onChanged(sku.id, int.tryParse(value) ?? 0);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale =
          MediaQuery.textScalerOf(context).scale(TabletUi.body) / TabletUi.body;
      final colorWidth = math.min(92 * scale, constraints.maxWidth * .25);
      final totalWidth = math.min(60 * scale, constraints.maxWidth * .22);
      final viewport = constraints.maxWidth - colorWidth - totalWidth;
      final cellWidth = math.max(64 * scale, viewport / _sizes.length);
      final width = cellWidth * _sizes.length;
      final axisHeight = math.max(widget.compactAxes ? 30.0 : 40.0, 24 * scale);
      final rowHeight = math.max(
        math.max(54.0, 36 * scale),
        math.min(
          64.0,
          (constraints.maxHeight - 2 * axisHeight) / _colors.length,
        ),
      );
      final rows = <String, int>{}, columns = <String, int>{};
      var total = 0;
      for (final sku in widget.skus) {
        final value = widget.quantities[sku.id] ?? 0;
        rows[sku.color] = (rows[sku.color] ?? 0) + value;
        columns[sku.size] = (columns[sku.size] ?? 0) + value;
        total += value;
      }
      Widget label(String text) => Tooltip(
        message: text,
        child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
      );
      Widget cell(
        double w,
        Widget child, {
        bool highlighted = false,
        bool axis = false,
        bool heading = false,
        bool footer = false,
        Alignment alignment = Alignment.center,
      }) => Container(
        width: w,
        height: heading || footer ? axisHeight : rowHeight,
        alignment: alignment,
        padding: alignment == Alignment.center
            ? null
            : const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          border: const Border(
            bottom: BorderSide(color: salesLine),
            right: BorderSide(color: salesLine, width: .5),
          ),
          color: highlighted
              ? axis
                    ? salesRailSelection
                    : salesCanvas
              : heading
              ? salesTableHeader
              : footer
              ? salesTableAlternate
              : salesPaper,
        ),
        child: DefaultTextStyle.merge(
          style: salesTableCellStyle.copyWith(
            color: highlighted || footer ? salesPrimary : salesInk,
            fontWeight:
                heading ||
                    footer ||
                    highlighted ||
                    alignment == Alignment.centerRight
                ? FontWeight.w600
                : FontWeight.w400,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          child: child,
        ),
      );

      Widget axis({bool footer = false}) => Row(
        children: [
          cell(
            colorWidth,
            Text(footer ? '合计' : '颜色'),
            heading: !footer,
            footer: footer,
            alignment: Alignment.centerLeft,
          ),
          Expanded(
            child: ClipRect(
              child: OverflowBox(
                minWidth: width,
                maxWidth: width,
                alignment: Alignment.centerLeft,
                child: AnimatedBuilder(
                  animation: _horizontal,
                  builder: (_, child) => Transform.translate(
                    offset: Offset(
                      _horizontal.hasClients ? -_horizontal.offset : 0,
                      0,
                    ),
                    child: child,
                  ),
                  child: Row(
                    children: [
                      for (final size in _sizes)
                        cell(
                          cellWidth,
                          footer
                              ? FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text('${columns[size]}'),
                                )
                              : label(size),
                          highlighted: widget.active.size == size,
                          axis: !footer,
                          heading: !footer,
                          footer: footer,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          cell(
            totalWidth,
            footer
                ? FittedBox(fit: BoxFit.scaleDown, child: Text('$total'))
                : const Text('小计'),
            heading: !footer,
            footer: footer,
            alignment: Alignment.centerRight,
          ),
        ],
      );

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(height: axisHeight, child: axis()),
          Flexible(
            child: SingleChildScrollView(
              primary: false,
              child: Row(
                children: [
                  Column(
                    children: [
                      for (final color in _colors)
                        cell(
                          colorWidth,
                          label(color),
                          highlighted: widget.active.color == color,
                          axis: true,
                          alignment: Alignment.centerLeft,
                        ),
                    ],
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _horizontal,
                      scrollDirection: Axis.horizontal,
                      child: Column(
                        children: [
                          for (final color in _colors)
                            Row(
                              children: [
                                for (final size in _sizes)
                                  cell(
                                    cellWidth,
                                    switch (_cells[(color, size)]) {
                                      final sku? => _quantity(sku),
                                      null => const Text(
                                        '—',
                                        style: TextStyle(color: salesMuted),
                                      ),
                                    },
                                    highlighted:
                                        widget.active.color == color ||
                                        widget.active.size == size,
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                  Column(
                    children: [
                      for (final color in _colors)
                        cell(
                          totalWidth,
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text('${rows[color]}'),
                          ),
                          highlighted: widget.active.color == color,
                          alignment: Alignment.centerRight,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: axisHeight, child: axis(footer: true)),
        ],
      );
    },
  );
}

class OrderQuantityPad extends StatelessWidget {
  const OrderQuantityPad({
    super.key,
    required this.sku,
    required this.quantity,
    required this.isLast,
    required this.onKey,
    required this.onClose,
  });

  final Sku sku;
  final int quantity;
  final bool isLast;
  final ValueChanged<String> onKey;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return SalesPanel(
      padding: const EdgeInsets.all(12),
      child: Column(
        spacing: 6,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${sku.color} / ${sku.size}　$quantity 件',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              TextButton.icon(
                onPressed: onClose,
                icon: const Icon(Icons.keyboard_arrow_down),
                label: const Text('收起键盘'),
              ),
            ],
          ),
          Expanded(
            child: QuantityKeys(onKey: onKey, advance: isLast ? '完成' : '下一格'),
          ),
        ],
      ),
    );
  }
}
