import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'display_decimal.dart';
import 'draft.dart';
import 'order_line_terms.dart';
import 'customer_pricing.dart';
import 'label_requirement.dart';
import 'generated/api_schema.dart';
import 'record_pages.dart';
import 'sale_line_grid.dart';
import 'sales_fields.dart';
import 'sales_amount.dart';
import 'sales_theme.dart';
import 'tablet_filter_panel.dart';
import 'shipment_settlement.dart';
import 'size_matrix.dart';
import 'style_sales.dart';

class OrderDraftForm extends StatelessWidget {
  const OrderDraftForm({
    super.key,
    required this.draft,
    this.stylePhoto,
    this.direct = false,
    this.compactSale = false,
    this.orderLineEntry = false,
    this.defaultWarehouse,
    this.onPickClerk,
    this.onClearClerk,
    this.onPickCustomer,
    this.customerLookup,
    this.clerkLookup,
    this.labelLookup,
    this.onPickBusinessDate,
    this.onAddCustomer,
    this.onClearCustomer,
    this.onChooseGoods,
    this.customerBalance,
    required this.onPickDueDate,
    this.onClearDueDate,
    required this.onPickPaymentMethod,
    required this.onQuantityChanged,
    this.onRemoveSku,
    this.onPickPriceMode,
    this.onRemoveStyle,
    this.onNotesChanged,
    this.onPickLabelRequirement,
    this.onLineNotesChanged,
    this.onEditSpecial,
    this.onRemoveSpecial,
    this.onPaymentChanged,
    this.onSetOrderLabel,
    this.onOrderPaymentTerms,
    this.depositEntry = false,
    this.onDepositChanged,
    this.onEditOrderLine,
    this.onWriteOff,
  });

  final ValueChanged<bool>? onSetOrderLabel;
  final VoidCallback? onOrderPaymentTerms;
  final bool depositEntry;
  final void Function(String, PaymentMethod?)? onDepositChanged;
  final void Function(StyleDetail, Sku, int lineKey)? onEditOrderLine;
  final OrderDraft draft;
  final Widget Function(StyleDetail)? stylePhoto;
  final bool direct;
  final bool compactSale;
  final bool orderLineEntry;
  final WarehouseRead? defaultWarehouse;
  final VoidCallback? onPickClerk;
  final VoidCallback? onClearClerk;
  final VoidCallback? onPickCustomer;
  final Widget? customerLookup, clerkLookup, labelLookup;
  final ValueChanged<BuildContext>? onPickBusinessDate;
  final VoidCallback? onAddCustomer;
  final VoidCallback? onClearCustomer;
  final ValueChanged<int>? onChooseGoods;
  final Widget? customerBalance;
  final ValueChanged<BuildContext>? onPickDueDate;
  final VoidCallback? onClearDueDate;
  final VoidCallback? onPickPaymentMethod;
  final void Function(int, int) onQuantityChanged;
  final void Function(StyleDetail, Sku, int lineKey)? onRemoveSku;
  final void Function(StyleDetail, Sku, int lineKey)? onPickPriceMode;
  final ValueChanged<StyleDetail>? onRemoveStyle;
  final ValueChanged<String>? onNotesChanged;
  final VoidCallback? onPickLabelRequirement;
  final void Function(int, String)? onLineNotesChanged;
  final ValueChanged<int>? onEditSpecial;
  final ValueChanged<int>? onRemoveSpecial;
  final void Function(PaymentMethod, String)? onPaymentChanged;
  final VoidCallback? onWriteOff;

  @override
  Widget build(BuildContext context) {
    final customer = draft.customer;
    final clerk = draft.clerk;
    final pendingWarehouseId = draft.pendingShipment?.warehouseId;
    final warehouse = pendingWarehouseId == draft.warehouse?.id
        ? draft.warehouse ?? defaultWarehouse
        : defaultWarehouse;
    final lines = direct || orderLineEntry
        ? draft.selectedLines.toList()
        : const <SelectedSaleLine>[];
    final count = draft.styles.length;
    final customerField = Row(
      children: [
        Expanded(
          child:
              customerLookup ??
              SalesChoiceField(
                compact: true,
                label: '客户',
                value: customer == null
                    ? '选择客户'
                    : [
                        if (customer.code.isNotEmpty) customer.code,
                        customer.name,
                        if (customer.pricingTagName != null)
                          customerPricingLabel(customer),
                      ].join('  '),
                selected: customer != null,
                icon: Icons.expand_more,
                onTap: onPickCustomer,
              ),
        ),
        if (onAddCustomer != null)
          IconButton(
            constraints: const BoxConstraints.tightFor(
              width: TabletUi.fieldHeight,
              height: TabletUi.fieldHeight,
            ),
            padding: EdgeInsets.zero,
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            tooltip: '新增客户',
            icon: const Icon(Icons.person_add_outlined, size: 18),
            onPressed: onAddCustomer,
          ),
        if (onClearCustomer != null)
          IconButton(
            constraints: const BoxConstraints.tightFor(
              width: TabletUi.fieldHeight,
              height: TabletUi.fieldHeight,
            ),
            padding: EdgeInsets.zero,
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            tooltip: '清除客户',
            icon: const Icon(Icons.clear, size: 18),
            onPressed: onClearCustomer,
          ),
      ],
    );
    final clerkField = Row(
      children: [
        Expanded(
          child:
              clerkLookup ??
              SalesChoiceField(
                compact: true,
                label: direct ? '经手人' : '店员',
                value: clerk == null
                    ? '未选择'
                    : clerk.name.isEmpty
                    ? clerk.username
                    : clerk.name,
                selected: clerk != null,
                icon: Icons.expand_more,
                onTap: onPickClerk,
              ),
        ),
        if (clerk != null && onClearClerk != null)
          IconButton(
            constraints: direct
                ? null
                : const BoxConstraints.tightFor(
                    width: TabletUi.fieldHeight,
                    height: TabletUi.fieldHeight,
                  ),
            padding: direct ? null : EdgeInsets.zero,
            style: direct
                ? null
                : IconButton.styleFrom(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
            onPressed: onClearClerk,
            tooltip: direct ? '清除经手人' : '清除店员',
            icon: const Icon(Icons.clear, size: 18),
          ),
      ],
    );
    final labelRequirement =
        labelLookup ??
        LabelRequirementField(
          compact: true,
          value:
              draft.pending?.labelRequirement ??
              draft.pendingShipment?.labelRequirement ??
              draft.labelRequirement ??
              defaultLabelRequirement,
          onTap: onPickLabelRequirement,
        );
    final notesField = SalesNoteField(
      key: ObjectKey(draft),
      compact: true,
      initialValue: draft.notes,
      showShortcuts: false,
      onChanged: onNotesChanged,
    );
    final dueDate = Builder(
      builder: (anchor) => SalesChoiceField(
        compact: true,
        label: '约定交期',
        value: draft.dueDate ?? '选填',
        selected: draft.dueDate != null,
        icon: Icons.event_outlined,
        trailing: draft.dueDate != null && onClearDueDate != null
            ? IconButton(
                tooltip: '清除交货日期',
                iconSize: 16,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(
                  width: 28,
                  height: 28,
                ),
                icon: const Icon(Icons.cancel_outlined),
                onPressed: onClearDueDate,
              )
            : null,
        onTap: onPickDueDate == null ? null : () => onPickDueDate!(anchor),
      ),
    );
    final terms = SalesChoiceField(
      label: '首付/账期',
      compact: true,
      value: [
        if (draft.depositPercent != null)
          '${displayDecimal(draft.depositPercent)}% · ¥${displayDecimal(draft.estimatedDeposit ?? '—')}',
        if (draft.paymentTermDays != null) '${draft.paymentTermDays}天',
        if (draft.depositPercent == null && draft.paymentTermDays == null)
          '未约定',
      ].join('　'),
      selected: draft.depositPercent != null || draft.paymentTermDays != null,
      icon: Icons.edit_outlined,
      onTap: onOrderPaymentTerms,
    );
    final paymentMethod = SalesChoiceField(
      compact: true,
      label: depositEntry && draft.hasDeposit ? '尾款方式' : '付款方式',
      value: draft.paymentMethod?.label ?? '未指定',
      selected: draft.paymentMethod != null,
      icon: Icons.expand_more,
      onTap: onPickPaymentMethod,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (direct && defaultWarehouse == null && pendingWarehouseId == null)
          const Padding(
            padding: EdgeInsets.only(bottom: 8),
            child: Text(defaultWarehouseHelp),
          ),
        if (direct)
          _SaleHeader(
            compact: compactSale,
            rows: [
              (customerField, clerkField),
              (
                Builder(
                  builder: (anchor) => SalesFieldSurface(
                    onTap: onPickBusinessDate == null
                        ? null
                        : () => onPickBusinessDate!(anchor),
                    label: '开单日期',
                    compact: true,
                    child: Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                draft.pendingShipment?.businessDate ??
                                    draft.businessDate ??
                                    displayDate(
                                      DateTime.now()
                                          .toUtc()
                                          .add(const Duration(hours: 8))
                                          .toIso8601String(),
                                    ),
                                maxLines: 1,
                              ),
                            ),
                          ),
                        ),
                        if (onPickBusinessDate != null)
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 15,
                            color: salesPrimary,
                          ),
                      ],
                    ),
                  ),
                ),
                SalesFieldSurface(
                  compact: true,
                  label: '默认发货仓库',
                  readOnlyValue: true,
                  child: Tooltip(
                    message: shipmentWarehouseLabel(
                      warehouse,
                      pendingWarehouseId,
                    ),
                    child: Text(
                      shipmentWarehouseLabel(warehouse, pendingWarehouseId),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
              (labelRequirement, notesField),
            ],
            summary:
                '应收 ${formatSaleMoney(draft.saleDue)} · 实收 ${formatSaleMoney(draft.salePaid)}',
            invalid: draft.salePaymentError != null,
            settlement: DirectSaleSettlement(
              key: ObjectKey(draft),
              draft: draft,
              showTotals: false,
              compact: compactSale,
              onPaymentChanged: onPaymentChanged,
              onWriteOff: onWriteOff,
              customerBalance: customerBalance,
            ),
          )
        else if (orderLineEntry)
          _SaleHeader(
            compact: compactSale,
            rows: [
              (customerField, clerkField),
              (
                SalesFieldSurface(
                  label: '订货日期',
                  readOnlyValue: true,
                  compact: true,
                  child: Text(
                    displayDate(
                      draft.businessDate ?? DateTime.now().toIso8601String(),
                    ),
                    maxLines: 1,
                  ),
                ),
                notesField,
              ),
            ],
            initiallyExpanded: !depositEntry,
            summary: depositEntry
                ? '实收定金 ${formatSaleMoney(draft.depositCents)}'
                : '付款方式 · ${draft.paymentMethod?.label ?? '未指定'}',
            invalid: depositEntry && draft.depositError != null,
            orderTerms: [
              if (depositEntry) ...[
                Row(
                  spacing: 10,
                  children: [
                    Expanded(flex: 56, child: terms),
                    Expanded(flex: 44, child: paymentMethod),
                  ],
                ),
                OrderDepositEntry(
                  key: ValueKey((draft, "deposit")),
                  draft: draft,
                  onChanged: onDepositChanged,
                ),
              ] else ...[
                terms,
                paymentMethod,
              ],
            ],
          )
        else
          SalesPanel(
            padding: const EdgeInsets.all(8),
            child: DocumentFieldGrid(
              maxColumns: 6,
              fields: [
                customerField,
                dueDate,
                paymentMethod,
                clerkField,
                labelRequirement,
                notesField,
              ],
            ),
          ),
        if (direct && draft.hasInvalidSaleDiscount)
          Text(
            '折扣须在 0 到 100 之间，最多两位小数。',
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (!direct && !orderLineEntry) const SizedBox(height: 2),
        if (!direct && !orderLineEntry)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 4,
            children: [
              Text.rich(
                TextSpan(
                  text: '商品明细',
                  style: const TextStyle(
                    fontSize: TabletUi.title,
                    fontWeight: FontWeight.w600,
                  ),
                  children: [
                    if (count > 0)
                      TextSpan(
                        text: '  $count 款',
                        style: const TextStyle(
                          color: salesMuted,
                          fontSize: TabletUi.tableText,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                  ],
                ),
              ),
              if (onWriteOff != null)
                TabletAction('核销客户账款', onPressed: onWriteOff),
            ],
          ),
        if (direct || orderLineEntry) ...[
          Padding(
            padding: EdgeInsets.only(top: compactSale ? 8 : 10),
            child: _skuTable(context, lines),
          ),
        ] else if (count == 0 && draft.specialLines.isEmpty)
          SalesPanel(
            child: SalesGrid(
              compact: true,
              columnDividers: true,
              minRowHeight: 44,
              minHeadingHeight: 26,
              columns: const [
                (title: '序号', width: 50),
                (title: '货品', width: 240),
                (title: '颜色', width: 75),
                (title: '尺码', width: 70),
                (title: '订货数量', width: 100),
                (title: '单价', width: 92),
                (title: '明细备注', width: 150),
              ],
              rows: [
                [
                  const Text('1'),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: onChooseGoods == null
                          ? null
                          : () => onChooseGoods!(0),
                      style: OutlinedButton.styleFrom(
                        alignment: Alignment.centerLeft,
                        minimumSize: const Size(0, 40),
                      ),
                      child: const Text('点击输入款号'),
                    ),
                  ),
                  for (var i = 0; i < 5; i++) const SizedBox.shrink(),
                ],
              ],
            ),
          )
        else
          for (final style in draft.styles)
            Padding(
              key: ValueKey(style.id),
              padding: const EdgeInsets.only(top: 3),
              child: _styleCard(style),
            ),
        if (!direct && !orderLineEntry && draft.specialLines.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: SalesPanel(
              child: SalesGrid(
                columns: const [
                  (title: '特殊货品', width: 235),
                  (title: '数量', width: 58),
                  (title: '销售价', width: 90),
                  (title: '小计', width: 90),
                  (title: '操作', width: 112),
                ],
                rows: [
                  for (final (index, line) in draft.specialLines.indexed)
                    [
                      Text(line.specialName ?? ''),
                      Text('${line.quantity}'),
                      if (line.unitPrice case final value?)
                        Text('¥${displayOrderUnitPrice(value)}')
                      else
                        const Text('—'),
                      Text(
                        '¥${displayDecimal(formatSalesDocumentAmount([(unitPrice: line.unitPrice, quantity: line.quantity)]))}',
                      ),
                      _specialActions(index),
                    ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _lineAction(String tooltip, IconData icon, VoidCallback? onPressed) =>
      IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, size: 16),
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          minimumSize: const Size(TabletUi.fieldHeight, TabletUi.rowHeight),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      );

  Widget _specialActions(int index) => Wrap(
    children: [
      _lineAction(
        '编辑特殊货品',
        Icons.edit_outlined,
        onEditSpecial == null ? null : () => onEditSpecial!(index),
      ),
      _lineAction(
        '移除特殊货品',
        Icons.close,
        onRemoveSpecial == null ? null : () => onRemoveSpecial!(index),
      ),
    ],
  );

  Widget _styleCard(StyleDetail style) {
    final subtotal = <String, int>{};
    var count = 0;
    for (final (:key, :sku, style: item) in draft.selectedLines) {
      if (item.id != style.id) continue;
      final quantity = draft.quantities[key] ?? 0;
      if (quantity == 0) continue;
      subtotal.update(
        sku.size,
        (value) => value + quantity,
        ifAbsent: () => quantity,
      );
      count += quantity;
    }
    final prices = style.skus
        .map((sku) => draft.customerUnitPrice(style, sku))
        .toSet();
    final price = prices.length > 1 ? '按规格定价' : prices.firstOrNull ?? '未设置';
    return SalesPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            child: Row(
              children: [
                if (stylePhoto?.call(style) case final photo?) ...[
                  photo,
                  const SizedBox(width: 8),
                ],
                Container(
                  constraints: const BoxConstraints(maxWidth: 104),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: salesTint,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    style.code,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: salesPrimary,
                      fontSize: TabletUi.tableText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    [
                      style.name,
                      ?StyleSaleState.read(
                        style.saleStatus,
                        style.isNew,
                      )?.label,
                    ].join(' · '),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                if (onRemoveStyle != null)
                  IconButton(
                    onPressed: () => onRemoveStyle!(style),
                    tooltip: '移除 ${style.code}',
                    icon: const Icon(Icons.close, size: 18),
                  ),
              ],
            ),
          ),
          SizeMatrix(
            style: style,
            quantities: draft.quantities,
            lineNotes: draft.lineNotes,
            editable: !draft.hasPending,
            onNoteChanged: onLineNotesChanged,
            onChanged: onQuantityChanged,
          ),
          Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: salesLine)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            child: DefaultTextStyle.merge(
              style: const TextStyle(fontSize: TabletUi.tableText),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                runSpacing: 4,
                children: [
                  Text(
                    draft.pending?.unitPrice == null
                        ? '销售价（元）  ${displayOrderUnitPrice(price)}'
                        : '待确认销售价（元）  ${displayOrderUnitPrice(draft.pending!.unitPrice!)}',
                  ),
                  Semantics(
                    label: '尺码合计',
                    child: Wrap(
                      spacing: 9,
                      runSpacing: 3,
                      children: [
                        for (final entry in subtotal.entries)
                          Text('${entry.key} ${entry.value}'),
                        Text(
                          '共 $count 件',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _skuTable(BuildContext context, List<SelectedSaleLine> lines) {
    // Size the columns for each value (including the pair of special-item
    // actions). The grid distributes the remaining width proportionally.
    final scale = math.max(
      1.0,
      MediaQuery.textScalerOf(context).scale(TabletUi.tableText) /
          TabletUi.tableText,
    );
    RecordColumn column(String title, double width) =>
        (title: title, width: width * scale);
    RecordColumn moneyColumn(
      String title,
      double width,
      String longest,
      TextStyle style,
    ) {
      if (longest.isEmpty) return column(title, width);
      final painter = TextPainter(
        text: TextSpan(
          text: longest,
          style: DefaultTextStyle.of(context).style.merge(style),
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      // Include the two 4dp cell insets before the grid shares surplus width.
      final fitted = math.max(
        width * scale,
        painter.width.ceilToDouble() + 2 * SalesGrid.compactCellInset,
      );
      painter.dispose();
      return (title: title, width: fitted);
    }

    final items = {for (final line in lines) line.key: line};
    final slots = draft.saleRows;
    final available =
        onChooseGoods != null &&
        (draft.saleLineCount < maxSaleLines || items.isNotEmpty);
    final visibleRows = compactSale ? 10 : 8;
    final rowCount = available
        ? math.max(visibleRows, slots.length + 1)
        : slots.length;
    final rowKeys = <Key>[];
    final rows = <List<Widget>>[];
    var longestPrice = '';
    var longestSubtotal = '';
    for (var index = 0; index < rowCount; index++) {
      final slot = index < slots.length ? slots[index] : null;
      String? price, subtotal;
      if (slot?.specialIndex case final specialIndex?) {
        price = draft.specialLines[specialIndex].unitPrice;
        subtotal = draft.specialLineAmount(specialIndex);
        rowKeys.add(ValueKey(('special', specialIndex)));
        rows.add(_specialSkuCells(index, specialIndex, subtotal));
      } else if (items[slot?.lineKey] case final line?) {
        price = draft.netUnitPrice(line.style, line.sku, lineKey: line.key);
        if (price != null) price = displayDecimal(price);
        subtotal = draft.lineAmount(line.style, line.sku, lineKey: line.key);
        rowKeys.add(ValueKey(line.key));
        rows.add(
          _skuCells(index, line.style, line.sku, line.key, price, subtotal),
        );
      } else {
        rowKeys.add(ValueKey(('empty', index)));
        rows.add(_emptySkuCells(index, available));
      }
      if (price != null && price.length > longestPrice.length) {
        longestPrice = price;
      }
      if (subtotal != null && subtotal.length > longestSubtotal.length) {
        longestSubtotal = subtotal;
      }
    }
    final columns = [
      column('序号', direct ? 38 : 34),
      column('图片', direct ? 40 : 36),
      column('款号 / 商品', direct ? 140 : 134),
      column('颜色', direct ? 68 : 51),
      column('尺码', 42),
      column('数量', 62),
      moneyColumn('单价（元）', 72, longestPrice, salesTableCellStyle),
      moneyColumn('小计（元）', 88, longestSubtotal, _subtotalStyle),
      if (!direct) ...[column('踩洗唛', 54), column('定标', 48)],
      column(direct ? '规格备注' : '明细备注', direct ? 132 : 135),
      column('操作', 56),
    ];
    return SalesPanel(
      child: FocusTraversalGroup(
        policy: OrderedTraversalPolicy(),
        child: SaleLineGrid(
          key: ObjectKey(draft),
          gridKey: ValueKey(direct ? 'sale-entry-grid' : 'order-entry-grid'),
          columns: columns,
          rowKeys: rowKeys,
          rows: rows,
          compact: compactSale,
          focusColumns: {5, direct ? 8 : 10},
          alignEnd: {5, 6, 7},
          frozenColumns: direct ? 0 : 5,
        ),
      ),
    );
  }

  List<Widget> _specialSkuCells(int index, int specialIndex, String? subtotal) {
    final line = draft.specialLines[specialIndex];
    final price =
        discountedUnitPrice(
          line.unitPrice,
          draft.specialDiscounts[specialIndex],
        ) ??
        '—';
    return [
      _rowNumber(index),
      const SizedBox.shrink(),
      Text(line.specialName ?? ''),
      const SizedBox.shrink(),
      const SizedBox.shrink(),
      Text('${line.quantity}'),
      Text(displayDecimal(price)),
      Text(displayDecimal(subtotal ?? '—'), style: _subtotalStyle),
      if (!direct) ...[const Text('—'), const Text('—')],
      Text(line.notes ?? ''),
      _SaleLineMenu(
        index: index,
        onEdit: onEditSpecial == null
            ? null
            : () => onEditSpecial!(specialIndex),
        onRemove: onRemoveSpecial == null
            ? null
            : () => onRemoveSpecial!(specialIndex),
      ),
    ];
  }

  List<Widget> _emptySkuCells(int index, bool available) {
    final select = available ? () => onChooseGoods!(index) : null;
    return [
      _rowNumber(index),
      _EmptySaleCell(onTap: select),
      if (available)
        SaleAddStyleCell(
          index: index,
          next: index == draft.saleRows.length,
          buttonKey: ValueKey((
            direct ? 'sale-style-row' : 'order-style-row',
            index,
          )),
          onTap: select,
        )
      else
        _EmptySaleCell(onTap: select),
      const SizedBox.shrink(),
      const SizedBox.shrink(),
      _EmptySaleCell(onTap: select),
      const SizedBox.shrink(),
      _EmptySaleCell(onTap: select),
      _EmptySaleCell(onTap: select),
      if (!direct) ...[const SizedBox.shrink(), const SizedBox.shrink()],
      const SizedBox.shrink(),
    ];
  }

  static final _subtotalStyle = salesTableCellStyle.copyWith(
    fontWeight: FontWeight.w600,
  );
  Widget _rowNumber(int index) => Text(
    '${index + 1}',
    style: salesTableCellStyle.copyWith(color: salesMuted),
  );

  List<Widget> _skuCells(
    int index,
    StyleDetail style,
    Sku sku,
    int lineKey,
    String? price,
    String? subtotal,
  ) {
    final quantity = draft.quantities[lineKey] ?? 0;
    final promotion = draft.promotionSkus.contains(lineKey);
    final label = '${style.code} ${sku.color} / ${sku.size}';
    final terms = draft.orderLineTerms[lineKey];
    final labelValue =
        terms?.labelOverride ??
        draft.labelRequirement ??
        defaultLabelRequirement;
    Widget styleFlag(String title, bool flag) => Semantics(
      label: '$label $title',
      button: true,
      child: InkWell(
        canRequestFocus: false,
        onTap: onEditOrderLine == null || draft.hasPending
            ? null
            : () => onEditOrderLine!(style, sku, lineKey),
        child: Container(
          height: compactSale ? 30 : 34,
          alignment: Alignment.center,
          child: Text(
            flag ? '是' : '否',
            style: salesTableCellStyle.copyWith(
              color: flag ? salesPrimary : salesMuted,
              fontWeight: flag ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ),
    );
    final due = direct ? null : terms?.dueDate ?? draft.dueDate;
    final requirements = orderRequirementFields(
      independentPackaging: terms?.independentPackaging == true ? true : null,
      sewWashLabel: direct ? terms?.sewWashLabel : null,
      label: terms?.labelOverride == defaultLabelRequirement
          ? null
          : terms?.labelOverride,
      sizes: orderMeasurementRequirements(
        terms?.sizeRequirements,
        terms?.measurementTables,
      ),
      other: terms?.otherRequirements,
    );
    return [
      _rowNumber(index),
      if (stylePhoto?.call(style) case final photo?)
        SizedBox.square(dimension: compactSale ? 28 : 32, child: photo)
      else
        const SizedBox.shrink(),
      Tooltip(
        message: [
          '${style.code} ${style.name}',
          for (final field in requirements) '${field.$1} ${field.$2}',
        ].join('\n'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              promotion ? '特价 · ${style.code}' : style.code,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: TabletUi.tableText,
                height: 1.2,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              [
                if (due != null)
                  '交期 ${due.length == 10 ? due.substring(5) : due}',
                style.name,
                if (due == null)
                  ?StyleSaleState.read(style.saleStatus, style.isNew)?.label,
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: TabletUi.caption,
                height: 1.2,
                color: salesMuted,
              ),
            ),
          ],
        ),
      ),
      Text(sku.color),
      Text(sku.size),
      FocusTraversalOrder(
        order: NumericFocusOrder(index.toDouble()),
        child: Semantics(
          label: '$label 数量',
          child: _LineInput(
            fieldKey: ValueKey(('quantity', lineKey)),
            quantity: true,
            value: quantity > 0 ? '$quantity' : '',
            decoration: saleQuantityDecoration,
            onChanged: draft.hasPending
                ? null
                : (text) => onQuantityChanged(lineKey, int.tryParse(text) ?? 0),
          ),
        ),
      ),
      if (onPickPriceMode != null && style.id > 0 && !draft.hasPending)
        Tooltip(
          message: '选择价格 · $label',
          child: InkWell(
            key: ValueKey(('price-mode-row', lineKey)),
            onTap: () => onPickPriceMode!(style, sku, lineKey),
            child: Container(
              alignment: Alignment.centerRight,
              constraints: const BoxConstraints(minHeight: TabletUi.rowHeight),
              child: Text(
                price ?? '未设置',
                style: salesTableCellStyle.copyWith(
                  color: promotion || style.hasPromotion ? salesPrimary : null,
                  decoration: TextDecoration.underline,
                  decorationColor: salesLineStrong,
                ),
              ),
            ),
          ),
        )
      else
        Text(displayDecimal(price ?? '未设置'), style: salesTableCellStyle),
      Text(displayDecimal(subtotal ?? '—'), style: _subtotalStyle),
      if (!direct) ...[
        styleFlag('踩洗唛', terms?.sewWashLabel == true),
        styleFlag(
          '定标',
          labelValue.isNotEmpty && labelValue != defaultLabelRequirement,
        ),
      ],
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Flexible(
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    label: '$label 备注',
                    child: _LineInput(
                      fieldKey: ValueKey(('sku-note', lineKey)),
                      value: draft.lineNotes[lineKey] ?? '',
                      decoration: saleCellDecoration,
                      onChanged: onLineNotesChanged == null || draft.hasPending
                          ? null
                          : (text) => onLineNotesChanged!(lineKey, text),
                    ),
                  ),
                ),
                _lineAction(
                  '本款要求',
                  requirements.isEmpty
                      ? Icons.assignment_outlined
                      : Icons.assignment_turned_in,
                  onEditOrderLine == null || draft.hasPending
                      ? null
                      : () => onEditOrderLine!(style, sku, lineKey),
                ),
              ],
            ),
          ),
          if (!direct && requirements.isNotEmpty)
            Text(
              requirements
                  .map((entry) => '${entry.$1} ${entry.$2}')
                  .join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: salesPrimary,
                fontSize: TabletUi.caption,
              ),
            ),
        ],
      ),
      _SaleLineMenu(
        index: index,
        onRemove: onRemoveSku == null
            ? null
            : () => onRemoveSku!(style, sku, lineKey),
      ),
    ];
  }
}

class _SaleLineMenu extends StatelessWidget {
  const _SaleLineMenu({
    required this.index,
    required this.onRemove,
    this.onEdit,
  });
  final int index;
  final VoidCallback? onEdit, onRemove;

  @override
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: [
      if (onEdit != null)
        MenuItemButton(
          onPressed: onEdit,
          leadingIcon: const Icon(Icons.edit_outlined, size: 18),
          child: const Text('编辑特殊货品'),
        ),
      MenuItemButton(
        onPressed: onRemove,
        leadingIcon: const Icon(
          Icons.remove_circle_outline,
          color: salesErrorInk,
          size: 18,
        ),
        child: const Text('移出明细', style: TextStyle(color: salesErrorInk)),
      ),
    ],
    builder: (context, menu, child) => IconButton(
      tooltip: '第 ${index + 1} 行操作',
      icon: const Icon(Icons.more_horiz, size: 18),
      style: IconButton.styleFrom(
        minimumSize: const Size(48, TabletUi.rowHeight),
        padding: EdgeInsets.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onPressed: onEdit == null && onRemove == null
          ? null
          : () => menu.isOpen ? menu.close() : menu.open(),
    ),
  );
}

// The same draft row can be changed in the matrix or directly in the grid.
class _LineInput extends StatefulWidget {
  const _LineInput({
    required this.fieldKey,
    this.quantity = false,
    required this.value,
    required this.decoration,
    required this.onChanged,
  });
  final Key fieldKey;
  final bool quantity;
  final String value;
  final InputDecoration decoration;
  final ValueChanged<String>? onChanged;

  @override
  State<_LineInput> createState() => _LineInputState();
}

class _LineInputState extends State<_LineInput> {
  late final controller = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(covariant _LineInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (controller.text != widget.value && oldWidget.value != widget.value) {
      if (widget.quantity &&
          int.tryParse(controller.text) == int.tryParse(widget.value)) {
        return;
      }
      controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextFormField(
    key: widget.fieldKey,
    controller: controller,
    enabled: widget.onChanged != null,
    keyboardType: widget.quantity ? TextInputType.number : null,
    textInputAction: widget.quantity ? TextInputAction.next : null,
    textAlign: widget.quantity ? TextAlign.end : TextAlign.start,
    inputFormatters: widget.quantity
        ? [FilteringTextInputFormatter.digitsOnly]
        : null,
    maxLength: widget.quantity ? 8 : 500,
    style: widget.quantity
        ? salesTableCellStyle.copyWith(fontWeight: FontWeight.w600)
        : salesTableCellStyle,
    decoration: widget.decoration.copyWith(
      hintText: widget.quantity ? '0' : '选填',
    ),
    onChanged: widget.onChanged,
  );
}

/// The actual receipt is independent of the agreed deposit percentage.
class OrderDepositEntry extends StatelessWidget {
  const OrderDepositEntry({
    super.key,
    required this.draft,
    required this.onChanged,
  });
  final OrderDraft draft;
  final void Function(String, PaymentMethod?)? onChanged;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context);
    final height =
        context
            .dependOnInheritedWidgetOfExactType<InlineSalesFields>()
            ?.height ??
        scale.scale(42);
    return SizedBox(
      height: height,
      child: Row(
        spacing: 8,
        children: [
          const Text(
            '实收定金',
            style: TextStyle(
              fontSize: TabletUi.caption,
              color: salesPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          Expanded(
            child: TextFormField(
              key: const ValueKey('order-deposit-input'),
              enabled: onChanged != null,
              initialValue: draft.depositInput,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: TabletUi.body,
                fontWeight: FontWeight.w600,
                color: salesPrimary,
              ),
              decoration: const InputDecoration(
                isDense: true,
                prefixText: '¥ ',
                hintText: '0.00',
                filled: true,
                fillColor: salesTint,
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 6,
                ),
              ),
              onChanged: (v) => onChanged?.call(v, draft.depositMethod),
            ),
          ),
          SizedBox(
            width: scale.scale(104),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<PaymentMethod>(
                key: const ValueKey('order-deposit-method'),
                isExpanded: true,
                isDense: true,
                value: draft.depositMethod,
                hint: const Text(
                  '收款方式',
                  style: TextStyle(
                    fontSize: TabletUi.tableText,
                    color: salesMuted,
                  ),
                ),
                items: [
                  for (final method in PaymentMethod.values)
                    if (method != PaymentMethod.unpaid)
                      DropdownMenuItem(
                        value: method,
                        child: Text(method.label),
                      ),
                ],
                onChanged: onChanged == null
                    ? null
                    : (value) => onChanged!(draft.depositInput, value),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SaleHeader extends StatefulWidget {
  const _SaleHeader({
    required this.rows,
    this.initiallyExpanded = false,
    required this.summary,
    required this.invalid,
    required this.compact,
    this.settlement,
    this.orderTerms,
  }) : assert((settlement == null) != (orderTerms == null));

  final List<(Widget, Widget)> rows;
  final bool compact;
  final Widget? settlement;
  final List<Widget>? orderTerms;
  final String summary;
  final bool invalid, initiallyExpanded;

  @override
  State<_SaleHeader> createState() => _SaleHeaderState();
}

class _SaleHeaderState extends State<_SaleHeader> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final scale = math.max(
        1.0,
        MediaQuery.textScalerOf(context).scale(TabletUi.body) / TabletUi.body,
      );
      final (:compact, :rows, :orderTerms, :settlement) = (
        compact: widget.compact,
        rows: widget.rows,
        orderTerms: widget.orderTerms,
        settlement: widget.settlement,
      );
      final available = bounds.maxWidth / scale;
      // 两个面板上下排列时要给首条明细留出完整行高。
      final stacked = available < 755;
      final height = stacked && orderTerms != null
          ? math.max(compact ? 40.0 : 44.0, 32 * scale)
          : (compact ? 36.0 : 42.0) * scale;
      Widget pair(Widget first, Widget second) => available < 400
          ? Column(children: [first, second])
          : Row(
              spacing: 10,
              children: [
                Expanded(flex: 54, child: first),
                Expanded(flex: 46, child: second),
              ],
            );
      Widget fields(List<Widget> lines, {bool terms = false}) => SalesPanel(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Column(
          children: [
            for (final (index, line) in lines.indexed) ...[
              if (index > 0) const Divider(height: 1),
              InlineSalesFields(
                saleEntry: true,
                height: height,
                // Use the same customer and clerk widths on both forms.
                labelWidth: terms
                    ? 60
                    : orderTerms == null || index == 0
                    ? 34
                    : 54,
                child: line,
              ),
            ],
          ],
        ),
      );
      final metadata = fields([
        for (final (first, second) in rows) pair(first, second),
      ]);
      final payment = orderTerms != null
          ? fields(orderTerms, terms: true)
          : SalesPanel(
              padding: EdgeInsets.symmetric(
                horizontal: 10,
                vertical: compact ? 2 : 5,
              ),
              child: settlement!,
            );
      // Keep the selected payment method when a resize moves payment below
      // the document fields. Replacing a Row with a Column resets the subtree.
      const gap = 10.0;
      final width = bounds.maxWidth;
      final left = stacked ? width : (width - gap) * 54 / 99;
      final expanded = _expanded || widget.invalid;
      final section = orderTerms == null ? '收款' : '结算';
      return Wrap(
        spacing: gap,
        runSpacing: 8,
        children: [
          SizedBox(width: left, child: metadata),
          SizedBox(
            width: stacked ? width : width - gap - left,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (stacked)
                  TextButton(
                    onPressed: widget.invalid
                        ? null
                        : () {
                            FocusManager.instance.primaryFocus?.unfocus();
                            setState(() => _expanded = !_expanded);
                          },
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.summary,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (available >= 490 && available < 660)
                          const Padding(
                            padding: EdgeInsets.only(right: 14),
                            child: Text(
                              '明细可横滑',
                              style: TextStyle(
                                color: salesMuted,
                                fontSize: TabletUi.tableText,
                              ),
                            ),
                          ),
                        Text(
                          widget.invalid
                              ? '请核对$section'
                              : '${expanded ? '收起' : '展开'}$section',
                        ),
                        Icon(expanded ? Icons.expand_less : Icons.expand_more),
                      ],
                    ),
                  ),
                Visibility(
                  key: const ValueKey('entry-payment'),
                  visible: !stacked || expanded,
                  maintainState: true,
                  child: payment,
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class _EmptySaleCell extends StatelessWidget {
  const _EmptySaleCell({this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    canRequestFocus: false,
    excludeFromSemantics: true,
    child: const SizedBox(width: double.infinity, height: TabletUi.rowHeight),
  );
}
