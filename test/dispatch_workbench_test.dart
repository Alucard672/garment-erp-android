import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/dispatch_basket.dart';
import 'package:garment_erp_android/dispatch_workbench.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/record_pages.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:garment_erp_android/tablet_filter_panel.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart' as td;

void main() {
  test('重启后重复确认同一部分发货请求不重复扣减配货数，并隔离员工', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    final first = ErpApi(), second = ErpApi();
    addTearDown(first.close);
    addTearDown(second.close);
    const employee = LoginResult(
      token: 'a',
      employeeId: 1,
      username: 'A',
      expiresAt: '',
    );
    const other = LoginResult(
      token: 'b',
      employeeId: 2,
      username: 'B',
      expiresAt: '',
    );
    const line = DispatchLine(
      orderLineId: 4,
      orderId: 1,
      orderCode: 'DH-1',
      customerId: 1,
      customerName: 'A',
      orderDate: '2026-11-24',
      dueDate: '2026-11-29',
      styleCode: 'C01',
      styleName: '针织衫',
      color: '米白',
      size: 'L',
      quantity: 6,
      sent: 0,
      pending: 6,
      unitPrice: '10',
      notes: '',
    );
    final basket = DispatchBasket.forEmployee(first, employee);
    await basket.update((items) => items[4] = (line: line, quantity: 6));
    const request = ShipmentWrite(
      warehouseId: 2,
      requestKey: 'key',
      lines: [ShipmentItemWrite(orderLineId: 4, quantity: 2)],
    );
    await basket.shipped(1, request);
    final restored = DispatchBasket.forEmployee(second, employee);
    await restored.shipped(1, request);
    expect(restored.items[4]?.quantity, 4);
    final isolated = DispatchBasket.forEmployee(second, other);
    await isolated.load();
    expect(isolated.items, isEmpty);
  });

  testWidgets('小横屏按客户分页汇总，网络失败可重试，跨页勾选后共同加入本机配货列表', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    await tester.binding.setSurfaceSize(const Size(550, 420));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const employee = LoginResult(
      token: 't',
      employeeId: 3,
      username: 'clerk',
      expiresAt: '',
    );
    var fail = true;
    final requests = <Uri>[];
    final combined = <Map<int, Map<int, int>>>[];
    final api = ErpApi(
      client: MockClient((request) async {
        if (request.url.path == ApiPath.dispatchPicksList) {
          return http.Response('', 404);
        }
        requests.add(request.url);
        final query = request.url.queryParameters;
        final page = int.parse(query['page']!);
        final json = request.url.path == ApiPath.dispatchGroupsList
            ? {
                'count': 1,
                'results': [
                  const DispatchGroup(
                    key: '7',
                    title: '佳佳服饰',
                    subtitle: 'A7',
                    ordered: 5,
                    sent: 0,
                    pending: 5,
                    lineCount: 2,
                    nearestDueDate: '2026-11-29',
                  ).toJson(),
                ],
              }
            : {
                'count': 2,
                'next': page == 1 ? '/page-2' : null,
                'colors': ['米白', '天青', '姜黄', '玫红', '藏青', '墨绿', '驼色', '黑'],
                'results': [
                  DispatchLine(
                    orderLineId: page,
                    orderId: page,
                    orderCode: 'DH-$page',
                    customerId: 7,
                    customerName: '佳佳服饰',
                    orderDate: '2026-11-20',
                    dueDate: '2026-11-29',
                    styleCode: 'C1',
                    styleName: '针织衫',
                    color: '米白',
                    size: 'L',
                    quantity: page + 1,
                    sent: 0,
                    pending: page + 1,
                    unitPrice: '10',
                    notes: '',
                  ).toJson(),
                ],
              };
        if (request.url.path == ApiPath.dispatchLinesList &&
            page == 2 &&
            fail) {
          fail = false;
          return http.Response('{"detail":"offline"}', 503);
        }
        return http.Response.bytes(utf8.encode(jsonEncode(json)), 200);
      }),
    );
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: DispatchWorkbench(
            api: api,
            employee: employee,
            checkout: (_, _, _) => throw StateError('同客多单不得拆开发货'),
            customerCheckout: (_, customerId, quantities) async {
              expect(customerId, 7);
              combined.add(quantities);
              return null;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final dates = find.ancestor(
      of: find.text('日期从'),
      matching: find.byType(CompactFilterBox),
    );
    expect(tester.getSize(dates).height, lessThanOrEqualTo(38));
    await tester.tap(find.text('日期从'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('今天'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('清空日期从'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('dispatch-customer')));
    await tester.pumpAndSettle();
    final keyword = find.byKey(const ValueKey('dispatch-keyword'));
    await tester.enterText(keyword, '佳佳');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(
      requests
          .where((u) => u.path == ApiPath.dispatchGroupsList)
          .last
          .queryParameters['search'],
      '佳佳',
    );
    expect(requests.last.queryParameters['dimension'], 'customer');
    await tester.tap(find.text('佳佳服饰'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('筛选颜色'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckedPopupMenuItem<String>, '米白'));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters['color'], '米白');
    await tester.tap(find.byKey(const ValueKey('pick-1')));
    await tester.pump();
    await tester.tap(find.byTooltip('下一页'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pick-2')));
    await tester.pump();
    expect(find.text('本次勾选  2 行 · 5 件'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    await tester.tap(find.text('分享欠单'));
    await tester.pumpAndSettle();
    expect(find.text('佳佳服饰｜欠单明细'), findsOneWidget);
    expect(find.textContaining('本页已选 1 行'), findsOneWidget);
    expect(find.textContaining('未发 3 件'), findsOneWidget);
    expect(find.text('分享 Excel'), findsOneWidget);
    expect(find.text('分享图片'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(find.text('本次勾选  2 行 · 5 件'), findsOneWidget);
    await tester.tap(find.text('加入配货列表'));
    await tester.pumpAndSettle();
    expect(find.text('加入配货列表'), findsOneWidget);
    // 勾选尚未加入的修改，再打开列表核对已保存的数量。
    final second = find.byKey(const ValueKey('pick-2'));
    await tester.tap(second);
    await tester.pump();
    final requestCount = requests.length;
    await tester.tap(find.byKey(const ValueKey('dispatch-open-basket')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, '配货列表'), findsOneWidget);
    expect(find.text('加入配货列表'), findsNothing);
    expect(find.text('2 张订货单 · 2 行 · 5 件'), findsOneWidget);
    expect(find.text('去发货'), findsOneWidget);
    expect(find.text('5 件'), findsOneWidget);
    expect(find.text('DH-1'), findsNothing);
    expect(find.text('DH-2'), findsNothing);
    await tester.tap(find.text('去发货'));
    await tester.pumpAndSettle();
    expect(combined, [
      {
        1: {1: 2},
        2: {2: 3},
      },
    ]);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(second).value, isTrue);
    expect(find.text('本次勾选  1 行 · 3 件'), findsOneWidget);
    expect(find.byKey(const ValueKey('pick-1')), findsNothing);
    expect(requests.length, requestCount);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(keyword).controller!.text, '佳佳');
    expect(requests.length, requestCount);
    await tester.tap(find.text('清除'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(keyword).controller!.text, isEmpty);
    final groupsRequest = requests.lastWhere(
      (uri) => uri.path == ApiPath.dispatchGroupsList,
    );
    expect(groupsRequest.queryParameters, {
      'dimension': 'customer',
      'page': '1',
    });
    expect(tester.takeException(), isNull);
  });

  testWidgets('同款跨原单部分配货，跨维度重复选择替换数量，按原单确认后仅清除已发数量', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    await tester.binding.setSurfaceSize(const Size(1440, 820));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const employee = LoginResult(
      token: 'test',
      employeeId: 1,
      username: 'staff',
      expiresAt: '2026-12-01',
      defaultWarehouse: WarehouseRead(id: 4, code: 'A', name: '成衣仓'),
    );
    final queries = <Uri>[];
    final posted = <Map<String, dynamic>>[];
    final remaining = {10: 6, 20: 4};
    Map<String, dynamic> line(int id) => DispatchLine(
      orderLineId: id,
      orderId: id ~/ 10,
      orderCode: 'DH-$id',
      customerId: id,
      customerName: '门店$id',
      orderDate: '2026-11-24',
      dueDate: '2026-12-03',
      styleCode: 'C101',
      styleName: '针织衫',
      color: id == 10 ? '红' : '蓝',
      size: 'M',
      quantity: 6,
      sent: 6 - remaining[id]!,
      pending: remaining[id]!,
      available: -1,
      unitPrice: '12.50',
      notes: '',
    ).toJson();
    http.Response json(Object data) =>
        http.Response.bytes(utf8.encode(jsonEncode(data)), 200);
    final api = ErpApi(
      client: MockClient((request) async {
        if (request.url.path == ApiPath.dispatchPicksList) {
          return http.Response('', 404);
        }
        final url = request.url, q = url.queryParameters;
        queries.add(url);
        switch (url.path) {
          case ApiPath.ordersSummariesList:
          case ApiPath.ordersList:
            return json({'count': 0, 'results': []});
          case ApiPath.dispatchGroupsList:
            final grouped = q['dimension'] == 'batch' ? [10, 20] : [10];
            return json({
              'count': grouped.length,
              'results': [
                for (final id in grouped)
                  DispatchGroup(
                    key: '$id',
                    title: q['dimension'] == 'batch' ? 'DH-$id' : 'C101',
                    subtitle: '',
                    ordered: 6,
                    sent: 0,
                    pending: remaining[id]!,
                    lineCount: 1,
                    nearestDueDate: '2026-12-03',
                  ).toJson(),
              ],
            });
          case ApiPath.dispatchLinesList:
            expect(q['warehouse_id'], '4');
            final ids = q['dimension'] == 'batch'
                ? [int.parse(q['key']!)]
                : [10, 20];
            final filtered = ids.where(
              (i) =>
                  remaining[i]! > 0 &&
                  (q['color'] == null || q['color'] == line(i)['color']),
            );
            return json({
              'count': filtered.length,
              'colors': ['红', '蓝'],
              'results': filtered.map(line).toList(),
            });
          case '/api/v1/orders/1/':
            return json(
              OrderRead(
                id: 1,
                code: 'DH-10',
                customerName: '门店10',
                dueDate: '2026-12-03',
                confirmedAt: '2026-11-24T00:00:00Z',
                paymentMethod: PaymentMethod.unpaid,
                lines: [
                  OrderLineRead(
                    id: 10,
                    skuId: 1,
                    styleCode: 'C101',
                    styleName: '针织衫',
                    color: '红',
                    size: 'M',
                    quantity: 6,
                    sent: 6 - remaining[10]!,
                    unitPrice: '12.50',
                  ),
                ],
              ).toJson(),
            );
          case '/api/v1/orders/1/availability/':
            return json({
              'lines': [
                {'order_line_id': 10, 'available': -1},
              ],
            });
          case '/api/v1/orders/1/ship/':
            final payload = jsonDecode(request.body) as Map<String, dynamic>;
            posted.add(payload);
            final qty = payload['lines'].single['quantity'] as int;
            remaining[10] = remaining[10]! - qty;
            return json({'id': 3, 'code': 'XS-3'});
          default:
            throw StateError('unexpected $url');
        }
      }),
    );
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: SalesShell(
          section: SalesSection.orders,
          onNavigate: (_) {},
          onScan: null,
          onLogout: null,
          child: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => WorkspacePages(
                api: api,
                employee: employee,
                section: SalesSection.orders,
                onNewOrder: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('订货发货'));
    await tester.pumpAndSettle();
    // Same landscape window as the OPPO tablet with the real workspace rail.
    await tester.binding.setSurfaceSize(const Size(960, 640));
    await tester.pumpAndSettle();
    final grid = find.byType(SalesGrid);
    void expectFitted() {
      final horizontal = find.descendant(
        of: grid,
        matching: find.byWidgetPredicate(
          (w) =>
              w is Scrollable &&
              axisDirectionToAxis(w.axisDirection) == Axis.horizontal,
        ),
      );
      for (final viewport in horizontal.evaluate()) {
        expect((viewport as StatefulElement).state, isA<ScrollableState>());
        expect(
          (viewport.state as ScrollableState).position.maxScrollExtent,
          closeTo(0, .01),
        );
      }
    }

    expectFitted();
    expect(find.text('客户 / 批次'), findsOneWidget);
    expect(find.text('款号 / 色码'), findsOneWidget);
    expect(find.text('红 / M'), findsOneWidget);
    expect(find.text('本次配货').hitTestable(), findsOneWidget);
    expect(find.text('已发').hitTestable(), findsOneWidget);
    expect(find.text('-1').hitTestable(), findsOneWidget);
    expect(find.text('列表已有  0 行 · 0 件'), findsOneWidget);
    expect(find.text('本次勾选  0 行 · 0 件'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('pick-10')));
    await tester.pump();
    await tester.tap(find.text('加入配货列表'));
    await tester.pumpAndSettle();
    expect(find.text('加入配货列表'), findsOneWidget);
    expect(find.text('货品管理').hitTestable(), findsOneWidget);
    final screen = tester.getRect(find.byType(Scaffold).first);
    final requestCount = queries.length;
    await tester.tap(find.byKey(const ValueKey('dispatch-open-basket')));
    await tester.pumpAndSettle();
    final titleBar = find.widgetWithText(AppBar, '配货列表');
    expect(titleBar, findsOneWidget);
    expectFitted();
    expect(find.byTooltip('移出配货').hitTestable(), findsOneWidget);
    expect(tester.getRect(titleBar).left, greaterThan(screen.left));
    expect(tester.getRect(titleBar).right, screen.right);
    expect(find.byType(SalesShell), findsOneWidget);
    expect(find.byKey(const ValueKey('dispatch-keyword')), findsNothing);
    expect(find.text('加入配货列表'), findsNothing);
    expect(posted, isEmpty);
    await tester.tap(find.text('继续选货'));
    await tester.pumpAndSettle();
    expect(find.text('订货发货'), findsOneWidget);
    expect(find.text('列表已有  1 行 · 6 件'), findsOneWidget);
    expect(find.text('已入列 6'), findsOneWidget);
    expect(find.text('本次勾选  0 行 · 0 件'), findsOneWidget);
    expect(queries.length, requestCount);
    final basketButton = tester.getRect(
      find.byKey(const ValueKey('dispatch-open-basket')),
    );
    final addButton = tester.getRect(find.text('加入配货列表'));
    final groups = tester.getRect(find.byType(SalesPanel).first);
    expect(basketButton.right, closeTo(groups.right, 7));
    expect(basketButton.bottom, closeTo(groups.bottom, 6));
    expect(basketButton.bottom, greaterThan(addButton.top));
    await tester.tap(find.byKey(const ValueKey('dispatch-style')));
    await tester.pumpAndSettle();
    expect(queries.last.queryParameters['dimension'], 'style');
    await tester.tap(find.widgetWithText(ChoiceChip, '红'));
    await tester.pumpAndSettle();
    expect(queries.last.queryParameters['color'], '红');
    expect(find.byKey(const ValueKey('pick-20')), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceChip, '全部颜色'));
    await tester.pumpAndSettle();
    final quantities = find.byWidgetPredicate(
      (w) => w is TextFormField && w.key.toString().contains('qty-'),
    );
    final increase = find.byKey(const ValueKey('dispatch-qty-plus-10'));
    final decrease = find.byKey(const ValueKey('dispatch-qty-minus-10'));
    for (final target in [
      increase,
      decrease,
      find.byKey(const ValueKey('pick-10')),
    ]) {
      expect(tester.getSize(target).width, greaterThanOrEqualTo(48));
      expect(tester.getSize(target).height, greaterThanOrEqualTo(48));
    }
    await tester.tap(increase);
    await tester.pump();
    expect(find.widgetWithText(TextFormField, '1'), findsOneWidget);
    expect(
      tester.widget<Checkbox>(find.byKey(const ValueKey('pick-10'))).value,
      isTrue,
    );
    await tester.tap(decrease);
    await tester.pump();
    expect(
      tester.widget<Checkbox>(find.byKey(const ValueKey('pick-10'))).value,
      isFalse,
    );
    await tester.enterText(quantities.first, '7');
    await tester.pump();
    expect(find.text('最多 6 件'), findsOneWidget);
    expect(
      tester
          .widget<TabletAction>(find.widgetWithText(TabletAction, '更新配货列表'))
          .onPressed,
      isNull,
    );
    expect(find.text('已入列 6'), findsOneWidget);
    await tester.enterText(quantities.first, '0');
    await tester.pump();
    expect(find.text('本次勾选  0 行 · 0 件'), findsOneWidget);
    expect(find.text('已入列 6'), findsOneWidget);
    await tester.enterText(quantities.first, '6');
    await tester.pump();
    expect(tester.widget<IconButton>(increase).onPressed, isNull);
    await tester.tap(decrease);
    await tester.pump();
    expect(find.widgetWithText(TextFormField, '5'), findsOneWidget);
    await tester.enterText(quantities.first, '2');
    await tester.tap(find.byKey(const ValueKey('pick-20')));
    await tester.pump();
    expect(find.text('本次勾选  2 行 · 6 件'), findsOneWidget);
    expect(find.text('列表已有  1 行 · 6 件'), findsOneWidget);
    await tester.tap(find.text('更新配货列表'));
    await tester.pumpAndSettle();
    expect(find.text('列表已更新，尚未发货'), findsOneWidget);
    expect(find.text('本次勾选  0 行 · 0 件'), findsOneWidget);
    expect(find.text('列表已有  2 行 · 6 件'), findsOneWidget);
    expect(find.text('已入列 2'), findsOneWidget);
    expect(find.text('已入列 4'), findsOneWidget);
    expect(find.text('已入列 6'), findsNothing);
    expect(find.text('加入配货列表'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('dispatch-open-basket')));
    await tester.pumpAndSettle();
    expect(find.text('2 张订货单 · 2 行 · 6 件'), findsOneWidget);
    expect(titleBar, findsOneWidget);
    expect(find.byKey(const ValueKey('dispatch-style')), findsNothing);
    expect(find.text('按订货发货'), findsNothing);
    expect(posted, isEmpty);
    expect(find.text('2 件'), findsOneWidget);
    expect(find.text('4 件'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ship-1')));
    await tester.pumpAndSettle();
    expect(find.text('本次实发 2 件 · 发后待发 4 件'), findsOneWidget);
    expectFitted();
    expect(tester.getRect(find.text('明细备注')).right, lessThan(screen.right));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('清空并返回'));
    await tester.pumpAndSettle();
    expect(titleBar, findsOneWidget);
    expect(find.text('2 张订货单 · 2 行 · 6 件'), findsOneWidget);
    expect(posted, isEmpty);
    await tester.tap(find.byKey(const ValueKey('ship-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认发货'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(td.TDialog), matching: find.text('确认发货')),
    );
    await tester.pumpAndSettle();
    expect(posted, hasLength(1));
    expect(posted.single['lines'].single['order_line_id'], 10);
    expect(posted.single['lines'].single['quantity'], 2);
    expect(find.text('1 张订货单 · 1 行 · 4 件'), findsOneWidget);
    expect(find.byKey(const ValueKey('ship-1')), findsNothing);
    expect(find.byKey(const ValueKey('ship-2')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
