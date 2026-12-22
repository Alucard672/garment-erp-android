import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/dispatch_basket.dart';
import 'package:garment_erp_android/dispatch_sources.dart';
import 'package:garment_erp_android/dispatch_quantity_pad.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_fulfillment.dart';
import 'package:garment_erp_android/record_pages.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/tablet_dialog.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart' as td;

const _employee = LoginResult(
  token: 't',
  employeeId: 1,
  username: 'clerk',
  expiresAt: '',
  defaultWarehouse: WarehouseRead(id: 4, code: 'A', name: '成衣仓'),
);
const _order = OrderRead(
  id: 1,
  code: 'DH-1',
  customerName: '门店',
  dueDate: '2026-12-03',
  confirmedAt: '2026-11-24T00:00:00Z',
  paymentMethod: PaymentMethod.unpaid,
  lines: [
    OrderLineRead(
      id: 10,
      skuId: 10,
      styleCode: 'PICKED',
      styleName: '针织衫',
      color: '蓝',
      size: 'M',
      quantity: 6,
      sent: 0,
      unitPrice: '12.50',
    ),
    OrderLineRead(
      id: 11,
      skuId: 11,
      styleCode: 'OTHER',
      styleName: '衬衫',
      color: '白',
      size: 'L',
      quantity: 4,
      sent: 0,
      unitPrice: '99.00',
    ),
  ],
);
const _pick = DispatchLine(
  orderLineId: 10,
  orderId: 1,
  orderCode: 'DH-1',
  customerId: 1,
  customerName: '门店',
  orderDate: '2026-11-24',
  dueDate: '2026-12-03',
  styleCode: 'PICKED',
  styleName: '针织衫',
  color: '蓝',
  size: 'M',
  quantity: 6,
  sent: 0,
  pending: 6,
  unitPrice: '12.50',
  notes: '',
);

Future<({DispatchBasket basket, String key, List<Map<String, dynamic>> posted})>
_openBasket(
  WidgetTester tester, {
  required Future<void> Function(String key) setup,
  LoginResult employee = _employee,
  bool shared = false,
  bool twoLines = false,
  String? firstDeposit,
  String? secondDeposit,
  bool combined = false,
  bool loseResponse = false,
  int secondCustomer = 1,
  int? customerId,
  Size size = const Size(1440, 820),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final posted = <Map<String, dynamic>>[];
  final api = ErpApi(
    client: MockClient((r) async {
      if (r.url.path == ApiPath.authDispatchWarehouseRetrieve) {
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'default_warehouse': _employee.defaultWarehouse!.toJson(),
              'can_change_default_warehouse': false,
            }),
          ),
          200,
        );
      }
      if (r.url.path == ApiPath.dispatchPicksList) {
        if (!shared) return http.Response('', 404);
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'results': posted.isNotEmpty
                  ? []
                  : [
                      {
                        ..._pick.toJson(),
                        'pick_id': 17,
                        'picked_quantity': 2,
                        'picker_name': '王师傅',
                        'picker_id': 4,
                        'can_manage_picks': true,
                      },
                    ],
              'count': posted.isEmpty ? 1 : 0,
              'next': null,
              'previous': null,
              'can_manage_picks': true,
              'can_ship': true,
            }),
          ),
          200,
        );
      }
      Object data;
      switch (r.url.path) {
        case '/api/v1/orders/1/':
          data = {
            ..._order.toJson(),
            'deposit_paid_amount': firstDeposit,
            'deposit_remaining_amount': firstDeposit,
            'customer_id': ?(combined ? 1 : customerId),
          };
        case '/api/v1/orders/2/':
          data = {
            ..._order.toJson(),
            'deposit_paid_amount': secondDeposit,
            'deposit_remaining_amount': secondDeposit,
            'customer_id': secondCustomer,
            'id': 2,
            'code': 'DH-2',
            'lines': [
              {
                ..._order.lines.first.toJson(),
                'id': 20,
                'unit_price': '14.50',
                'quantity': 4,
              },
            ],
          };
        case '/api/v1/orders/2/availability/':
          data = {
            'lines': [
              {'order_line_id': 20, 'available': 1},
            ],
          };
        case ApiPath.shipmentsCombinedCreate:
          expect(combined, isTrue);
          expect(r.method, 'POST');
          posted.add(jsonDecode(r.body) as Map<String, dynamic>);
          if (loseResponse && posted.length == 1) {
            throw http.ClientException('lost');
          }
          data = {'id': 9, 'code': 'XS-9'};
        case '/api/v1/orders/1/availability/':
          data = {
            'lines': [
              for (final id in [10, 11]) {'order_line_id': id, 'available': 5},
            ],
          };
        case '/api/v1/orders/1/ship/':
          expect(combined, isFalse, reason: '合并单不能拆成逐笔发货');
          posted.add(jsonDecode(r.body) as Map<String, dynamic>);
          data = {'id': 9, 'code': 'XS-9'};
        case ApiPath.dispatchGroupsList:
          data = {'count': 0, 'results': []};
        default:
          throw StateError('unexpected ${r.url}');
      }
      return http.Response.bytes(utf8.encode(jsonEncode(data)), 200);
    }),
  );
  addTearDown(api.close);
  final basket = DispatchBasket.forEmployee(api, employee);
  await basket.update((items) {
    items[10] = (line: _pick, quantity: 2);
    if (combined) {
      items[20] = (
        line: DispatchLine.fromJson({
          ..._pick.toJson(),
          'order_line_id': 20,
          'order_id': 2,
          'order_code': 'DH-2',
          'unit_price': '14.50',
          'quantity': 4,
          'pending': 4,
        }),
        quantity: 3,
      );
    }
    if (twoLines) {
      items[11] = (
        line: DispatchLine.fromJson({
          ..._pick.toJson(),
          'order_line_id': 11,
          'sku_id': 11,
          'style_code': 'OTHER',
          'style_name': '衬衫',
          'color': '白',
          'size': 'L',
          'unit_price': '99.00',
          'quantity': 4,
          'pending': 4,
        }),
        quantity: 3,
      );
    }
  });
  final key = 'erp.ship.${api.storageServerKey}.1.1';
  await setup(key);
  final workspace = GlobalKey<WorkspaceDetailsState>();
  var section = SalesSection.orders;
  await tester.pumpWidget(
    MaterialApp(
      theme: salesTabletTheme,
      home: StatefulBuilder(
        builder: (_, update) => SalesShell(
          section: section,
          workspaceKey: workspace,
          onNavigate: (next) async {
            if (next == section ||
                !await workspace.currentState!.closeEditors()) {
              return;
            }
            update(() => section = next);
          },
          onScan: null,
          onLogout: null,
          child: section == SalesSection.orders
              ? Builder(
                  builder: (context) => TextButton(
                    onPressed: () => openOrderDispatch(
                      context,
                      api,
                      employee,
                      () {},
                      showBasketInitially: true,
                    ),
                    child: const Text('打开'),
                  ),
                )
              : const Text('已切换到往来管理'),
        ),
      ),
    ),
  );
  await tester.tap(find.text('打开'));
  await tester.pumpAndSettle();
  expect(find.text('往来管理').hitTestable(), findsOneWidget);
  if (combined) {
    await tester.tap(find.byKey(const ValueKey('ship-customer-1')));
    await tester.pumpAndSettle();
  } else {
    await _checkout(tester);
  }
  expect(find.text('往来管理'), findsOneWidget);
  return (basket: basket, key: key, posted: posted);
}

Future<void> _checkout(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('ship-1')));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );
  tearDown(() => SharedPreferencesAsyncPlatform.instance = null);

  test('配货超时复用原键，保留员工归属并校验每次配货版本', () async {
    final payloads = <String>[];
    var revoked = false;
    var version = 48;
    final api = ErpApi(
      client: MockClient((request) async {
        expect(request.url.path, ApiPath.dispatchPicksList);
        if (revoked) return http.Response('{"detail":"denied"}', 403);
        if (request.method == 'POST') {
          payloads.add(request.body);
          if (payloads.length == 1) throw http.ClientException('lost');
          if (payloads.length == 3) version++;
          return http.Response('{"id":1}', 201);
        }
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'count': 1,
              'can_manage_picks': true,
              'can_ship': true,
              'results': [
                {
                  ..._pick.toJson(),
                  'picker_id': 1,
                  'picker_name': '王师傅',
                  'pick_id': version,
                  'picked_quantity': version == 48 ? 2 : 3,
                  'can_manage_picks': true,
                },
              ],
            }),
          ),
          200,
        );
      }),
    );
    addTearDown(api.close);
    final basket = DispatchBasket.forEmployee(api, _employee);
    final server = DispatchLine.fromJson({
      ..._pick.toJson(),
      'can_manage_picks': true,
    });
    await expectLater(
      basket.update(
        (items) => items[10] = (line: server, quantity: 2),
        fromSelection: true,
      ),
      throwsA(isA<http.ClientException>()),
    );
    expect(basket.awaitingResult, isTrue);
    await basket.refresh();
    expect(payloads[0], payloads[1]);
    expect(basket.items[10]!.line.pickerName, '王师傅');
    final original = basket.items[10]!.line;
    await basket.update((items) => items[10] = (line: original, quantity: 3));
    expect(jsonDecode(payloads.last)['lines'].single['expected_pick_id'], 48);
    expect(basket.items[10]!.line.pickId, 49);
    await expectLater(
      basket.update(
        (items) => items[10] = (line: original, quantity: 1),
        fromSelection: true,
      ),
      throwsA(isA<ApiFailure>()),
    );
    expect(payloads, hasLength(3));
    revoked = true;
    await basket.refresh();
    expect(basket.accessDenied, isTrue);
    expect(basket.items, isEmpty);
  });

  testWidgets('登录后补配仓库可直接发货，提交含配货版本', (tester) async {
    final result = await _openBasket(
      tester,
      setup: (_) async {},
      shared: true,
      employee: const LoginResult(
        token: 't',
        employeeId: 1,
        username: 'clerk',
        expiresAt: '',
      ),
    );
    expect(find.text('成衣仓'), findsOneWidget);
    await tester.tap(find.text('确认发货'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认发货').last);
    await tester.pumpAndSettle();
    expect(result.posted.single['lines'].single['pick_id'], 17);
    expect(result.posted.single['warehouse_id'], 4);
  });

  testWidgets('配货结算只列所选行，填满遵守配货数量，其他明细及旧草稿无法混入', (tester) async {
    final prefs = SharedPreferencesAsync();
    final result = await _openBasket(
      tester,
      setup: (key) async {
        final unrelated = jsonEncode({
          'quantities': {'10': '2', '11': '4'},
        });
        await prefs.setString('$key.entry', unrelated);
        await prefs.setString('$key.pick-entry', unrelated);
      },
    );
    expect(find.text('本次配货明细'), findsOneWidget);
    expect(find.text('PICKED'), findsOneWidget);
    expect(find.text('OTHER'), findsNothing);

    final quantity = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.key == const ValueKey(('ship-quantity', 10)) &&
          widget.controller?.text == '2',
    );
    final controller = tester.widget<TextField>(quantity).controller!;
    final input = find.byWidgetPredicate(
      (widget) => widget is TextField && widget.controller == controller,
    );
    await tester.enterText(input, '3');
    await tester.pump();
    expect(find.text('发货数量超过本次配货数或剩余待发数。'), findsOneWidget);
    await tester.tap(find.text('确认发货'));
    await tester.pumpAndSettle();
    expect(result.posted, isEmpty);
    expect(find.byType(td.TDialog), findsNothing);
    await tester.tap(find.text('按配货数量填满'));
    await tester.pump();
    expect(controller.text, '2');
    await tester.enterText(input, '1');
    await tester.pump();
    await tester.tap(find.text('确认发货'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(td.TDialog), matching: find.text('确认发货')),
    );
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, '配货列表'), findsOneWidget);
    expect(find.text('往来管理').hitTestable(), findsOneWidget);
    expect(result.posted.single['lines'], [
      const ShipmentItemWrite(orderLineId: 10, quantity: 1).toJson(),
    ]);
    expect(result.basket.items[10]?.quantity, 1);
    expect(await prefs.getString('${result.key}.entry'), isNotNull);
    expect(await prefs.getString('${result.key}.pick-entry'), isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('按单发货输入现金后直接显示实收和欠款，切换方式不丢手输金额', (tester) async {
    await _openBasket(tester, setup: (_) async {}, size: const Size(960, 640));
    expect(find.text('本单应收  ¥25.00'), findsOneWidget);
    expect(find.text('合计实收  ¥0.00'), findsOneWidget);
    expect(find.text('本单欠款  ¥25.00'), findsOneWidget);
    final quantity = find.byKey(const ValueKey(('ship-quantity', 10)));
    await tester.enterText(quantity, '1');
    await tester.pump();
    expect(find.text('本单应收  ¥12.50'), findsOneWidget);
    await tester.enterText(quantity, '2');
    await tester.pump();
    expect(find.text('本单应收  ¥25.00'), findsOneWidget);
    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('现金'));
    await tester.pumpAndSettle();
    final paid = find.widgetWithText(TextFormField, '实收（元）');
    await tester.enterText(paid, '12.50');
    await tester.pump();
    expect(find.text('合计实收  ¥12.50'), findsOneWidget);
    expect(find.text('本单欠款  ¥12.50'), findsOneWidget);
    await tester.tap(find.text('刷卡'));
    await tester.pumpAndSettle();
    expect(find.text('合计实收  ¥12.50'), findsOneWidget);
    expect(
      tester
          .widget<EditableText>(
            find.descendant(of: paid, matching: find.byType(EditableText)),
          )
          .controller
          .text,
      '12.50',
    );
    await tester.enterText(paid, '10');
    await tester.pump();
    expect(find.text('合计实收  ¥10.00'), findsOneWidget);
    expect(find.text('本单欠款  ¥15.00'), findsOneWidget);
    addTearDown(tester.view.resetViewInsets);
    tester.view.viewInsets = FakeViewPadding(
      bottom: 260 * tester.view.devicePixelRatio,
    );
    await tester.pumpAndSettle();
    await tester.enterText(paid, '9.25');
    await tester.pumpAndSettle();
    expect(find.text('合计实收  ¥9.25').hitTestable(), findsOneWidget);
    expect(find.text('本单欠款  ¥15.75').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('960 横屏按原明细移行，配货余量、整单待发、实收和复核金额保持一致', (tester) async {
    final result = await _openBasket(
      tester,
      setup: (_) async {},
      size: const Size(960, 640),
      twoLines: true,
    );
    final pad = find.byType(DispatchQuantityPad);
    Future<void> key(String text) async {
      await tester.tap(find.descendant(of: pad, matching: find.text(text)));
      await tester.pumpAndSettle();
    }

    expect(find.text('明细备注').hitTestable(), findsOneWidget);
    expect(find.text('微信').hitTestable(), findsOneWidget);
    await tester.tap(find.text('微信'));
    await tester.pumpAndSettle();
    final paid = find.widgetWithText(TextFormField, '实收（元）');
    await tester.showKeyboard(paid);
    final input = tester.state(paid);
    addTearDown(tester.view.resetViewInsets);
    tester.view.viewInsets = FakeViewPadding(
      bottom: 260 * tester.view.devicePixelRatio,
    );
    await tester.pumpAndSettle();
    expect(tester.state(paid), same(input));
    expect(find.text('按单发货'), findsOneWidget);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, '实收（元）'),
      '200.00',
    );
    await tester.tap(find.byKey(const ValueKey(('ship-quantity', 10))));
    await tester.pumpAndSettle();
    expect(pad, findsOneWidget);
    final digit = find
        .descendant(of: pad, matching: find.widgetWithText(InkWell, '1'))
        .last;
    expect(tester.getSize(digit).shortestSide, greaterThanOrEqualTo(48));
    await key('9');
    expect(find.text('超出 7 件'), findsOneWidget);
    await key('下一行');
    expect(tester.widget<DispatchQuantityPad>(pad).title, contains('蓝 / M'));
    await key('填满');
    await key('1');
    await key('下一行');
    expect(tester.widget<DispatchQuantityPad>(pad).title, contains('白 / L'));
    await key('2');
    await key('完成');
    expect(pad, findsNothing);
    expect(find.text('本次实发 3 件 · 发后待发 7 件'), findsOneWidget);
    expect(find.text('发货后本单配货还剩 2 件'), findsOneWidget);
    expect(find.text('本单欠款  ¥10.50'), findsOneWidget);
    await tester.tap(find.text('确认发货'));
    await tester.pumpAndSettle();
    expect(find.textContaining('实收（微信）　¥200.00'), findsOneWidget);
    await tester.tap(find.text('返回修改'));
    await tester.pumpAndSettle();
    expect(result.posted, isEmpty);
    await tester.tap(find.text('确认发货'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(td.TDialog), matching: find.text('确认发货')),
    );
    await tester.pumpAndSettle();
    expect(result.posted.single['paid_amount'], '200.00');
    expect(result.posted.single['lines'], [
      const ShipmentItemWrite(orderLineId: 10, quantity: 1).toJson(),
      const ShipmentItemWrite(orderLineId: 11, quantity: 2).toJson(),
    ]);
    expect(result.basket.items[10]?.quantity, 1);
    expect(result.basket.items[11]?.quantity, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('合并发货仅抵各自原单货款，实收和收齐余款按抵后金额计算', (tester) async {
    final result = await _openBasket(
      tester,
      setup: (_) async {},
      combined: true,
      firstDeposit: '50.00',
      secondDeposit: '3.05',
      size: const Size(960, 640),
    );
    expect(find.textContaining('定金抵扣 ¥28.05'), findsOneWidget);
    expect(find.text('¥40.45'), findsAtLeastNWidgets(1));
    await tester.tap(find.text('现金'));
    await tester.pumpAndSettle();
    final cash = find.widgetWithText(TextFormField, '实收（元）');
    await tester.enterText(cash, '41');
    await tester.pumpAndSettle();
    expect(find.text('实收不能超过本单应收。'), findsOneWidget);
    await tester.enterText(cash, '20.20');
    await tester.pumpAndSettle();
    expect(find.text('本单欠款  ¥20.25'), findsOneWidget);
    await tester.tap(find.text('收齐余款'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认发货'));
    await tester.pumpAndSettle();
    expect(find.text('定金抵扣　¥28.05'), findsOneWidget);
    expect(find.text('本单应收　¥40.45'), findsOneWidget);
    await tester.tap(
      find.descendant(of: find.byType(td.TDialog), matching: find.text('确认发货')),
    );
    await tester.pumpAndSettle();
    expect(result.posted.single['expected_deposit_applied_amount'], '28.05');
    expect(result.posted.single['paid_amount'], '40.45');
  });

  testWidgets('定金足额覆盖当批时无须再收，确认提交零实收', (tester) async {
    final result = await _openBasket(
      tester,
      setup: (_) async {},
      firstDeposit: '33.00',
      size: const Size(960, 640),
    );
    expect(find.textContaining('定金抵扣 ¥25.00'), findsOneWidget);
    expect(find.text('本单应收  ¥0.00'), findsOneWidget);
    await tester.tap(find.text('确认发货'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: find.byType(td.TDialog), matching: find.text('确认发货')),
    );
    await tester.pumpAndSettle();
    expect(result.posted.single['expected_deposit_applied_amount'], '25.00');
    expect(result.posted.single['paid_amount'], '0.00');
  });

  testWidgets('合并两张同款不同价的订货单，部分发货、一次收款、丢响应后复用同一请求', (tester) async {
    final result = await _openBasket(
      tester,
      setup: (_) async {},
      combined: true,
      loseResponse: true,
      size: const Size(960, 640),
    );
    expect(find.text('合并发货'), findsOneWidget);
    expect(find.text('DH-1').hitTestable(), findsOneWidget);
    expect(find.text('DH-2').hitTestable(), findsOneWidget);
    expect(find.text('¥68.50'), findsAtLeastNWidgets(1));
    await tester.tap(find.byKey(const ValueKey(('ship-quantity', 20))));
    await tester.pumpAndSettle();
    for (final key in ['2', '完成']) {
      await tester.tap(
        find
            .descendant(
              of: find.byType(DispatchQuantityPad),
              matching: find.text(key),
            )
            .last,
      );
      await tester.pumpAndSettle();
    }
    expect(find.text('¥54.00'), findsAtLeastNWidgets(1));
    await tester.tap(find.text('现金'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, '实收（元）'), '40');
    await tester.tap(find.text('确认发货'));
    await tester.pumpAndSettle();
    expect(find.text('DH-1　2 件'), findsOneWidget);
    expect(find.text('DH-2　2 件'), findsOneWidget);
    await tester.tap(
      find.descendant(of: find.byType(td.TDialog), matching: find.text('确认发货')),
    );
    await tester.pumpAndSettle();
    expect(result.posted.single['customer_id'], 1);
    expect(result.posted.single['paid_amount'], '40.00');
    expect(result.posted.single['lines'], [
      const ShipmentItemWrite(orderLineId: 10, quantity: 2).toJson(),
      const ShipmentItemWrite(orderLineId: 20, quantity: 2).toJson(),
    ]);
    expect(result.basket.items.length, 2);
    await tester.tap(find.text('重试确认发货'));
    await tester.pumpAndSettle();
    expect(result.posted.length, 2);
    expect(result.posted.first, result.posted.last);
    expect(result.basket.items.keys, [20]);
    expect(result.basket.items[20]!.quantity, 1);
  });
  test('合并时只发其中一张，重开原单优先核对未决合并请求，不读取已跳过的订单', () async {
    final api = ErpApi(
      client: MockClient((r) async {
        if (r.url.path == ApiPath.dispatchPicksList) {
          return http.Response('', 404);
        }
        expect(r.url.path, '/api/v1/orders/1/');
        return http.Response.bytes(
          utf8.encode(jsonEncode({..._order.toJson(), 'customer_id': 1})),
          200,
        );
      }),
    );
    addTearDown(api.close);
    final pending = const ShipmentWrite(
      warehouseId: 4,
      requestKey: 'keep-combined-key',
      lines: [ShipmentItemWrite(orderLineId: 10, quantity: 1)],
    );
    await SharedPreferencesAsync().setString(
      combinedShipmentKey(api, _employee, 1),
      jsonEncode({
        ...pending.toJson(),
        'source_orders': [1],
        'customer_id': 1,
        'basket_checkout': true,
      }),
    );
    final order = OrderRead.fromJson({..._order.toJson(), 'customer_id': 1});
    final sources = await DispatchSources.pendingForOrder(
      api,
      _employee,
      order,
    );
    expect(sources?.combined, true);
    expect(sources?.orders.single.id, 1);
    expect(sources?.quantities, isEmpty);
    expect(
      await DispatchSources.pendingForOrder(
        api,
        _employee,
        OrderRead.fromJson({...order.toJson(), 'id': 2}),
      ),
      isNull,
    );
  });

  testWidgets('跨客户明细不能拼单，保留原列表', (tester) async {
    final result = await _openBasket(
      tester,
      setup: (_) async {},
      combined: true,
      secondCustomer: 2,
    );
    expect(find.textContaining('明细已变更'), findsOneWidget);
    expect(result.posted, isEmpty);
    expect(result.basket.items.length, 2);
  });

  testWidgets('复核发现原订货单客户已变更时保留配货且不提交', (tester) async {
    final result = await _openBasket(
      tester,
      setup: (_) async {},
      customerId: 8,
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('原单已停用或明细已变更'), findsOneWidget);
    expect(find.text('确认发货'), findsNothing);
    expect(result.basket.items[10]?.quantity, 2);
    expect(result.posted, isEmpty);
  });

  testWidgets('从发货页切换模块时先处理录入，确认后关闭整组配货页面', (tester) async {
    final result = await _openBasket(tester, setup: (_) async {});
    await tester.tap(find.text('往来管理'));
    await tester.pumpAndSettle();
    expect(find.text('返回前处理单据内容'), findsOneWidget);
    await tester.tap(find.text('继续编辑'));
    await tester.pumpAndSettle();
    expect(find.text('本次配货明细'), findsOneWidget);

    await tester.tap(find.text('往来管理'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('保留并返回'));
    await tester.pumpAndSettle();
    expect(find.text('已切换到往来管理'), findsOneWidget);
    expect(find.text('本次配货明细'), findsNothing);
    expect(find.text('配货列表'), findsNothing);
    expect(result.basket.items[10]?.quantity, 2);
    expect(result.posted, isEmpty);
  });

  testWidgets('旧请求来源未知时可退出或单独重试原幂等号，保留重叠的本次配货', (tester) async {
    final prefs = SharedPreferencesAsync();
    final saved = jsonEncode(
      const ShipmentWrite(
        warehouseId: 4,
        requestKey: 'legacy-key',
        lines: [
          ShipmentItemWrite(orderLineId: 11, quantity: 3),
          ShipmentItemWrite(orderLineId: 10, quantity: 1),
        ],
      ).toJson(),
    );
    final result = await _openBasket(
      tester,
      setup: (key) => prefs.setString(key, saved),
    );
    expect(find.text('上次发货待确认'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(TabletDialog),
        matching: find.text('返回配货列表'),
      ),
    );
    await tester.pumpAndSettle();
    expect(result.posted, isEmpty);
    expect(await prefs.getString(result.key), saved);
    await _checkout(tester);
    await tester.tap(find.text('核对上次请求'));
    await tester.pumpAndSettle();
    expect(find.text('上次请求的发货明细'), findsOneWidget);
    expect(find.text('OTHER'), findsOneWidget);
    expect(result.posted, isEmpty);
    await tester.tap(find.text('重试确认发货'));
    await tester.pumpAndSettle();
    expect(result.posted.single, jsonDecode(saved));
    expect(result.basket.items[10]?.quantity, 2);
    expect(await prefs.getString(result.key), isNull);
    expect(tester.takeException(), isNull);
  });
}
