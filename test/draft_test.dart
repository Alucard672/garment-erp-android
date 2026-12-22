import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/sale_revision.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/draft.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_line_terms.dart';

void main() {
  test('销售草稿保留客户与价格规则，跳过档案联系人和微信号', () {
    final draft = OrderDraft(
      customer: const Customer(
        id: 2,
        code: 'C02',
        name: '客户示例',
        contact: '顾店长',
        wechat: 'wx_demo',
        pricingTagId: 7,
        pricingAdjustment: '-2.50',
      ),
    );
    final encoded = draft.encode();
    expect(encoded, isNot(contains('顾店长')));
    expect(encoded, isNot(contains('wx_demo')));
    final customer = OrderDraft.decode(encoded).customer!;
    expect(customer.id, 2);
    expect(customer.pricingAdjustment, '-2.50');
  });

  test('订货类型跨草稿恢复按款式保留', () {
    final draft = OrderDraft(
      styles: const [
        StyleDetail(
          id: 1,
          code: 'S1',
          name: '一款',
          skus: [
            Sku(id: 4, color: '蓝', size: 'M'),
            Sku(id: 3, color: '蓝', size: 'L'),
          ],
        ),
        StyleDetail(
          id: 2,
          code: 'S2',
          name: '二款',
          skus: [Sku(id: 6, color: '灰', size: 'M')],
        ),
      ],
      quantities: {3: 1, 4: 2, 6: 1},
    );
    final json = jsonDecode(draft.encode()) as Map<String, dynamic>;
    final restored = OrderDraft.decode(
      jsonEncode({
        ...json,
        'style_order_types': {'1': 'replenishment', '2': 'photo_sample'},
      }),
    ).copyForNewOrder();
    expect(restored.orderItems.map((item) => item.toJson()['order_type']), [
      'replenishment',
      'replenishment',
      'photo_sample',
    ]);
    expect(restored.dueDate, isNull);

    final replenishment = OrderDraft.decode(
      jsonEncode({
        ...json,
        'style_order_types': {'1': 'replenishment', '2': 'replenishment'},
      }),
    );
    expect(replenishment.dueDate, isNull);
  });

  test('数量错误对应平板录入行，跳过空行和未提交的数量', () {
    final draft = OrderDraft(
      saleRows: [
        (lineKey: 4, specialIndex: null),
        null,
        (lineKey: 9, specialIndex: null),
        (lineKey: 6, specialIndex: null),
      ],
      quantities: {4: 1, 6: 3},
    );
    const failure = ApiFailure(
      400,
      '请检查输入内容。',
      requestId: 'trace',
      fieldErrors: [
        FieldError(path: 'lines[1].quantity', label: '数量', message: '请核对数量。'),
      ],
    );
    expect(draft.submittedLinePositions, [0, 3]);
    expect(
      requestFailure(failure, '', linePositions: draft.submittedLinePositions),
      '第 4 行 · 数量 · 请核对数量。（请求 ID trace）',
    );
  });

  test('编辑销售单追加另一款，保留旧价、实收及已核销金额', () async {
    const sale = ShipmentRead(
      id: 8,
      code: 'XS-08',
      orderCode: 'DH-08',
      customerId: 2,
      customer: '客户',
      clerkId: 3,
      warehouseName: '仓',
      quantity: 2,
      postedAt: '2026-11-24T08:00:00Z',
      paymentBreakdown: PaymentBreakdown(cash: '10.00'),
      grossAmount: '39.80',
      settledAmount: '20.00',
      lines: [
        ShipmentLineRead(
          id: 1,
          skuId: 4,
          styleId: 1,
          styleCode: 'A',
          styleName: '旧款',
          color: '红',
          size: 'L',
          unitPrice: '19.90',
          quantity: 2,
          returnable: 2,
        ),
      ],
    );
    final api = ErpApi(
      client: MockClient((request) async {
        expect(request.url.path, ApiPath.shipmentsReviseCreate(8));
        final data = jsonDecode(request.body) as Map<String, dynamic>;
        expect(data['clerk_id'], 3);
        expect(data['payment_breakdown']['cash'], '10.00');
        expect(data['lines'], [
          {'sku_id': 4, 'quantity': 2, 'notes': null, 'sale_price': '19.90'},
          {
            'sku_id': 6,
            'quantity': 1,
            'notes': null,
            'sale_price': '25.00',
            'order_line_id': null,
          },
        ]);
        return http.Response.bytes(utf8.encode(jsonEncode(sale.toJson())), 200);
      }),
    );
    addTearDown(api.close);
    final edit = SalesDocumentEdit.sale(sale);
    final draft = await edit.load(api, 'token');
    expect(draft.saleOutstanding, BigInt.from(980));
    draft.styles.add(
      const StyleDetail(
        id: 2,
        code: 'B',
        name: '新款',
        salePrice: '25.00',
        skus: [Sku(id: 6, color: '白', size: 'M')],
      ),
    );
    draft.insertSaleSkus(1, {6: 1});
    expect(draft.saleOutstanding, BigInt.from(3480));
    expect(draft.salePaymentError, isNull);
    await edit.save(api, 'token', draft);
    draft.salePayments[PaymentMethod.cash] = '55.00';
    expect(draft.salePaymentError, contains('20.00'));
  });

  test('restores a legacy style and preserves the pending order price', () {
    final draft = OrderDraft.decode('''{
      "style": {"id": 2, "code": "S02", "name": "款式", "skus": []},
      "unit_price": "45.50",
      "due_date": "2026-12-01",
      "quantities": {"4": 8},
      "line_notes": {"4": "单独装箱"},
      "pending": {
        "customer_id": 1, "due_date": "2026-12-01", "unit_price": "45.50",
        "request_key": "pending", "lines": [{"sku_id": 4, "quantity": 8}]
      }
    }''');

    expect(draft.styles.single.id, 2);
    expect(draft.quantities, {4: 8});
    expect(draft.lineNotes, {4: '单独装箱'});
    final pending = OrderDraft.decode(draft.encode()).pending!;
    expect(draft.dueDate, isNull);
    expect(draft.orderLineTerms[4]?.dueDate, '2026-12-01');
    expect(pending.dueDate, '2026-12-01');
    expect(pending.lines.single.styleDueDate, isNull);
    expect(pending.requestKey, 'pending');
    expect(pending.unitPrice, '45.50');
    expect(pending.lines.single.quantity, 8);
  });

  test('逐规格优惠、定标及约定首付随草稿和订货请求保存', () {
    const style = StyleDetail(
      id: 2,
      code: 'A',
      name: '毛衣',
      salePrice: '125.00',
      skus: [
        Sku(id: 11, color: '红色', size: 'M'),
        Sku(id: 12, color: '白色', size: 'S'),
      ],
    );
    final original = OrderDraft(
      styles: [style],
      quantities: {11: 2, 12: 1},
      depositPercent: '30.00',
      paymentTermDays: 10,
      labelRequirement: '侧缝标',
      lineNotes: {11: '发样'},
      orderLineTerms: {
        11: const OrderLineTerms(
          allowance: '5.00',
          labelOverride: '不踩标',
          sizeRequirements: '加长',
          otherRequirements: '单独装箱',
        ),
      },
    );
    final draft = OrderDraft.decode(original.encode());
    expect(draft.netUnitPrice(style, style.skus.first), '120.00');
    expect(draft.estimatedAmount, '365.00');
    expect(draft.estimatedDeposit, '109.50');
    expect(draft.paymentTermDays, 10);
    expect(draft.labelSelectionValid, isTrue);
    final lines = draft.orderItems.toList();
    expect(lines.first.unitDiscountAmount, '5.00');
    expect(lines.first.labelOverride, '不踩标');
    expect(lines.first.sizeRequirements, '加长');
    expect(lines.first.otherRequirements, '单独装箱');
    expect(lines.first.notes, '发样');
    expect(lines.last.unitDiscountAmount, '0.00');
    expect(lines.last.labelOverride, isNull);
    expect(lines.every((line) => line.discountPercent == null), isTrue);
  });

  test('restores independent quantities and selected customer and SKU', () {
    final draft = OrderDraft(
      customer: const Customer(id: 1, code: 'C01', name: '本地测试客户'),
      paymentMethod: PaymentMethod.card,
      clerk: const StaffRead(id: 3, username: 'staff', name: '经手人'),
      styles: const [
        StyleDetail(
          id: 2,
          code: 'S02',
          name: '本地测试款',
          skus: [
            Sku(id: 4, color: '雾松绿', size: 'M'),
            Sku(id: 8, color: '米白', size: 'M'),
          ],
        ),
        StyleDetail(
          id: 3,
          code: 'S03',
          name: '本地第二款',
          skus: [Sku(id: 9, color: '米白', size: 'M')],
        ),
      ],
      quantities: {4: 8, 8: 2, 9: 6},
      notes: '分批发货',
      lineNotes: {8: '单独装箱'},
    );

    final restored = OrderDraft.decode(draft.encode());
    expect(restored.customer?.code, 'C01');
    expect(restored.paymentMethod, PaymentMethod.card);
    expect(restored.clerk?.username, 'staff');
    expect(restored.styles.map((style) => style.id), [2, 3]);
    expect(restored.styles.first.skus.length, 2);
    expect(restored.quantities, {4: 8, 8: 2, 9: 6});
    expect(restored.notes, '分批发货');
    expect(restored.lineNotes, {8: '单独装箱'});
    expect(restored.total, 16);
    expect(OrderDraft.decode('{"quantities":{}}').paymentMethod, isNull);
  });
}
