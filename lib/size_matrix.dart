import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart' as td;
import 'tablet_dialog.dart';
import 'package:flutter/services.dart';

import 'generated/api_schema.dart';
import 'sales_theme.dart';
import 'tablet_filter_panel.dart';

class SizeMatrix extends StatelessWidget {
  const SizeMatrix({
    super.key,
    required this.style,
    required this.quantities,
    required this.onChanged,
    this.lineNotes = const {},
    this.onNoteChanged,
    this.editable = true,
    this.showLineNotes = true,
    this.compact = false,
    this.fillWidth,
  });

  final StyleDetail style;
  final Map<int, int> quantities;
  final void Function(int, int) onChanged;
  final Map<int, String> lineNotes;
  final void Function(int, String)? onNoteChanged;
  final bool editable;
  final bool showLineNotes;
  final bool compact;
  final bool? fillWidth;

  @override
  Widget build(BuildContext context) {
    final sizes = style.skus.map((sku) => sku.size).toSet();
    final colors = <String, Map<String, Sku>>{};
    for (final sku in style.skus) {
      colors.putIfAbsent(sku.color, () => {})[sku.size] = sku;
    }
    if (colors.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Text('这个款号暂无可选规格。'),
      );
    }

    final scaledSize = MediaQuery.textScalerOf(
      context,
    ).scale(TabletUi.tableText);
    final rowHeight = math.max(TabletUi.rowHeight, scaledSize * 2.5);
    final table = DataTable(
      headingRowColor: const WidgetStatePropertyAll(salesTableHeader),
      headingTextStyle: salesTableHeadingStyle,
      headingRowHeight: math.max(
        compact ? 24.0 : 28.0,
        scaledSize * 1.5 + (compact ? 6 : 8),
      ),
      dataRowMinHeight: rowHeight,
      dataRowMaxHeight: rowHeight + 4,
      horizontalMargin: compact ? 6 : 9,
      columnSpacing: compact ? 6 : 8,
      columns: [
        DataColumn(label: Text(compact ? '颜色' : '颜色 / 尺码')),
        for (final size in sizes)
          DataColumn(
            label: Text(size),
            headingRowAlignment: MainAxisAlignment.center,
          ),
        const DataColumn(
          label: Text('小计'),
          headingRowAlignment: MainAxisAlignment.center,
        ),
        if (showLineNotes) const DataColumn(label: Text('明细备注')),
      ],
      rows: [
        for (final (index, row) in colors.entries.indexed)
          DataRow(
            color: WidgetStatePropertyAll(
              index.isEven ? salesPaper : salesTableAlternate,
            ),
            cells: [
              DataCell(Text(row.key)),
              for (final size in sizes)
                DataCell(switch (row.value[size]) {
                  final sku? => Center(
                    child: _QuantityInput(
                      key: ValueKey(sku.id),
                      label: '${sku.color} ${sku.size} 数量',
                      quantity: quantities[sku.id] ?? 0,
                      enabled: editable,
                      onChanged: (value) => onChanged(sku.id, value),
                    ),
                  ),
                  null => const Center(
                    child: Text('—', style: TextStyle(color: salesMuted)),
                  ),
                }),
              DataCell(
                Center(
                  child: Text(
                    '${row.value.values.fold(0, (sum, sku) => sum + (quantities[sku.id] ?? 0))}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              if (showLineNotes)
                DataCell(
                  _noteAction(context, row.key, row.value.values.toList()),
                ),
            ],
          ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: (fillWidth ?? !compact)
            ? ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: table,
              )
            : table,
      ),
    );
  }

  Widget _noteAction(BuildContext context, String color, List<Sku> variants) {
    final hasNotes = variants.any(
      (sku) => lineNotes[sku.id]?.isNotEmpty == true,
    );
    final edit = editable ? onNoteChanged : null;
    return Tooltip(
      message: '$color 明细备注',
      child: td.TButton(
        variant: td.TButtonVariant.text,
        colorPreset: td.TButtonColorPreset.primary,
        size: td.TButtonSize.small,
        style: tabletButtonStyle,
        onPressed: edit == null && !hasNotes
            ? null
            : () async {
                final changes = await showDialog<Map<int, String>>(
                  context: context,
                  builder: (context) => _ColorNotesDialog(
                    color: color,
                    variants: variants,
                    notes: lineNotes,
                    editable: edit != null,
                  ),
                );
                if (!context.mounted || edit == null || changes == null) return;
                for (final entry in changes.entries) {
                  edit(entry.key, entry.value);
                }
              },
        child: Text(hasNotes ? '查看备注' : '+ 备注'),
      ),
    );
  }
}

class _ColorNotesDialog extends StatefulWidget {
  const _ColorNotesDialog({
    required this.color,
    required this.variants,
    required this.notes,
    required this.editable,
  });

  final String color;
  final List<Sku> variants;
  final Map<int, String> notes;
  final bool editable;

  @override
  State<_ColorNotesDialog> createState() => _ColorNotesDialogState();
}

class _ColorNotesDialogState extends State<_ColorNotesDialog> {
  final _changes = <int, String>{};
  late int _selected = widget.variants
      .firstWhere(
        (sku) => widget.notes[sku.id]?.isNotEmpty == true,
        orElse: () => widget.variants.first,
      )
      .id;

  String _noteFor(int id) => _changes[id] ?? widget.notes[id] ?? '';

  @override
  Widget build(BuildContext context) => TabletDialog(
    title: Text('${widget.color} · 明细备注'),
    content: SizedBox(
      width: 380,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<int>(
            initialValue: _selected,
            isExpanded: true,
            decoration: const InputDecoration(labelText: '尺码'),
            items: [
              for (final sku in widget.variants)
                DropdownMenuItem(
                  value: sku.id,
                  child: Text(
                    '${sku.size}${_noteFor(sku.id).isEmpty ? '' : ' · 有备注'}',
                  ),
                ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _selected = value);
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: ValueKey(_selected),
            initialValue: _noteFor(_selected),
            readOnly: !widget.editable,
            minLines: 2,
            maxLines: 4,
            maxLength: 500,
            decoration: const InputDecoration(hintText: '如：单独装箱'),
            onChanged: (value) => _changes[_selected] = value.trim(),
          ),
        ],
      ),
    ),
    actions: [
      td.TButton(
        style: tabletButtonStyle,
        variant: td.TButtonVariant.text,
        colorPreset: td.TButtonColorPreset.primary,
        size: td.TButtonSize.small,
        onPressed: () => Navigator.pop(context),
        child: Text(widget.editable ? '取消' : '关闭'),
      ),
      if (widget.editable)
        TabletAction(
          '确定',
          primary: true,
          onPressed: () => Navigator.pop(context, _changes),
        ),
    ],
  );
}

class _QuantityInput extends StatelessWidget {
  const _QuantityInput({
    super.key,
    required this.label,
    required this.quantity,
    required this.onChanged,
    required this.enabled,
  });

  final String label;
  final int quantity;
  final ValueChanged<int> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: math.max(
      50.0,
      MediaQuery.textScalerOf(context).scale(TabletUi.body) * 5 + 8,
    ),
    child: Semantics(
      label: label,
      child: TextFormField(
        initialValue: quantity == 0 ? '' : quantity.toString(),
        enabled: enabled,
        decoration: InputDecoration(
          hintText: '0',
          counterText: '',
          filled: true,
          fillColor: !enabled
              ? salesTableHeader
              : quantity > 0
              ? salesTint
              : salesPaper,
          isDense: true,
          constraints: const BoxConstraints(minHeight: TabletUi.fieldHeight),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 4,
            vertical: 4,
          ),
        ),
        style: TextStyle(
          fontWeight: quantity > 0 ? FontWeight.w600 : FontWeight.w400,
          fontSize: TabletUi.body,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        textAlign: TextAlign.center,
        maxLength: 8,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.next,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: (text) => onChanged(int.tryParse(text) ?? 0),
      ),
    ),
  );
}
