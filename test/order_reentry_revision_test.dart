import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/draft.dart';
import 'package:garment_erp_android/sale_clipboard.dart';
import 'package:garment_erp_android/main.dart';
import 'package:garment_erp_android/sale_revision.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  test('同一色码复制粘贴多行，首次删除后保留其余明细，重选不用旧价', () async {
    const style = StyleDetail(
      id: 8,
      code: 'A05-2096',
      name: '开衫',
      salePrice: '120.00',
      skus: [Sku(id: 4, color: '橙红', size: 'F')],
    );
    final draft = OrderDraft(styles: [style]);
    final first = draft.insertSaleSkus(0, {4: 5})[4]!;
    draft.setSkuPriceMode(
      first,
      promotion: false,
      enteredPrice: '118.00',
      manual: '2.00',
    );
    final api = ErpApi(
      client: MockClient((_) async => throw StateError('unexpected lookup')),
    );
    addTearDown(api.close);
    final parsed = await resolveSaleClipboard(
      api,
      'test',
      draft,
      parseSaleClipboard('A05-2096\t橙红\tF\t2\nA05-2096\t橙红\tF\t1'),
    );
    final keys = [
      for (final row in parsed.rows)
        draft.insertSaleSkus(draft.saleRows.length, {
          row.skuId: row.quantity,
        })[4]!,
    ];
    draft.setSkuPriceMode(keys.first, promotion: false, enteredPrice: '110.00');
    expect(draft.estimatedAmount, '940.00');
    draft.removeSaleSkus({first, keys.last});
    final recovered = OrderDraft.decode(draft.encode());
    final key = recovered.insertSaleSkus(0, {4: 5})[4]!;
    expect(recovered.skuEnteredPrices[key], isNull);
    expect(recovered.skuPriceAdjustments[key], isNull);
    expect(recovered.estimatedAmount, '820.00');
    for (final copy in [
      recovered.copyForNewSale(),
      recovered.copyForNewOrder(),
    ]) {
      expect(copy.orderItems.map((line) => line.skuId), [4, 4]);
      expect(copy.orderItems.map((line) => line.quantity), [5, 2]);
      expect(copy.orderItems.map((line) => line.enteredUnitPrice), [
        null,
        '110.00',
      ]);
      expect(copy.estimatedAmount, '820.00');
    }
  });

  for (final direct in [false, true]) {
    test('${direct ? '直接开单' : '订货'}两行同色码重开后改第二行价格，不影响原行，删首行后仍按原行号提交', () async {
      const sku = {
        'sku_id': 4,
        'style_id': 8,
        'style_code': 'A05-2096',
        'style_name': '开衫',
        'color': '橙红',
        'size': 'F',
        'base_unit_price': '120.00',
        'customer_price_adjustment': '0.00',
      };
      final rows = [
        {
          ...sku,
          'id': 11,
          'quantity': 5,
          'unit_price': '120.00',
          'notes': '首批',
        },
        {
          ...sku,
          'id': 12,
          'quantity': 2,
          'unit_price': '110.00',
          'entered_unit_price': '109.00',
          'unit_price_adjustment': '1.00',
          'notes': '第二批',
        },
      ];
      final sale = ShipmentRead(
        id: 9,
        code: 'XS9',
        customerId: 1,
        customer: '测试',
        clerkId: 3,
        orderCode: '',
        warehouseName: '仓库',
        quantity: 7,
        postedAt: '2026-12-13T04:00:00Z',
        isDirect: true,
        lines: [
          for (final r in rows)
            ShipmentLineRead.fromJson({
              ...r,
              'order_line_id': r['id'],
              'id': (r['id'] as int) + 20,
              'returnable': r['quantity'],
            }),
        ],
      );
      final order = OrderRead(
        id: 9,
        code: 'DH9',
        customerId: 1,
        customerName: '测试',
        clerkId: 3,
        revision: 2,
        confirmedAt: '2026-12-13T04:00:00Z',
        lines: [
          for (final r in rows) OrderLineRead.fromJson({...r, 'sent': 0}),
        ],
      );
      final saved = <List>[];
      final api = ErpApi(
        client: MockClient((request) async {
          if (request.method == 'GET') {
            return http.Response(
              '{"revision":2,"customer_id":1,"clerk_id":3}',
              200,
            );
          }
          saved.add(jsonDecode(request.body)['lines'] as List);
          return http.Response.bytes(
            utf8.encode(jsonEncode(direct ? sale.toJson() : order.toJson())),
            200,
          );
        }),
      );
      addTearDown(api.close);
      final edit = direct
          ? SalesDocumentEdit.sale(sale)
          : SalesDocumentEdit.order(order);
      final draft = await edit.load(api, 'test');
      expect(draft.total, 7);
      expect(draft.estimatedAmount, '820.00');
      expect(draft.styles.single.skus, hasLength(1));
      final keys = draft.saleRows.map((row) => row!.lineKey!).toList();
      expect(draft.lineNotes[keys.first], '首批');
      expect(draft.lineNotes[keys.last], '第二批');
      draft.setSkuPriceMode(
        keys.last,
        promotion: false,
        enteredPrice: '100.00',
        manual: '1.00',
      );
      expect(draft.estimatedAmount, '802.00');
      await edit.save(api, 'test', draft);
      expect(saved.single.map((r) => r['order_line_id']), [11, 12]);
      expect(saved.single.map((r) => r['expected_unit_price']), [
        '120.00',
        '101.00',
      ]);
      final reopened = await edit.load(api, 'test');
      reopened.removeSaleSkus({keys.first});
      await edit.save(api, 'test', reopened);
      expect(saved.last.single['order_line_id'], 12);
      expect(saved.last.single['sku_id'], 4);
      expect(saved.last.single['expected_unit_price'], '110.00');
      expect(saved.last.single['quantity'], 2);
    });
  }

  testWidgets('修改已保存订货，重输 A05-2096 从空白新增同色码，保留两笔成交价', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);

    const order = OrderRead(
      id: 9,
      code: 'DH-000009',
      customerId: 1,
      customerName: '测试客户',
      clerkId: 3,
      revision: 2,
      confirmedAt: '2026-12-13T04:00:00Z',
      lines: [
        OrderLineRead(
          id: 11,
          skuId: 4,
          styleId: 8,
          styleCode: 'A05-2096',
          styleName: '圆领开衫',
          color: '黑色',
          size: 'M',
          orderType: OrderLineType.confirmedOrder,
          quantity: 5,
          sent: 0,
          baseUnitPrice: '115.00',
          customerPriceAdjustment: '5.00',
          unitPrice: '120.00',
          styleDueDate: '2026-12-26',
          labelOverride: '侧缝标',
          sewWashLabel: true,
          independentPackaging: false,
          otherRequirements: '先发样',
          notes: '原备注',
        ),
      ],
    );
    final updates = <Map<String, dynamic>>[];
    http.Response reply(Object value) =>
        http.Response.bytes(utf8.encode(jsonEncode(value)), 200);
    final api = ErpApi(
      client: MockClient((request) async {
        final path = request.url.path;
        if (request.method == 'PUT' && path == ApiPath.ordersUpdate(order.id)) {
          updates.add(jsonDecode(request.body) as Map<String, dynamic>);
          return reply({'revision': 3});
        }
        expect(request.method, 'GET');
        if (path == ApiPath.ordersCopyTemplateRetrieve(order.id)) {
          return reply({'revision': 2, 'customer_id': 1, 'clerk_id': 3});
        }
        // Today's master data differs from the saved order's price snapshot.
        if (path == ApiPath.customersRetrieve(1)) {
          return reply({
            'id': 1,
            'name': '测试客户',
            'code': 'C01',
            'pricing_adjustment': '8.00',
            'style_prices': [
              {'style_id': 8, 'unit_price': '78.00'},
            ],
          });
        }
        const style = {'id': 8, 'code': 'A05-2096', 'name': '圆领开衫'};
        if (path == ApiPath.stylesList) {
          expect(request.url.queryParameters['search'], 'A05-2096');
          return reply({
            'count': 1,
            'results': [style],
          });
        }
        if (path == ApiPath.stylesRetrieve(8)) {
          return reply({
            ...style,
            'sale_price': '150.00',
            'promotion_price': '70.50',
            'skus': [
              {'id': 5, 'color': '白色', 'size': 'L'},
              {'id': 4, 'color': '黑色', 'size': 'M'},
            ],
          });
        }
        throw StateError('Unexpected request ${request.method} ${request.url}');
      }),
    );
    addTearDown(api.close);
    bool? saved;
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: SalesShell(
          section: SalesSection.orders,
          onNavigate: (_) {},
          onScan: null,
          onLogout: null,
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                saved = await openSalesDocumentEdit<bool>(
                  context,
                  api,
                  const LoginResult(
                    token: 'test',
                    employeeId: 1,
                    username: 'tester',
                    expiresAt: '',
                  ),
                  SalesDocumentEdit.order(order),
                );
              },
              child: const Text('修改'),
            ),
          ),
        ),
      ),
    );
    Future<void> tap(Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    await tap(find.text('修改'));
    expect(find.text('120'), findsOneWidget);
    await tap(find.byKey(const ValueKey(('order-style-row', 1))));
    await tester.enterText(find.widgetWithText(TextField, '请输入款号'), 'A05-2096');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.textContaining('已选 5'), findsNothing);
    expect(find.textContaining('追加'), findsNothing);
    expect(find.text('原备注'), findsNothing);
    expect(find.text('先发样'), findsNothing);
    expect(find.text('侧缝标'), findsOneWidget);
    expect(find.text('客户约定价 ¥78'), findsOneWidget);
    expect(find.text('约定价  ¥78'), findsOneWidget);
    expect(find.text('特价  ¥70.5'), findsOneWidget);
    final field = find.descendant(
      of: find.byKey(const ValueKey(4)),
      matching: find.byType(TextFormField),
    );
    expect(tester.widget<TextFormField>(field).controller!.text, isEmpty);
    await tester.enterText(field, '2');
    await tester.pumpAndSettle();
    final other = find.widgetWithText(TextFormField, '其他要求');
    await tester.ensureVisible(other);
    await tester.enterText(other, '复核袖长');
    await tester.enterText(
      find.byKey(const ValueKey('direct-style-notes')),
      '分箱发货',
    );
    await tester.enterText(
      find.byKey(const ValueKey('order-style-unit-price')),
      '110',
    );
    await tester.pumpAndSettle();
    expect(find.text('¥110'), findsOneWidget);
    expect(find.text('¥220.00'), findsOneWidget);
    await tap(find.text('确认本款'));
    expect(updates, isEmpty);
    await tap(find.byTooltip('返回'));
    expect(find.text('120'), findsOneWidget);
    expect(find.text('110'), findsOneWidget);
    expect(find.text('¥820.00'), findsOneWidget);
    await tap(find.text('保存'));
    expect(saved, isTrue);
    final update = updates.single;
    expect(update['revision'], 2);
    expect(update['customer_id'], 1);
    final lines = update['lines'] as List;
    expect(lines, hasLength(2));
    final first = lines.first as Map<String, dynamic>;
    final second = lines.last as Map<String, dynamic>;
    expect(first['sku_id'], 4);
    expect(first['order_line_id'], 11);
    expect(first['quantity'], 5);
    expect(first['expected_unit_price'], '120.00');
    expect(first['notes'], '原备注');
    expect(first['other_requirements'], '先发样');
    expect(second['sku_id'], 4);
    expect(second, containsPair('order_line_id', null));
    expect(second['quantity'], 2);
    expect(second['entered_unit_price'], '110.00');
    expect(second['unit_price_adjustment'] ?? '0.00', '0.00');
    expect(second['expected_unit_price'], '110.00');
    expect(second['notes'], '分箱发货');
    expect(second['other_requirements'], '复核袖长');
    for (final line in lines) {
      expect(line['sew_wash_label'], isTrue);
      expect(line['label_override'], '侧缝标');
      expect(line['order_type'], 'confirmed_order');
      expect(line['style_due_date'], '2026-12-26');
    }
  });
}
