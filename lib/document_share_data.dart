import 'dart:convert';

import 'display_decimal.dart';
import 'generated/api_schema.dart';
import 'sales_amount.dart';

String _day(String value) => value.split('T').first;
String _currency(String? amount) => amount == null ? '—' : '¥${displayDecimal(amount)}';

String customerDocumentLabel(String? code, String name) =>
    code == null || code.isEmpty ? name : '$code $name';

String? documentCustomerCode(Object source) => switch (source) {
  ShipmentRead doc => doc.customerCode,
  OrderRead doc => doc.customerCode,
  SalesReturnRead doc => doc.customerCode,
  ReturnRequestRead doc => doc.customerCode,
  _ => null,
};

/// Only customer- or supplier-facing document fields reach the image renderer.
class ShareItem {
  const ShareItem({
    required this.title,
    this.subtitle = '',
    this.styleId,
    this.styleCode = '',
    required this.quantityText,
    this.unitPrice,
    this.subtotal,
    this.quantities = const {},
    this.details = const {},
  });

  final String title, subtitle, styleCode, quantityText;
  final int? styleId;
  final String? unitPrice, subtotal;
  final Map<String, Map<String, int>> quantities;
  final Map<String, String> details;

  /// A deterministic fallback when the style's current SKU order is unavailable.
  List<String> get sizes {
    final seen = {for (final row in quantities.values) ...row.keys}.toList();
    final position = {for (var i = 0; i < seen.length; i++) seen[i]: i};
    return seen..sort((a, b) {
      final left = _sizeOrder(a), right = _sizeOrder(b);
      final family = left.family.compareTo(right.family);
      if (family != 0) return family;
      final rank = left.rank.compareTo(right.rank);
      return rank != 0 ? rank : position[a]!.compareTo(position[b]!);
    });
  }
}

final _extendedSize = RegExp(r'^(?:(X+)|(\d+)X)(S|L)$');

({int family, num rank}) _sizeOrder(String label) {
  final size = label.trim().toUpperCase();
  const basic = {'S': 0, 'M': 1, 'L': 2};
  if (basic[size] case final rank?) return (family: 0, rank: rank);
  final extended = _extendedSize.firstMatch(size);
  if (extended != null) {
    final count = extended[1]?.length ?? int.tryParse(extended[2]!);
    if (count != null) {
      return (family: 0, rank: extended[3] == 'S' ? -count : 2 + count);
    }
  }
  final number = num.tryParse(size);
  if (number != null && number.isFinite) return (family: 1, rank: number);
  return (family: 2, rank: 0);
}

class _GoodsLine {
  const _GoodsLine(
    this.code,
    this.name,
    this.color,
    this.size,
    this.quantity, {
    this.styleId,
    this.special,
    this.dueDate,
    this.price,
  });

  final String? code, color, size, special, price, dueDate;
  final String name;
  final int quantity;
  final int? styleId;

  bool get hasSpec => color?.isNotEmpty == true || size?.isNotEmpty == true;
}

List<ShareItem> _groupGoods(
  List<_GoodsLine> lines, {
  bool showSpecialCodes = false,
}) {
  final styleIds = {
    for (final l in lines)
      if (l.styleId != null && l.code?.isNotEmpty == true) l.code!: l.styleId!,
  };
  final groups = <(Object, String?, String?), List<_GoodsLine>>{};
  for (final line in lines) {
    final code = line.code ?? '';
    final special = line.special?.isNotEmpty == true;
    // Keep unsized historical rows on their own card so every piece is visible.
    final identity = special || !line.hasSpec
        ? Object()
        : line.styleId ?? styleIds[code] ?? (code.isEmpty ? Object() : code);
    final cents = signedSalesCents(line.price);
    final price = cents == null ? line.price : salesCentsText(cents);
    groups.putIfAbsent((identity, price, line.dueDate), () => []).add(line);
  }
  final items = <ShareItem>[];
  for (final entry in groups.entries) {
    final lines = entry.value, first = lines.first;
    final code = first.code ?? '', special = first.special?.isNotEmpty == true;
    final price = entry.key.$2;
    var total = 0;
    final quantities = <String, Map<String, int>>{};
    for (final line in lines) {
      total += line.quantity;
      if (!special && line.hasSpec) {
        final bySize = quantities.putIfAbsent(line.color ?? '', () => {});
        bySize.update(
          line.size ?? '',
          (n) => n + line.quantity,
          ifAbsent: () => line.quantity,
        );
      }
    }
    final visibleCode = !special || showSpecialCodes ? code : '';
    final name = special ? first.special! : first.name;
    final title = visibleCode.isEmpty ? name : visibleCode;
    items.add(
      ShareItem(
        title: title,
        subtitle: name != title ? name : '',
        styleCode: special ? '' : code,
        styleId: special ? null : first.styleId ?? styleIds[code],
        quantityText: '$total 件',
        unitPrice: price,
        subtotal: price == null
            ? null
            : formatSalesDocumentAmount([
                    (unitPrice: price, quantity: total),
                  ]) ??
                  '—',
        quantities: quantities,
        details: {'约定交期': ?first.dueDate},
      ),
    );
  }
  return items;
}

ShareItem _material(PurchaseLineRead line) {
  final material = line.materialCode ?? '';
  final style = line.garmentStyleCode ?? '';
  return ShareItem(
    title: material.isEmpty ? line.item : material,
    subtitle: material.isNotEmpty && material != line.item ? line.item : '',
    styleId: line.garmentStyleId,
    styleCode: style,
    quantityText: '${displayDecimal(line.quantity)} ${line.unit}'.trim(),
    unitPrice: line.unitPrice,
    subtotal: line.subtotal ?? '—',
    details: {
      if (line.colorCode?.isNotEmpty == true) '物料色号': line.colorCode!,
      if (style.isNotEmpty) '对应款号': style,
      if (line.garmentColor?.isNotEmpty == true) '成衣颜色': line.garmentColor!,
    },
  );
}

typedef SharedMeasurements = ({
  String styleCode,
  List<String> variants,
  OrderMeasurementTable table,
});

List<SharedMeasurements> sharedOrderMeasurements(
  Iterable<OrderLineRead> lines,
) {
  final groups = <(String, String), SharedMeasurements>{};
  for (final line in lines) {
    for (final table
        in line.measurementTables ?? const <OrderMeasurementTable>[]) {
      // A saved selection can consist solely of removals. It is still the
      // production sheet for this order, even without numeric edits.
      if (table.rows.isEmpty) continue;
      final key = (line.styleCode, jsonEncode(table.toJson()));
      final group = groups.putIfAbsent(
        key,
        () => (styleCode: line.styleCode, variants: [], table: table),
      );
      final variant = [
        line.color,
        line.size,
      ].where((value) => value.isNotEmpty).join(' / ');
      if (variant.isNotEmpty && !group.variants.contains(variant)) {
        group.variants.add(variant);
      }
    }
  }
  return groups.values.toList();
}

class ShareSheet {
  const ShareSheet({
    required this.title,
    required this.code,
    required this.path,
    required this.details,
    required this.items,
    this.totals = const {},
    this.voided = false,
    this.measurements = const [],
  });

  final String title, code, path;
  final Map<String, String> details, totals;
  final List<ShareItem> items;
  final bool voided;
  final List<SharedMeasurements> measurements;

  factory ShareSheet.fromDocument(Object source, {bool printing = false}) {
    final customerCode = documentCustomerCode(source);
    String customerLabel(String name) => printing ? customerCode ?? '—' : name;
    switch (source) {
      case ShipmentRead doc:
        final merchandise = formatSalesDocumentAmount(
          doc.lines.map((l) => (unitPrice: l.unitPrice, quantity: l.quantity)),
        );
        final gross = signedSalesCents(doc.grossAmount);
        final goods = signedSalesCents(merchandise);
        final broughtForward =
            doc.isVoid != true && gross != null && goods != null
            ? gross - goods
            : BigInt.zero;
        return ShareSheet(
          title: '销售单',
          code: doc.code,
          path: ApiPath.shipmentsRetrieve(doc.id),
          voided: doc.isVoid == true,
          details: {
            '客户': customerLabel(doc.customer),
            '开单日期': doc.businessDate ?? _day(doc.postedAt),
          },
          items: _groupGoods([
            for (final l in doc.lines)
              _GoodsLine(
                l.styleCode,
                l.styleName,
                l.color,
                l.size,
                l.quantity,
                styleId: l.styleId,
                special: l.specialName,
                price: l.unitPrice,
              ),
          ]),
          totals: {
            if (broughtForward > BigInt.zero)
              '转入账款': _currency(salesCentsText(broughtForward)),
            if ((salesCents(doc.depositAppliedAmount) ?? BigInt.zero) >
                    BigInt.zero &&
                gross != null) ...{
              '实发货款': _currency(doc.grossAmount),
              '定金抵扣': _currency(doc.depositAppliedAmount),
              '本单应收': _currency(
                salesCentsText(gross - salesCents(doc.depositAppliedAmount)!),
              ),
            } else
              '本单应收': _currency(doc.grossAmount ?? merchandise),
            '开单实收': _currency(doc.paidAmount),
            if (doc.outstandingAmount != null)
              '当前欠款': _currency(doc.outstandingAmount)
            else
              '开单欠款': _currency(doc.receivableAmount),
          },
        );
      case OrderRead doc:
        final amount = formatSalesDocumentAmount(
          doc.lines.map((l) => (unitPrice: l.unitPrice, quantity: l.quantity)),
        );
        return ShareSheet(
          title: '销售订货单',
          measurements: sharedOrderMeasurements(doc.lines),
          code: doc.code,
          path: ApiPath.ordersRetrieve(doc.id),
          voided: doc.isVoid == true,
          details: {
            '客户': customerLabel(doc.customerName),
            '订货日期': _day(doc.confirmedAt),
            '约定交期': ?(doc.multipleDueDates == true
                ? '分款交期'
                : doc.summaryDueDate ?? doc.dueDate),
          },
          items: _groupGoods([
            for (final l in doc.lines)
              _GoodsLine(
                l.styleCode,
                l.styleName,
                l.color,
                l.size,
                l.quantity,
                styleId: l.styleId,
                special: l.specialName,
                dueDate: doc.multipleDueDates == true && l.specialName == null
                    ? l.styleDueDate ?? doc.dueDate ?? '未约定'
                    : null,
                price: l.unitPrice,
              ),
          ]),
          totals: {
            '订货金额': _currency(amount),
            if ((salesCents(doc.depositPaidAmount) ?? BigInt.zero) >
                BigInt.zero) ...{
              '实收定金': _currency(doc.depositPaidAmount),
              if ((salesCents(doc.depositRefundedAmount) ?? BigInt.zero) >
                  BigInt.zero)
                '已退定金': _currency(doc.depositRefundedAmount),
              '定金余额': _currency(doc.depositRemainingAmount),
            },
            if (doc.depositAmount case final deposit?)
              '约定首付': _currency(deposit),
          },
        );
      case PurchaseOrderRead doc:
        return ShareSheet(
          title: '采购订货单',
          code: doc.code,
          path: ApiPath.purchasesRetrieve(doc.id),
          voided: doc.isVoid == true,
          details: {
            '供应商': doc.supplierName,
            '订货日期': doc.orderedOn,
            if (doc.dueOn.isNotEmpty) '约定交期': doc.dueOn,
          },
          items: doc.lines.map(_material).toList(),
          totals: {'采购金额': _currency(doc.totalAmount)},
        );
      case ReceiptRead doc:
        return ShareSheet(
          title: '采购入库单',
          code: doc.code,
          path: ApiPath.receiptsRetrieve(doc.id),
          voided: doc.isVoid == true,
          details: {'入库日期': doc.businessDate ?? _day(doc.receivedAt)},
          items: _groupGoods([
            for (final l in doc.lines)
              _GoodsLine(
                l.styleCode,
                l.styleName,
                l.color,
                l.size,
                l.quantity,
                styleId: l.styleId,
              ),
          ]),
          totals: {
            '入库合计': '${doc.lines.fold<int>(0, (sum, l) => sum + l.quantity)} 件',
          },
        );
      case SalesReturnRead doc:
        return ShareSheet(
          title: '销售退货单',
          code: doc.code,
          path: ApiPath.salesReturnsRetrieve(doc.id),
          details: {
            '客户': customerLabel(doc.customerName),
            '退货日期': _day(doc.postedAt),
          },
          items: _groupGoods([
            for (final l in doc.lines)
              _GoodsLine(
                l.styleCode,
                l.styleName,
                l.color,
                l.size,
                l.quantity,
                special:
                    l.skuId == null &&
                        (l.color ?? '').isEmpty &&
                        (l.size ?? '').isEmpty
                    ? l.styleName
                    : null,
                price: l.unitPrice,
              ),
          ], showSpecialCodes: true),
          totals: {'退货金额': _currency(doc.amount)},
        );
      case ReturnRequestRead doc:
        final special = doc.specialName?.isNotEmpty == true;
        return ShareSheet(
          title: '退货申请单',
          code: doc.code,
          path: ApiPath.returnsRetrieve(doc.id),
          voided: doc.isVoid == true,
          details: {
            '客户': customerLabel(doc.customer),
            '申请日期': _day(doc.createdAt),
            if (doc.shipmentCode.isNotEmpty) '销售单号': doc.shipmentCode,
          },
          items: [
            ShareItem(
              title: special ? doc.specialName! : doc.styleCode,
              styleCode: special ? '' : doc.styleCode,
              quantityText: '${doc.quantity} 件',
            ),
          ],
        );
      default:
        throw ArgumentError('此单据类型暂未支持微信分享');
    }
  }
}
