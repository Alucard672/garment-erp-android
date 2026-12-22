import 'package:flutter/material.dart';

import 'record_pages.dart';
import 'sales_theme.dart';

// The grid supplies the cell boundaries. Keep the whole value area editable.
final saleCellDecoration = InputDecoration(
  filled: false,
  isDense: true,
  border: InputBorder.none,
  enabledBorder: InputBorder.none,
  disabledBorder: InputBorder.none,
  errorBorder: InputBorder.none,
  focusedErrorBorder: InputBorder.none,
  counterText: '',
  constraints: const BoxConstraints(minHeight: TabletUi.rowHeight),
  contentPadding: const EdgeInsets.symmetric(vertical: 9),
  focusedBorder: const UnderlineInputBorder(
    borderSide: BorderSide(color: salesPrimary, width: 2),
    borderRadius: BorderRadius.zero,
  ),
  hintStyle: salesTableCellStyle.copyWith(color: salesPlaceholder),
);

final saleQuantityDecoration = saleCellDecoration.copyWith(
  filled: true,
  fillColor: salesPaper,
  constraints: const BoxConstraints(minHeight: 30),
  contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
  enabledBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(salesControlRadius),
    borderSide: const BorderSide(color: salesLine),
  ),
  focusedBorder: OutlineInputBorder(
    borderRadius: BorderRadius.circular(salesControlRadius),
    borderSide: const BorderSide(color: salesPrimary, width: 2),
  ),
);

/// Editable document lines with a shared current-row marker and row heights.
/// The first column is the line number, followed by document-specific cells.
class SaleLineGrid extends StatefulWidget {
  const SaleLineGrid({
    super.key,
    required this.columns,
    required this.rowKeys,
    required this.rows,
    required this.alignEnd,
    required this.focusColumns,
    this.gridKey,
    this.activeRow,
    this.compact = false,
    this.frozenColumns = 0,
  }) : assert(rows.length == rowKeys.length);

  final List<RecordColumn> columns;
  final List<Key> rowKeys;
  final List<List<Widget>> rows;
  final Set<int> alignEnd, focusColumns;
  final Key? gridKey;

  /// A separate number pad may select a row without giving its field focus.
  final Key? activeRow;
  final bool compact;
  final int frozenColumns;

  @override
  State<SaleLineGrid> createState() => _SaleLineGridState();
}

class _SaleLineGridState extends State<SaleLineGrid> {
  Key? _active;

  Widget _track(Key row, Widget cell) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onFocusChange: (hasFocus) {
      if (hasFocus && _active != row) {
        setState(() => _active = row);
      }
    },
    child: cell,
  );

  @override
  Widget build(BuildContext context) {
    final height = widget.compact ? TabletUi.rowHeight : 40.0;
    final active = widget.activeRow ?? _active;
    return SalesGrid(
      key: widget.gridKey,
      frozenColumns: widget.frozenColumns,
      compact: true,
      minRowHeight: height,
      minHeadingHeight:
          TabletUi.fieldHeight - 2 * SalesGrid.compactHeadingInset,
      alignEnd: widget.alignEnd,
      columns: widget.columns,
      rowKeys: widget.rowKeys,
      rowColors: [
        for (final key in widget.rowKeys)
          key == active ? salesCanvas : salesPaper,
      ],
      rows: [
        for (final (index, row) in widget.rows.indexed)
          [
            Stack(
              children: [
                SizedBox(
                  height: height,
                  child: Center(child: row.first),
                ),
                if (active == widget.rowKeys[index])
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    child: Transform.translate(
                      offset: const Offset(-SalesGrid.compactCellInset, 0),
                      child: const ColoredBox(
                        color: salesPrimary,
                        child: SizedBox(width: 3),
                      ),
                    ),
                  ),
              ],
            ),
            for (var col = 1; col < row.length; col++)
              if (widget.focusColumns.contains(col))
                _track(widget.rowKeys[index], row[col])
              else
                row[col],
          ],
      ],
    );
  }
}

class SaleAddStyleCell extends StatelessWidget {
  const SaleAddStyleCell({
    super.key,
    this.buttonKey,
    required this.index,
    required this.next,
    required this.onTap,
  });
  final Key? buttonKey;
  final int index;
  final bool next;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '第${index + 1}行款号',
    child: TextButton(
      key: buttonKey,
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: salesMuted,
        minimumSize: const Size(0, TabletUi.rowHeight),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 4),
      ),
      child: Row(
        children: [
          Icon(Icons.add, size: 16, color: next ? salesPrimary : salesMuted),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              next ? '点击录入下一款' : '输入款号',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: salesTableCellStyle.copyWith(
                color: next ? salesPrimary : salesPlaceholder,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
