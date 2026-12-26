import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/material.dart';
import 'display_decimal.dart';
import 'tablet_dialog.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart' as td;

import 'document_share_data.dart' show customerDocumentLabel;
import 'api.dart';
import 'document_list_filters.dart';
import 'document_indicators.dart';
import 'generated/api_schema.dart';
import 'sales_theme.dart';
import 'wheel_date.dart';
import 'tablet_filter_panel.dart';
import 'list_filter_fields.dart';

const pageInsets = EdgeInsets.all(8);

typedef RecordColumn = ({String title, double width});

String displayDate(String value) => value.split('T').first;

class SalesRecordText extends StatelessWidget {
  const SalesRecordText(
    this.value, {
    super.key,
    this.emphasized = false,
    this.emptyText = '—',
  }) : _currency = false;
  const SalesRecordText.currency(this.value, {super.key})
    : emphasized = false,
      emptyText = '—',
      _currency = true;

  final String? value;
  final bool emphasized;
  final String emptyText;
  final bool _currency;

  @override
  Widget build(BuildContext context) {
    final text = value;
    return Text(
      text == null || text.isEmpty
          ? emptyText
          : _currency
          ? '¥${displayDecimal(text)}'
          : text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: salesTableCellStyle.copyWith(
        fontWeight: emphasized ? FontWeight.w600 : null,
        color: text == null || text.isEmpty ? salesPlaceholder : salesInk,
      ),
    );
  }
}

class DocumentStatusTag extends StatelessWidget {
  const DocumentStatusTag(this.label, {super.key});
  final String label;
  static const padding = EdgeInsets.symmetric(horizontal: 6, vertical: 2);
  // BoxDecoration's 1dp border is added to the container padding on each side.
  static double get horizontalInsets => padding.horizontal + 2;
  static double get verticalInsets => padding.vertical + 2;
  static const textStyle = TextStyle(
    fontSize: TabletUi.tableText,
    height: 1.25,
    fontWeight: FontWeight.w600,
  );

  @override
  Widget build(BuildContext context) {
    final status = SalesDocumentStatus.values
        .where((s) => s.label == label)
        .firstOrNull;
    final (ink, surface) = switch (label) {
      '已修改' => (salesEditHeader, salesEditTint),
      _ => (status?.ink ?? salesRailText, status?.surface ?? salesTableHeader),
    };
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: surface,
        border: Border.all(color: ink.withValues(alpha: .35)),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(label, style: textStyle.copyWith(color: ink)),
    );
  }
}

class RecordIdentity extends StatelessWidget {
  const RecordIdentity(
    this.title,
    this.subtitle, {
    super.key,
    this.annotation,
    this.emphasized = true,
  });
  final String? annotation;
  final bool emphasized;
  final String title, subtitle;
  static const padding = EdgeInsets.symmetric(vertical: 3);

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: emphasized
              ? salesTableCellStyle.copyWith(
                  fontWeight: FontWeight.w600,
                  color: salesInk,
                )
              : salesTableCellStyle.copyWith(color: salesRailText),
        ),
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (subtitle.isNotEmpty)
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: salesMuted),
              ),
            if (annotation case final note?) DocumentStatusTag(note),
          ],
        ),
      ],
    ),
  );
}

class SalesRecordAction extends StatelessWidget {
  const SalesRecordAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.primary = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    return td.TButton(
      variant: td.TButtonVariant.text,
      style: primary
          ? tabletButtonStyle.copyWith(
              backgroundColor: const WidgetStatePropertyAll(salesPrimaryLight),
            )
          : tabletButtonStyle,
      colorPreset: td.TButtonColorPreset.primary,
      size: td.TButtonSize.extraSmall,
      onPressed: onPressed,
      child: Text(label),
    );
  }
}

class SalesStatusLabel extends StatelessWidget {
  const SalesStatusLabel(this.status, {super.key});

  final SalesDocumentStatus status;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(color: status.ink, shape: BoxShape.circle),
        child: const SizedBox.square(dimension: 6),
      ),
      const SizedBox(width: 5),
      Flexible(
        child: Text(
          status.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: status.ink,
            fontSize: TabletUi.tableText,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ],
  );
}

class OrderStatusLegend extends StatelessWidget {
  const OrderStatusLegend({super.key, this.pendingOnly = false});

  final bool pendingOnly;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      const Text(
        '发货状态',
        style: TextStyle(color: salesMuted, fontSize: TabletUi.tableText),
      ),
      for (final status in [
        SalesDocumentStatus.waiting,
        SalesDocumentStatus.partial,
        if (!pendingOnly) SalesDocumentStatus.fulfilled,
      ])
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: status.surface,
            borderRadius: BorderRadius.circular(5),
          ),
          child: SalesStatusLabel(status),
        ),
    ],
  );
}

class SalesTitle extends StatelessWidget {
  const SalesTitle(this.title, {super.key, this.subtitle, this.action});
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: salesWorkbenchTitleStyle),
            ),
            if (subtitle case final text?)
              Text(
                text,
                style: const TextStyle(
                  color: salesMuted,
                  fontSize: TabletUi.tableText,
                ),
              ),
          ],
        ),
      ),
      if (action != null) const SizedBox(width: 10),
      ?action,
    ],
  );
}

class SalesTabs extends StatefulWidget {
  const SalesTabs({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelect,
    this.action,
  });
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;
  final Widget? action;

  @override
  State<SalesTabs> createState() => _SalesTabsState();
}

class _SalesTabsState extends State<SalesTabs> with TickerProviderStateMixin {
  late TabController _controller = _newController();

  TabController _newController() => TabController(
    length: widget.labels.length,
    initialIndex: widget.selected,
    vsync: this,
  );

  @override
  void didUpdateWidget(SalesTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.labels.length != widget.labels.length) {
      _controller.dispose();
      _controller = _newController();
    } else if (_controller.index != widget.selected) {
      _controller.animateTo(widget.selected);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tabs = SizedBox(
      height: math.max(
        36,
        MediaQuery.textScalerOf(context).scale(TabletUi.body) * 1.5 + 12,
      ),
      child: td.TTabsBar(
        controller: _controller,
        isScrollable: true,
        tabs: [for (final label in widget.labels) td.TTab(text: label)],
        onTap: (index) {
          // The parent can defer or reject navigation while an entry is open.
          if (_controller.index != widget.selected) {
            _controller.index = widget.selected;
          }
          widget.onSelect(index);
        },
      ),
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: const BoxDecoration(
        color: salesPaper,
        border: Border(bottom: BorderSide(color: salesLine)),
      ),
      child: widget.action == null
          ? tabs
          : Row(
              children: [
                Expanded(child: tabs),
                const SizedBox(width: 12),
                widget.action!,
              ],
            ),
    );
  }
}

class SalesGrid extends StatelessWidget {
  static const compactHeadingInset = 3.0;
  static const compactCellInset = 4.0;
  static const _maxPinnedFraction = .62;

  const SalesGrid({
    super.key,
    required this.columns,
    required this.rows,
    this.compact = false,
    this.alignEnd = const {},
    this.rowKeys,
    this.rowColors,
    this.dataRowColor,
    this.showHeader = true,
    this.headingColor = salesTableHeader,
    this.horizontalScroll = true,
    this.minRowHeight,
    this.rowHeights,
    this.minHeadingHeight,
    this.columnDividers = false,
    this.frozenColumns = 0,
    this.headerWidgets = const {},
  }) : assert(rowHeights == null || rowHeights.length == rows.length),
       assert(rowKeys == null || rowKeys.length == rows.length),
       assert(rowColors == null || rowColors.length == rows.length);
  final List<RecordColumn> columns;
  final List<List<Widget>> rows;
  final bool compact;
  final Set<int> alignEnd;

  final List<Key>? rowKeys;
  final List<Color>? rowColors;
  final Color? dataRowColor;
  final bool showHeader;
  final Color headingColor;
  final bool horizontalScroll;
  final double? minRowHeight;
  final List<double>? rowHeights;
  final double? minHeadingHeight;
  final bool columnDividers;
  final int frozenColumns;
  final Map<int, Widget> headerWidgets;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, viewport) {
      final minimum = columns.fold(
        0.0,
        (total, column) => total + column.width,
      );
      final width = math.max(minimum, viewport.maxWidth);
      final listPin = context
          .dependOnInheritedWidgetOfExactType<_PinnedListViewport>();
      if (listPin != null &&
          listPin.count > 0 &&
          listPin.count < columns.length &&
          minimum > listPin.visibleWidth) {
        final left = columns
            .take(listPin.count)
            .fold(0.0, (w, c) => w + c.width);
        final pinnedWidth = math.min(
          left,
          listPin.visibleWidth * _maxPinnedFraction,
        );
        final text = MediaQuery.textScalerOf(context).scale(13);
        final rowHeight = math.max(minRowHeight ?? 34.0, text * 3.6 + 2);
        final headingHeight = math.max(minHeadingHeight ?? 26.0, text * 1.65);
        return Stack(
          children: [
            Padding(
              padding: EdgeInsets.only(left: pinnedWidth),
              child: _section(
                context,
                listPin.count,
                columns.length,
                width - pinnedWidth,
                minimum - left,
                rowHeight: rowHeight,
                headingHeight: headingHeight,
              ),
            ),
            Positioned.fill(
              child: AnimatedBuilder(
                animation: listPin.scroll,
                builder: (_, child) => Align(
                  alignment: Alignment.centerLeft,
                  child: Transform.translate(
                    offset: Offset(
                      listPin.scroll.hasClients ? listPin.scroll.offset : 0,
                      0,
                    ),
                    child: child,
                  ),
                ),
                child: Listener(
                  behavior: HitTestBehavior.opaque,
                  child: DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: const BoxDecoration(
                      border: Border(right: BorderSide(color: salesLineStrong)),
                    ),
                    // Keep the text in proportion when the frozen pane hits its
                    // width limit. Unpinning restores the full system scale.
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: math.max(
                        1.0,
                        text / 13 * pinnedWidth / left,
                      ),
                      child: _section(
                        context,
                        0,
                        listPin.count,
                        pinnedWidth,
                        left,
                        rowHeight: rowHeight,
                        headingHeight: headingHeight,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      }
      final pin = frozenColumns.clamp(0, columns.length);
      if (horizontalScroll &&
          pin > 0 &&
          pin < columns.length &&
          minimum > viewport.maxWidth) {
        final pinnedNatural = columns
            .take(pin)
            .fold(0.0, (sum, col) => sum + col.width);
        final pinnedWidth = math.min(
          pinnedNatural,
          viewport.maxWidth * _maxPinnedFraction,
        );
        final scaledText = MediaQuery.textScalerOf(context).scale(14);
        // Both tables have one header and one identically sized row per SKU.
        // Only the right-hand table takes part in the horizontal scroll.
        final rowHeight = math.max(
          minRowHeight ?? 44.0,
          2 * scaledText * 1.5 + 4,
        );
        final headerHeight = math.max(
          minHeadingHeight ?? 24.0,
          2 * scaledText * 1.3,
        );
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: const BoxDecoration(
                border: Border(right: BorderSide(color: salesLineStrong)),
              ),
              child: _section(
                context,
                0,
                pin,
                pinnedWidth,
                pinnedNatural,
                rowHeight: rowHeight,
                headingHeight: headerHeight,
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                key: const ValueKey('scrollable-detail-columns'),
                primary: false,
                scrollDirection: Axis.horizontal,
                child: _section(
                  context,
                  pin,
                  columns.length,
                  math.max(
                    minimum - pinnedNatural,
                    viewport.maxWidth - pinnedWidth,
                  ),
                  minimum - pinnedNatural,
                  rowHeight: rowHeight,
                  headingHeight: headerHeight,
                ),
              ),
            ),
          ],
        );
      }
      final table = _section(context, 0, columns.length, width, minimum);
      return horizontalScroll
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: table,
            )
          : table;
    },
  );
  Widget _section(
    BuildContext context,
    int start,
    int end,
    double sectionWidth,
    double baseWidth, {
    double? rowHeight,
    double? headingHeight,
  }) {
    final cellPadding = EdgeInsets.symmetric(
      horizontal: compact ? compactCellInset : 6,
      vertical: compact ? 0 : 2,
    );
    return DefaultTextStyle.merge(
      style: salesTableCellStyle,
      child: SizedBox(
        width: sectionWidth,
        child: Table(
          columnWidths: {
            for (var i = start; i < end; i++)
              i - start: FixedColumnWidth(
                columns[i].width / baseWidth * sectionWidth,
              ),
          },
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          border: TableBorder(
            top: const BorderSide(color: salesLine),
            horizontalInside: const BorderSide(color: salesLine),
            verticalInside: columnDividers
                ? const BorderSide(color: salesLine)
                : BorderSide.none,
          ),
          children: [
            if (showHeader)
              TableRow(
                decoration: BoxDecoration(color: headingColor),
                children: [
                  for (var col = start; col < end; col++)
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: compact ? compactCellInset : 6,
                        vertical: compact ? compactHeadingInset : 6,
                      ),
                      child: ConstrainedBox(
                        constraints: headingHeight == null
                            ? BoxConstraints(minHeight: minHeadingHeight ?? 0)
                            : BoxConstraints.tightFor(height: headingHeight),
                        child: Align(
                          alignment: alignEnd.contains(col)
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child:
                              headerWidgets[col] ??
                              Text(
                                columns[col].title,
                                textAlign: alignEnd.contains(col)
                                    ? TextAlign.end
                                    : TextAlign.start,
                                style: salesTableHeadingStyle,
                              ),
                        ),
                      ),
                    ),
                ],
              ),
            for (var index = 0; index < rows.length; index++)
              TableRow(
                key: switch (rowKeys?[index]) {
                  final LocalKey key => key,
                  final key? => ValueKey(key),
                  null => null,
                },
                decoration: BoxDecoration(
                  color:
                      rowColors?[index] ??
                      dataRowColor ??
                      (index.isEven ? salesPaper : salesTableAlternate),
                ),
                children: [
                  for (var col = start; col < end; col++)
                    Padding(
                      padding: cellPadding,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight:
                              rowHeights?[index] ??
                              rowHeight ??
                              minRowHeight ??
                              (compact ? 32 : TabletUi.rowHeight - 4),
                          maxHeight:
                              rowHeights?[index] ??
                              rowHeight ??
                              double.infinity,
                        ),
                        child: Align(
                          alignment: alignEnd.contains(col)
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: rows[index][col],
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

// Keep identifiers, quantities, and amounts together. Secondary columns return
// as soon as space permits and are always available in the full table.
List<RecordColumn> _commonDocumentColumns(
  List<RecordColumn> columns,
  double viewport,
  double scale,
) {
  final compact = [
    for (final c in columns)
      (
        title: c.title,
        width: math.min(c.width, _listColumnWidth(c.title) * scale),
      ),
  ];
  var width = compact.fold(0.0, (sum, c) => sum + c.width);
  for (final title in [
    '整单备注',
    '来源单号',
    '订货号',
    '操作',
    '店员',
    '操作人',
    '发货仓库',
    '付款方式',
    '订货门店',
    '核销',
    '物料色号',
    '成衣颜色',
    '订单类型',
    '名称',
    '明细备注',
    '入库仓库',
    '日期',
    '已发',
    '已入库',
    if (columns.any((column) => column.title == '本款要求')) '小计',
  ]) {
    if (width <= viewport) break;
    final index = compact.indexWhere((c) => c.title == title);
    if (index >= 0) width -= compact.removeAt(index).width;
  }
  return compact;
}

double _listColumnWidth(String title) => switch (title) {
  '序号' => 72,
  '退货单' => 94,
  '款号 / 品名' => 112,
  '颜色 / 尺码' => 88,
  '批次' || '款号' || '物料编号' || '订货号' || '来源单号' => 86,
  '日期' || '订货日期' || '交货日期' => 76,
  '客户' || '供应商' || '厂家' || '物料名称' || '名称' => 84,
  '明细备注' || '整单备注' => 94,
  '本款要求' => 70,
  '图' => 42,
  '数量' || '已发' || '尺码' => 40,
  '颜色' || '待发数' => 48,
  '金额' || '单价' || '小计' || '实收' || '未结' || '总额' || '核销' => 68,
  '发货状态' || '单据状态' || '入库状态' => 74,
  '操作' => 84,
  _ => 68,
};

class _PinnedListViewport extends InheritedWidget {
  const _PinnedListViewport({
    required this.visibleWidth,
    required this.count,
    required this.scroll,
    required super.child,
  });
  final double visibleWidth;
  final int count;
  final ScrollController scroll;

  @override
  bool updateShouldNotify(_PinnedListViewport old) =>
      old.visibleWidth != visibleWidth ||
      old.count != count ||
      old.scroll != scroll;
}

class SalesListSource<T> {
  const SalesListSource({
    required this.api,
    required this.token,
    required this.path,
    required this.decode,
    required this.dateLabel,
    this.clerkLabel = '店员',
    this.showOrderStatus = false,
    this.pendingOnly,
  });

  final ErpApi api;
  final String token;
  final String path;
  final T Function(Map<String, dynamic>) decode;
  final String dateLabel;
  final String clerkLabel;
  final bool showOrderStatus;
  final bool? pendingOnly;
}

enum _OrderListStatus {
  all('', '全部状态'),
  pending('pending', '待发货'),
  partial('partial', '部分发货'),
  fulfilled('fulfilled', '已发齐');

  const _OrderListStatus(this.code, this.label);
  final String code;
  final String label;
}

typedef DocumentLine = ({
  String code,
  String party,
  String item,
  String spec,
  String quantity,
  String? notes,
});

String documentItemName(String? code, String name) =>
    code == null || code.isEmpty ? name : '$code · $name';

Iterable<DocumentLine> orderDocumentLines(OrderRead order) => [
  for (final line in order.lines)
    (
      code: order.code,
      party: customerDocumentLabel(order.customerCode, order.customerName),
      item: line.specialName?.isNotEmpty == true
          ? line.specialName!
          : documentItemName(line.styleCode, line.styleName),
      spec: line.skuId == null ? '特殊货品' : '${line.color} / ${line.size}',
      quantity: '${line.quantity} 件',
      notes: line.notes,
    ),
];

class _DocumentLineRow extends StatelessWidget {
  const _DocumentLineRow({
    this.line,
    this.color = salesTableHeader,
    this.onTap,
  });

  final DocumentLine? line;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final item = line;
    final header = item == null;
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
      fontWeight: FontWeight.w600,
      color: salesRailText,
    );
    final cells = header
        ? [
            Text('单号 / 往来方或仓库', style: style),
            Text('货品或项目', style: style),
            Text('规格', style: style),
            Text('数量', style: style),
            Text('明细内容 / 备注', style: style),
          ]
        : [
            RecordIdentity(item.code, item.party),
            Text(item.item),
            Text(item.spec),
            Text(item.quantity),
            Text(item.notes?.isNotEmpty == true ? item.notes! : '—'),
          ];
    const weights = [18, 19, 10, 9, 22];
    return Material(
      color: color,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: header ? 34 : 44),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: salesLine)),
          ),
          child: Row(
            children: [
              for (var column = 0; column < cells.length; column++)
                Expanded(
                  flex: weights[column],
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 5,
                    ),
                    child: Align(
                      alignment: column == 3
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: cells[column],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class DocumentDetailTable<T> {
  const DocumentDetailTable(
    this.columns,
    this.rows, {
    this.numericColumns = const [],
  });

  final List<RecordColumn> numericColumns;

  final List<RecordColumn> columns;
  final Iterable<List<Widget> Function()> Function(T) rows;
}

class SortableTableHeader extends StatelessWidget {
  const SortableTableHeader(
    this.label, {
    super.key,
    required this.ascending,
    required this.onPressed,
  });

  final String label;
  final bool? ascending;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final direction = switch (ascending) {
      true => '正序，点击切换倒序',
      false => '倒序，点击切换正序',
      null => '点击正序排列',
    };
    return Tooltip(
      message: '$label：$direction',
      child: InkWell(
        onTap: onPressed,
        child: SizedBox(
          height: 30,
          child: Row(
            children: [
              Flexible(
                child: Text(
                  label,
                  style: salesTableHeadingStyle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 3),
              Icon(
                switch (ascending) {
                  true => Icons.arrow_upward,
                  false => Icons.arrow_downward,
                  null => Icons.unfold_more,
                },
                size: 14,
                color: ascending == null ? salesMuted : salesPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RecordList<T> extends StatefulWidget {
  static void refreshAt(BuildContext context) {
    final state = context.findAncestorStateOfType<_RecordViewState<dynamic>>();
    if (state != null) {
      state._load(state._page, keepVisible: true, resetPosition: false);
    }
  }

  const RecordList({
    super.key,
    required this.title,
    required this.hint,
    required this.empty,
    this.load,
    this.salesSource,
    required this.columns,
    required this.cells,
    this.initialQuery = '',
    this.inlineCount = false,
    this.compact = false,
    this.alignEnd = const {},
    this.rowColor,
    this.legend,
    this.filters,
    this.queryToolbar,
    this.columnHeaders = const {},
    this.keywordAction,
    this.searchLabel,
    this.resultsSliver,
    this.pageActions,
    this.summaryRow,
    this.summaryOnNarrowScreens = false,
    this.documentLines,
    this.documentKind,
    this.detailTable,
    this.onOpen,
    this.showSequence = false,
    this.showFiltersInitially = false,

    this.active = true,
    this.filterRevision = 0,
    this.action,
    this.footer,
  }) : assert((load == null) != (salesSource == null));

  final String title;
  final String hint;
  final String empty;
  final RecordLoader<T>? load;
  final SalesListSource<T>? salesSource;
  final List<RecordColumn> columns;
  final List<Widget> Function(T) cells;
  final String initialQuery;
  final String? searchLabel;
  final bool inlineCount;
  final bool compact;
  final Set<int> alignEnd;
  final Color Function(T)? rowColor;
  final Widget? legend;
  final Widget? filters;
  final Widget Function(Widget keyword)? queryToolbar;
  final Map<String, Widget> columnHeaders;
  final Widget Function(ValueChanged<String> search)? keywordAction;
  final Widget Function(List<T> items)? resultsSliver;
  final Widget Function(List<T> items)? pageActions;
  final Widget Function(T item)? summaryRow;
  final bool summaryOnNarrowScreens;
  final Iterable<DocumentLine> Function(T item)? documentLines;
  final DocumentListKind? documentKind;
  final DocumentDetailTable<T>? detailTable;
  final ValueChanged<T>? onOpen;
  final bool showSequence;
  final bool showFiltersInitially;

  final bool active;
  final int filterRevision;
  final Widget? action;
  final Widget Function(List<T>)? footer;

  @override
  State<RecordList<T>> createState() => _RecordListState<T>();
}

class _RecordListState<T> extends State<RecordList<T>> {
  bool _detail = false;
  bool _detailVisited = false;

  @override
  Widget build(BuildContext context) {
    if (widget.detailTable == null && widget.documentLines == null) {
      return _RecordView(config: widget);
    }
    // Each visited query keeps its own form, requested page and scroll controllers.
    return IndexedStack(
      index: _detail ? 1 : 0,
      sizing: StackFit.expand,
      children: [
        _RecordView(config: widget, visible: !_detail, onMode: _switchMode),
        if (_detailVisited)
          _RecordView(
            config: widget,
            detail: true,
            visible: _detail,
            onMode: _switchMode,
          ),
      ],
    );
  }

  void _switchMode(bool detail) => setState(() {
    _detail = detail;
    _detailVisited = true;
  });
}

class _RecordView<T> extends StatefulWidget {
  const _RecordView({
    required this.config,
    this.detail = false,
    this.visible = true,
    this.onMode,
  });

  final RecordList<T> config;
  final bool detail;
  final bool visible;
  final ValueChanged<bool>? onMode;

  @override
  State<_RecordView<T>> createState() => _RecordViewState<T>();
}

class _RecordViewState<T> extends State<_RecordView<T>> {
  RecordList<T> get config => widget.config;
  final _horizontal = ScrollController();
  final _vertical = ScrollController();
  late final TextEditingController _query;
  Timer? _debounce;
  late bool _filtersOpen = config.showFiltersInitially;
  bool? _preferSummary;
  bool get _detailQuery => widget.detail;
  bool _freezeCustomer = true;
  bool _allColumns = false;
  Map<String, String> _documentCriteria = {};
  bool get _showSummary =>
      !_detailQuery &&
      config.summaryRow != null &&
      (_preferSummary ??
          (config.summaryOnNarrowScreens
              ? MediaQuery.sizeOf(context).width < 1100
              : MediaQuery.sizeOf(context).height >= 520));
  int _page = 1;
  // Older servers have only the per-document endpoint. Keep their page and
  // the visible block of 25 lines separate. Null opens the last block on Back.
  bool _legacyDocuments = false;
  int? _legacyChunk = 0;
  bool get _pagedDocuments =>
      config.documentKind != null ||
      T == SalesReturnRead ||
      config.salesSource?.path == ApiPath.ordersList;
  bool _refreshingSamePage = false;
  late Future<RecordPageData<T>> _future;
  Customer? _customer;
  StaffRead? _clerk;
  final _fromText = TextEditingController();
  final _toText = TextEditingController();
  String? _fromDate;
  String? _toDate;
  String? _dateError;
  _OrderListStatus _status = _OrderListStatus.all;

  Map<String, String> get _criteria => config.documentKind != null
      ? (Map.of(_documentCriteria)..remove('search'))
      : {
          if (_customer case final customer?)
            'customer_id': customer.id.toString(),
          if (_clerk case final clerk?) 'clerk_id': clerk.id.toString(),
          'date_from': ?_fromDate,
          'date_to': ?_toDate,
          if (_status != _OrderListStatus.all) 'status': _status.code,
        };

  @override
  void initState() {
    super.initState();
    _query = TextEditingController(text: config.initialQuery);
    _documentCriteria = {
      ...?config.documentKind?.defaultCriteria,
      if (config.initialQuery.isNotEmpty) 'search': config.initialQuery,
    };
    _future = _fetch()..ignore();
  }

  @override
  void didUpdateWidget(covariant _RecordView<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.visible) return;
    final pendingOnly = config.salesSource?.pendingOnly;
    if (pendingOnly != oldWidget.config.salesSource?.pendingOnly ||
        (config.documentKind == null &&
            config.filterRevision != oldWidget.config.filterRevision)) {
      if (pendingOnly == true && _status == _OrderListStatus.fulfilled) {
        _status = _OrderListStatus.all;
      }
      _debounce?.cancel();
      _page = 1;
      _legacyChunk = 0;
      if (_vertical.hasClients) _vertical.jumpTo(0);
      _refreshingSamePage = true;
      _future = _fetch()..ignore();
    } else if (((!oldWidget.visible || !oldWidget.config.active) &&
            config.active) ||
        config.filterRevision != oldWidget.config.filterRevision) {
      _refreshingSamePage = true;
      _future = _refreshCurrentPage();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _horizontal.dispose();
    _vertical.dispose();
    _fromText.dispose();
    _toText.dispose();
    _query.dispose();
    super.dispose();
  }

  String get _search => config.documentKind == null
      ? _query.text.trim()
      : _documentCriteria['search'] ?? '';

  Future<RecordPageData<T>> _fetch() async {
    final search = _search;
    final source = config.salesSource;
    final page = _page;
    if (source == null) return config.load!(search, page);
    final query = {
      if (source.pendingOnly case final pendingOnly?) 'pending': '$pendingOnly',
      ..._criteria,
    };
    Future<RecordPageData<T>> load(String path) => source.api.list(
      token: source.token,
      path: path,
      decode: source.decode,
      search: search,
      page: page,
      query: query,
    );
    if (_pagedDocuments && !_detailQuery) {
      return source.api.documentSummaries(
        token: source.token,
        path: source.path,
        decode: source.decode,
        search: search,
        page: page,
        query: query,
      );
    }
    if (_pagedDocuments && !_legacyDocuments) {
      final path = switch (source.path) {
        ApiPath.ordersList => ApiPath.ordersLinesList,
        ApiPath.salesReturnsList => ApiPath.salesReturnsLinesList,
        ApiPath.purchasesList => ApiPath.purchasesLinesList,
        ApiPath.receiptsList => ApiPath.receiptsLinesList,
        ApiPath.shipmentsList => ApiPath.shipmentsLinesList,
        _ => throw StateError('未知单据查询路径 ${source.path}'),
      };
      try {
        return await load(path);
      } on ApiFailure catch (error) {
        if (error.status != 404 || page != 1) rethrow;
        _legacyDocuments = true;
      }
    }
    return load(source.path);
  }

  Future<RecordPageData<T>> _refreshCurrentPage() {
    late final Future<RecordPageData<T>> request;
    request = _fetch().onError<ApiFailure>((error, stack) {
      // Disabling the last active record can remove the current page.
      if (error.status == 404 && _page > 1 && mounted && _future == request) {
        _page = 1;
        _legacyChunk = 0;
        if (_vertical.hasClients) _vertical.jumpTo(0);
        return _fetch();
      }
      return Future<RecordPageData<T>>.error(error, stack);
    });
    return request..ignore();
  }

  void _load(
    int page, {
    VoidCallback? updateFilters,
    bool keepVisible = false,
    bool resetPosition = true,
    bool openLastChunk = false,
  }) {
    _debounce?.cancel();
    if (resetPosition && _vertical.hasClients) _vertical.jumpTo(0);
    setState(() {
      updateFilters?.call();
      if (resetPosition) _legacyChunk = openLastChunk ? null : 0;
      _refreshingSamePage = keepVisible;
      _page = page;
      // FutureBuilder subscribes on the next frame. A local/network failure can
      // arrive sooner; it must still be displayed by the builder.
      _future = keepVisible ? _refreshCurrentPage() : (_fetch()..ignore());
    });
  }

  void _replaceKeyword(String value) {
    _debounce?.cancel();
    _query.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    _load(1, keepVisible: true);
  }

  Widget _searchField() => Builder(
    builder: (context) {
      final framed = CompactFilterBox.contains(context);
      return TextField(
        key: const ValueKey('list-keyword'),
        controller: _query,
        style: Theme.of(context).textTheme.bodyMedium,
        textAlignVertical: TextAlignVertical.center,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: config.hint,
          isDense: framed,
          contentPadding: framed
              ? const EdgeInsets.symmetric(horizontal: 7)
              : const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 28,
            minHeight: 32,
          ),
          prefixIcon: framed
              ? null
              : const Icon(Icons.search, color: salesMuted, size: 16),
        ),
        onSubmitted: (_) => _load(1, keepVisible: true),
        onChanged: (_) {
          _debounce?.cancel();
          _debounce = Timer(
            const Duration(milliseconds: 350),
            () => _load(1, keepVisible: true),
          );
        },
      );
    },
  );

  Widget _keywordField({String? label}) {
    return CompactFilterBox(
      trailing: SizedBox.square(
        dimension: kMinInteractiveDimension,
        child: ValueListenableBuilder<TextEditingValue>(
          valueListenable: _query,
          builder: (context, value, _) => value.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: '清空搜索',
                  icon: const Icon(Icons.close, size: 17),
                  onPressed: () => _replaceKeyword(''),
                ),
        ),
      ),
      child: ListFilterLabel(label ?? '关键词', child: _searchField()),
    );
  }

  void _applyDates({bool submitted = false}) {
    final from = parseBusinessDate(_fromText.text);
    final to = parseBusinessDate(_toText.text);
    String? error;
    if ((_fromText.text.isNotEmpty && from == null) ||
        (_toText.text.isNotEmpty && to == null)) {
      if (submitted ||
          (_fromText.text.length >= 10 && from == null) ||
          (_toText.text.length >= 10 && to == null)) {
        error = '请输入有效日期（YYYY-MM-DD）';
      }
      setState(() => _dateError = error);
      return;
    }
    if (from != null && to != null && from.isAfter(to)) {
      setState(() => _dateError = '截止日期不能早于起始日期');
      return;
    }
    final first = from == null ? null : displayDate(from.toIso8601String());
    final last = to == null ? null : displayDate(to.toIso8601String());
    if (first == _fromDate && last == _toDate) {
      setState(() => _dateError = null);
      return;
    }
    _load(
      1,
      updateFilters: () {
        _dateError = null;
        _fromDate = first;
        _toDate = last;
      },
    );
  }

  Widget _dateField(String label, TextEditingController controller) =>
      WheelDateInput(
        showFilterLabel: true,
        key: ValueKey(label),
        label: label,
        controller: controller,
        decoration: listFilterDecoration.copyWith(
          isDense: false,
          hintText: '年-月-日',
        ),
        onChanged: (_) => _applyDates(),
        onSubmitted: (_) => _applyDates(submitted: true),
      );

  List<Widget> _salesFilters(SalesListSource<T> source) => [
    ListFilterLookup<Customer>(
      label: '客户',
      allLabel: '全部客户',
      value: _customer,
      name: (item) => item.name,
      code: (item) => item.code,
      load: (query, page) async {
        final result = await source.api.customers(source.token, query, page);
        return (items: result.results, hasNext: result.next != null);
      },
      onSelected: (item) => _load(1, updateFilters: () => _customer = item),
    ),
    _dateField('${source.dateLabel}从', _fromText),
    _dateField('${source.dateLabel}至', _toText),
    ListFilterLookup<StaffRead>(
      label: source.clerkLabel,
      allLabel: '全部${source.clerkLabel}',
      value: _clerk,
      name: (item) => item.name.isEmpty ? item.username : item.name,
      code: (item) => item.username,
      load: (query, page) async {
        final result = await source.api.clerks(source.token, query, page);
        return (items: result.results, hasNext: result.next != null);
      },
      onSelected: (item) => _load(1, updateFilters: () => _clerk = item),
    ),
    if (source.showOrderStatus && config.summaryRow == null)
      ListFilterSelect<_OrderListStatus>(
        label: '状态',
        value: _status,
        valueText: _status.label,
        options: {
          for (final status in _OrderListStatus.values)
            if (source.pendingOnly != true ||
                status != _OrderListStatus.fulfilled)
              status: status.label,
        },
        onSelected: (status) => _load(1, updateFilters: () => _status = status),
      ),
  ];

  Widget _clearSalesFilters() => TabletAction(
    '清除',
    onPressed:
        _query.text.isEmpty &&
            _criteria.isEmpty &&
            _fromText.text.isEmpty &&
            _toText.text.isEmpty
        ? null
        : () => _load(
            1,
            keepVisible: true,
            updateFilters: () {
              _query.clear();
              _customer = null;
              _clerk = null;
              _fromText.clear();
              _toText.clear();
              _fromDate = null;
              _toDate = null;
              _dateError = null;
              _status = _OrderListStatus.all;
            },
          ),
  );

  Widget? _documentQuerySwitch() =>
      config.documentLines == null && config.detailTable == null
      ? null
      : SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('批次查询')),
            ButtonSegment(value: true, label: Text('明细查询')),
          ],
          selected: {_detailQuery},
          showSelectedIcon: false,
          style: salesQuerySegmentStyle,
          onSelectionChanged: (value) {
            final details = value.single;
            if (details == _detailQuery) return;
            FocusManager.instance.primaryFocus?.unfocus();
            widget.onMode?.call(details);
          },
        );

  bool get _canSwitchSummary => config.summaryRow != null && !_detailQuery;

  Widget _orderToolbar(SalesListSource<T> source) {
    final statuses = _OrderListStatus.values
        .where(
          (s) => source.pendingOnly != true || s != _OrderListStatus.fulfilled,
        )
        .toList();
    final queryModes = _documentQuerySwitch();
    final viewSwitch = IconButton(
      tooltip: _showSummary
          ? '切换到明细表格'
          : '切换到${source.showOrderStatus ? '订单' : '销售单'}摘要',
      icon: Icon(
        _showSummary ? Icons.table_chart_outlined : Icons.view_agenda_outlined,
        size: 20,
      ),
      onPressed: () => setState(() => _preferSummary = !_showSummary),
    );
    final applied = <({String label, String field, VoidCallback clear})>[
      if (_customer case final customer?)
        (label: customer.name, field: '客户', clear: () => _customer = null),
      if (_clerk case final clerk?)
        (
          label: clerk.name.isEmpty ? clerk.username : clerk.name,
          field: source.clerkLabel,
          clear: () => _clerk = null,
        ),
      if (_fromDate != null)
        (
          label: '从 $_fromDate',
          field: '起始日期',
          clear: () {
            _fromDate = null;
            _fromText.clear();
          },
        ),
      if (_toDate != null)
        (
          label: '至 $_toDate',
          field: '结束日期',
          clear: () {
            _toDate = null;
            _toText.clear();
          },
        ),
    ];
    final filterLabel = applied.isEmpty ? '筛选' : '筛选 (${applied.length})';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 2),
          child: LayoutBuilder(
            builder: (context, bounds) {
              final search = _keywordField();
              final filter = SizedBox(
                height: CompactFilterBox.fieldHeight(context),
                child: TabletAction(
                  filterLabel,
                  icon: Icons.tune,
                  onPressed: () {
                    if (_filtersOpen) {
                      _applyDates(submitted: true);
                      if (_dateError != null) return;
                    }
                    FocusManager.instance.primaryFocus?.unfocus();
                    setState(() => _filtersOpen = !_filtersOpen);
                  },
                ),
              );
              if (bounds.maxWidth < 440 ||
                  MediaQuery.textScalerOf(context).scale(14) > 21) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    search,
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        filter,
                        if (config.filters case final field?)
                          SizedBox(
                            width: 130,
                            child: CompactFilterBox(child: field),
                          ),
                        if (!source.showOrderStatus && _canSwitchSummary)
                          viewSwitch,
                        ?queryModes,
                        ?config.action,
                      ],
                    ),
                  ],
                );
              }
              final showTitle =
                  bounds.maxWidth >= 780 &&
                  MediaQuery.sizeOf(context).height >= 520;
              return Row(
                children: [
                  if (showTitle) ...[
                    Text(
                      config.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: salesInk,
                      ),
                    ),
                    const SizedBox(width: 24),
                  ],
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 320),
                            child: search,
                          ),
                        ),
                        const SizedBox(width: 8),
                        filter,
                        if (config.filters case final field?) ...[
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 130,
                            child: CompactFilterBox(child: field),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (!source.showOrderStatus && _canSwitchSummary) viewSwitch,
                  ?queryModes,
                  if (queryModes != null && config.action != null)
                    const SizedBox(width: 8),
                  ?config.action,
                ],
              );
            },
          ),
        ),
        if (_filtersOpen)
          TabletFilterPanel(
            fields: _salesFilters(source),
            actions: [_clearSalesFilters()],
            error: _dateError,
          )
        else if (applied.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final criterion in applied)
                  InputChip(
                    label: Text(criterion.label),
                    deleteButtonTooltipMessage: '移除${criterion.field}条件',
                    deleteIcon: const Icon(Icons.close, size: 15),
                    onDeleted: () => _load(1, updateFilters: criterion.clear),
                    backgroundColor: salesPrimaryLight,
                    side: BorderSide.none,
                  ),
              ],
            ),
          ),
        if (source.showOrderStatus)
          SalesTabs(
            labels: [
              for (final status in statuses)
                status == _OrderListStatus.all
                    ? (source.pendingOnly == true ? '全部待发订单' : '全部')
                    : status.label,
            ],
            selected: statuses.indexOf(_status),
            onSelect: (index) =>
                _load(1, updateFilters: () => _status = statuses[index]),
            action: _canSwitchSummary ? viewSwitch : null,
          ),
      ],
    );
  }

  Widget _documentToolbar(
    DocumentListKind kind,
    SalesListSource<T> source,
    bool canExpandColumns,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(10, 4, 10, 2),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ?_documentQuerySwitch(),
                if (canExpandColumns)
                  RecordColumnSwitch(
                    allColumns: _allColumns,
                    onPressed: () {
                      if (_horizontal.hasClients) _horizontal.jumpTo(0);
                      setState(() => _allColumns = !_allColumns);
                    },
                  ),
              ],
            ),
            ?config.action,
          ],
        ),
      ),
      DocumentListFilters(
        kind: kind,
        detail: _detailQuery,
        api: source.api,
        token: source.token,
        initialSearch: config.initialQuery,
        searchHint: config.hint,
        onApply: (criteria) =>
            _load(1, updateFilters: () => _documentCriteria = criteria),
      ),
    ],
  );

  List<Widget> _recordIndicators(T item) {
    final modified = switch (item) {
      LifecycleDocument r => r.isModified == true,
      ShipmentRead r => r.isModified == true,
      SalesReturnRead r => r.isModified == true,
      _ => false,
    };
    final shared = switch (item) {
      PurchaseOrderRead r => r.shareConfirmedAt != null,
      ReceiptRead r => r.shareConfirmedAt != null,
      ShipmentRead r => r.hasSharedVersion ?? (r.shareConfirmedAt != null),
      SalesReturnRead r => r.shareConfirmedAt != null,
      ReturnRequestRead r => r.shareConfirmedAt != null,
      _ => false,
    };
    return [DocumentShareMark(shared), DocumentEditMark(modified)];
  }

  Widget _toolbar(bool canExpandColumns) {
    final source = config.salesSource;
    if (config.queryToolbar case final builder?) {
      // A named search field retains the standard clear button in custom toolbars.
      return builder(
        config.searchLabel == null
            ? ListFilterLabel('关键词', child: _searchField())
            : _keywordField(label: config.searchLabel),
      );
    }
    if (config.documentKind case final kind?) {
      return _documentToolbar(kind, source!, canExpandColumns);
    }
    if (source != null) return _orderToolbar(source);
    final queryModes = _documentQuerySwitch();
    return TabletFilterPanel(
      fields: [
        _keywordField(label: config.searchLabel ?? '关键词'),
        ?config.filters,
      ],
      actions: [
        if (config.keywordAction case final shortcut?)
          shortcut(_replaceKeyword),
        ?queryModes,
        ?config.action,
      ],
    );
  }

  Widget _statusBar(
    RecordPageData<T> data,
    int? detailCount, {
    required bool ready,
    required int chunk,
    required int chunks,
  }) {
    final pageCount = math.max(1, (data.count / tabletRecordPageSize).ceil());
    final document = config.documentKind != null;
    final showPagination = document || _page > 1 || data.hasNext || chunks > 1;
    return SalesListFooter(
      legend: !_detailQuery && !_showSummary ? config.legend : null,
      countLabel: detailCount == null
          ? (_pagedDocuments ? '共 ${data.count} 张单据' : '${data.count} 条记录')
          : _pagedDocuments && !_legacyDocuments
          ? '共 ${data.count} 行明细 · 本页 $detailCount 行'
          : _pagedDocuments
          ? '共 ${data.count} 张单据 · 本页 $detailCount 行明细'
          : '${data.count} 条记录 · 本页 $detailCount 行明细',
      pagination: showPagination
          ? SalesListPagination(
              page: _page,
              pageLabel: chunks > 1
                  ? '单据第 $_page / $pageCount 页 · 明细第 ${chunk + 1}/$chunks 段'
                  : document
                  ? '第 $_page / $pageCount 页'
                  : null,
              hasPrevious: _page > 1 || chunk > 0,
              hasNext: data.hasNext || chunk + 1 < chunks,
              onPage: !ready
                  ? null
                  : (target) {
                      final nextChunk = chunk + (target - _page);
                      if (nextChunk >= 0 && nextChunk < chunks) {
                        if (_vertical.hasClients) _vertical.jumpTo(0);
                        setState(() => _legacyChunk = nextChunk);
                      } else {
                        _load(target, openLastChunk: target < _page);
                      }
                    },
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, viewport) => _buildList(context, viewport.maxWidth),
  );

  Widget _buildList(
    BuildContext context,
    double availableWidth,
  ) => FutureBuilder<RecordPageData<T>>(
    future: _future,
    builder: (context, snapshot) {
      final ready = snapshot.connectionState == ConnectionState.done;
      final data = ready || _refreshingSamePage ? snapshot.data : null;
      final items = data?.items ?? <T>[];
      Color rowBackground(int index, T item, {bool detail = false}) {
        if (switch (item) {
          LifecycleDocument record => record.isVoid == true,
          ShipmentRead sale => sale.isVoid == true,
          _ => false,
        }) {
          return salesDisabledRow;
        }
        final stripe = index.isOdd ? salesTableAlternate : salesPaper;
        return detail ? stripe : config.rowColor?.call(item) ?? stripe;
      }

      final isDocument =
          config.documentKind != null ||
          T == SalesReturnRead ||
          T == ReturnRequestRead;
      final orderList = config.documentKind == DocumentListKind.order;
      final hasIndicators = isDocument && !orderList;
      final showSequence = config.showSequence || isDocument;
      final detailTable = _detailQuery ? config.detailTable : null;
      final columnScale = math.max(
        1.0,
        MediaQuery.textScalerOf(context).scale(13) / 13,
      );
      final orderBatch = orderList && !_detailQuery;
      final showOrderCosts =
          orderBatch &&
          items.isNotEmpty &&
          items.every(
            (item) => item is OrderRead && item.canViewOrderCosts == true,
          );
      final sourceColumns = <RecordColumn>[
        if (hasIndicators) ...[
          (title: '分享', width: 58.0 * columnScale),
          (title: '改动', width: 46.0 * columnScale),
        ],
        if (showSequence)
          (title: '序号', width: (orderBatch ? 42.0 : 52.0) * columnScale),
        for (final column in detailTable?.columns ?? config.columns)
          (title: column.title, width: column.width * columnScale),
      ];
      // Keep the permission check in both column modes, including legacy responses.
      final allColumns = orderBatch && !showOrderCosts
          ? sourceColumns
                .where((col) => col.title != '成本' && col.title != '利润')
                .toList()
          : sourceColumns;
      // Return summaries use paired values. Their detail rows share the
      // compact quantity and amount columns of the other document lists.
      final compactDocument =
          config.documentKind != null &&
          (config.documentKind != DocumentListKind.salesReturn ||
              detailTable != null);
      final commonColumns = orderBatch
          ? allColumns.takeWhile((col) => col.title != '数量').toList()
          : compactDocument
          ? _commonDocumentColumns(allColumns, availableWidth, columnScale)
          : allColumns;
      final canExpandColumns = commonColumns.length < allColumns.length;
      // Measure the same document row using its full contents in both column modes.
      // A hidden product name can still carry a second line in the full view.
      final scaler = MediaQuery.textScalerOf(context);
      final cellLine =
          (scaler.scale(TabletUi.tableText) * salesTableCellStyle.height!)
              .ceilToDouble();
      final subtitleStyle = Theme.of(context).textTheme.bodySmall!;
      final subtitleLine =
          (scaler.scale(subtitleStyle.fontSize!) *
                  (subtitleStyle.height ?? 1.0))
              .ceilToDouble();
      final hasProductSubtitle =
          detailTable != null &&
          (config.documentKind == DocumentListKind.order ||
              config.documentKind == DocumentListKind.sale);
      final regularHeight = math.max(
        34.0,
        hasProductSubtitle
            ? cellLine + subtitleLine + RecordIdentity.padding.vertical
            : cellLine,
      );
      // The number column can be narrower when columns through the customer are pinned.
      // Reserve the space its badge needs at the narrowest supported layout.
      bool isCustomerColumn(RecordColumn column) =>
          column.title == '编号+客户' || column.title.split(' / ').first == '客户';

      double numberWidth(List<RecordColumn> columns) {
        final number = columns.indexWhere((col) => col.title == '批次');
        if (number < 0) return double.infinity;
        final customer = columns.indexWhere(isCustomerColumn);
        final pinned = columns
            .take(customer + 1)
            .fold(0.0, (sum, col) => sum + col.width);
        final factor = number <= customer && pinned > 0
            ? math.min(
                1.0,
                availableWidth * SalesGrid._maxPinnedFraction / pinned,
              )
            : 1.0;
        return columns[number].width * factor;
      }

      final badgeHeights = <String, double>{};
      double documentRowHeight(T item) {
        final (modified, disabled) = switch (item) {
          OrderRead r => (
            r.isModified == true && r.isVoid != true,
            r.isVoid == true,
          ),
          LifecycleDocument r => (r.isModified == true, r.isVoid == true),
          ShipmentRead r when detailTable != null => (
            r.isModified == true,
            r.isVoid == true,
          ),
          _ => (false, false),
        };
        if (!modified && !disabled) return regularHeight;
        final badge = disabled && modified && item is! ShipmentRead
            ? '已停用 · 已修改'
            : disabled
            ? '已停用'
            : '已修改';
        return badgeHeights.putIfAbsent(badge, () {
          final width = math.min(
            numberWidth(commonColumns),
            numberWidth(allColumns),
          );
          final painter =
              TextPainter(
                text: TextSpan(
                  text: badge,
                  style: DefaultTextStyle.of(context).style
                      .merge(salesTableCellStyle)
                      .merge(DocumentStatusTag.textStyle),
                ),
                textScaler: scaler,
                textDirection: Directionality.of(context),
              )..layout(
                maxWidth: math.max(
                  1.0,
                  width -
                      2 * SalesGrid.compactCellInset -
                      DocumentStatusTag.horizontalInsets,
                ),
              );
          final badgeHeight =
              painter.height.ceilToDouble() + DocumentStatusTag.verticalInsets;
          painter.dispose();
          final identityPadding = item is ShipmentRead
              ? RecordIdentity.padding.vertical
              : 0.0;
          return math.max(
            regularHeight,
            cellLine + badgeHeight + identityPadding,
          );
        });
      }

      final gridColumns = canExpandColumns && _allColumns
          ? allColumns
          : commonColumns;
      final visibleIndices = [
        for (final (i, column) in gridColumns.indexed)
          if (!identical(gridColumns, sourceColumns))
            sourceColumns.indexWhere((c) => c.title == column.title)
          else
            i,
      ];
      final customerIndex = gridColumns.indexWhere(isCustomerColumn);
      final pinCount = isDocument && _freezeCustomer ? customerIndex + 1 : 0;
      final headerWidgets = <int, Widget>{
        for (final (index, column) in gridColumns.indexed)
          index: ?config.columnHeaders[column.title],
        if (isDocument && customerIndex >= 0)
          customerIndex: InkWell(
            onTap: () => setState(() => _freezeCustomer = !_freezeCustomer),
            child: Tooltip(
              message: _freezeCustomer ? '取消冻结客户及左侧列' : '冻结客户及左侧列',
              child: Row(
                children: [
                  Flexible(
                    child: SalesRecordText(
                      gridColumns[customerIndex].title,
                      emphasized: true,
                    ),
                  ),
                  const SizedBox(width: 3),
                  Icon(
                    _freezeCustomer ? Icons.push_pin : Icons.push_pin_outlined,
                    size: 14,
                    color: _freezeCustomer ? salesPrimary : salesMuted,
                  ),
                ],
              ),
            ),
          ),
      };
      final alignedColumns = detailTable == null
          ? config.alignEnd
          : {
              for (final (index, column) in detailTable.columns.indexed)
                if (detailTable.numericColumns.contains(column)) index,
            };
      final leadingColumns = (hasIndicators ? 2 : 0) + (showSequence ? 1 : 0);
      final sourceAlignEnd = {
        for (final index in alignedColumns) index + leadingColumns,
      };
      final alignEnd = {
        for (final (index, source) in visibleIndices.indexed)
          if (sourceAlignEnd.contains(source)) index,
      };
      List<Widget> numbered(int index, T item, List<Widget> row) {
        final sourceCells = [
          if (hasIndicators) ..._recordIndicators(item),
          if (showSequence) SalesRecordText('${index + 1}'),
          ...row,
        ];
        final cells = [for (final i in visibleIndices) sourceCells[i]];
        final open = config.onOpen;
        if (open == null) return cells;
        return [
          for (final (column, cell) in cells.indexed)
            InkWell(
              onTap: () => open(item),
              child: Container(
                width: double.infinity,
                constraints: BoxConstraints(
                  minHeight: config.compact ? 34 : 40,
                ),
                alignment: alignEnd.contains(column)
                    ? Alignment.centerRight
                    : Alignment.centerLeft,
                child: cell,
              ),
            ),
        ];
      }

      final documentLines = config.documentLines;
      final detailGroups = detailTable == null
          ? null
          : [for (final item in items) (item, detailTable.rows(item))];
      final lineGroups =
          _detailQuery && documentLines != null && detailTable == null
          ? [for (final item in items) (item, documentLines(item))]
          : null;
      final legacyRowCount = _detailQuery && _legacyDocuments
          ? (detailGroups ?? lineGroups ?? const []).fold<int>(
              0,
              (sum, group) => sum + group.$2.length,
            )
          : 0;
      final chunks = math.max(
        1,
        (legacyRowCount / tabletRecordPageSize).ceil(),
      );
      final chunk = (_legacyChunk ?? chunks - 1).clamp(0, chunks - 1);
      List<(T, R)> visibleRows<R>(List<(T, Iterable<R>)> groups) {
        final rows = groups.expand(
          (group) => group.$2.map((row) => (group.$1, row)),
        );
        return _legacyDocuments
            ? rows
                  .skip(chunk * tabletRecordPageSize)
                  .take(tabletRecordPageSize)
                  .toList()
            : rows.toList();
      }

      final detailRows = detailGroups == null
          ? null
          : visibleRows(detailGroups);
      final details = lineGroups == null ? null : visibleRows(lineGroups);
      final hasTableRows = detailRows?.isNotEmpty ?? items.isNotEmpty;
      final filtered =
          _search.isNotEmpty ||
          !mapEquals(
            _criteria,
            config.documentKind?.defaultCriteria ?? const <String, String>{},
          );
      final table = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (detailTable != null)
            SalesGrid(
              columns: gridColumns,
              headerWidgets: headerWidgets,
              alignEnd: alignEnd,
              rows: const [],
              compact: true,
              minHeadingHeight: 26,
              horizontalScroll: !hasTableRows,
            )
          else if (details != null)
            const _DocumentLineRow()
          else if (config.resultsSliver == null && !_showSummary)
            SalesGrid(
              columns: gridColumns,
              headerWidgets: headerWidgets,
              rows: [
                for (final (index, item) in items.indexed)
                  numbered(index, item, config.cells(item)),
              ],
              compact: config.compact,
              minHeadingHeight: config.compact ? 26 : null,
              minRowHeight: config.compact ? 34 : null,
              rowHeights: !compactDocument
                  ? null
                  : items.map(documentRowHeight).toList(),
              alignEnd: alignEnd,
              horizontalScroll: !hasTableRows,
              rowColors: [
                for (final (index, item) in items.indexed)
                  rowBackground(index, item),
              ],
            ),
          if (!ready)
            const LinearProgressIndicator(
              minHeight: 2,
              semanticsLabel: '正在加载查询结果',
            ),
          if (ready && snapshot.hasError)
            switch (snapshot.error!) {
              ApiFailure(status: 403, :final requestId) => SalesListFeedback(
                icon: Icons.lock_outline,
                message: '暂无查看权限',
                description: '请联系管理员开通「${config.title}」的查看权限。',
                requestId: requestId,
                retryLabel: '重新检查',
                onRetry: () => _load(_page),
              ),
              final error => SalesListFeedback(
                icon: Icons.error_outline,
                message: requestFailure(error, '加载失败，请检查连接。'),
                onRetry: () => _load(_page),
              ),
            }
          else if (ready && data != null && items.isEmpty)
            SalesListFeedback(
              icon: filtered ? Icons.search_off_outlined : Icons.inbox_outlined,
              message: filtered ? '没有匹配记录' : config.empty,
            )
          else if (ready &&
              items.isNotEmpty &&
              (detailRows?.isEmpty == true || details?.isEmpty == true))
            const SalesListFeedback(
              icon: Icons.inbox_outlined,
              message: '本页单据暂无明细。',
            ),
        ],
      );
      final toolbar = Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: _toolbar(canExpandColumns),
      );
      final status = data == null
          ? const SizedBox.shrink()
          : _statusBar(
              data,
              detailRows?.length ?? details?.length,
              ready: ready,
              chunk: chunk,
              chunks: chunks,
            );
      final heading = config.inlineCount
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Semantics(
                header: true,
                child: Text(config.title, style: salesWorkbenchTitleStyle),
              ),
            );
      return Semantics(
        label: config.inlineCount ? config.title : null,
        child: Material(
          color: salesPaper,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(salesPanelRadius),
            side: const BorderSide(color: salesLine),
          ),
          clipBehavior: Clip.antiAlias,
          child: LayoutBuilder(
            builder: (context, bounds) {
              final query = toolbar.child;
              if (query is CatalogQueryBar &&
                  query.panel != null &&
                  MediaQuery.sizeOf(context).height <
                      MediaQuery.textScalerOf(context).scale(485)) {
                return query.compactPanel(context);
              }
              final limited = bounds.maxHeight < 260;
              final results = CustomScrollView(
                controller: _vertical,
                slivers: [
                  SliverToBoxAdapter(child: table),
                  if (detailTable != null)
                    SliverList.builder(
                      itemCount: detailRows!.length,
                      itemBuilder: (context, index) => SalesGrid(
                        columns: gridColumns,
                        alignEnd: alignEnd,
                        rows: [
                          numbered(
                            index,
                            detailRows[index].$1,
                            detailRows[index].$2(),
                          ),
                        ],
                        compact: true,
                        minRowHeight: 34,
                        rowHeights: !compactDocument
                            ? null
                            : [documentRowHeight(detailRows[index].$1)],
                        rowColors: [
                          rowBackground(
                            index,
                            detailRows[index].$1,
                            detail: true,
                          ),
                        ],
                        showHeader: false,
                        horizontalScroll: false,
                      ),
                    )
                  else if (details != null)
                    SliverList.builder(
                      itemCount: details.length,
                      itemBuilder: (context, index) {
                        final (item, line) = details[index];
                        final open = config.onOpen;
                        return _DocumentLineRow(
                          line: line,
                          color: rowBackground(index, item, detail: true),
                          onTap: open == null ? null : () => open(item),
                        );
                      },
                    )
                  else if (_showSummary)
                    SliverList.builder(
                      itemCount: items.length,
                      itemBuilder: (context, index) =>
                          config.summaryRow!(items[index]),
                    ),
                  if (config.resultsSliver case final builder?) builder(items),
                  if (!_detailQuery &&
                      items.isNotEmpty &&
                      config.footer != null)
                    SliverToBoxAdapter(child: config.footer!(items)),
                  if (limited) SliverToBoxAdapter(child: status),
                ],
              );
              final hasGrid =
                  detailTable != null ||
                  (config.resultsSliver == null &&
                      !_showSummary &&
                      details == null);
              final tableWidth = hasGrid && hasTableRows
                  ? gridColumns.fold<double>(
                      0,
                      (total, col) => total + col.width,
                    )
                  : 0.0;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Keep the active field mounted while the keyboard resizes the table.
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: bounds.maxHeight * 0.65,
                    ),
                    child: SingleChildScrollView(
                      primary: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          heading,
                          toolbar,
                          if (config.pageActions case final actions?)
                            actions(items),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: tableWidth <= bounds.maxWidth
                        ? results
                        : Scrollbar(
                            controller: _horizontal,
                            thumbVisibility: true,
                            scrollbarOrientation: ScrollbarOrientation.bottom,
                            notificationPredicate: (event) =>
                                event.metrics.axis == Axis.horizontal,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: SingleChildScrollView(
                                controller: _horizontal,
                                scrollDirection: Axis.horizontal,
                                child: SizedBox(
                                  width: tableWidth,
                                  child: _PinnedListViewport(
                                    visibleWidth: bounds.maxWidth,
                                    count: pinCount,
                                    scroll: _horizontal,
                                    child: results,
                                  ),
                                ),
                              ),
                            ),
                          ),
                  ),
                  if (!limited &&
                      tableWidth > bounds.maxWidth &&
                      bounds.maxHeight >= 340)
                    AnimatedBuilder(
                      animation: _horizontal,
                      builder: (_, _) {
                        final left =
                            _horizontal.hasClients && _horizontal.offset > 1;
                        final right =
                            !_horizontal.hasClients ||
                            !_horizontal.position.hasContentDimensions ||
                            _horizontal.position.extentAfter > 1;
                        return Text(
                          left && right
                              ? '← 可左右滑动查看更多列 →'
                              : left
                              ? '← 左侧还有列'
                              : '右侧还有列 →',
                          textAlign: TextAlign.center,
                          style: salesTableCellStyle.copyWith(
                            color: salesMuted,
                          ),
                        );
                      },
                    ),
                  if (!limited)
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: bounds.maxHeight * .30,
                      ),
                      child: SingleChildScrollView(
                        primary: false,
                        child: status,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      );
    },
  );
}

/// A retrieved document stays intact for totals and actions. Only build the
/// visible detail rows, including their thumbnail requests.
class PagedDocumentLines<T> extends StatefulWidget {
  const PagedDocumentLines({
    super.key,
    required this.lines,
    required this.builder,
  });

  final List<T> lines;
  final Widget Function(List<T> visible) builder;

  @override
  State<PagedDocumentLines<T>> createState() => _PagedDocumentLinesState<T>();
}

class _PagedDocumentLinesState<T> extends State<PagedDocumentLines<T>> {
  int _page = 1;

  @override
  Widget build(BuildContext context) {
    final lines = widget.lines;
    if (lines.length <= tabletRecordPageSize) return widget.builder(lines);
    final pages = (lines.length / tabletRecordPageSize).ceil();
    final page = _page.clamp(1, pages);
    final start = (page - 1) * tabletRecordPageSize;
    final end = math.min(start + tabletRecordPageSize, lines.length);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: SalesListPagination(
            page: page,
            pageLabel: '第 $page / $pages 页',
            hasNext: page < pages,
            onPage: (value) => setState(() => _page = value),
          ),
        ),
        widget.builder(lines.sublist(start, end)),
      ],
    );
  }
}

class SalesListFooter extends StatelessWidget {
  const SalesListFooter({
    super.key,
    required this.countLabel,
    required this.pagination,
    this.legend,
  });

  final String countLabel;
  final SalesListPagination? pagination;
  final Widget? legend;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
    decoration: const BoxDecoration(
      color: salesPaper,
      border: Border(top: BorderSide(color: salesLine)),
    ),
    child: Row(
      children: [
        if (legend case final leading?) ...[
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: leading,
            ),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            children: [
              Text(
                countLabel,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: salesMuted),
                textAlign: TextAlign.end,
              ),
              ?pagination,
            ],
          ),
        ),
      ],
    ),
  );
}

class SalesListPagination extends StatelessWidget {
  const SalesListPagination({
    super.key,
    required this.page,
    required this.hasNext,
    required this.onPage,
    this.pageLabel,
    this.hasPrevious,
  });

  final int page;
  final bool hasNext;
  final bool? hasPrevious;
  final String? pageLabel;
  final ValueChanged<int>? onPage;

  @override
  Widget build(BuildContext context) {
    Widget button(String label, int target, bool enabled) => Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: TextButton(
        onPressed: enabled && onPage != null ? () => onPage!(target) : null,
        child: Text(label),
      ),
    );
    return Wrap(
      alignment: WrapAlignment.end,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: [
        button('上一页', page - 1, hasPrevious ?? page > 1),
        Text(pageLabel ?? '第 $page 页'),
        button('下一页', page + 1, hasNext),
      ],
    );
  }
}

class SalesListFeedback extends StatelessWidget {
  const SalesListFeedback({
    super.key,
    required this.icon,
    required this.message,
    this.description,
    this.requestId,
    this.retryLabel = '重试',
    this.onRetry,
  });

  final IconData icon;
  final String message;
  final String? description;
  final String? requestId;
  final String retryLabel;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 24,
            color: icon == Icons.error_outline
                ? Theme.of(context).colorScheme.error
                : salesMuted,
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style:
                (description == null
                        ? Theme.of(context).textTheme.bodyMedium
                        : Theme.of(context).textTheme.titleMedium)
                    ?.copyWith(color: salesInk),
          ),
          if (description != null) ...[
            const SizedBox(height: 4),
            Text(
              description!,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: salesMuted),
            ),
          ],
          if (onRetry != null) ...[
            const SizedBox(height: 8),
            TabletAction(retryLabel, onPressed: onRetry),
          ],
          if (requestId?.isNotEmpty == true)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: ExpansionTile(
                dense: true,
                title: const Text('请求 ID'),
                expandedAlignment: Alignment.centerLeft,
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                children: [SelectableText(requestId!)],
              ),
            ),
        ],
      ),
    ),
  );
}

Future<bool?> confirmClearDocument(BuildContext context) => showDialog<bool>(
  context: context,
  builder: (context) => TabletDialog(
    width: 500,
    title: const Text('返回前处理单据内容'),
    content: const Text('选择「保留并返回」，下次打开时可以继续录入。'),
    actions: [
      td.TButton(
        variant: td.TButtonVariant.text,
        colorPreset: td.TButtonColorPreset.primary,
        size: td.TButtonSize.small,
        style: tabletButtonStyle,
        onPressed: () => Navigator.pop(context),
        child: const Text('继续编辑'),
      ),
      td.TButton(
        variant: td.TButtonVariant.text,
        colorPreset: td.TButtonColorPreset.danger,
        size: td.TButtonSize.small,
        style: tabletButtonStyle,
        onPressed: () => Navigator.pop(context, true),
        child: const Text('清空并返回'),
      ),
      TabletAction(
        '保留并返回',
        primary: true,
        onPressed: () => Navigator.pop(context, false),
      ),
    ],
  ),
);

class WorkspaceDetails extends StatefulWidget {
  const WorkspaceDetails({
    super.key,
    required this.section,
    required this.child,
  });
  final Object section;
  final Widget child;

  static WorkspaceDetailsState? maybeOf(BuildContext context) =>
      context.findAncestorStateOfType<WorkspaceDetailsState>();

  @override
  State<WorkspaceDetails> createState() => WorkspaceDetailsState();
}

class WorkspaceDetailsState extends State<WorkspaceDetails> {
  final _panels =
      <
        ({
          LocalHistoryEntry history,
          Widget content,
          Future<bool> Function()? confirmExit,
          VoidCallback? onBack,
        })
      >[];

  bool get hasEditor => _panels.any((panel) => panel.confirmExit != null);

  Future<bool> closeEditors() async {
    while (hasEditor) {
      if (!await closeEditor()) return false;
    }
    return true;
  }

  Future<bool> closeEditor() async {
    if (_panels.isEmpty) return true;
    final panel = _panels.last;
    final confirm = panel.confirmExit;
    if ((confirm != null && !await confirm()) ||
        !mounted ||
        _panels.lastOrNull?.history != panel.history) {
      return false;
    }
    panel.history.remove();
    return true;
  }

  Future<void> open(Widget Function(VoidCallback close) buildDetail) {
    if (!hasEditor) _reset();
    return _push<void>((close) => buildDetail(() => close(null)));
  }

  Future<T?> openEditor<T>(
    Widget Function(ValueChanged<T?> close) buildEditor, {
    required Future<bool> Function() confirmExit,
    VoidCallback? onBack,
  }) => _push(buildEditor, confirmExit: confirmExit, onBack: onBack);

  Future<T?> _push<T>(
    Widget Function(ValueChanged<T?> close) buildPanel, {
    Future<bool> Function()? confirmExit,
    VoidCallback? onBack,
  }) {
    final route = ModalRoute.of(context);
    if (route == null) return Future.value();
    final closed = Completer<T?>();
    T? result;
    late final LocalHistoryEntry history;
    history = LocalHistoryEntry(
      onRemove: () {
        if (mounted && _panels.any((panel) => panel.history == history)) {
          setState(
            () => _panels.removeWhere((panel) => panel.history == history),
          );
        }
        closed.complete(result);
      },
    );
    final content = buildPanel((value) {
      result = value;
      history.remove();
    });
    route.addLocalHistoryEntry(history);
    setState(
      () => _panels.add((
        history: history,
        content: content,
        confirmExit: confirmExit,
        onBack: onBack,
      )),
    );
    return closed.future;
  }

  void _reset() {
    final histories = _panels.reversed.map((panel) => panel.history).toList();
    _panels.clear();
    for (final history in histories) {
      history.remove();
    }
  }

  @override
  void didUpdateWidget(covariant WorkspaceDetails oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.section != widget.section) _reset();
  }

  @override
  void dispose() {
    _reset();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !hasEditor,
    onPopInvokedWithResult: (popped, _) {
      if (popped || !hasEditor) return;
      if (_panels.last.onBack case final back?) {
        back();
      } else {
        unawaited(closeEditor());
      }
    },
    child: Stack(
      fit: StackFit.expand,
      children: [
        Visibility(
          visible: _panels.isEmpty,
          maintainState: true,
          child: widget.child,
        ),
        for (final panel in _panels)
          Visibility(
            key: ObjectKey(panel.history),
            visible: panel.history == _panels.last.history,
            maintainState: true,
            child: panel.content,
          ),
      ],
    ),
  );
}

class _DetailHeading extends StatelessWidget {
  const _DetailHeading({
    required this.title,
    required this.close,
    this.badges = const [],
    this.actions,
  });

  final String title;
  final VoidCallback close;
  final List<Widget> badges;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    final embedded = WorkspaceDetails.maybeOf(context) != null;
    return ColoredBox(
      color: salesPaper,
      child: Padding(
        padding: EdgeInsets.only(left: embedded ? 4 : 14, right: 4),
        child: Row(
          children: [
            if (embedded) TabletBackButton(onPressed: close),
            Expanded(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, style: salesWorkbenchTitleStyle),
                  ),
                  ...badges,
                ],
              ),
            ),
            if (actions case final buttons?)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: SaleToolbarScope(
                  compact: false,
                  paddedTargets: true,
                  child: buttons,
                ),
              ),
            if (!embedded) TabletCloseButton(onPressed: close),
          ],
        ),
      ),
    );
  }
}

Widget _recordDetailBody(
  String title,
  Widget child,
  bool scrollBody,
  VoidCallback close,
) => Material(
  color: salesCanvas,
  child: Column(
    children: [
      _DetailHeading(title: title, close: close),
      const Divider(height: 1, color: salesLine),
      Expanded(
        child: scrollBody
            ? ListView(padding: const EdgeInsets.all(10), children: [child])
            : child,
      ),
    ],
  ),
);

Future<void> showRecordDetail(
  BuildContext context, {
  required String title,
  required Widget child,
  double maxWidth = 700,
  bool scrollBody = true,
  bool expandInWorkspace = false,
}) {
  return showDetailSurface(
    context,
    expandInWorkspace: expandInWorkspace,
    maxWidth: maxWidth,
    buildDetail: (close) => _recordDetailBody(title, child, scrollBody, close),
  );
}

Future<void> showDetailSurface(
  BuildContext context, {
  required Widget Function(VoidCallback close) buildDetail,
  bool expandInWorkspace = true,
  double maxWidth = 700,
}) {
  final workspace = expandInWorkspace
      ? WorkspaceDetails.maybeOf(context)
      : null;
  if (workspace != null) return workspace.open(buildDetail);
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: '关闭详情',
    pageBuilder: (context, _, _) => SafeArea(
      child: Align(
        alignment: Alignment.centerRight,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: buildDetail(() => Navigator.pop(context)),
        ),
      ),
    ),
    transitionBuilder: (_, animation, _, child) => SlideTransition(
      position: animation.drive(
        Tween(begin: const Offset(1, 0), end: Offset.zero),
      ),
      child: child,
    ),
  );
}

class DocumentDetailPage extends StatelessWidget {
  const DocumentDetailPage({
    super.key,
    required this.title,
    required this.close,
    required this.children,
    this.status,
    this.modified = false,
    this.headingActions,
    this.actions,
  });

  final String title;
  final VoidCallback close;
  final String? status;
  final bool modified;
  final Widget? headingActions;
  final Widget? actions;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
    color: salesCanvas,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _DetailHeading(
          title: title,
          close: close,
          actions: headingActions,
          badges: [
            if (status case final label?) DocumentStatusTag(label),
            if (modified) const DocumentStatusTag('已修改'),
          ],
        ),
        const Divider(height: 1, color: salesLine),
        Expanded(
          child: ListView(padding: pageInsets, children: children),
        ),
        if (actions != null) ...[
          const Divider(height: 1, color: salesLine),
          ColoredBox(
            color: salesPaper,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: SaleToolbarScope(
                compact: false,
                paddedTargets: true,
                child: OutlinedButtonTheme(
                  data: OutlinedButtonThemeData(
                    style:
                        (Theme.of(context).outlinedButtonTheme.style ??
                                tabletButtonStyle)
                            .copyWith(
                              tapTargetSize: MaterialTapTargetSize.padded,
                            ),
                  ),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: actions,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );
}

class DetailSectionTitle extends StatelessWidget {
  const DetailSectionTitle(this.title, {super.key, this.count});
  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 6, 4, 4),
    child: Semantics(
      header: true,
      child: Text(
        count == null ? title : '$title · $count 行',
        style: Theme.of(context).textTheme.titleSmall,
      ),
    ),
  );
}

Widget facts(
  List<(String, String)> fields, {
  int maxColumns = 1,
  (String, String)? fullWidthField,
}) => SalesPanel(
  color: salesSummarySurface,
  padding: const EdgeInsets.all(12),
  child: LayoutBuilder(
    builder: (context, constraints) {
      const gap = 16.0;
      const minFieldWidth = 176.0;
      final width = constraints.maxWidth;
      final columns = ((width + gap) / (minFieldWidth + gap)).floor().clamp(
        1,
        maxColumns,
      );
      final fieldWidth = (width - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        children: [
          for (final field in fields) _factField(field, fieldWidth),
          if (fullWidthField case final field?) _factField(field, width),
        ],
      );
    },
  ),
);

Widget _factField((String, String) field, double width) {
  final (label, value) = field;
  return SizedBox(
    width: width,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: math.min(108, width * .43),
            child: Text(label, style: const TextStyle(color: salesMuted)),
          ),
          Expanded(child: Text(value.isEmpty ? '—' : displayBusinessValue(label, value))),
        ],
      ),
    ),
  );
}
