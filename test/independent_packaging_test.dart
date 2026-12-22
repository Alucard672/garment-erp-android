import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/draft.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_line_terms.dart';

OrderDraft _draft() => OrderDraft(
  customer: const Customer(id: 1, code: 'A', name: '甲'),
  styles: const [
    StyleDetail(
      id: 8,
      code: 'S08',
      name: '开衫',
      salePrice: '120.00',
      skus: [
        Sku(id: 4, color: '蓝', size: 'M'),
        Sku(id: 5, color: '红', size: 'L'),
      ],
    ),
    StyleDetail(
      id: 9,
      code: 'S09',
      name: '套衫',
      salePrice: '110.00',
      skus: [Sku(id: 6, color: '蓝', size: 'M')],
    ),
  ],
  quantities: {4: 1, 5: 2, 6: 3},
  orderLineTerms: {
    4: const OrderLineTerms(independentPackaging: true),
    6: const OrderLineTerms(sewWashLabel: true),
  },
  specialLines: const [
    OrderItemWrite(specialName: '运费', quantity: 1, unitPrice: '5.00'),
  ],
);

void main() {
  test('件包默认否，旧草稿兼容，修改踩洗唛、定标和优惠不重置件包', () {
    final old = jsonDecode(_draft().encode()) as Map<String, dynamic>;
    old['order_line_terms']['4'].remove('independent_packaging');
    final restored = OrderDraft.decode(jsonEncode(old));
    expect(restored.orderLineTerms[4]!.independentPackaging, isFalse);
    final terms = const OrderLineTerms(independentPackaging: true)
        .withLabel('主标')
        .withAllowance('2.00')
        .withStyleOptions(sewWashLabel: false, dueDate: '2026-12-26');
    expect(
      OrderLineTerms.fromJson(terms.toJson()).independentPackaging,
      isTrue,
    );
    expect(
      orderRequirementFields(
        sewWashLabel: terms.sewWashLabel,
        independentPackaging: terms.independentPackaging,
      ),
      [('踩洗唛', '否'), ('件包', '是')],
    );
    expect(orderRequirementFields(independentPackaging: false), [('件包', '否')]);
  });

  test('件包在同款色码、草稿、复制、订货和直接开单中一致，特殊货品不带件包', () {
    final source = _draft();
    for (final draft in [
      OrderDraft.decode(source.encode()),
      source.copyForNewOrder(),
      source.copyForNewSale(),
    ]) {
      expect(draft.orderLineTerms[4]!.independentPackaging, isTrue);
      for (final lines in [draft.orderItems, draft.saleItems]) {
        final items = {for (final line in lines) line.skuId: line.toJson()};
        for (final id in [4, 5]) {
          expect(items[id]!['independent_packaging'], isTrue);
        }
        expect(items[6], isNot(contains('independent_packaging')));
        expect(items[null], isNot(contains('independent_packaging')));
      }
    }
  });

  test('订货与现货重试保留首次件包选择，删除已选规格后不再影响当前款', () {
    final source = _draft();
    source.pending = source.newOrderRequest('order-retry');
    expect(
      OrderDraft.decode(
        source.encode(),
      ).pending!.lines.first.independentPackaging,
      isTrue,
    );
    source.pending = null;
    source.pendingShipment = DirectShipmentWrite(
      requestKey: 'sale-retry',
      customerId: 1,
      warehouseId: 1,
      lines: source.saleItems.toList(),
    );
    source.quantities[4] = 0;
    final restored = OrderDraft.decode(source.encode());
    expect(restored.pendingShipment!.lines.first.independentPackaging, isTrue);
    expect(
      restored.saleItems
          .firstWhere((item) => item.skuId == 5)
          .independentPackaging,
      isNull,
    );
  });
}
