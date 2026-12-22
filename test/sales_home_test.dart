import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/dispatch_basket.dart';
import 'package:garment_erp_android/draft.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/goods_catalog.dart';
import 'package:garment_erp_android/main.dart';
import 'package:garment_erp_android/sales_home.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/tablet_access.dart';
import 'package:garment_erp_android/stock_list.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

DraftStorage storage({bool direct = false, int employee = 1}) =>
    DraftStorage(employee, serverUrl: 'http://10.0.2.2:8001', direct: direct);

const customer = Customer(
  id: 1,
  code: 'C1',
  name: '梧桐衣舍',
  pricingAdjustment: '0.00',
);
OrderDraft order({bool pending = false}) => OrderDraft(
  customer: customer,
  styles: const [
    StyleDetail(
      id: 1,
      code: 'JS-1802',
      name: '棉麻衬衫',
      salePrice: '68.00',
      skus: [Sku(id: 2, color: '雾蓝', size: 'M')],
    ),
  ],
  quantities: {2: 22},
  pending: pending
      ? const OrderWrite(
          customerId: 1,
          requestKey: 'keep-this-key',
          lines: [OrderItemWrite(skuId: 2, quantity: 22)],
        )
      : null,
);

Future<void> workspace(
  WidgetTester tester,
  Future<void> Function() verify,
) async {
  await tester.binding.setSurfaceSize(const Size(960, 640));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final mutations = <String>[];
  final client = MockClient((request) async {
    http.Response data(Object value) =>
        http.Response.bytes(utf8.encode(jsonEncode(value)), 200);
    if (request.url.path == ApiPath.authLoginCreate) {
      return data({
        'token': 'test',
        'employee_id': 1,
        'username': '示例店员',
        'expires_at': '2099-01-01T00:00:00Z',
        'default_warehouse': {'id': 1, 'code': 'CK01', 'name': '成衣仓'},
      });
    }
    if (request.method != 'GET') mutations.add(request.url.path);
    if (request.url.path == ApiPath.authCapabilitiesRetrieve) {
      return http.Response(
        '{"permissions":["sales.view_order","fulfillment.view_shipment"]}',
        200,
      );
    }
    if (request.url.path == ApiPath.salesSummaryRetrieve) {
      return data({
        'order_count': 36,
        'shipment_count': 18,
        'ordered': 862,
        'sent': 395,
      });
    }
    return data({'count': 0, 'results': []});
  });
  await http.runWithClient(() async {
    await tester.pumpWidget(const ErpApp());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), 'test');
    await tester.enterText(find.byType(TextField).at(1), 'test-password');
    await tester.tap(find.text('登录'));
    await tester.pumpAndSettle();
    expect(find.text('继续办理'), findsOneWidget);
    expect(find.text('累计 · 不含停用单据'), findsOneWidget);
    expect(find.textContaining('读取于'), findsOneWidget);
    await verify();
    expect(mutations, isEmpty, reason: '打开入口不提交业务单据');
  }, () => client);
}

void main() {
  testWidgets('生产岗和缺少销售单权限的岗位不请求经营情况', (tester) async {
    var calls = 0;
    for (final perms in <Set<String>>[
      {},
      {'production.view_followuptask'},
      {'sales.view_order'},
      {'sales.view_order', 'fulfillment.view_shipment'},
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TabletAccess(
              permissions: perms,
              child: SalesHome(
                loadSummary: () async {
                  calls++;
                  return const SalesSummary(
                    orderCount: 0,
                    ordered: 0,
                    shipmentCount: 0,
                    sent: 0,
                  );
                },
                onOrder: () {},
                onDispatch: () {},
                onSale: null,
                onStock: null,
                tasks: const [],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(calls, perms.length == 2 ? 1 : 0);
    }
  });
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
  });
  testWidgets('新增订货顶栏直接复制，更多只保留复制明细', (tester) async {
    await workspace(tester, () async {
      await tester.tap(find.text('新增客户订货'));
      await tester.pumpAndSettle();
      final copy = find.widgetWithText(TextButton, '复制');
      expect(copy.hitTestable(), findsOneWidget);
      final paste = tester.getCenter(find.text('粘贴'));
      expect(tester.getCenter(copy).dx, lessThan(paste.dx));
      expect(tester.getCenter(copy).dy, paste.dy);
      expect(find.text('取未保存'), findsNothing);
      await tester.tap(copy);
      await tester.pumpAndSettle();
      expect(find.text('选择要复制的订货单'), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('更多'));
      await tester.pumpAndSettle();
      expect(find.text('复制'), findsOneWidget);
      expect(find.text('复制明细'), findsOneWidget);
      expect(find.text('取未保存'), findsNothing);
    });
  });
  testWidgets('只显示当前员工的单据，结果未知时进入原单核对，保持请求键', (tester) async {
    await storage().write(order(pending: true));
    await storage(employee: 2, direct: true).parkSale(order());
    await workspace(tester, () async {
      expect(find.text('选择挂单'), findsNothing);
      expect(find.text('结果待确认'), findsOneWidget);
      expect(find.text('22 件'), findsOneWidget);
      await tester.tap(find.text('核对结果'));
      await tester.pumpAndSettle();
      expect(find.text('上次保存结果待确认'), findsOneWidget);
      expect((await storage().read()).pending?.requestKey, 'keep-this-key');
    });
  });
  testWidgets('首页挂单入口先选单，不会直接覆盖现货草稿', (tester) async {
    await storage().write(order());
    final sales = storage(direct: true);
    await sales.parkSale(
      OrderDraft(
        customer: const Customer(
          id: 2,
          code: 'C2',
          name: '南街服饰',
          pricingAdjustment: '0.00',
        ),
      ),
    );
    await sales.write(
      OrderDraft(
        customer: const Customer(
          id: 3,
          code: 'C3',
          name: '青禾商行',
          pricingAdjustment: '0.00',
        ),
      ),
    );
    await workspace(tester, () async {
      expect(find.text('本机草稿'), findsNWidgets(2));
      await tester.tap(find.text('选择挂单'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('南街服饰'));
      await tester.pumpAndSettle();
      expect(find.text('确认取回'), findsOneWidget);
      expect((await sales.read()).customer?.id, 3);
      await tester.tap(find.text('确认取回'));
      await tester.pumpAndSettle();
      expect((await sales.read()).customer?.id, 2);
      expect((await sales.parkedSales()), isEmpty);
      expect((await storage().read()).total, 22);
    });
  });
  testWidgets('本机配货显示已入列的行数与件数，直接进入列表核对', (tester) async {
    final basket = DispatchBasket.forEmployee(
      ErpApi(),
      const LoginResult(
        token: 'test',
        employeeId: 1,
        username: '示例店员',
        expiresAt: '2027-01-01',
      ),
    );
    await basket.update((items) {
      items[8] = (
        line: const DispatchLine(
          orderLineId: 8,
          orderId: 1,
          orderCode: 'DH-000001',
          customerId: 1,
          customerName: '梧桐衣舍',
          orderDate: '2026-12-12',
          styleCode: 'JS-1802',
          styleName: '棉麻衬衫',
          color: '雾蓝',
          size: 'M',
          quantity: 22,
          sent: 1,
          pending: 21,
          unitPrice: '68.00',
          notes: '',
        ),
        quantity: 9,
      );
    });
    await workspace(tester, () async {
      expect(find.text('1 行 · 9 件'), findsOneWidget);
      await tester.tap(find.text('继续配货'));
      await tester.pumpAndSettle();
      expect(find.text('继续选货'), findsOneWidget);
    });
  });
  testWidgets('首页打开订货发货后可点侧栏首页退出工作区', (tester) async {
    await workspace(tester, () async {
      await tester.tap(find.text('订货发货'));
      await tester.pumpAndSettle();
      expect(find.text('选订货单'), findsOneWidget);
      await tester.tap(find.text('首页'));
      await tester.pumpAndSettle();
      expect(find.text('选订货单'), findsNothing);
      expect(find.text('继续办理').hitTestable(), findsOneWidget);
    });
  });
  testWidgets('查库存直达库存页，未打开商品目录', (tester) async {
    await workspace(tester, () async {
      expect(find.text('暂无待继续的草稿、挂单或配货'), findsOneWidget);
      await tester.tap(find.text('查库存'));
      await tester.pumpAndSettle();
      expect(find.byType(StockList), findsOneWidget);
      expect(find.byType(GoodsCatalog, skipOffstage: false), findsNothing);
    });
  });
  testWidgets('统计失败可重试，放大字体时保留入口和待办', (tester) async {
    var tries = 0;
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
            child: SalesHome(
              loadSummary: () async {
                if (++tries == 1) throw Exception('offline');
                return const SalesSummary(
                  orderCount: 2,
                  ordered: 24,
                  shipmentCount: 1,
                  sent: 5,
                );
              },
              tasks: [
                ResumeTask(
                  name: '示例客户很长的名称需要自动缩略',
                  kind: '现货销售',
                  state: '结果待确认',
                  quantity: '2345 件',
                  action: '核对结果',
                  onOpen: () {},
                  icon: Icons.assignment_outlined,
                ),
              ],
              onOrder: () {},
              onSale: () => taps++,
              onStock: () {},
              onDispatch: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('现货开单'));
    expect(taps, 1);
    await tester.ensureVisible(find.text('重试'));
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text('24 件'), findsOneWidget);
    expect(tries, 2);
    expect(tester.takeException(), isNull);
  });
}
