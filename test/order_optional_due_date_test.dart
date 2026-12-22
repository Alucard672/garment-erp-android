import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/draft.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/main.dart';
import 'package:garment_erp_android/order_line_terms.dart';
import 'package:garment_erp_android/sale_revision.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

http.Response response(Object data, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(data)), status);

void main() {
  for (final legacy in [true, false]) {
    final source = legacy ? '旧草稿整单交期' : '按款交期';
    testWidgets('$source 可在本款要求清除，普通订货和样衣可留空交期', (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
      final storage = DraftStorage(1, serverUrl: 'http://10.0.2.2:8001');
      await storage.write(
        OrderDraft(
          customer: const Customer(id: 1, code: 'C1', name: '示例客户'),
          dueDate: legacy ? '2026-12-01' : null,
          orderLineTerms: {
            if (!legacy) 2: const OrderLineTerms(dueDate: '2026-12-01'),
          },
          styles: const [
            StyleDetail(
              id: 1,
              code: 'S1',
              name: '上衣',
              salePrice: '20.00',
              skus: [Sku(id: 2, color: '蓝', size: 'M')],
            ),
          ],
          quantities: {2: 1},
        ),
      );
      final writes = <Map<String, dynamic>>[];
      final client = MockClient((request) async {
        if (request.url.path == ApiPath.authLoginCreate) {
          return response({
            'token': 'test',
            'employee_id': 1,
            'username': 'tester',
            'expires_at': '2099-01-01T00:00:00Z',
          });
        }
        if (request.url.path == ApiPath.authCapabilitiesRetrieve) {
          return http.Response(
            '{"permissions":["sales.view_order","fulfillment.view_shipment"]}',
            200,
          );
        }
        if (request.url.path == ApiPath.salesSummaryRetrieve) {
          return response({
            'order_count': 0,
            'shipment_count': 0,
            'ordered': 0,
            'sent': 0,
          });
        }
        if (request.method == 'POST' &&
            request.url.path == ApiPath.ordersList) {
          final order = jsonDecode(request.body) as Map<String, dynamic>;
          writes.add(order);
          return response({
            'id': 1,
            'code': 'DH-01',
            'customer_name': '示例客户',
            'order_type': order['order_type'],
            'due_date': order['due_date'],
            'confirmed_at': '2026-11-25T06:00:00Z',
            'lines': [],
          }, 201);
        }
        return response({'count': 0, 'results': []});
      });
      await http.runWithClient(() async {
        await tester.pumpWidget(const ErpApp());
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField).at(0), 'tester');
        await tester.enterText(find.byType(TextField).at(1), 'test-password');
        await tester.tap(find.text('登录'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('新增客户订货'));
        await tester.pumpAndSettle();
        Future<void> selectType(String label) async {
          await tester.tap(find.byTooltip('本款要求'));
          await tester.pumpAndSettle();
          await tester.tap(find.widgetWithText(ChoiceChip, label));
          await tester.tap(find.text('确定'));
          await tester.pumpAndSettle();
        }

        expect(find.text('约定交期'), findsNothing);
        await tester.tap(find.byTooltip('本款要求'));
        await tester.pumpAndSettle();
        expect(find.text('2026-12-01'), findsOneWidget);
        final clear = find.byTooltip('清除交货日期');
        await tester.ensureVisible(clear);
        await tester.tap(clear);
        await tester.pumpAndSettle();
        expect(find.text('2026-12-01'), findsNothing);
        expect(find.text('选填'), findsWidgets);
        await tester.tap(find.text('确定'));
        await tester.pumpAndSettle();
        expect(find.textContaining('交期 12-01'), findsNothing);
        await selectType('样衣');
        expect(find.textContaining('请选择约定交期'), findsNothing);
        await tester.tap(find.text('保存'));
        await tester.pumpAndSettle();
        expect(writes.single['order_type'], 'sample');
        expect(writes.single['lines'].single['order_type'], 'sample');
        expect(writes.single['due_date'], isNull);
        expect(writes.single['lines'].single['style_due_date'], isNull);
        expect(find.text('订单 DH-01 已保存。'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
      }, () => client);
    });
  }

  test('旧草稿按规格继承整单交期，保留本款已有要求和待重试原包', () {
    const request = OrderWrite(
      customerId: 1,
      dueDate: '2026-12-01',
      requestKey: 'ceff5924-9b2e-49d2-9de0-c54ec9a1221d',
      lines: [
        OrderItemWrite(skuId: 2, quantity: 1),
        OrderItemWrite(skuId: 3, quantity: 2),
        OrderItemWrite(skuId: 4, quantity: 3, styleDueDate: '2026-12-03'),
      ],
    );
    final old = OrderDraft(
      dueDate: request.dueDate,
      quantities: {2: 1, 3: 2, 4: 3},
      orderLineTerms: {
        2: const OrderLineTerms(labelOverride: '侧缝标'),
        4: const OrderLineTerms(dueDate: '2026-12-03'),
      },
      pending: request,
    );
    final loaded = OrderDraft.decode(old.encode());
    expect(loaded.dueDate, isNull);
    expect(loaded.orderLineTerms[2]?.dueDate, request.dueDate);
    expect(loaded.orderLineTerms[2]?.labelOverride, '侧缝标');
    expect(loaded.orderLineTerms[3]?.dueDate, request.dueDate);
    expect(loaded.orderLineTerms[4]?.dueDate, '2026-12-03');
    expect(loaded.pending?.toJson(), request.toJson());
    expect(
      OrderDraft.decode(loaded.encode()).pending?.toJson(),
      request.toJson(),
    );
  });

  test('已保存的无交期补单可读取、清空日期编辑和复制；旧草稿仍按普通订货处理', () async {
    final record = OrderRead.fromJson({
      'id': 42,
      'code': 'DH-42',
      'customer_id': 2,
      'customer_name': '客户甲',
      'order_type': 'replenishment',
      'confirmed_at': '2026-11-25',
      'revision': 3,
      'lines': [],
    });
    final writes = <Map<String, dynamic>>[];
    final api = ErpApi(
      client: MockClient((request) async {
        if (request.method == 'PUT') {
          writes.add(jsonDecode(request.body) as Map<String, dynamic>);
          return response(record.toJson());
        }
        return response({'revision': 3, 'customer_id': 2});
      }),
    );
    addTearDown(api.close);
    final edit = SalesDocumentEdit.order(record);
    final draft = await edit.load(api, 'token');
    expect(draft.dueDate, isNull);
    expect(OrderDraft.decode(draft.encode()).dueDate, isNull);
    final copy = draft.copyForNewOrder();
    expect(copy.orderType, OrderType.replenishment);
    expect(copy.dueDate, isNull);
    await edit.save(api, 'token', draft);
    expect(writes.single.containsKey('due_date'), isTrue);
    expect(writes.single['due_date'], isNull);
    expect(writes.single['order_type'], 'replenishment');
    final old = OrderDraft.decode('{"due_date":"2026-12-04","quantities":{}}');
    expect(old.orderType, OrderType.regular);
    final empty = OrderDraft.decode(
      '{"due_date":"","order_type":"replenishment","quantities":{}}',
    );
    expect(empty.dueDate, isNull);
  });
}
