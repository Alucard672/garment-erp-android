import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/customer_receipts.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const _employee = LoginResult(
  token: 'test',
  employeeId: 7,
  username: '店员',
  expiresAt: '',
);
const _due = {
  'id': 1,
  'code': 'C1',
  'name': '青禾门店',
  'receivable_amount': '70.00',
};
const _credit = {
  'id': 2,
  'code': 'C2',
  'name': '南街门店',
  'receivable_amount': '-9.00',
};

class _Ledger {
  var listReads = 0;
  final writes = <Map<String, dynamic>>[];

  Future<http.Response> handle(http.Request request) async {
    final path = request.url.path;
    final Map<String, dynamic> body;
    if (request.method == 'POST') {
      expect(path, ApiPath.customersRecordReceipt(1));
      writes.add(jsonDecode(request.body) as Map<String, dynamic>);
      body = {
        ...writes.last,
        'id': 31,
        'code': 'SK-31',
        'customer_id': 1,
        'received_at': '2026-12-10T09:00:00Z',
        'recorded_by_name': '店员',
      };
    } else if (path == ApiPath.customersReceivablesList) {
      listReads++;
      final rows = [if (writes.isEmpty) _due, _credit];
      body = {'results': rows, 'count': rows.length};
    } else if (path == ApiPath.customersReceivableDetail(2)) {
      body = {..._credit, 'return_amount': '9.00', 'shipments': []};
    } else if (path == ApiPath.customersReceivableDetail(1)) {
      body = {
        ..._due,
        'return_amount': '10.00',
        'shipments': [
          {
            'id': 12,
            'code': 'FH-12',
            'order_code': 'DH-9',
            'posted_at': '2026-12-08T09:00:00Z',
            'receivable_amount': '80.00',
            'settled_amount': '0.00',
            'outstanding_amount': '80.00',
          },
        ],
      };
    } else {
      throw StateError('Unexpected request $path');
    }
    return http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      request.method == 'POST' ? 201 : 200,
      headers: {'Content-Type': 'application/json; charset=utf-8'},
    );
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  late _Ledger ledger;
  late ErpApi api;
  setUp(() {
    final oldPrefs = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = oldPrefs);
    ledger = _Ledger();
    api = ErpApi(client: MockClient(ledger.handle));
    addTearDown(api.close);
  });

  testWidgets('客户账款在工作区查看结余，按净欠款核销并自动刷新列表', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const section = SalesSection.customerReceivables;
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: SalesShell(
          section: section,
          onNavigate: (_) {},
          onLogout: null,
          onScan: null,
          child: WorkspacePages(
            section: section,
            api: api,
            employee: _employee,
            onNewOrder: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text('南街门店'));
    expect(find.text('客户账款明细'), findsOneWidget);
    expect(find.textContaining(RegExp(r'客户结余\s*¥9\.00')), findsOneWidget);
    expect(find.text('确认核销'), findsNothing);
    expect(find.text('实收（元）'), findsNothing);
    await _tap(tester, find.byTooltip('返回'));
    expect(ledger.writes, isEmpty);

    await _tap(tester, find.text('青禾门店'));
    await _tap(tester, find.text('FH-12'));
    expect(find.text('核销合计 ¥70.00'), findsOneWidget);
    await _tap(tester, find.byTooltip('返回'));
    await _tap(tester, find.text('继续编辑'));
    expect(
      tester
          .widget<TextField>(find.widgetWithText(TextField, '实收（元）'))
          .controller!
          .text,
      '70.00',
    );
    expect(ledger.writes, isEmpty);
    await _tap(tester, find.text('收款方式'));
    await _tap(tester, find.text('现金').last);
    final before = ledger.listReads;
    await _tap(tester, find.text('确认核销'));
    expect(ledger.writes.single['amount'], '70.00');
    expect(ledger.writes.single['allocations'], [
      {'shipment_id': 12, 'amount': '70.00'},
    ]);
    expect(ledger.listReads, before + 1);
    expect(find.text('客户账款明细'), findsNothing);
    expect(find.text('青禾门店'), findsNothing);
    expect(find.text('南街门店'), findsOneWidget);
    expect(find.text('收款单 SK-31 已核销 ¥70.00。'), findsOneWidget);
  });

  testWidgets('开单内加入本单只回填选中的核销额，不单独登记收款', (tester) async {
    List<ReceiptAllocation>? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => openCustomerReceipt(
                context,
                api,
                _employee,
                1,
                selected: const [],
                onSelected: (rows) => selected = rows,
              ),
              child: const Text('选择旧单'),
            ),
          ),
        ),
      ),
    );
    await _tap(tester, find.text('选择旧单'));
    expect(find.text('实收（元）'), findsNothing);
    await _tap(tester, find.text('FH-12'));
    expect(find.text('并入本单 ¥70.00'), findsOneWidget);
    await _tap(tester, find.text('加入本单'));
    expect(selected!.single.shipmentId, 12);
    expect(selected!.single.amount, '70.00');
    expect(ledger.writes, isEmpty);
    expect(find.text('选择旧单'), findsOneWidget);
  });
}
