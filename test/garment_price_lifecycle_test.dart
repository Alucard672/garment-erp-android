import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const _rows = [
  {'sku_id': 81, 'quantity': 2, 'unit_price': '128.00', 'notes': '分色包装'},
  {'sku_id': 82, 'quantity': 3, 'unit_price': '18.25', 'notes': ''},
];

Finder _field(String hint) => find.byWidgetPredicate(
  (w) => w is TextField && w.decoration?.hintText == hint,
);

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _changePrice(WidgetTester tester, String value) async {
  final field = _field('采购单价').first;
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pumpAndSettle();
  final hide = find.byTooltip('收起键盘');
  if (hide.evaluate().isNotEmpty) await _tap(tester, hide);
}

Future<List<http.Request>> _open(
  WidgetTester tester, {
  bool copy = false,
  bool retry = false,
  bool canPay = true,
  bool failRetryProbe = false,
}) async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
  await tester.binding.setSurfaceSize(Size(copy ? 1280 : 960, 640));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final writes = <http.Request>[];
  var probes = 0;
  const form = {
    'warehouse_id': 2,
    'source_ref': 'CG-000561',
    'business_date': '2026-12-13',
    'revision': 4,
    'lines': _rows,
    'notes': '',
  };
  final detail = {
    ...form,
    if (copy) ...{
      'supplier_id': 4,
      'supplier_name': '青禾纺织',
      'paid_amount': '80.00',
      'outstanding_amount': '230.75',
    },
    'id': 3,
    'code': 'RK-000561',
    'warehouse_name': '成衣仓',
    'received_at': '2026-12-13',
    'total_amount': '310.75',
    'is_void': copy,
    'can_copy': copy,
    'can_edit': !copy,
    'lines': [
      for (final (index, row) in _rows.indexed)
        {
          ...row,
          'id': index + 1,
          'style_id': 8,
          'style_code': '68026',
          'style_name': '圆领针织衫',
          'color': '燕麦',
          'size': index == 0 ? 'M' : 'L',
          'line_amount': index == 0 ? '256.00' : '54.75',
        },
    ],
  };
  final api = ErpApi(
    client: MockClient((request) async {
      final path = request.url.path;
      if (request.method != 'GET') {
        writes.add(request);
        if (retry && writes.length == 1) {
          throw http.ClientException('connection lost');
        }
        return http.Response('{"id": 3}', copy ? 201 : 200);
      }
      if (path == ApiPath.garmentPayablesCapabilitiesRetrieve &&
          failRetryProbe &&
          ++probes == 2) {
        return http.Response('{}', 404);
      }
      final data = switch (path) {
        ApiPath.garmentPayablesCapabilitiesRetrieve => {
          'can_view': true,
          'can_pay': canPay,
          'can_reverse': true,
        },
        ApiPath.receiptsSummariesList || ApiPath.receiptsList => {
          'count': 1,
          'results': [
            {...detail, 'quantity': 5, 'lines': []},
          ],
        },
        _ when path == ApiPath.receiptsRetrieve(3) => detail,
        _ when path == ApiPath.receiptsCopyTemplateRetrieve(3) => {
          ...form,
          if (copy) 'supplier_id': 4,
        },
        _ => {'count': 0, 'results': []},
      };
      return http.Response.bytes(utf8.encode(jsonEncode(data)), 200);
    }),
  );
  addTearDown(api.close);
  await tester.pumpWidget(
    MaterialApp(
      theme: salesTabletTheme,
      home: SalesShell(
        section: SalesSection.receipt,
        onScan: null,
        onLogout: null,
        onNavigate: (_) {},
        child: WorkspacePages(
          api: api,
          section: SalesSection.receipt,
          employee: const LoginResult(
            token: 'test',
            employeeId: 1,
            username: 'warehouse',
            expiresAt: '2099-01-01',
          ),
          onNewOrder: () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.text('¥310.75'), findsOneWidget);
  if (copy) {
    await _tap(tester, find.byTooltip('RK-000561 单据操作'));
    await _tap(tester, find.text('复制开新单'));
  } else {
    await _tap(tester, find.text('RK-000561'));
    expect(find.text('¥128.00'), findsOneWidget);
    expect(find.text('¥54.75'), findsOneWidget);
    await _tap(tester, find.text('编辑'));
  }
  expect(
    tester.widgetList<TextField>(_field('采购单价')).map((w) => w.controller!.text),
    ['128.00', '18.25'],
  );
  expect(find.text('¥310.75'), findsNWidgets(copy ? 2 : 1));
  return writes;
}

Map<String, dynamic> _body(http.Request request, {bool copy = false}) {
  expect(request.method, copy ? 'POST' : 'PUT');
  expect(
    request.url.path,
    copy ? ApiPath.receiptsCreate : ApiPath.receiptsUpdate(3),
  );
  final body = jsonDecode(request.body) as Map<String, dynamic>;
  expect(body.containsKey('total_amount'), isFalse);
  if (copy) {
    expect(body.containsKey('revision'), isFalse);
    expect(body['request_key'], isNotEmpty);
  } else {
    expect(body['revision'], 4);
    expect(body.containsKey('request_key'), isFalse);
  }
  return body;
}

void main() {
  testWidgets('编辑入库单带回原价，只调一行时小计与合计即时更新，保存保留其他行', (tester) async {
    final writes = await _open(tester);
    await _changePrice(tester, '130.6');
    expect(find.text('261.20'), findsOneWidget);
    expect(find.text('¥315.95'), findsOneWidget);
    await _tap(tester, find.text('保存'));
    expect(_body(writes.single)['lines'], [
      {..._rows[0], 'unit_price': '130.60'},
      _rows[1],
    ]);
  });

  testWidgets('只改件数时沿用原价，按新数量重算后保存', (tester) async {
    final writes = await _open(tester);
    await tester.enterText(_field('入库件数').first, '4');
    await tester.pumpAndSettle();
    expect(find.text('¥566.75'), findsOneWidget);
    await _tap(tester, find.text('保存'));
    expect(_body(writes.single)['lines'], [
      {..._rows[0], 'quantity': 4},
      _rows[1],
    ]);
  });

  testWidgets('错误单价不能被当作清价，合法的零元单价可以保存', (tester) async {
    final writes = await _open(tester);
    await _changePrice(tester, '12.345');
    await _tap(tester, find.text('保存'));
    expect(writes, isEmpty);
    await _changePrice(tester, '0');
    await _tap(tester, find.text('保存'));
    expect(_body(writes.single)['lines'], [
      {..._rows[0], 'unit_price': '0.00'},
      _rows[1],
    ]);
  });

  testWidgets('清除已有采购单价显示未知金额，修改和网络重试都明确发送 null', (tester) async {
    final writes = await _open(tester, retry: true);
    await _changePrice(tester, '');
    expect(find.text('未填单价'), findsOneWidget);
    expect(find.text('¥310.75'), findsNothing);
    await _tap(tester, find.text('保存'));
    expect(_body(writes.single)['lines'], [
      {..._rows[0], 'unit_price': null},
      _rows[1],
    ]);
    await _tap(tester, find.text('重试提交'));
    expect(writes, hasLength(2));
    expect(_body(writes.last), _body(writes.first));
  });

  testWidgets('仅修改单价触发离开确认，恢复原价后返回不再询问', (tester) async {
    final writes = await _open(tester);
    await _changePrice(tester, '0.00');
    expect(find.text('¥54.75'), findsOneWidget);
    await _tap(tester, find.text('返回'));
    expect(find.text('放弃未保存的修改？'), findsOneWidget);
    await _tap(tester, find.text('继续编辑'));
    await _changePrice(tester, '128.00');
    await _tap(tester, find.text('返回'));
    expect(find.text('放弃未保存的修改？'), findsNothing);
    expect(find.text('编辑'), findsOneWidget);
    expect(writes, isEmpty);
  });

  testWidgets('复制停用入库单沿用原明细单价并使用新来源单号和提交编号', (tester) async {
    final writes = await _open(tester, copy: true);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'CG-000561'),
      'CG-000562',
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text('保存'));
    final body = _body(writes.single, copy: true);
    expect(body['supplier_id'], 4);
    expect(body.containsKey('paid_amount'), isFalse);
    expect(body.containsKey('payment_method'), isFalse);
    expect(body['source_ref'], 'CG-000562');
    expect(body['lines'], _rows);
  });

  testWidgets('仅有入库权限可以全额挂账，不能随单登记付款', (tester) async {
    final writes = await _open(tester, copy: true, canPay: false);
    expect(find.text('本次实付'), findsNothing);
    expect(find.textContaining('全额记入厂家应付'), findsOneWidget);
    await _tap(tester, find.text('保存'));
    final body = _body(writes.single, copy: true);
    expect(body['supplier_id'], 4);
    expect(body.containsKey('paid_amount'), isFalse);
    expect(body.containsKey('payment_method'), isFalse);
  });

  testWidgets('实付金额随改量核对，丢失响应后先确认服务支持厂家账款，再原样重试', (tester) async {
    final writes = await _open(
      tester,
      copy: true,
      retry: true,
      failRetryProbe: true,
    );
    final amount = find.byKey(const ValueKey('receipt-paid-amount'));
    await tester.enterText(amount, '25.25');
    await _tap(tester, find.text('现金'));
    await tester.enterText(_field('入库件数').first, '4');
    await tester.pumpAndSettle();
    expect(find.text('¥541.50'), findsOneWidget);
    await _tap(tester, find.text('保存'));
    final body = _body(writes.single, copy: true);
    expect(body['paid_amount'], '25.25');
    expect(body['payment_method'], 'cash');
    await _tap(tester, find.text('重试提交'));
    expect(writes, hasLength(1));
    await _tap(tester, find.text('重试提交'));
    expect(writes, hasLength(2));
    expect(_body(writes.last, copy: true), body);
  });
}
