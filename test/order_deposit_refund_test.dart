import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_deposit_refund.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const _employee = LoginResult(
  token: 'token',
  employeeId: 19,
  username: 'seller',
  expiresAt: '2099-01-01',
);
const _order = OrderRead(
  id: 23,
  code: 'DH-0023',
  customerName: '青禾衣舍',
  confirmedAt: '2026-12-13',
  lines: [],
  depositPaidAmount: '1800.00',
  depositRemainingAmount: '1365.55',
  canRefundDeposit: true,
);

final _refunded = OrderRead.fromJson({
  ..._order.toJson(),
  'deposit_remaining_amount': '0.00',
  'deposit_refunded_amount': '1365.55',
  'can_refund_deposit': false,
});

http.Response _ok() =>
    http.Response.bytes(utf8.encode(jsonEncode(_refunded.toJson())), 200);

Future<void> _tap(WidgetTester tester, String text) async {
  final target = find.text(text).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _open(
  WidgetTester tester,
  ErpApi api, {
  OrderRead order = _order,
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = scale == 1
      ? const Size(960, 640)
      : const Size(700, 500);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetViewInsets);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    MaterialApp(
      theme: salesTabletTheme,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              final ok = await showOrderDepositRefund(
                context,
                api: api,
                employee: _employee,
                order: order,
              );
              if (ok && context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('已登记退款')));
              }
            },
            child: const Text('退还定金'),
          ),
        ),
      ),
    ),
  );
  await _tap(tester, '退还定金');
}

Future<void> _fill(WidgetTester tester) async {
  await _tap(tester, '微信');
  await tester.enterText(find.byType(TextField), '  客户取消未发部分  ');
  await tester.pumpAndSettle();
  await _tap(tester, '登记退还');
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
  });

  testWidgets('仅登记未抵扣的余额，要求选择真实渠道、填写原因和二次核对，提交过程中不重复记账', (tester) async {
    final done = Completer<http.Response>();
    final requests = <http.Request>[];
    final api = ErpApi(
      client: MockClient((req) async {
        requests.add(req);
        return done.future;
      }),
    );
    addTearDown(api.close);
    await _open(tester, api);
    expect(find.textContaining('青禾衣舍 · DH-0023'), findsOneWidget);
    expect(find.text('本次全额退还  ¥1,365.55'), findsOneWidget);
    expect(find.text('未付'), findsNothing);
    await _tap(tester, '登记退还');
    expect(find.text('请选择实际退还方式。'), findsOneWidget);
    await _tap(tester, '现金');
    await tester.enterText(find.byType(TextField), '   ');
    await _tap(tester, '登记退还');
    expect(find.textContaining('请填写退款原因'), findsOneWidget);
    await _fill(tester);
    expect(find.textContaining('不会转账或自动取消订货单'), findsOneWidget);
    expect(requests, isEmpty);
    await _tap(tester, '返回修改');
    expect(find.text('  客户取消未发部分  '), findsOneWidget);
    await _tap(tester, '登记退还');
    await _tap(tester, '确认登记');
    expect(await hasPendingOrderDepositRefund(api, _employee, 23), isTrue);
    await _tap(tester, '登记中…');
    expect(requests, hasLength(1));
    final request = requests.single;
    expect(request.method, 'POST');
    expect(request.url.path, ApiPath.ordersRefundDepositCreate(23));
    final payload = jsonDecode(request.body) as Map<String, dynamic>;
    expect(payload, {
      'request_key': matches(RegExp(r'^[a-f0-9-]{36}$')),
      'payment_method': 'wechat',
      'expected_amount': '1365.55',
      'reason': '客户取消未发部分',
    });
    done.complete(_ok());
    await tester.pumpAndSettle();
    expect(find.text('已登记退款'), findsOneWidget);
    expect(await hasPendingOrderDepositRefund(api, _employee, 23), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('丢响应后重开，即使已退清或权限变动也只能核对原请求，隔离员工、订单、服务', (tester) async {
    final requests = <String>[];
    final api = ErpApi(
      client: MockClient((req) async {
        requests.add(req.body);
        if (requests.length == 1) throw http.ClientException('disconnected');
        if (requests.length == 2) {
          return http.Response('{"detail":"permission denied"}', 403);
        }
        return _ok();
      }),
    );
    addTearDown(api.close);
    await _open(tester, api);
    await _fill(tester);
    await _tap(tester, '确认登记');
    expect(find.textContaining('请重试原请求'), findsWidgets);
    await _tap(tester, '关闭');
    expect(await hasPendingOrderDepositRefund(api, _employee, 23), isTrue);
    expect(await hasPendingOrderDepositRefund(api, _employee, 24), isFalse);
    expect(
      await hasPendingOrderDepositRefund(
        api,
        LoginResult.fromJson({..._employee.toJson(), 'employee_id': 20}),
        23,
      ),
      isFalse,
    );
    final other = ErpApi(baseUrl: 'https://example.invalid');
    addTearDown(other.close);
    expect(await hasPendingOrderDepositRefund(other, _employee, 23), isFalse);
    await _open(tester, api, order: _refunded);
    expect(find.text('核对退定金'), findsOneWidget);
    expect(find.text('本次全额退还  ¥1,365.55'), findsOneWidget);
    expect(find.textContaining('客户取消未发部分'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await _tap(tester, '重试原请求');
    expect(find.text('permission denied'), findsOneWidget);
    expect(await hasPendingOrderDepositRefund(api, _employee, 23), isTrue);
    await _tap(tester, '重试原请求');
    expect(requests, hasLength(3));
    expect(requests.toSet(), hasLength(1));
    expect(await hasPendingOrderDepositRefund(api, _employee, 23), isFalse);
    expect(find.text('已登记退款'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('小屏大字号和键盘可录入，409 余额变化不重复提交旧金额', (tester) async {
    var calls = 0;
    final api = ErpApi(
      client: MockClient((req) async {
        calls++;
        return http.Response.bytes(
          utf8.encode('{"detail":"可退定金余额已变化，请刷新订单后重新核对。"}'),
          409,
        );
      }),
    );
    addTearDown(api.close);
    await _open(tester, api, scale: 1.5);
    await _tap(tester, '汇款');
    final field = find.byType(TextField);
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.tap(field);
    tester.view.viewInsets = const FakeViewPadding(bottom: 185);
    await tester.pumpAndSettle();
    tester.testTextInput.enterText('客户更改计划');
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await _tap(tester, '登记退还');
    await _tap(tester, '确认登记');
    expect(find.textContaining('可退定金余额已变化'), findsOneWidget);
    expect(find.text('重试原请求'), findsNothing);
    expect(find.text('登记退还'), findsNothing);
    expect(calls, 1);
    expect(await hasPendingOrderDepositRefund(api, _employee, 23), isFalse);
    await _tap(tester, '关闭');
    expect(tester.takeException(), isNull);
  });

  testWidgets('余额退清或缺权限不能发起新的登记', (tester) async {
    final api = ErpApi(client: MockClient((req) async => fail('不能新增退款')));
    addTearDown(api.close);
    await _open(tester, api, order: _refunded);
    expect(find.text('登记退还'), findsNothing);
    expect(find.text('重试原请求'), findsNothing);
    await _tap(tester, '关闭');
    await _open(
      tester,
      api,
      order: OrderRead.fromJson({
        ..._order.toJson(),
        'can_refund_deposit': false,
      }),
    );
    expect(find.text('登记退还'), findsNothing);
    expect(find.text('重试原请求'), findsNothing);
    await _tap(tester, '关闭');
    expect(tester.takeException(), isNull);
  });
}
