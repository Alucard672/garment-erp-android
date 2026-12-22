import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/customer_pricing.dart';
import 'package:garment_erp_android/draft.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_line_terms.dart';
import 'package:garment_erp_android/sale_revision.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _sku = Sku(id: 4, color: '蓝', size: 'M');
const _style = StyleDetail(
  id: 8,
  code: 'S08',
  name: '开衫',
  salePrice: '128.00',
  promotionPrice: '83.00',
  skus: [_sku],
);
const _buyer = Customer(id: 1, code: 'A', name: '甲', pricingAdjustment: '3.00');
const _other = Customer(id: 2, code: 'B', name: '乙', pricingAdjustment: '5.00');

OrderDraft _draft() => OrderDraft(
  customer: _buyer,
  styles: [_style],
  quantities: {4: 2},
  orderLineTerms: {
    4: const OrderLineTerms(allowance: '7.00', sizeRequirements: '加长 2 cm'),
  },
);

void main() {
  test('先选特价再手输 100，手调 1 元，新增订货及现货各按 101 核价，原定价可恢复', () {
    final draft = _draft();
    draft.setSkuPriceMode(
      4,
      promotion: true,
      enteredPrice: '100',
      manual: '+1',
    );
    expect(draft.customerUnitPrice(_style, _sku), '86.00');
    expect(draft.netUnitPrice(_style, _sku), '101.00');
    expect(draft.estimatedAmount, '202.00');
    expect(
      draft.previewUnitPrice(
        _style,
        _sku,
        promotion: true,
        enteredPrice: null,
        manual: '0.00',
      ),
      '86.00',
    );
    expect(draft.netUnitPrice(_style, _sku), '101.00');
    final restored = OrderDraft.decode(draft.encode())
      ..useCustomerPrices(keepManualAdjustments: true);
    expect(restored.skuEnteredPrices, {4: '100.00'});
    for (final item in [
      restored.saleItems.single,
      restored.orderItems.single,
    ]) {
      final row = item.toJson();
      expect(row['entered_unit_price'], '100.00');
      expect(row['unit_price_adjustment'], '1.00');
      expect(row['expected_unit_price'], '101.00');
      expect(row['use_promotion_price'], isTrue);
      expect(row['size_requirements'], '加长 2 cm');
      expect(row, isNot(contains('discount_percent')));
      expect(row, isNot(contains('unit_discount_amount')));
    }
    restored.setSkuPriceMode(4, promotion: true, enteredPrice: null);
    expect(restored.netUnitPrice(_style, _sku), '87.00');
    restored.setSkuPriceAdjustment(4, '0.00');
    expect(restored.netUnitPrice(_style, _sku), '86.00');
    expect(
      restored.orderItems.single.toJson(),
      isNot(contains('entered_unit_price')),
    );
  });

  test('手输覆盖旧折扣，手调独立；零元、负价、精度、下限和缺基础价分别校验', () {
    final draft = _draft()..skuDiscounts[4] = '75.00';
    void enter(String value) =>
        draft.setSkuPriceMode(4, promotion: false, enteredPrice: value);
    enter('0');
    expect(draft.netUnitPrice(_style, _sku), '0.00');
    expect(draft.manualAdjustmentForDisplay(_style, _sku), '0.00');
    expect(draft.skuDiscounts, isEmpty);
    expect(draft.orderLineTerms[4]!.allowance, '0.00');
    expect(draft.saleItems.single.unitPriceAdjustment, isNull);
    expect(
      draft.netUnitPrice(
        const StyleDetail(id: 8, code: 'S08', name: '开衫', skus: [_sku]),
        _sku,
      ),
      isNull,
    );
    for (final invalid in ['100000000', '-1', '1.001']) {
      enter(invalid);
      expect(draft.invalidSkuPrices.single.sku.id, 4);
    }
    enter('1.00');
    draft.setSkuPriceAdjustment(4, '-1.01');
    expect(draft.estimatedAmount, isNull);
    draft.setSkuPriceAdjustment(4, '-1.00');
    expect(draft.estimatedAmount, '0.00');
    draft.removeSaleSkus({4});
    expect(draft.skuEnteredPrices, isEmpty);
    expect(draft.skuPriceAdjustments, isEmpty);
  });

  test('同客复制、首次选客、刷新保留两个价格输入，换客后重新按客户价算', () {
    final source = _draft()..customer = null;
    source.setSkuPriceMode(
      4,
      promotion: false,
      enteredPrice: '100.00',
      manual: '-0.25',
    );
    source.customer = _buyer;
    for (final copy in [source.copyForNewOrder(), source.copyForNewSale()]) {
      copy.customer = _buyer;
      expect(copy.netUnitPrice(_style, _sku), '99.75');
      copy.customer = _other;
      expect(copy.netUnitPrice(_style, _sku), '133.00');
      expect(copy.skuEnteredPrices, isEmpty);
      expect(copy.skuPriceAdjustments, isEmpty);
    }
    expect(source.netUnitPrice(_style, _sku), '99.75');
  });

  test('弱网重试沿用首次请求中的手输价、调价和核价，旧草稿不反推手输价', () {
    final draft = _draft()
      ..setSkuPriceMode(
        4,
        promotion: false,
        enteredPrice: '33.50',
        manual: '-0.50',
      );
    final order = draft.newOrderRequest('order-retry');
    final sale = DirectShipmentWrite(
      requestKey: 'direct-retry',
      customerId: 1,
      warehouseId: 1,
      lines: draft.saleItems.toList(),
    );
    draft.pending = order;
    expect(OrderDraft.decode(draft.encode()).pending!.toJson(), order.toJson());
    draft.pending = null;
    draft.pendingShipment = sale;
    expect(
      OrderDraft.decode(draft.encode()).pendingShipment!.toJson(),
      sale.toJson(),
    );
    final old = jsonDecode(draft.encode()) as Map<String, dynamic>
      ..remove('sku_entered_prices')
      ..remove('pending_shipment');
    final restored = OrderDraft.decode(jsonEncode(old));
    expect(restored.skuEnteredPrices, isEmpty);
    expect(restored.saleItems.single.expectedUnitPrice, '130.50');
  });

  for (final order in [true, false]) {
    test('${order ? '订货' : '现货'}改单保留历史客户特价、手输价和手调，主动清除发 null', () async {
      const source = {
        'id': 5,
        'sku_id': 4,
        'style_id': 8,
        'style_code': 'S08',
        'style_name': '开衫',
        'color': '蓝',
        'size': 'M',
        'quantity': 2,
        'base_unit_price': '76.00',
        'agreed_unit_price': '78.00',
        'use_promotion_price': true,
        'customer_price_adjustment': '6.00',
        'entered_unit_price': '100.00',
        'unit_price_adjustment': '1.00',
        'independent_packaging': true,
        'unit_price': '101.00',
      };
      final booking = OrderRead(
        id: 9,
        code: 'DH-9',
        customerId: 1,
        customerName: '甲',
        clerkId: 3,
        confirmedAt: '2026-12-13T04:00:00Z',
        revision: 2,
        lines: [
          OrderLineRead.fromJson({...source, 'sent': 0}),
        ],
      );
      final sale = ShipmentRead(
        id: 10,
        code: 'XS-10',
        customerId: 1,
        customer: '甲',
        clerkId: 3,
        orderCode: '',
        warehouseName: '默认仓',
        quantity: 2,
        postedAt: '2026-12-13T04:00:00Z',
        isDirect: true,
        lines: [
          ShipmentLineRead.fromJson({...source, 'returnable': 2}),
        ],
      );
      final written = <Map<String, dynamic>>[];
      final api = ErpApi(
        client: MockClient((request) async {
          if (request.method == 'GET') {
            expect(request.url.path, ApiPath.ordersCopyTemplateRetrieve(9));
            return http.Response(
              '{"revision":2,"customer_id":1,"clerk_id":3}',
              200,
            );
          }
          expect(
            request.url.path,
            order ? ApiPath.ordersUpdate(9) : ApiPath.shipmentsReviseCreate(10),
          );
          final payload = jsonDecode(request.body) as Map<String, dynamic>;
          written.add(
            (payload['lines'] as List).single as Map<String, dynamic>,
          );
          return http.Response.bytes(
            utf8.encode(jsonEncode(order ? booking.toJson() : sale.toJson())),
            200,
          );
        }),
      );
      addTearDown(api.close);
      for (final clear in [false, true]) {
        final edit = order
            ? SalesDocumentEdit.order(booking)
            : SalesDocumentEdit.sale(sale);
        final draft = await edit.load(api, 'test');
        draft.customer = _buyer;
        draft.styles[0] = _style;
        expect(draft.customerUnitPrice(_style, _sku), '82.00');
        expect(
          draft.customerUnitPrice(_style, _sku, promotion: false),
          '78.00',
        );
        expect(draft.netUnitPrice(_style, _sku), '101.00');
        expect(draft.orderLineTerms[4]!.independentPackaging, isTrue);
        if (clear) {
          draft.orderLineTerms[4] = draft.orderLineTerms[4]!.withStyleOptions(
            sewWashLabel: null,
            independentPackaging: false,
            dueDate: null,
          );
          draft.setSkuPriceMode(
            4,
            promotion: true,
            enteredPrice: null,
            manual: '0.00',
          );
        }
        await edit.save(api, 'test', draft);
      }
      expect(written.first['entered_unit_price'], '100.00');
      expect(written.first['unit_price_adjustment'], '1.00');
      expect(written.first['expected_unit_price'], '101.00');
      expect(written.first['independent_packaging'], isTrue);
      expect(written.last['independent_packaging'], isFalse);
      expect(written.last, contains('entered_unit_price'));
      expect(written.last['entered_unit_price'], isNull);
      expect(written.last['unit_price_adjustment'], '0.00');
      expect(written.last['expected_unit_price'], '82.00');
      expect(written.last.containsKey('sale_price'), isFalse);
    });
  }

  test('单据价格说明区分原客户价、手输单价和调价', () {
    expect(
      pricingSnapshotLabel(
        base: '80.00',
        agreedPrice: '78.00',
        tagName: '品牌',
        customerAdjustment: '-3.00',
        manualAdjustment: '1.00',
      ),
      '标价 ¥80.00 · 客户约定价 ¥78.00 · 调价 +1.00',
    );
    expect(
      pricingSnapshotLabel(
        base: '76.00',
        tagName: '品牌',
        customerAdjustment: '6.00',
        promotion: true,
        enteredPrice: '100.00',
        manualAdjustment: '1.00',
      ),
      '特价 ¥76.00 · 原客户价 ¥82.00 · 手输单价 ¥100.00 · 调价 +1.00',
    );
  });
}
