import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/order_draft_form.dart';
import 'package:garment_erp_android/sale_revision.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:garment_erp_android/draft.dart';
import 'package:garment_erp_android/generated/api_schema.dart';

const _sku = Sku(id: 4, color: '黑', size: 'S');
const _style = StyleDetail(
  id: 8,
  code: 'A8',
  name: '毛衣',
  salePrice: '100.00',
  skus: [_sku],
);

Customer _customer(String name, String adjustment) => Customer.fromJson({
  'id': 1,
  'code': 'C01',
  'name': '客户',
  'pricing_tag_name': name,
  'pricing_adjustment': adjustment,
});

void main() {
  const special = StyleDetail(
    id: 8,
    code: 'A8',
    name: '毛衣',
    salePrice: '100.00',
    promotionPrice: '79.00',
    skus: [
      _sku,
      Sku(id: 5, color: '黑', size: 'M'),
    ],
  );
  test('订货及现货按客户和款号取约定价，跨色码生效，换客和复制重新取价', () {
    final buyer = Customer.fromJson({
      'id': 1,
      'code': 'C01',
      'name': '张三',
      'pricing_adjustment': '-3.00',
      'style_prices': [
        {'style_id': 9, 'unit_price': '99.00'},
        {'style_id': 8, 'unit_price': '78.00'},
      ],
    });
    const other = Customer(
      id: 2,
      code: 'C02',
      name: '乙',
      pricingAdjustment: '2.00',
    );
    final draft = OrderDraft(styles: [special], quantities: {4: 2, 5: 1});
    expect(draft.estimatedAmount, '300.00');
    draft.customer = buyer;
    expect(draft.estimatedAmount, '234.00');
    for (final lines in [draft.orderItems, draft.saleItems]) {
      expect(lines.map((item) => item.expectedUnitPrice), ['78.00', '78.00']);
      expect(lines.every((item) => item.enteredUnitPrice == null), isTrue);
    }
    draft.setSkuPriceMode(4, promotion: true, manual: '1.00');
    expect(draft.estimatedAmount, '232.00'); // 2 × (79 − 3 + 1) + 78
    draft.setSkuPriceMode(
      4,
      promotion: false,
      enteredPrice: '70.00',
      manual: '1.00',
    );
    expect(draft.estimatedAmount, '220.00');
    final restored = OrderDraft.decode(draft.encode());
    for (final copy in [
      restored,
      restored.copyForNewOrder(),
      restored.copyForNewSale(),
    ]) {
      expect(copy.estimatedAmount, '220.00');
      copy.customer = other;
      expect(copy.estimatedAmount, '306.00');
      copy.customer = buyer;
      expect(copy.estimatedAmount, '234.00');
      copy.customer = _customer('更新后', '-1.00');
      expect(copy.estimatedAmount, '297.00');
    }
    expect(draft.estimatedAmount, '220.00');
  });

  test('约定价可作为唯一单价，包括零元，清空约定后不再使用', () {
    const noPrice = StyleDetail(id: 8, code: 'A8', name: '毛衣', skus: [_sku]);
    final draft = OrderDraft(
      customer: const Customer(
        id: 1,
        code: 'C01',
        name: '甲',
        pricingAdjustment: '-3.00',
        stylePrices: [CustomerStylePrice(styleId: 8, unitPrice: '0.00')],
      ),
      styles: [noPrice],
      quantities: {4: 2},
    );
    expect(draft.invalidSkuPrices, isEmpty);
    expect(draft.orderItems.single.expectedUnitPrice, '0.00');
    expect(draft.saleItems.single.expectedUnitPrice, '0.00');
    draft.customer = _customer('更新后', '-3.00');
    expect(draft.estimatedAmount, isNull);
    expect(draft.invalidSkuPrices.single.key, 4);
  });

  test('订货和现货可逐规格选特价，恢复保留价格与手调，特价缺失禁止回退', () {
    final draft = OrderDraft(
      customer: _customer('B类', '3.00'),
      styles: [special],
      quantities: {4: 2, 5: 1},
      promotionSkus: {4},
      skuPriceAdjustments: {4: '-2.00'},
    );
    final saved = OrderDraft.decode(draft.encode())
      ..useCustomerPrices(keepManualAdjustments: true);
    expect(saved.estimatedAmount, '263.00');
    for (final items in [saved.orderItems, saved.saleItems]) {
      expect(items.first.usePromotionPrice, isTrue);
      expect(items.first.expectedUnitPrice, '80.00');
      expect(items.first.unitPriceAdjustment, '-2.00');
      expect(items.last.usePromotionPrice, isNull);
      expect(items.last.expectedUnitPrice, '103.00');
    }
    expect(saved.copyForNewOrder().promotionSkus, isEmpty);
    expect(saved.copyForNewSale().promotionSkus, isEmpty);
    saved.styles[0] = _style;
    expect(saved.netUnitPrice(_style, _sku), isNull);
    expect(saved.invalidSkuPrices.single.sku.id, 4);
    expect(saved.estimatedAmount, isNull);
    saved.promotionSkus.clear();
    expect(saved.netUnitPrice(_style, _sku), '101.00');
  });

  test('改原单保留特价与客户快照，切换正常价采用当前售价，删后重加用当前客户价', () async {
    const shipment = ShipmentRead(
      id: 8,
      code: 'XS-08',
      orderCode: 'DH-08',
      customerId: 1,
      customer: '客户',
      clerkId: 3,
      warehouseName: '仓',
      quantity: 1,
      postedAt: '2026-11-24T08:00:00Z',
      lines: [
        ShipmentLineRead(
          id: 1,
          skuId: 4,
          styleId: 8,
          styleCode: 'A8',
          styleName: '毛衣',
          color: '黑',
          size: 'S',
          unitPrice: '76.00',
          baseUnitPrice: '75.00',
          usePromotionPrice: true,
          customerPriceAdjustment: '3.00',
          unitPriceAdjustment: '-2.00',
          quantity: 1,
          returnable: 1,
        ),
      ],
    );
    final writes = <Map<String, dynamic>>[];
    final api = ErpApi(
      client: MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        writes.add((body['lines'] as List).single);
        return http.Response.bytes(
          utf8.encode(jsonEncode(shipment.toJson())),
          200,
        );
      }),
    );
    addTearDown(api.close);
    final edit = SalesDocumentEdit.sale(shipment);
    final draft = await edit.load(api, 'test');
    draft.styles[0] = special;
    draft.customer = _customer('C类', '5.00');
    expect(draft.netUnitPrice(special, _sku), '76.00');
    expect(draft.netUnitPrice(special, _sku, promotion: false), '101.00');
    draft.promotionSkus.clear();
    await edit.save(api, 'test', draft);
    expect(writes.single['use_promotion_price'], isFalse);
    expect(writes.single['expected_unit_price'], '101.00');
    expect(writes.single.keys, isNot(contains('sale_price')));
    draft.promotionSkus.add(4);
    expect(draft.netUnitPrice(special, _sku), '76.00');
    draft.removeSaleSkus({4});
    draft.insertSaleSkus(0, {4: 1});
    expect(draft.saleItems.single.usePromotionPrice, isNull);
    expect(draft.saleItems.single.expectedUnitPrice, '105.00');
    expect(draft.saleItems.single.unitPriceAdjustment, isNull);
    expect(draft.saleItems.single.orderLineId, isNull);
    draft.customer = const Customer(
      id: 2,
      code: 'C02',
      name: '另一客户',
      pricingAdjustment: '5.00',
    );
    draft.promotionSkus.add(4);
    expect(draft.netUnitPrice(special, _sku), '84.00');
  });

  test('客户标签调价叠加单件调整，草稿恢复后提交成交单价', () {
    final draft = OrderDraft(
      customer: _customer('B类', '3.00'),
      styles: [_style],
      quantities: {4: 2},
      specialLines: [
        const OrderItemWrite(specialName: '运费', quantity: 1, unitPrice: '8.00'),
      ],
    );
    expect(draft.netUnitPrice(_style, _sku), '103.00');
    draft.setSkuPriceAdjustment(4, '-2.00');
    final saved = OrderDraft.decode(draft.encode());
    expect(saved.netUnitPrice(_style, _sku), '101.00');
    expect(saved.estimatedAmount, '210.00');
    for (final lines in [saved.orderItems, saved.saleItems]) {
      final payload = lines.first.toJson();
      expect(payload['sku_id'], 4);
      expect(payload['quantity'], 2);
      expect(payload['unit_price_adjustment'], '-2.00');
      expect(payload['expected_unit_price'], '101.00');
      expect(payload.keys, isNot(contains('discount_percent')));
      expect(payload.keys, isNot(contains('unit_discount_amount')));
      expect(lines.last.toJson()['unit_price'], '8.00');
      expect(lines.last.toJson().containsKey('expected_unit_price'), isFalse);
    }
    saved.customer = _customer('C类', '5.00');
    expect(saved.netUnitPrice(_style, _sku), '103.00');
    final restored = OrderDraft.decode(saved.encode())..useCustomerPrices();
    expect(restored.netUnitPrice(_style, _sku), '105.00');
    expect(restored.orderItems.first.unitPriceAdjustment, isNull);
  });

  test('价格调整可以加价，超额减价提示校验失败', () {
    final draft = OrderDraft(
      customer: _customer('B类', '3.00'),
      styles: [_style],
      quantities: {4: 1},
    );
    OrderDraft withAdjustment(String adjustment) =>
        draft..setSkuPriceAdjustment(4, adjustment);
    expect(withAdjustment('+2.25').netUnitPrice(_style, _sku), '105.25');
    expect(withAdjustment('-103.00').netUnitPrice(_style, _sku), '0.00');
    expect(withAdjustment('-103.01').netUnitPrice(_style, _sku), isNull);
  });

  test('断线待重试请求保留原成交单价和原幂等键', () {
    final draft = OrderDraft(
      customer: _customer('B类', '3.00'),
      styles: [_style],
      quantities: {4: 1},
      skuPriceAdjustments: {4: '-2.00'},
    );
    draft.pendingShipment = DirectShipmentWrite(
      requestKey: 'sale-original',
      customerId: 1,
      warehouseId: 2,
      lines: draft.saleItems.toList(),
    );
    final original = draft.pendingShipment!.toJson();
    final retry = OrderDraft.decode(draft.encode());
    retry.customer = _customer('C类', '5.00');
    expect(retry.pendingShipment!.toJson(), original);
    expect(retry.pendingShipment!.lines.single.expectedUnitPrice, '101.00');
  });

  test('已过账销售保留原单标签快照，复制新单按当前客户标签定价', () async {
    const shipment = ShipmentRead(
      id: 8,
      code: 'XS-08',
      orderCode: 'DH-08',
      customerId: 1,
      customer: '客户',
      clerkId: 3,
      warehouseName: '仓',
      quantity: 1,
      postedAt: '2026-11-24T08:00:00Z',
      lines: [
        ShipmentLineRead(
          id: 1,
          skuId: 4,
          styleId: 8,
          styleCode: 'A8',
          styleName: '毛衣',
          color: '黑',
          size: 'S',
          unitPrice: '101.00',
          baseUnitPrice: '100.00',
          customerPricingTag: 'B类',
          customerPriceAdjustment: '3.00',
          unitPriceAdjustment: '-2.00',
          quantity: 1,
          returnable: 1,
        ),
      ],
    );
    final api = ErpApi(
      client: MockClient((request) async {
        expect(request.url.path, ApiPath.shipmentsReviseCreate(8));
        final payload = jsonDecode(request.body) as Map<String, dynamic>;
        final line = (payload['lines'] as List).single as Map<String, dynamic>;
        expect(line['expected_unit_price'], '101.00');
        expect(line['unit_price_adjustment'], '-2.00');
        expect(line.keys, isNot(contains('sale_price')));
        return http.Response.bytes(
          utf8.encode(jsonEncode(shipment.toJson())),
          200,
        );
      }),
    );
    addTearDown(api.close);
    final edit = SalesDocumentEdit.sale(shipment);
    final draft = await edit.load(api, 'token');
    draft.customer = _customer('C类', '5.00');
    expect(draft.netUnitPrice(draft.styles.single, _sku), '101.00');
    await edit.save(api, 'token', draft);

    final copy = draft.copyForNewSale();
    copy.styles[0] = _style;
    expect(copy.netUnitPrice(_style, _sku), '103.00');
    expect(copy.pendingShipment, isNull);
  });

  testWidgets('开单只显示客户类型对应的单价', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final draft = OrderDraft(
      customer: _customer('B类', '3.00'),
      styles: [_style],
      quantities: {4: 1},
    );
    void Function(void Function())? refresh;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              refresh = setState;
              return OrderDraftForm(
                draft: draft,
                direct: true,
                onPickDueDate: null,
                onPickPaymentMethod: null,
                onQuantityChanged: (_, _) {},
              );
            },
          ),
        ),
      ),
    );
    expect(find.text('单价（元）'), findsOneWidget);
    expect(find.text('103.00'), findsWidgets);
    expect(find.byTooltip('调整单价'), findsNothing);
    expect(draft.saleItems.single.expectedUnitPrice, '103.00');
    expect(draft.saleItems.single.unitPriceAdjustment, isNull);

    refresh!(
      () => draft.customer = const Customer(
        id: 2,
        code: 'C02',
        name: '未分类客户',
        pricingAdjustment: '0.00',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('100.00'), findsWidgets);
    expect(draft.saleItems.single.expectedUnitPrice, '100.00');
  });
}
