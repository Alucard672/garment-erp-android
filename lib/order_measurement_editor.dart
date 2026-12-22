part of 'order_terms_editor.dart';

final _measurementNumber = RegExp(r'^-?[0-9]{1,8}(\.[0-9]{1,4})?$');
const _revisedMeasurementInk = Color(0xffb92823);

// The measurement API accepts four decimals. Keep the extra precision when a
// half-unit step follows a typed value such as 60.125.
int? _measurementUnits(String text) {
  if (!_measurementNumber.hasMatch(text)) return null;
  final parts = text.replaceFirst('-', '').split('.');
  final digits = parts.length == 1 ? '' : parts.last;
  final units = int.parse('${parts.first}${digits.padRight(4, '0')}');
  return text.startsWith('-') ? -units : units;
}

String _measurementText(int units) {
  final absolute = units.abs();
  final decimals = (absolute % 10000)
      .toString()
      .padLeft(4, '0')
      .replaceFirst(RegExp(r'0+$'), '');
  return '${units < 0 ? '-' : ''}${absolute ~/ 10000}${decimals.isEmpty ? '' : '.$decimals'}';
}

String _orderHeading(String value) =>
    value.replaceFirst(RegExp(r'洗水后$'), '成衣尺寸');

// The API and production sheet use editableColumns to describe numeric data,
// including historical tolerance edits. Lock this column only in the editor.
final _toleranceHeading = RegExp(r'^(公差|允许偏差)\s*±?\s*([（(].*[）)])?$');

bool _isTolerance(String heading) => _toleranceHeading.hasMatch(heading.trim());

class _OrderMeasurementInputs extends StatefulWidget {
  const _OrderMeasurementInputs({
    super.key,
    required this.initial,
    required this.specification,
    required this.sizes,
    required this.onImport,
  });

  final List<OrderMeasurementTable>? initial;
  final StyleSpecificationRead? specification;
  final List<String> sizes;
  final ValueChanged<String>? onImport;

  @override
  State<_OrderMeasurementInputs> createState() =>
      _OrderMeasurementInputsState();
}

class _OrderMeasurementInputsState extends State<_OrderMeasurementInputs> {
  late final _usingSnapshot = widget.initial?.isNotEmpty == true;
  late final List<OrderMeasurementTable> _source = _sourceTables();
  // Never modify a product table or the caller's saved rows in place.
  late final _rows = [
    for (final table in _source) [...table.rows],
  ];
  final _undo = <(int, List<OrderMeasurementRow>)>[];
  (int, int, int)? _typing;
  int _revision = 0;
  String? _error;
  final _lastAdded = GlobalKey();
  List<String>? _newValues;

  List<OrderMeasurementTable> _sourceTables() {
    if (_usingSnapshot) return widget.initial!;
    final source = styleMeasurementData(widget.specification);
    if (source.isNotEmpty) return source;
    // A style without size records still allows measurements on this order.
    final sizes = widget.sizes.where((size) => size.isNotEmpty).take(203);
    final headings = [
      '测量部位',
      '测量方法',
      if (sizes.isEmpty) '成衣尺寸' else for (final name in sizes) '$name 成衣尺寸',
      '公差',
    ];
    return [
      OrderMeasurementTable(
        title: '尺寸表（cm）',
        headings: headings,
        editableColumns: [for (var i = 2; i < headings.length; i++) i],
        rows: const [],
      ),
    ];
  }

  bool validate() {
    final valid = _rows.every(
      (rows) => rows.every(
        (row) =>
            row.edits.every((edit) => _measurementNumber.hasMatch(edit.value)),
      ),
    );
    final error = valid ? null : '请核对尺寸表中的数字。';
    if (_error != error) setState(() => _error = error);
    return valid;
  }

  bool _sameShape(int table) {
    final base = _source[table].rows;
    final rows = _rows[table];
    return base.length == rows.length &&
        rows.indexed.every(
          (row) => identical(row.$2.values, base[row.$1].values),
        );
  }

  List<OrderMeasurementTable>? get snapshot {
    // Keep an existing snapshot even if a previous edit only removed rows.
    if (_usingSnapshot && _undo.isEmpty) return widget.initial;
    if (!_usingSnapshot &&
        _rows.indexed.every(
          (item) =>
              _sameShape(item.$1) && item.$2.every((r) => r.edits.isEmpty),
        )) {
      return widget.initial;
    }
    return [
      for (final (index, table) in _source.indexed)
        if (_rows[index].isNotEmpty)
          OrderMeasurementTable(
            title: table.title,
            headings: _usingSnapshot
                ? table.headings
                : table.headings.map(_orderHeading).toList(),
            editableColumns: table.editableColumns,
            rows: List.unmodifiable(_rows[index]),
          ),
    ];
  }

  void _replace(
    int index,
    List<OrderMeasurementRow> next, {
    (int, int, int)? typing,
  }) {
    setState(() {
      // A sequence of keystrokes in the same cell is one undoable edit.
      if (typing == null || _typing != typing) _undo.add((index, _rows[index]));
      _typing = typing;
      if (typing == null) _revision++;
      _rows[index] = next;
      _error = null;
    });
  }

  void _restore() {
    final (index, rows) = _undo.removeLast();
    setState(() {
      _typing = null;
      _revision++;
      _rows[index] = rows;
      _error = null;
    });
  }

  void _change(
    int table,
    int row,
    int col,
    String text, {
    bool typing = false,
  }) {
    if (_isTolerance(_source[table].headings[col])) return;
    final item = _rows[table][row];
    final value = text.trim();
    final original = item.values[col];
    final units = _measurementUnits(value);
    final edited =
        value.isNotEmpty &&
        value != original &&
        (units == null || units != _measurementUnits(original));
    final changes = <int, String>{
      for (final edit in item.edits)
        if (edit.column != col) edit.column: edit.value,
      if (edited) col: value,
    };
    final updated = OrderMeasurementRow(
      values: item.values,
      edits: [
        for (final column in _source[table].editableColumns)
          if (changes[column] case final value?)
            OrderMeasurementEdit(column: column, value: value),
      ],
    );
    _replace(
      table,
      [..._rows[table]]..[row] = updated,
      typing: typing ? (table, row, col) : null,
    );
  }

  Future<void> _addRow(int table) async {
    if (_rows[table].length >= 200) return;
    final source = _source[table];
    final values = await showDialog<List<String>>(
      context: context,
      builder: (_) => _AddMeasurementRow(table: source),
    );
    if (!mounted || values == null) return;
    _newValues = values;
    _replace(table, [
      ..._rows[table],
      OrderMeasurementRow(values: values, edits: const []),
    ]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final added = _lastAdded.currentContext;
      if (mounted && added != null) {
        Scrollable.ensureVisible(added, alignment: .5);
      }
    });
  }

  void _deleteRow(int table, int row) {
    if (_rows[table].length == 1 && _source[table].rows.isNotEmpty) {
      setState(() => _error = '每张尺寸表至少保留一个部位。');
      return;
    }
    _replace(table, [..._rows[table]]..removeAt(row));
  }

  List<String> _originalSuggestions(int table, OrderMeasurementRow record) {
    final row = _source[table].rows.indexWhere(
      (r) => identical(r.values, record.values),
    );
    if (row < 0 || widget.specification == null) return const [];
    final spec = widget.specification!;
    final sizes = spec.sizeTable ?? const <SizeRowRead>[];
    if (table == 0 && sizes.isNotEmpty) {
      return orderSizeRowSuggestions(
        sizes[row],
        spec.sizeOptions?.unit ?? 'cm',
      );
    }
    return [orderMeasurementSuggestion(spec.measurements[row])];
  }

  Widget _input(int table, int row, int col) {
    final item = _source[table];
    final record = _rows[table][row];
    final original = record.values[col];
    final point = [
      for (final (column, value) in record.values.indexed)
        if (!item.editableColumns.contains(column) &&
            !_isTolerance(item.headings[column]) &&
            value.isNotEmpty)
          value,
    ].join(' ');
    final change = record.edits.where((edit) => edit.column == col).firstOrNull;
    final value = change?.value ?? original;
    final units = value.isEmpty ? 0 : _measurementUnits(value);
    final invalid = change != null && units == null;
    final title = '$point ${_orderHeading(item.headings[col])}';

    Widget step(bool increase) {
      final next = units == null ? null : units + (increase ? 5000 : -5000);
      return IconButton(
        key: ValueKey(('measurement-step', table, row, col, increase)),
        tooltip: '$title ${increase ? '增加' : '减少'} 0.5',
        constraints: const BoxConstraints.tightFor(width: 48, height: 48),
        icon: Icon(increase ? Icons.add : Icons.remove),
        onPressed: next == null || next.abs() >= 1000000000000
            ? null
            : () => _change(table, row, col, _measurementText(next)),
      );
    }

    return Row(
      children: [
        step(false),
        Expanded(
          child: Semantics(
            key: ValueKey(_revision),
            label: title,
            child: TextFormField(
              key: ValueKey(('measurement', table, row, col)),
              initialValue: value,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
                signed: true,
              ),
              textInputAction: TextInputAction.next,
              textAlign: TextAlign.center,
              selectAllOnFocus: true,
              style: salesTableCellStyle.copyWith(
                color: change != null ? _revisedMeasurementInk : salesInk,
                fontWeight: change != null ? FontWeight.w600 : FontWeight.w400,
              ),
              decoration: InputDecoration(
                isDense: true,
                fillColor: invalid
                    ? salesErrorInk.withValues(alpha: .1)
                    : salesPaper,
                hintText: original.isEmpty ? '—' : original,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 4,
                  vertical: 12,
                ),
              ),
              onChanged: (text) => _change(table, row, col, text, typing: true),
            ),
          ),
        ),
        step(true),
      ],
    );
  }

  Widget _tolerance(int table, int row, int col) {
    final record = _rows[table][row];
    final edit = record.edits
        .where((change) => change.column == col)
        .firstOrNull;
    final value = edit?.value ?? record.values[col];
    return Center(
      child: Text(
        value.isEmpty ? '—' : value,
        key: ValueKey(('measurement-tolerance', table, row, col)),
        textAlign: TextAlign.center,
        style: salesTableCellStyle.copyWith(
          color: edit == null ? salesInk : _revisedMeasurementInk,
          fontWeight: edit == null ? FontWeight.w400 : FontWeight.w600,
        ),
      ),
    );
  }

  Widget _grid(int index) {
    final table = _source[index];
    final rows = _rows[index];
    final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
    final imports =
        !_usingSnapshot && widget.onImport != null && table.rows.isNotEmpty;
    return SalesPanel(
      child: SalesGrid(
        compact: true,
        minRowHeight: 50 * scale,
        minHeadingHeight: 28,
        frozenColumns: 1,
        columnDividers: true,
        columns: [
          for (final (col, heading) in table.headings.indexed)
            (
              title: _orderHeading(heading),
              width: _isTolerance(heading)
                  ? 96 * scale
                  : table.editableColumns.contains(col)
                  ? 104 + 76 * scale
                  : (heading == '测量方法' ? 140 : 100) * scale,
            ),
          (title: '操作', width: imports ? 132.0 : 58.0),
        ],
        headerWidgets: {
          for (final col in table.editableColumns)
            col: Center(
              child: Text(
                _orderHeading(table.headings[col]),
                style: salesTableHeadingStyle,
              ),
            ),
        },
        rows: [
          for (final (row, record) in rows.indexed)
            [
              for (final (col, value) in record.values.indexed)
                if (_isTolerance(table.headings[col]))
                  _tolerance(index, row, col)
                else if (table.editableColumns.contains(col))
                  _input(index, row, col)
                else
                  Text(
                    value.isEmpty ? '—' : value,
                    key: col == 0 && identical(record.values, _newValues)
                        ? _lastAdded
                        : null,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (imports)
                    Flexible(
                      child: _SizeImportAction(
                        values: _originalSuggestions(index, record),
                        onUse: widget.onImport!,
                      ),
                    ),
                  IconButton(
                    key: ValueKey(('measurement-delete', index, row)),
                    tooltip: '删除部位 ${record.values.first}',
                    icon: const Icon(Icons.delete_outline),
                    constraints: const BoxConstraints.tightFor(
                      width: 48,
                      height: 48,
                    ),
                    onPressed: () => _deleteRow(index, row),
                  ),
                ],
              ),
            ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 6,
    children: [
      if (_error case final error?)
        Semantics(
          liveRegion: true,
          child: Text(
            error,
            style: const TextStyle(color: _revisedMeasurementInk),
          ),
        ),
      for (final (index, table) in _source.indexed) ...[
        Wrap(
          spacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          children: [
            Text(table.title, style: const TextStyle(color: salesMuted)),
            Wrap(
              spacing: 8,
              children: [
                if (index == 0)
                  TextButton.icon(
                    icon: const Icon(Icons.undo),
                    label: const Text('撤销'),
                    style: TextButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.padded,
                    ),
                    onPressed: _undo.isEmpty ? null : _restore,
                  ),
                TextButton.icon(
                  key: ValueKey(('measurement-add', index)),
                  icon: const Icon(Icons.add),
                  label: Text(_rows[index].length >= 200 ? '已达 200 行' : '新增部位'),
                  style: TextButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  onPressed: _rows[index].length >= 200
                      ? null
                      : () => _addRow(index),
                ),
              ],
            ),
          ],
        ),
        if (_rows[index].isEmpty) const Text('暂无商品尺寸。') else _grid(index),
      ],
    ],
  );
}

class _AddMeasurementRow extends StatelessWidget {
  _AddMeasurementRow({required this.table});

  final OrderMeasurementTable table;
  final _form = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final fields = [
      for (final (i, title) in table.headings.indexed)
        if (!table.editableColumns.contains(i) && !_isTolerance(title))
          (i, title),
    ];
    final point =
        fields.where((field) => field.$2.contains('部位')).firstOrNull ??
        fields.first;
    final values = List<String>.filled(table.headings.length, '');
    return TabletDialog(
      title: const Text('新增测量部位'),
      content: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 14,
          children: [
            for (final (index, title) in fields)
              TextFormField(
                key: ValueKey(('measurement-name', index)),
                maxLength: 180,
                autofocus: index == point.$1,
                decoration: InputDecoration(labelText: title, counterText: ''),
                validator: (value) {
                  if (index != point.$1 && title != '尺码') return null;
                  if (value == null || value.trim().isEmpty) return '请填写$title';
                  if (value.trim().runes.length > 180) return '不能超过 180 字';
                  return null;
                },
                onSaved: (value) => values[index] = value!.trim(),
              ),
          ],
        ),
      ),
      actions: [
        TabletAction('取消', onPressed: () => Navigator.pop(context)),
        TabletAction(
          '添加部位',
          primary: true,
          onPressed: () {
            if (!_form.currentState!.validate()) return;
            _form.currentState!.save();
            Navigator.pop(context, values);
          },
        ),
      ],
    );
  }
}

class _SizeImportAction extends StatelessWidget {
  const _SizeImportAction({required this.values, required this.onUse});

  final List<String> values;
  final ValueChanged<String> onUse;

  @override
  Widget build(BuildContext context) {
    if (values.isEmpty) return const SizedBox.shrink();
    if (values.length == 1) {
      return TextButton(
        onPressed: () => onUse(values.single),
        child: const Text('带入'),
      );
    }
    return PopupMenuButton<String>(
      tooltip: '选择要带入的尺寸',
      onSelected: onUse,
      itemBuilder: (_) => [
        for (final value in values)
          PopupMenuItem(value: value, child: Text(value)),
      ],
      child: const Padding(
        padding: EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Text('带入'),
      ),
    );
  }
}
