import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/dispatch_basket.dart';
import 'package:garment_erp_android/dispatch_basket_page.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/style_details.dart';
import 'package:garment_erp_android/tablet_filter_panel.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';

final class _Preferences extends InMemorySharedPreferencesAsync {
  _Preferences() : super.empty();
  bool fail = false;

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) async {
    if (fail) throw StateError('write failed');
    return super.setString(key, value, options);
  }
}

const _employee = LoginResult(
  employeeId: 9,
  username: '店员',
  token: 'fixture',
  expiresAt: '',
  defaultWarehouse: WarehouseRead(id: 4, code: 'A', name: '成衣仓'),
);

DispatchLine _line(
  int id, {
  int customerId = 1,
  int pending = 6,
  String? price,
  int? stock,
}) => DispatchLine(
  orderLineId: id,
  orderId: id ~/ 10,
  orderCode: 'DH-${id ~/ 10}',
  customerId: customerId,
  customerName: '青禾衣舍',
  orderDate: '2026-12-12',
  dueDate: '2026-12-17',
  skuId: id.isEven ? 20 : 21,
  styleId: 6,
  styleCode: '68026',
  styleName: '绞花圆领针织衫',
  color: '燕麦',
  size: id.isEven ? 'M' : 'L',
  quantity: 8,
  sent: 8 - pending,
  pending: pending,
  available: stock,
  unitPrice: price ?? (id == 20 ? '158.00' : '128.00'),
  notes: '',
);

Finder _key(String value) => find.byKey(ValueKey(value));

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = _key(key);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<DispatchBasket> _open(
  WidgetTester tester, {
  Future<http.Response> Function(http.Request)? query,
  Future<http.Response> Function(http.Request)? shared,
  DispatchCheckout? checkout,
  DispatchCustomerCheckout? customerCheckout,
  VoidCallback? onShipped,
  double scale = 1,
  List<DispatchSelection>? picks,
}) async {
  await tester.binding.setSurfaceSize(const Size(856, 640));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final api = ErpApi(
    client: MockClient((req) async {
      if (req.url.path == ApiPath.dispatchPicksList) {
        if (shared != null) return shared(req);
        return http.Response('', 404);
      }
      if (req.url.path == ApiPath.stylesImagesRetrieve(6, 'style_image')) {
        expect(req.headers['Authorization'], 'Bearer fixture');
        expect(req.url.queryParameters['thumbnail'], 'true');
        return http.Response('', 404);
      }
      expect(req.url.path, ApiPath.dispatchLinesList);
      return query!(req);
    }),
  );
  addTearDown(api.close);
  final basket = DispatchBasket.forEmployee(api, _employee);
  await basket.update((items) {
    for (final pick
        in picks ??
            [
              (line: _line(10, stock: -3), quantity: 4),
              (line: _line(11, stock: 0), quantity: 3),
              (line: _line(20, customerId: 2), quantity: 2),
            ]) {
      items[pick.line.orderLineId] = pick;
    }
  });
  await tester.pumpWidget(
    MaterialApp(
      theme: salesTabletTheme,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDispatchBasket(
              context,
              api: api,
              employee: _employee,
              basket: basket,
              checkout: checkout ?? (_, _, _) async => null,
              customerCheckout: customerCheckout,
              onShipped: onShipped ?? () {},
            ),
            child: const Text('核单'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('核单'));
  await tester.pumpAndSettle();
  return basket;
}

void main() {
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );
  tearDown(() => SharedPreferencesAsyncPlatform.instance = null);

  testWidgets('报错按配货版本保存，手填原因和清零均不改变配货件数', (tester) async {
    var row = {
      ..._line(10).toJson(),
      'pick_id': 12,
      'picked_quantity': 4,
      'picker_name': '小张',
      'clerk_name': '小李',
      'error_quantity': 0,
      'error_reason': '',
      'can_manage_picks': true,
    };
    final basket = await _open(
      tester,
      picks: [],
      shared: (req) async {
        if (req.method == 'POST') {
          final item = jsonDecode(req.body)['lines'].single;
          expect(item['quantity'], 4);
          expect(item['expected_pick_id'], row['pick_id']);
          row = {
            ...row,
            'pick_id': item['expected_pick_id'] + 1,
            'error_quantity': item['error_quantity'],
            'error_reason': item['error_reason'],
          };
          return http.Response('{"id":1}', 201);
        }
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'count': 1,
              'results': [row],
              'can_manage_picks': true,
              'can_ship': true,
            }),
          ),
          200,
        );
      },
    );
    expect(find.text('小李'), findsOneWidget);
    await _tap(tester, 'basket-error-10');
    await tester.enterText(find.byType(TextFormField), '2');
    await tester.pumpAndSettle();
    await tester.tap(find.text('多配'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(basket.items[10]!.line.errorReason, '多配');
    await _tap(tester, 'basket-error-10');
    await tester.tap(find.text('自定义'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).last, '错包装');
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(basket.items[10]!.line.errorReason, '错包装');
    await _tap(tester, 'basket-error-10');
    await tester.enterText(find.byType(TextFormField).first, '0');
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(basket.items[10]!.line.errorQuantity, 0);
    expect(basket.items[10]!.line.errorReason, '');
    expect(basket.items[10]!.quantity, 4);
  });

  test('跨单回执只扣该客户已发明细，写入失败可恢复，重启和单单回放均不重复扣减', () async {
    final prefs = _Preferences();
    SharedPreferencesAsyncPlatform.instance = prefs;
    final first = ErpApi(), second = ErpApi();
    addTearDown(first.close);
    addTearDown(second.close);
    final basket = DispatchBasket.forEmployee(first, _employee);
    await basket.update((picks) {
      picks[10] = (line: _line(10), quantity: 6);
      picks[20] = (line: _line(20), quantity: 3);
      picks[30] = (line: _line(30, customerId: 2), quantity: 4);
    });
    const single = ShipmentWrite(
      warehouseId: 4,
      requestKey: 'single',
      lines: [ShipmentItemWrite(orderLineId: 10, quantity: 1)],
    );
    const combined = ShipmentWrite(
      warehouseId: 4,
      requestKey: 'combined',
      lines: [
        ShipmentItemWrite(orderLineId: 10, quantity: 2),
        ShipmentItemWrite(orderLineId: 20, quantity: 3),
        ShipmentItemWrite(orderLineId: 30, quantity: 1),
      ],
    );
    await basket.shipped(1, single);
    prefs.fail = true;
    await expectLater(basket.shippedCombined(1, combined), throwsStateError);
    expect(basket.items.values.map((p) => p.quantity), [5, 3, 4]);
    prefs.fail = false;
    await basket.shippedCombined(1, combined);
    expect(basket.items.keys, [10, 30]);
    expect(basket.items.values.map((p) => p.quantity), [3, 4]);
    final restored = DispatchBasket.forEmployee(second, _employee);
    await restored.shipped(1, single);
    await restored.shippedCombined(1, combined);
    expect(restored.items.values.map((p) => p.quantity), [3, 4]);
  });

  testWidgets('按款号跨客户汇总，切回按客户才显示发货入口', (tester) async {
    await _open(tester);
    await tester.tap(find.text('按款号'));
    await tester.pumpAndSettle();
    expect(find.text('去发货'), findsNothing);
    expect(find.textContaining('已配 9 件'), findsOneWidget);
    await tester.tap(find.text('按客户'));
    await tester.pumpAndSettle();
    expect(find.text('去发货'), findsNWidgets(2));
  });

  testWidgets('同一客户同款跨价合并为一组，按原订货行改量且只进入一次发货', (tester) async {
    final sent = <Map<int, Map<int, int>>>[];
    final completed = Completer<bool?>();
    var notified = 0;
    final basket = await _open(
      tester,
      picks: [
        (line: _line(10), quantity: 4),
        (line: _line(30, customerId: 2), quantity: 3),
        (line: _line(20), quantity: 2),
      ],
      checkout: (_, _, _) => throw StateError('不得拆成单次发货'),
      customerCheckout: (_, id, quantities) {
        expect(id, 1);
        sent.add(quantities);
        return completed.future;
      },
      onShipped: () => notified++,
    );
    expect(find.text('去发货'), findsNWidgets(2));
    final card = _key('basket-customer-1');
    expect(
      find.descendant(of: card, matching: find.text('去发货')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.text('DH-1')),
      findsNothing,
    );
    expect(
      find.descendant(of: card, matching: find.text('DH-2')),
      findsNothing,
    );
    expect(find.text('预计 ¥828.00'), findsOneWidget);
    expect(find.text('预计货款  ¥1,212.00'), findsOneWidget);
    await _tap(tester, 'basket-plus-20');
    expect(find.text('预计 ¥986.00'), findsOneWidget);
    final ship = _key('ship-customer-1');
    await tester.tap(ship);
    await tester.pump();
    expect(tester.widget<TabletAction>(ship).onPressed, isNull);
    await tester.tap(ship);
    await basket.shippedCombined(
      1,
      const ShipmentWrite(
        warehouseId: 4,
        requestKey: 'combined',
        lines: [
          ShipmentItemWrite(orderLineId: 10, quantity: 4),
          ShipmentItemWrite(orderLineId: 20, quantity: 1),
        ],
      ),
    );
    completed.complete(true);
    await tester.pumpAndSettle();
    expect(sent, [
      {
        1: {10: 4},
        2: {20: 3},
      },
    ]);
    expect(notified, 1);
    expect(basket.items[20]?.quantity, 2);
    expect(basket.items[30]?.quantity, 3);
    expect(_key('ship-2'), findsOneWidget);
    expect(_key('ship-3'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('同客户多单一次刷新，跨原单的相同明细号失效，单单入口不被用来循环发货', (tester) async {
    var queries = 0;
    var singles = 0;
    final basket = await _open(
      tester,
      picks: [
        (line: _line(10, customerId: 7), quantity: 2),
        (line: _line(20, customerId: 7), quantity: 3),
      ],
      checkout: (_, _, _) async {
        singles++;
        return false;
      },
      query: (req) async {
        queries++;
        expect(req.url.queryParameters['dimension'], 'customer');
        expect(req.url.queryParameters['key'], '7');
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'count': 2,
              'colors': ['燕麦'],
              'results': [
                _line(10, customerId: 7, stock: 5).toJson(),
                {..._line(20, customerId: 7).toJson(), 'order_id': 4},
              ],
            }),
          ),
          200,
        );
      },
    );
    await _tap(tester, 'ship-customer-7');
    expect(singles, 0);
    expect(find.textContaining('暂不支持合并发货'), findsOneWidget);
    await _tap(tester, 'basket-refresh-customer-7');
    expect(queries, 1);
    expect(find.text('已失效'), findsOneWidget);
    expect(find.text('预计货款  —'), findsOneWidget);
    expect(basket.items[20]?.line.orderId, 2);
    expect(tester.widget<IconButton>(_key('basket-plus-20')).onPressed, isNull);
    await _tap(tester, 'basket-remove-20');
    await _tap(tester, 'ship-1');
    expect(singles, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('同名不同客户分开合计，显示款图、业务员和报错，改量保存，单张原单沿用原发货入口', (tester) async {
    final shipments = <int, Map<int, int>>{};
    final basket = await _open(
      tester,
      checkout: (_, id, qty) async {
        shipments[id] = qty;
        return null;
      },
    );
    expect(find.byType(StylePhoto), findsNWidgets(3));
    for (final label in ['库存', '单价', '原单 / 交期']) {
      expect(find.text(label), findsNothing);
    }
    for (final label in ['业务员', '配货人', '报错']) {
      expect(find.text(label), findsNWidgets(2));
    }
    expect(find.text('待发'), findsNWidgets(2));
    expect(find.text('-3'), findsNothing);
    expect(_key('basket-error-10'), findsOneWidget);
    expect(find.text('2 张订货单 · 3 行 · 9 件'), findsOneWidget);
    expect(find.text('预计 ¥896.00'), findsOneWidget);
    expect(find.text('预计 ¥316.00'), findsOneWidget);
    expect(find.text('预计货款  ¥1,212.00'), findsOneWidget);
    expect(_key('basket-remove-20').hitTestable(), findsOneWidget);
    final card = tester.getRect(_key('basket-customer-1'));
    expect(tester.getRect(_key('ship-1')).right, closeTo(card.right - 11, 1));
    expect(tester.getSize(_key('basket-plus-10')), const Size(48, 48));
    await _tap(tester, 'basket-plus-10');
    expect(find.text('预计 ¥1,024.00'), findsOneWidget);
    await _tap(tester, 'basket-minus-11');
    expect(find.text('预计 ¥896.00'), findsOneWidget);
    await _tap(tester, 'basket-quantity-10');
    final input = _key('basket-quantity-input');
    await tester.enterText(input, '7');
    await tester.pump();
    expect(find.text('请输入 1 至 6 件'), findsOneWidget);
    expect(
      tester
          .widget<TabletAction>(find.widgetWithText(TabletAction, '确定'))
          .onPressed,
      isNull,
    );
    await tester.enterText(input, '6');
    await tester.pump();
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(basket.items[10]?.quantity, 6);
    expect(tester.widget<IconButton>(_key('basket-plus-10')).onPressed, isNull);
    expect(find.text('预计货款  ¥1,340.00'), findsOneWidget);
    final nextApi = ErpApi();
    addTearDown(nextApi.close);
    final restored = DispatchBasket.forEmployee(nextApi, _employee);
    await restored.load();
    expect(restored.items.values.map((p) => p.quantity), [6, 2, 2]);
    await _tap(tester, 'ship-1');
    expect(shipments, {
      1: {10: 6, 11: 2},
    });
    expect(tester.takeException(), isNull);
  });

  testWidgets('移出后可撤销，恢复原位置且不覆盖其他行新改的数量，列表清空后仍可撤销', (tester) async {
    final basket = await _open(
      tester,
      picks: [
        (line: _line(10, price: '1.09'), quantity: 1),
        (line: _line(11, price: '1.02'), quantity: 1),
      ],
    );
    expect(find.text('预计 ¥2.11'), findsOneWidget);
    expect(
      tester.widget<IconButton>(_key('basket-minus-10')).onPressed,
      isNull,
    );
    await _tap(tester, 'basket-remove-10');
    await _tap(tester, 'basket-plus-11');
    expect(find.text('预计 ¥2.04'), findsOneWidget);
    await _tap(tester, 'basket-remove-11');
    expect(basket.items, isEmpty);
    expect(find.textContaining('配货列表为空'), findsOneWidget);
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('撤销'));
      await tester.pumpAndSettle();
    }
    expect(basket.items.keys, [10, 11]);
    expect(basket.items[11]?.quantity, 2);
    expect(find.text('预计 ¥3.13'), findsOneWidget);
    expect(find.text('撤销'), findsNothing);
  });

  testWidgets('刷新整单逐页核对，后页失败不改快照，重试显示失效行、超出待发并隐藏库存', (tester) async {
    final pages = <String>[];
    var fail = true;
    final basket = await _open(
      tester,
      query: (req) async {
        final q = req.url.queryParameters;
        expect(q['key'], '1');
        expect(q['dimension'], 'batch');
        expect(q['warehouse_id'], '4');
        final page = q['page']!;
        pages.add(page);
        if (page == '2' && fail) {
          fail = false;
          throw http.ClientException('offline');
        }
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'count': 2,
              'next': page == '1' ? '/page=2' : null,
              'colors': ['燕麦'],
              'results': [
                (page == '1'
                        ? _line(12)
                        : _line(10, pending: 2, price: '89.25', stock: -7))
                    .toJson(),
              ],
            }),
          ),
          200,
        );
      },
    );
    expect(pages, isEmpty);
    await _tap(tester, 'basket-refresh-1');
    expect(find.text('预计 ¥896.00'), findsOneWidget);
    expect(find.text('-3'), findsNothing);
    expect(find.text('已失效'), findsNothing);
    expect(basket.items[10]?.quantity, 4);
    await _tap(tester, 'basket-refresh-1');
    expect(pages, ['1', '2', '1', '2']);
    expect(find.textContaining('成衣仓'), findsOneWidget);
    expect(find.text('最多 2 件'), findsOneWidget);
    expect(find.text('-7'), findsNothing);
    expect(find.text('已失效'), findsOneWidget);
    expect(find.text('预计货款  —'), findsOneWidget);
    expect(find.text('预计 ¥316.00'), findsOneWidget);
    expect(tester.widget<IconButton>(_key('basket-plus-11')).onPressed, isNull);
    await _tap(tester, 'basket-minus-10');
    await _tap(tester, 'basket-remove-11');
    expect(find.text('预计 ¥178.50'), findsOneWidget);
    expect(basket.items[10]?.quantity, 2);
    expect(basket.items[20]?.quantity, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('本机保存失败不移出，重试前保留原数量和金额', (tester) async {
    final prefs = _Preferences();
    SharedPreferencesAsyncPlatform.instance = prefs;
    final basket = await _open(tester);
    prefs.fail = true;
    await _tap(tester, 'basket-remove-10');
    expect(find.text('配货列表未更新，请重试。'), findsOneWidget);
    expect(find.text('撤销'), findsNothing);
    expect(basket.items[10]?.quantity, 4);
    expect(find.text('预计 ¥896.00'), findsOneWidget);
    prefs.fail = false;
    await _tap(tester, 'basket-remove-10');
    expect(basket.items.containsKey(10), isFalse);
    expect(find.text('预计 ¥384.00'), findsOneWidget);
  });

  testWidgets('大字号核单保留增删，发货互斥且原单停用时保留明细', (tester) async {
    final request = Completer<bool?>();
    var attempts = 0;
    final basket = await _open(
      tester,
      scale: 1.6,
      checkout: (_, _, _) {
        attempts++;
        return request.future;
      },
    );
    expect(_key('basket-remove-10').hitTestable(), findsOneWidget);
    await tester.tap(_key('ship-1'));
    await tester.pump();
    expect(tester.widget<TabletAction>(_key('ship-1')).onPressed, isNull);
    expect(
      tester.widget<IconButton>(_key('basket-remove-10')).onPressed,
      isNull,
    );
    await tester.tap(_key('basket-plus-10'));
    await tester.tap(_key('ship-1'));
    request.completeError(const ApiFailure(400, '原单已停用或明细已变更，请移出失效明细后重新配货。'));
    await tester.pumpAndSettle();
    expect(attempts, 1);
    expect(find.textContaining('原单已停用'), findsOneWidget);
    expect(basket.items[10]?.quantity, 4);
    expect(tester.takeException(), isNull);
  });
}
