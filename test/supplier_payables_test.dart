import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/sales_amount.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const _supplier = {
  'supplier_id': 2,
  'supplier_name': '锦禾针织厂',
  'supplier_code': 'G002',
};
const _employee = LoginResult(
  token: 'abc',
  employeeId: 17,
  username: '青桐',
  expiresAt: '',
);
const _amount = ValueKey('garment-payment-amount');
const _notes = ValueKey('garment-payment-notes');
const _method = ValueKey('garment-payment-method');

http.Response _json(Object data, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode(data)),
  status,
  headers: {'Content-Type': 'application/json; charset=utf-8'},
);

class _Ledger {
  bool view = true, pay = true, reverse = true, loseResponse = false;
  var voided = false;
  int? rejectNext;
  final reads = <Uri>[];
  final writes = <http.Request>[];
  final _accepted = <String>{};
  final _payments = <Map<String, dynamic>>[];

  BigInt get paid => _payments
      .where((p) => p['is_reversed'] == false)
      .fold(BigInt.zero, (sum, p) => sum + salesCents(p['amount'] as String)!);
  BigInt get outstanding => BigInt.from(175030) - paid;
  Map<String, dynamic> get summary => {
    ..._supplier,
    'total_amount': '1750.30',
    'paid_amount': salesCentsText(paid),
    'outstanding_amount': salesCentsText(outstanding),
    'receipt_count': 1,
  };
  Map<String, dynamic> get detail => {
    ...summary,
    'id': 9,
    'code': 'RK-000562',
    'business_date': '2026-12-09',
    'source_ref': 'CG-000317',
    'revision': 5,
    'is_void': voided,
    if (voided) 'outstanding_amount': '0.00',
    'can_pay': pay && !voided && outstanding > BigInt.zero,
    'can_reverse': reverse && !voided && paid > BigInt.zero,
    'payments': _payments,
  };

  void addPayment(String amount, {String method = 'cash', String notes = ''}) =>
      _payments.add({
        ..._supplier,
        'id': _payments.length + 1,
        'revision': 5,
        'code': 'FK-00000${_payments.length + 1}',
        'payment_date': '2026-12-11',
        'amount': amount,
        'payment_method': method,
        'recorded_by_name': '林可',
        'recorded_at': '2026-12-11T04:32:15Z',
        'is_reversed': false,
        'reversed_by_name': '',
        'reversal_reason': '',
        'notes': notes,
      });

  Future<http.Response> handle(http.Request request) async {
    final path = request.url.path;
    if (request.method == 'GET') {
      reads.add(request.url);
      if (!view) {
        return _json({'detail': '没有查看权限', 'request_id': 'view-17'}, 403);
      }
      if (path == ApiPath.supplierBalancesList) {
        if (voided) return _json({'count': 0, 'results': []});
        return _json({
          'count': 1,
          'results': [summary],
        });
      }
      if (path == ApiPath.garmentPayablesList) {
        if (request.url.queryParameters['outstanding'] == 'true' &&
            outstanding == BigInt.zero) {
          return _json({'count': 0, 'results': []});
        }
        return _json({
          'count': 1,
          'results': [detail],
        });
      }
      if (path == ApiPath.garmentPayablesRetrieve(9)) return _json(detail);
      if (path == ApiPath.garmentPayablesCapabilitiesRetrieve) {
        return _json({
          'can_view': view,
          'can_pay': pay,
          'can_reverse': reverse,
        });
      }
      throw StateError('Unexpected $path');
    }
    writes.add(request);
    final requestBody = jsonDecode(request.body) as Map<String, dynamic>;
    if (rejectNext case final status?) {
      rejectNext = null;
      return _json({'detail': '请重新核实入库单', 'request_id': 'verify-5'}, status);
    }
    if (_accepted.add(requestBody['request_key'] as String)) {
      if (path == ApiPath.garmentPayablesPaymentsCreate(9)) {
        addPayment(
          requestBody['amount'] as String,
          method: requestBody['payment_method'] as String,
          notes: requestBody['notes'] as String,
        );
      } else if (path == ApiPath.garmentPayablesReversePaymentCreate(9)) {
        _payments
            .singleWhere((p) => p['id'] == requestBody['payment_id'])
            .addAll({
              'is_reversed': true,
              'reversed_by_name': '青桐',
              'reversal_reason': requestBody['reason'],
              'reversed_at': '2026-12-13T02:00:00Z',
            });
      } else {
        throw StateError('Unexpected $path');
      }
    }
    if (loseResponse) {
      loseResponse = false;
      throw http.ClientException('lost response');
    }
    return _json(detail);
  }
}

Future<void> _show(
  WidgetTester tester,
  _Ledger ledger, {
  Size size = const Size(960, 640),
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
  final api = ErpApi(client: MockClient(ledger.handle));
  addTearDown(api.close);
  await tester.pumpWidget(
    MaterialApp(
      theme: salesTabletTheme,
      home: SalesShell(
        section: SalesSection.supplierPayables,
        onNavigate: (_) {},
        onLogout: null,
        onScan: null,
        child: WorkspacePages(
          section: SalesSection.supplierPayables,
          employee: _employee,
          api: api,
          onNewOrder: () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target.last);
  await tester.pumpAndSettle();
  await tester.tap(target.last);
  await tester.pumpAndSettle();
}

Future<void> _press(WidgetTester tester, String label) =>
    _tap(tester, find.text(label));
Future<void> _open(WidgetTester tester) async {
  await _press(tester, '锦禾针织厂');
  await _press(tester, 'RK-000562');
}

Future<void> _reviewBalance(WidgetTester tester) async {
  await _press(tester, '登记付款');
  await _press(tester, '付清余款');
  await _tap(tester, find.byKey(_method));
  await _press(tester, '银行转账');
  await _press(tester, '核对付款');
}

void main() {
  testWidgets('厂家与入库记录独立查询，分次付款按分预览、确认、刷新并保留查单条件', (tester) async {
    final ledger = _Ledger();
    await _show(tester, ledger);
    expect(find.text('查看明细').hitTestable(), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('list-keyword')), '锦禾');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(ledger.reads.last.queryParameters['search'], '锦禾');
    await _press(tester, '查看明细');
    expect(ledger.reads.last.queryParameters['supplier_id'], '2');
    expect(find.text('付款明细').hitTestable(), findsOneWidget);
    await _press(tester, '仅未付');
    await tester.enterText(
      find.byKey(const ValueKey('list-keyword')),
      'CG-000317',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(ledger.reads.last.queryParameters, {
      'page': '1',
      'supplier_id': '2',
      'search': 'CG-000317',
      'outstanding': 'true',
    });
    await _press(tester, '付款明细');
    expect(find.text('暂无付款记录'), findsOneWidget);
    await _press(tester, '登记付款');
    for (final amount in ['0', '1750.31', '5.222']) {
      await tester.enterText(find.byKey(_amount), amount);
      await _press(tester, '核对付款');
      expect(find.textContaining('须大于零'), findsOneWidget);
    }
    await tester.enterText(find.byKey(_amount), '1500.2');
    await _press(tester, '核对付款');
    expect(find.text('请选择付款方式。'), findsOneWidget);
    await _tap(tester, find.byKey(_method));
    await _press(tester, '微信');
    await tester.enterText(find.byKey(_notes), '分次支付');
    await tester.pumpAndSettle();
    expect(find.text('登记后未付 ¥250.10'), findsOneWidget);
    await _press(tester, '核对付款');
    expect(ledger.writes, isEmpty);
    await _press(tester, '确认登记');
    expect(find.text('付款已登记。'), findsOneWidget);
    expect(find.text('备注 分次支付'), findsOneWidget);
    final initial = jsonDecode(ledger.writes.single.body);
    expect(initial['amount'], '1500.20');
    expect(initial['payment_method'], 'wechat');
    expect(initial['revision'], 5);
    expect(initial['supplier_id'], 2);
    expect(initial['payment_date'], matches(r'^\d{4}-\d\d-\d\d$'));
    expect(initial['request_key'], hasLength(36));
    await _reviewBalance(tester);
    await _press(tester, '确认登记');
    final next = jsonDecode(ledger.writes.last.body);
    expect(next['amount'], '250.10');
    expect(next['request_key'], isNot(initial['request_key']));
    expect(find.text('登记付款'), findsNothing);
    expect(find.text('付款记录（2）'), findsOneWidget);
    await _tap(tester, find.byTooltip('关闭'));
    expect(find.text('没有匹配记录'), findsOneWidget);
    await _press(tester, '全部');
    expect(find.text('已结清'), findsOneWidget);
    expect(find.text('CG-000317'), findsWidgets);
    await _tap(tester, find.byTooltip('返回'));
    expect(find.text('锦禾'), findsOneWidget);
    expect(find.text('¥0.00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('付款已入账但响应丢失，重开已结清的入库单按原请求重试', (tester) async {
    final ledger = _Ledger()..loseResponse = true;
    await _show(tester, ledger);
    await _open(tester);
    await _reviewBalance(tester);
    await _press(tester, '确认登记');
    expect(find.textContaining('上次付款结果待核对'), findsOneWidget);
    expect(find.text('登记付款'), findsNothing);
    await _tap(tester, find.byTooltip('关闭'));
    await _press(tester, 'RK-000562');
    expect(ledger.reads.last.path, ApiPath.garmentPayablesCapabilitiesRetrieve);
    await _press(tester, '重试原付款');
    expect(ledger.writes, hasLength(2));
    expect(ledger.writes.last.body, ledger.writes.first.body);
    expect(ledger.writes.last.url, ledger.writes.first.url);
    expect(find.text('付款记录（1）'), findsOneWidget);
    expect(find.text('登记付款'), findsNothing);
    expect(find.text('重试原付款'), findsNothing);
  });

  testWidgets('小屏大字冲销须填写原因并确认，中断后按岗位恢复且保留原记录', (tester) async {
    final ledger = _Ledger()
      ..addPayment('120.00')
      ..loseResponse = true;
    await _show(tester, ledger, size: const Size(700, 460), scale: 1.35);
    await _open(tester);
    await _press(tester, '冲销');
    await _press(tester, '核对冲销');
    expect(find.text('请填写冲销原因。'), findsOneWidget);
    await tester.enterText(find.byKey(_notes), '  重复登记  ');
    await _press(tester, '核对冲销');
    expect(ledger.writes, isEmpty);
    await _press(tester, '确认冲销');
    final payload = jsonDecode(ledger.writes.single.body);
    expect(payload['reason'], '重复登记');
    expect(payload['payment_id'], 1);
    expect(find.text('登记付款'), findsNothing);
    ledger.reverse = false;
    await _tap(tester, find.byTooltip('关闭'));
    await _press(tester, 'RK-000562');
    expect(find.textContaining('暂无重试权限'), findsOneWidget);
    expect(find.text('重试原冲销'), findsNothing);
    ledger.reverse = true;
    await _press(tester, '刷新');
    await _press(tester, '重试原冲销');
    expect(ledger.writes.last.body, ledger.writes.first.body);
    expect(find.text('已冲销'), findsOneWidget);
    expect(find.textContaining('冲销 · 重复登记'), findsOneWidget);
    expect(find.text('冲销'), findsNothing);
    expect(find.text('登记付款'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('无权限显示重新检查，只读可查历史，版本冲突按新权限撤下付款按钮', (tester) async {
    final ledger = _Ledger()
      ..view = false
      ..pay = false
      ..reverse = false
      ..addPayment('400.00');
    await _show(tester, ledger);
    expect(find.text('暂无查看权限'), findsOneWidget);
    ledger.view = true;
    await _press(tester, '重新检查');
    await _open(tester);
    expect(find.text('付款记录（1）'), findsOneWidget);
    expect(find.text('登记付款'), findsNothing);
    expect(find.text('冲销'), findsNothing);
    ledger.pay = true;
    await _press(tester, '刷新');
    await _reviewBalance(tester);
    ledger.pay = false;
    ledger.rejectNext = 409;
    await _press(tester, '确认登记');
    expect(find.textContaining('verify-5'), findsOneWidget);
    expect(find.text('重试原付款'), findsNothing);
    expect(find.text('登记付款'), findsNothing);
    expect(ledger.writes, hasLength(1));
  });
  testWidgets('唯一入库单冲销后停用，全部入库单仍能按单号核对并重试原冲销', (tester) async {
    final ledger = _Ledger()
      ..addPayment('300.00')
      ..loseResponse = true;
    await _show(tester, ledger);
    await _open(tester);
    await _press(tester, '冲销');
    await tester.enterText(find.byKey(_notes), '重复付款');
    await _press(tester, '核对冲销');
    await _press(tester, '确认冲销');
    expect(find.textContaining('上次冲销结果待核对'), findsOneWidget);
    ledger.voided = true;
    ledger._payments.single['supplier_code'] = 'G001';
    await _tap(tester, find.byTooltip('关闭'));
    await _tap(tester, find.byTooltip('返回'));
    await _press(tester, '刷新');
    expect(find.text('暂无成衣采购账款。'), findsOneWidget);
    await _press(tester, '全部入库单');
    await _tap(tester, find.text('已停用').first);
    await tester.enterText(
      find.byKey(const ValueKey('list-keyword')),
      'FK-000001',
    );
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    expect(ledger.reads.last.queryParameters, {
      'search': 'FK-000001',
      'page': '1',
      'is_void': 'true',
    });
    expect(find.text('锦禾针织厂').hitTestable(), findsOneWidget);
    expect(find.text('付款明细').hitTestable(), findsOneWidget);
    await _press(tester, '付款明细');
    expect(find.text('原单金额'), findsOneWidget);
    expect(find.text('付款时厂家 锦禾针织厂 · G001'), findsOneWidget);
    expect(find.text('登记付款'), findsNothing);
    await _press(tester, '重试原冲销');
    expect(ledger.writes.last.body, ledger.writes.first.body);
    expect(find.text('付款已冲销。'), findsOneWidget);
    expect(find.text('冲销'), findsNothing);
    expect(find.text('登记付款'), findsNothing);
  });
}
