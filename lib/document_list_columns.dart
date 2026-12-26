import 'package:flutter/material.dart';

import 'display_decimal.dart';
import 'document_share_data.dart' show customerDocumentLabel;
import 'document_actions.dart';
import 'document_origin.dart';
import 'generated/api_schema.dart';
import 'order_line_terms.dart';
import 'tablet_dialog.dart';
import 'record_pages.dart';
import 'sales_amount.dart';
import 'sales_theme.dart';
import 'style_details.dart' show styleMeasurementTable;

const _batch = (title: '批次', width: 142.0);
const _date = (title: '日期', width: 100.0);
const _supplier = (title: '供应商', width: 112.0);
const _customer = (title: '客户', width: 112.0);
const _notes = (title: '明细备注', width: 156.0);
const _requirements = (title: '本款要求', width: 224.0);
const _documentNotes = (title: '整单备注', width: 156.0);
const _photo = (title: '图', width: 52.0);
const _style = (title: '款号', width: 106.0);
const _name = (title: '名称', width: 118.0);
const _color = (title: '颜色', width: 80.0);
const _size = (title: '尺码', width: 62.0);
const _quantity = (title: '数量', width: 88.0);
const _price = (title: '单价', width: 88.0);
const _amount = (title: '小计', width: 96.0);
const _sent = (title: '已发', width: 72.0);
const _pending = (title: '待发数', width: 76.0);
const _received = (title: '已入库', width: 104.0);
const _receiptPending = (title: '待入库数', width: 108.0);
const _warehouse = (title: '入库仓库', width: 110.0);
const _clerk = (title: '店员', width: 96.0);
const _operator = (title: '操作人', width: 105.0);

typedef DocumentStylePhoto = Widget Function(int? styleId, String styleCode);

DocumentDetailTable<OrderRead> orderDetailColumns(DocumentStylePhoto photo) =>
    DocumentDetailTable(
      const [
        _batch,
        _date,
        (title: '交货日期', width: 98.0),
        _customer,
        _photo,
        _style,
        _name,
        _color,
        _size,
        _quantity,
        _sent,
        _pending,
        _price,
        _amount,
        _notes,
        _requirements,
        _documentNotes,
      ],
      (order) => order.lines.map(
        (line) =>
            () => [
              documentNumber(DocumentOrigin.order(order)),
              SalesRecordText(displayDate(order.confirmedAt)),
              SalesRecordText(
                line.styleDueDate ?? order.dueDate,
                emptyText: '',
              ),
              SalesRecordText(
                customerDocumentLabel(order.customerCode, order.customerName),
              ),
              photo(line.styleId, line.styleCode),
              SalesRecordText(line.styleCode, emphasized: true),
              RecordIdentity(
                line.specialName?.isNotEmpty == true
                    ? line.specialName!
                    : line.styleName,
                line.saleStatus?.label ?? '',
                emphasized: false,
              ),
              SalesRecordText(line.color),
              SalesRecordText(line.size),
              SalesRecordText('${line.quantity}'),
              SalesRecordText('${line.sent}'),
              SalesRecordText(
                '${order.isVoid == true ? 0 : line.quantity - line.sent}',
              ),
              SalesRecordText.currency(displayOrderUnitPrice(line.unitPrice)),
              SalesRecordText.currency(
                salesLineAmount(line.unitPrice, line.quantity),
              ),
              SalesRecordText(line.notes),
              _OrderRequirementsCell(
                fields: orderRequirementFields(
                  sewWashLabel: line.sewWashLabel,
                  independentPackaging: line.specialName?.isNotEmpty == true
                      ? null
                      : line.independentPackaging ?? false,
                  label: line.labelOverride ?? order.labelRequirement,
                  sizes: orderMeasurementRequirements(
                    line.sizeRequirements,
                    line.measurementTables,
                  ),
                  other: line.otherRequirements,
                ),
                note: line.notes,
                reference: [
                  line.styleCode,
                  line.color,
                  line.size,
                ].where((value) => value.isNotEmpty).join(' · '),
              ),
              SalesRecordText(order.notes),
            ],
      ),
      numericColumns: const [_quantity, _sent, _pending, _price, _amount],
    );

class _OrderRequirementsCell extends StatelessWidget {
  const _OrderRequirementsCell({
    required this.fields,
    required this.note,
    required this.reference,
    this.measurements = const [],
  });
  final List<(String, String)> fields;
  final String? note;
  final String reference;
  final List<OrderMeasurementTable> measurements;

  @override
  Widget build(BuildContext context) {
    final entries = [
      ...fields,
      if (note case final value? when value.trim().isNotEmpty) ('明细备注', value),
    ];
    if (entries.isEmpty && measurements.isEmpty) {
      return const SalesRecordText(null);
    }
    final summary = [
      for (final entry in fields.isEmpty ? entries : fields)
        '${entry.$1} ${entry.$2}',
      if (measurements.isNotEmpty) '尺寸表 ${measurements.length} 份',
    ].join(' · ');
    return InkWell(
      onTap: () => showDialog<void>(
        context: context,
        builder: (dialog) => TabletDialog(
          title: const Text('本款要求'),
          width: measurements.isEmpty ? 440 : 760,
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                if (reference.isNotEmpty && measurements.isNotEmpty)
                  Text(
                    reference,
                    style: Theme.of(dialog).textTheme.titleMedium,
                  ),
                if (entries.isNotEmpty) facts(entries, maxColumns: 1),
                for (final table in measurements) _savedMeasurements(table),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('关闭'),
            ),
          ],
        ),
      ),
      child: Semantics(
        label: '$reference 本款要求',
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Text(
            summary,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ),
      ),
    );
  }
}

Widget _savedMeasurements(OrderMeasurementTable table) => styleMeasurementTable(
  table,
  editableCell: (row, column) {
    final record = table.rows[row];
    final edit = record.edits.where((e) => e.column == column).firstOrNull;
    final original = record.values[column];
    final value = edit?.value ?? original;
    final text = Text(
      value.isEmpty ? '—' : value,
      style: salesTableCellStyle.copyWith(
        color: edit == null ? salesInk : salesErrorInk,
        fontWeight: edit == null ? FontWeight.normal : FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    return edit == null
        ? text
        : Tooltip(
            message: '原值 ${original.isEmpty ? '—' : original}',
            child: text,
          );
  },
);

Widget directSaleRequirements(ShipmentRead sale, ShipmentLineRead line) {
  if (sale.isDirect != true || line.specialName?.isNotEmpty == true) {
    return const SalesRecordText(null);
  }
  return _OrderRequirementsCell(
    fields: orderRequirementFields(
      sewWashLabel: line.sewWashLabel,
      independentPackaging: line.independentPackaging ?? false,
      label: line.labelOverride ?? sale.labelRequirement,
      sizes: line.sizeRequirements,
      other: line.otherRequirements,
    ),
    measurements: line.measurementTables ?? const [],
    note: line.notes,
    reference: [
      line.styleCode,
      line.color,
      line.size,
    ].where((value) => value.isNotEmpty).join(' · '),
  );
}

DocumentDetailTable<ShipmentRead> shipmentDetailColumns(
  DocumentStylePhoto photo,
) => DocumentDetailTable(
  const [
    _customer,
    _batch,
    _date,
    _photo,
    _style,
    _name,
    _color,
    _size,
    _quantity,
    _price,
    _amount,
    _clerk,
    _notes,
    _requirements,
    _documentNotes,
    (title: '发货仓库', width: 110.0),
  ],
  (shipment) => shipment.lines.map(
    (line) =>
        () => [
          SalesRecordText(
            customerDocumentLabel(shipment.customerCode, shipment.customer),
          ),
          RecordIdentity(
            shipment.code,
            shipment.isCombined == true ? line.sourceOrderCode ?? '' : '',
            annotation: shipment.isVoid == true
                ? '已停用'
                : shipment.isModified == true
                ? '已修改'
                : null,
          ),
          SalesRecordText(
            shipment.businessDate ?? displayDate(shipment.postedAt),
          ),
          photo(line.styleId, line.styleCode),
          SalesRecordText(line.styleCode, emphasized: true),
          RecordIdentity(
            line.specialName?.isNotEmpty == true
                ? line.specialName!
                : line.styleName,
            line.saleStatus?.label ?? '',
            emphasized: false,
          ),
          SalesRecordText(line.color),
          SalesRecordText(line.size),
          SalesRecordText('${line.quantity}'),
          SalesRecordText.currency(line.unitPrice),
          SalesRecordText.currency(
            salesLineAmount(line.unitPrice, line.quantity),
          ),
          SalesRecordText(shipment.clerkName),
          SalesRecordText(line.notes),
          directSaleRequirements(shipment, line),
          SalesRecordText(shipment.notes),
          SalesRecordText(shipment.warehouseName),
        ],
  ),
  numericColumns: const [_quantity, _price, _amount],
);

final purchaseDetailColumns = DocumentDetailTable<PurchaseOrderRead>(
  const [
    _batch,
    _date,
    _supplier,
    (title: '订货门店', width: 110),
    (title: '款号', width: 110),
    (title: '成衣颜色', width: 88),
    (title: '物料编号', width: 110),
    (title: '物料名称', width: 125),
    (title: '物料色号', width: 80),
    _quantity,
    _price,
    _amount,
    _received,
    _receiptPending,
    _notes,
    _documentNotes,
  ],
  (order) => order.lines.map(
    (line) =>
        () => [
          documentNumber(DocumentOrigin.purchase(order)),
          SalesRecordText(order.orderedOn),
          SalesRecordText(order.supplierName),
          SalesRecordText(order.storeName ?? '未指定'),
          SalesRecordText(line.garmentStyleCode),
          SalesRecordText(line.garmentColor),
          SalesRecordText(line.materialCode, emphasized: true),
          SalesRecordText(line.item),
          SalesRecordText(line.colorCode),
          SalesRecordText('${displayDecimal(line.quantity)} ${line.unit}'),
          SalesRecordText.currency(line.unitPrice),
          SalesRecordText.currency(line.subtotal),
          SalesRecordText('${displayDecimal(line.receivedQuantity)} ${line.unit}'),
          SalesRecordText(
            line.pendingQuantity == null
                ? null
                : '${displayDecimal(line.pendingQuantity)} ${line.unit}',
          ),
          SalesRecordText(line.notes),
          SalesRecordText(order.notes),
        ],
  ),
  numericColumns: const [
    _quantity,
    _price,
    _amount,
    _received,
    _receiptPending,
  ],
);

DocumentDetailTable<ReceiptRead> receiptDetailColumns(
  DocumentStylePhoto photo,
) => DocumentDetailTable(
  const [
    _batch,
    (title: '厂家', width: 118),
    _warehouse,
    _date,
    _photo,
    _style,
    _name,
    _color,
    _size,
    _quantity,
    _price,
    _amount,
    _notes,
    _operator,
    _documentNotes,
    (title: '来源单号', width: 140),
  ],
  (receipt) => receipt.lines.map(
    (line) =>
        () => [
          documentNumber(DocumentOrigin.receipt(receipt)),
          SalesRecordText(receipt.supplierName),
          SalesRecordText(receipt.warehouseName),
          SalesRecordText(
            receipt.businessDate ?? displayDate(receipt.receivedAt),
          ),
          photo(line.styleId, line.styleCode),
          SalesRecordText(line.styleCode, emphasized: true),
          SalesRecordText(line.styleName),
          SalesRecordText(line.color),
          SalesRecordText(line.size),
          SalesRecordText('${line.quantity}'),
          SalesRecordText.currency(line.unitPrice),
          SalesRecordText.currency(line.lineAmount),
          SalesRecordText(line.notes),
          SalesRecordText(receipt.operatorName),
          SalesRecordText(receipt.notes),
          SalesRecordText(receipt.sourceRef),
        ],
  ),
  numericColumns: const [_quantity, _price, _amount],
);

String? salesLineAmount(String price, int quantity) =>
    formatSalesDocumentAmount([(unitPrice: price, quantity: quantity)]);

String? purchaseReceiptStatus(PurchaseOrderRead order) {
  if (order.isVoid == true) return null;
  final quantities = order.purchaseUnits;
  if (quantities.isEmpty) return null;
  if (quantities.every(
    (item) => _thousandths(item.receivedQuantity) == BigInt.zero,
  )) {
    return '待入库';
  }
  return quantities.every(
        (item) => item.pendingQuantity != null
            ? _thousandths(item.pendingQuantity!) == BigInt.zero
            : _thousandths(item.receivedQuantity) >=
                  _thousandths(item.quantity),
      )
      ? '已入库'
      : '部分入库';
}

typedef PurchaseUnitQuantities = ({
  String unit,
  String quantity,
  String receivedQuantity,
  String? pendingQuantity,
});

extension PurchaseQuantities on PurchaseOrderRead {
  Iterable<PurchaseUnitQuantities> get purchaseUnits {
    final totals = unitTotals;
    if (totals != null) {
      return totals.map(
        (item) => (
          unit: item.unit,
          quantity: item.quantity,
          receivedQuantity: item.receivedQuantity,
          pendingQuantity: item.pendingQuantity,
        ),
      );
    }
    return lines.map(
      (line) => (
        unit: line.unit,
        quantity: line.quantity,
        receivedQuantity: line.receivedQuantity,
        pendingQuantity: line.pendingQuantity,
      ),
    );
  }
}

String? purchaseQuantities(
  PurchaseOrderRead order,
  String? Function(PurchaseUnitQuantities) quantity,
) {
  final totals = <String, BigInt>{};
  for (final line in order.purchaseUnits) {
    final amount = quantity(line);
    if (amount == null) return null;
    totals.update(
      line.unit,
      (value) => value + _thousandths(amount),
      ifAbsent: () => _thousandths(amount),
    );
  }
  return totals.entries
      .map((entry) {
        final digits = entry.value.toString().padLeft(4, '0');
        final split = digits.length - 3;
        final amount = '${digits.substring(0, split)}.${digits.substring(split)}';
        return '${displayDecimal(amount)} ${entry.key}';
      })
      .join(' / ');
}

BigInt _thousandths(String amount) {
  final parts = amount.split('.');
  return BigInt.parse(parts.first) * BigInt.from(1000) +
      BigInt.parse((parts.length == 2 ? parts.last : '').padRight(3, '0'));
}
