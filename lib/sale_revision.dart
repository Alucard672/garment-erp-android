import 'api.dart';
import 'draft.dart';
import 'order_line_terms.dart';
import 'sales_amount.dart';
import 'generated/api_schema.dart';

/// A saved document uses its own write endpoint and never uses the new-order draft store.
class SalesDocumentEdit {
  SalesDocumentEdit.order(OrderRead value) : order = value, sale = null;
  SalesDocumentEdit.sale(ShipmentRead value) : sale = value, order = null;

  final OrderRead? order;
  final ShipmentRead? sale;
  final String requestKey = newRequestKey();
  String get code => sale?.code ?? order!.code;
  bool get direct => sale != null;

  Future<OrderDraft> load(ErpApi api, String token) async {
    final record = sale?.toJson() ?? order!.toJson();
    final template = order == null
        ? record
        : await api.documentRequest(
            token,
            ApiPath.ordersCopyTemplateRetrieve(order!.id),
          );
    if (order != null && template['revision'] != order!.revision) {
      throw const ApiFailure(409, '单据已变更，请返回详情重新打开。');
    }
    final customer = template['customer_id'] as int?;
    final clerk = template['clerk_id'] as int?;
    final payments = <PaymentMethod, String>{};
    for (final method in PaymentMethod.values) {
      final value = sale?.paymentBreakdown?.toJson()[method.code];
      if (value is String) payments[method] = value;
    }
    if (sale?.paymentBreakdown == null &&
        sale?.paymentMethod != null &&
        sale!.paymentMethod != PaymentMethod.unpaid) {
      payments[sale!.paymentMethod!] =
          sale!.paidAmount ?? sale!.grossAmount ?? '';
    }
    final draft = OrderDraft(
      customer: customer == null
          ? null
          : Customer(
              id: customer,
              code: '',
              name: sale?.customer ?? order!.customerName,
            ),
      clerk: clerk == null
          ? null
          : StaffRead(
              id: clerk,
              username: '',
              name: sale?.clerkName ?? order?.clerkName ?? '#$clerk',
            ),
      paymentMethod: order?.paymentMethod,
      salePayments: payments,
      // Move the old header date to its SKU rows when those rows can carry it.
      dueDate: order?.lines.any((l) => l.skuId != null) == true
          ? null
          : order?.dueDate,
      orderType: order?.orderType ?? OrderType.regular,
      depositPercent: order?.depositPercent,
      paymentTermDays: order?.paymentTermDays,
      businessDate:
          sale?.businessDate ??
          sale?.postedAt.split('T').first ??
          order?.confirmedAt,
      warehouse: sale == null
          ? null
          : WarehouseRead(id: 0, code: '', name: sale!.warehouseName),
      labelRequirement: template['label_requirement'] as String?,
      notes: template['notes'] as String? ?? '',
      saleRows: [],
    );
    draft.recordedPricingCustomerId = customer;
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final row in (record['lines'] as List).cast<Map<String, dynamic>>()) {
      final skuId = row['sku_id'] as int?;
      final price = (row['list_unit_price'] ?? row['unit_price']) as String;
      final discount = row['discount_percent'] as String?;
      if (skuId == null) {
        final index = draft.specialLines.length;
        draft.addSaleSpecial(
          OrderItemWrite(
            specialName: row['special_name'] ?? row['style_name'],
            specialCode: (row['style_code'] as String).isEmpty
                ? null
                : row['style_code'],
            unitPrice: price,
            quantity: row['quantity'],
            notes: row['notes'],
          ),
        );
        if (discount != null) draft.specialDiscounts[index] = discount;
      } else {
        groups.putIfAbsent(row['style_code'], () => []).add(row);
        final id = draft.insertSaleSkus(draft.saleRows.length, {
          skuId: row['quantity'] as int,
        })[skuId]!;
        final sourceId = order != null ? row['id'] : row['order_line_id'];
        if (sourceId is int) draft.sourceLineIds[id] = sourceId;
        final base = row['base_unit_price'] as String?;
        final agreed = row['agreed_unit_price'] as String?;
        final tagAdjustment = row['customer_price_adjustment'] as String?;
        final enteredPrice = row['entered_unit_price'] as String?;
        final manualAdjustment = row['unit_price_adjustment'] as String?;
        if (base != null || agreed == null) {
          draft.editPrices[id] = base ?? price;
        }
        if (row['use_promotion_price'] == true) {
          draft.promotionSkus.add(id);
          draft.recordedPromotionSkus.add(id);
        }
        draft.recordedCustomerPriceAdjustments[id] = tagAdjustment ?? '0.00';
        if (agreed != null) draft.recordedAgreedPrices[id] = agreed;
        if (base != null || agreed != null) {
          draft.hasPricingSnapshot = true;
        }
        if (row['notes'] != null) draft.lineNotes[id] = row['notes'];
        if (order != null ||
            row['label_override'] != null ||
            row['sew_wash_label'] != null ||
            row['independent_packaging'] != null ||
            row['measurement_tables'] != null ||
            row['other_requirements'] != null ||
            row['size_requirements'] != null) {
          draft.orderLineTerms[id] = OrderLineTerms.fromJson({
            ...row,
            if (order != null)
              'style_due_date': row['style_due_date'] ?? order?.dueDate,
          });
        }
        if (enteredPrice != null || manualAdjustment != null) {
          draft.setSkuPriceMode(
            id,
            promotion: row['use_promotion_price'] == true,
            enteredPrice: enteredPrice,
            manual: manualAdjustment,
          );
        } else if (discount != null) {
          draft.skuDiscounts[id] = discount;
        }
      }
    }
    for (final rows in groups.values) {
      final first = rows.first;
      final styleId = (first['style_id'] ?? -first['sku_id']) as int;
      if (OrderLineType.fromCode(first['order_type'] as String?)
          case final type? when order != null) {
        draft.styleOrderTypes[styleId] = type;
      }
      draft.styles.add(
        StyleDetail(
          id: styleId,
          code: first['style_code'],
          name: first['style_name'],
          saleStatus: SaleStatus.fromCode(first['sale_status']),
          skus: {
            for (final r in rows)
              r['sku_id']: Sku(
                id: r['sku_id'],
                color: r['color'],
                size: r['size'],
              ),
          }.values.toList(),
        ),
      );
    }
    if (sale case final sale?) {
      draft.recordedSettlement = salesCents(sale.settledAmount) ?? BigInt.zero;
      final gross = signedSalesCents(sale.grossAmount);
      if (gross != null) {
        final merchandise = sale.lines.fold(
          BigInt.zero,
          (sum, line) =>
              sum +
              signedSalesCents(line.unitPrice)! * BigInt.from(line.quantity),
        );
        draft.recordedTransfer = gross - merchandise;
      }
    }
    return draft;
  }

  Future<Object> save(ErpApi api, String token, OrderDraft draft) async {
    // The API keeps omitted price fields on an edit. A cleared entered price
    // must be sent as null, and a cleared adjustment as an explicit zero.
    final originalIds = [
      for (final line in order?.lines ?? const <OrderLineRead>[]) ?line.skuId,
      for (final line in sale?.lines ?? const <ShipmentLineRead>[]) ?line.skuId,
    ];
    final hadRepeatedSkus = originalIds.toSet().length < originalIds.length;
    final previouslyEntered = {
      for (final line in order?.lines ?? const <OrderLineRead>[])
        if (line.enteredUnitPrice != null) line.id,
      for (final line in sale?.lines ?? const <ShipmentLineRead>[])
        if (line.enteredUnitPrice != null) ?line.orderLineId,
    };
    final previouslyAdjusted = {
      for (final line in order?.lines ?? const <OrderLineRead>[])
        if (line.unitPriceAdjustment != null) line.id,
      for (final line in sale?.lines ?? const <ShipmentLineRead>[])
        if (line.unitPriceAdjustment != null) ?line.orderLineId,
    };
    // Clearing the style option must also work if all its sizes changed.
    final previouslyPackaged = {
      for (final line in order?.lines ?? const <OrderLineRead>[])
        if (line.independentPackaging == true) line.styleId ?? line.styleCode,
      for (final line in sale?.lines ?? const <ShipmentLineRead>[])
        if (line.independentPackaging == true) line.styleId ?? line.styleCode,
    };
    final packagedSkus = {
      for (final (:style, :sku, key: _) in draft.selectedLines)
        if (previouslyPackaged.contains(style.id) ||
            previouslyPackaged.contains(style.code))
          sku.id,
    };
    Map<String, dynamic> editLineFields(
      Map<String, dynamic> row, {
      int? saleKey,
    }) {
      if (row['sku_id'] == null) {
        // When only special lines remain, explicitly acknowledge the removal
        // of all original SKU rows. A legacy client can't do this safely.
        if (hadRepeatedSkus) row['order_line_id'] = null;
        return row;
      }
      // Explicit null creates a fresh line, even if an identical SKU was removed.
      final id = row['order_line_id'];
      // Older shipment responses can lack the order line ID. Only an
      // untouched legacy source can use the server's unique-SKU fallback.
      final legacy =
          id == null &&
              saleKey != null &&
              draft.recordedCustomerPriceAdjustments.containsKey(saleKey)
          ? sale?.lines
                .where((l) => l.skuId == row['sku_id'] && l.orderLineId == null)
                .firstOrNull
          : null;
      if (legacy == null) row['order_line_id'] = id;
      if (previouslyEntered.contains(id) || legacy?.enteredUnitPrice != null) {
        row.putIfAbsent('entered_unit_price', () => null);
      }
      if (previouslyAdjusted.contains(id) ||
          legacy?.unitPriceAdjustment != null) {
        row.putIfAbsent('unit_price_adjustment', () => '0.00');
      }
      if (packagedSkus.contains(row['sku_id'])) {
        row.putIfAbsent('independent_packaging', () => false);
      }
      return row;
    }

    if (order case final order?) {
      await api.documentRequest(
        token,
        ApiPath.ordersUpdate(order.id),
        method: 'PUT',
        body: {
          'revision': order.revision,
          'customer_id': draft.customer!.id,
          'due_date': draft.dueDate,
          'order_type': draft.submittedOrderType.code,
          'clerk_id': draft.clerk?.id,
          'payment_method': draft.paymentMethod?.code,
          if (draft.labelRequirement != null)
            'label_requirement': draft.labelRequirement,
          'notes': draft.notes,
          'deposit_percent': draft.depositPercent,
          'payment_term_days': draft.paymentTermDays,
          'lines': [
            for (final line in draft.orderItems)
              {
                ...editLineFields(line.toJson()),
                if (line.skuId != null) 'label_override': line.labelOverride,
                if (line.skuId != null) 'style_due_date': line.styleDueDate,
              },
          ],
        },
      );
      return true;
    }
    final prices = {
      for (final (:key, :style, :sku) in draft.selectedLines)
        key: draft.unitPrice(style, sku, lineKey: key),
    };
    final slots = draft.submittedLinePositions;
    RevisedLine revisedLine(int index, OrderItemWrite line) {
      final key = draft.saleRows[slots[index]]!.lineKey;
      return RevisedLine.fromJson({
        ...line.toJson(),
        if (key != null &&
            line.usePromotionPrice == null &&
            !draft.hasCustomerPricing &&
            !draft.usesSignedPricing(key))
          'sale_price': prices[key],
      });
    }

    final request = SaleRevision(
      requestKey: requestKey,
      previousNotes: sale!.notes ?? '',
      notes: draft.notes,
      businessDate: draft.businessDate!,
      customerId: draft.customer?.id,
      clerkId: draft.clerk!.id,
      labelRequirement: draft.labelRequirement,
      paymentBreakdown: draft.paymentBreakdown,
      lines: [
        for (final (index, line) in draft.saleItems.indexed)
          revisedLine(index, line),
      ],
    );
    return ShipmentRead.fromJson(
      await api.documentRequest(
        token,
        ApiPath.shipmentsReviseCreate(sale!.id),
        method: 'POST',
        body: {
          ...request.toJson(),
          'lines': [
            for (final (i, line) in request.lines.indexed)
              editLineFields(
                line.toJson(),
                saleKey: draft.saleRows[slots[i]]!.lineKey,
              ),
          ],
        },
      ),
    );
  }
}
