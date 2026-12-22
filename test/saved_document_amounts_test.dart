import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/document_list_columns.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/record_pages.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Future<void> _open(
  WidgetTester tester,
  SalesSection section,
  Map<String, dynamic> document,
) async {
  final receipt = section == SalesSection.receipt;
  final summaries = receipt
      ? ApiPath.receiptsSummariesList
      : ApiPath.salesReturnsSummariesList;
  final lines = receipt
      ? ApiPath.receiptsLinesList
      : ApiPath.salesReturnsLinesList;
  final detail = receipt
      ? ApiPath.receiptsRetrieve(1)
      : ApiPath.salesReturnsRetrieve(1);
  final api = ErpApi(
    client: MockClient((request) async {
      expect(request.method, 'GET');
      final path = request.url.path;
      expect(path, isIn([summaries, lines, detail]));
      final result = path == detail
          ? document
          : {
              'count': path == summaries
                  ? 1
                  : (document['lines'] as List).length,
              'results': [
                {...document, if (path == summaries) 'lines': []},
              ],
            };
      return http.Response.bytes(utf8.encode(jsonEncode(result)), 200);
    }),
  );
  addTearDown(api.close);
  await tester.binding.setSurfaceSize(const Size(960, 640));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: salesTabletTheme,
      home: SalesShell(
        section: section,
        onNavigate: (_) {},
        onScan: null,
        onLogout: null,
        child: WorkspacePages(
          section: section,
          api: api,
          employee: const LoginResult(
            token: 'test',
            employeeId: 1,
            username: '销售',
            expiresAt: '',
          ),
          onNewOrder: () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).first);
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

const _sku = {
  'id': 7,
  'sku_id': 9,
  'style_code': '68017',
  'style_name': '针织衫',
  'color': '蓝',
  'size': 'S',
  'quantity': 3,
  'notes': '已核对',
};

void main() {
  for (final priced in [true, false]) {
    testWidgets('采购入库批次、明细和详情区分零元与${priced ? "有价" : "旧单未定价"}', (tester) async {
      await _open(tester, SalesSection.receipt, {
        'id': 1,
        'code': 'RK-000001',
        if (priced) ...{
          'supplier_id': 4,
          'supplier_name': '云间织造',
          'paid_amount': '12.34',
          'outstanding_amount': '30.47',
        },
        'warehouse_name': '成品仓',
        'received_at': '2026-12-09',
        'operator_name': '仓管',
        'quantity': 4,
        'source_ref': 'SL-4',
        'notes': '验收',
        if (priced) 'total_amount': '42.81',
        'lines': [
          {
            ..._sku,
            if (priced) 'unit_price': '14.27',
            if (priced) 'line_amount': '42.81',
          },
          {
            ..._sku,
            'id': 8,
            'sku_id': 10,
            'size': 'M',
            'quantity': 1,
            'unit_price': '0.00',
            'line_amount': '0.00',
          },
        ],
      });
      final total = priced ? '¥42.81' : '—';
      Finder cell(String text) => find.descendant(
        of: find.byType(SalesRecordText),
        matching: find.text(text),
      );
      expect(find.text('总额').hitTestable(), findsOneWidget);
      // Unlinked legacy receipts also have blank supplier, paid and outstanding cells.
      expect(cell(total).hitTestable(), findsNWidgets(priced ? 1 : 4));
      for (final label in ['厂家', '已付', '未付']) {
        expect(find.text(label).hitTestable(), findsOneWidget);
      }
      if (priced) {
        for (final text in ['云间织造', '¥12.34', '¥30.47']) {
          expect(cell(text).hitTestable(), findsOneWidget);
        }
      }
      await _tap(tester, '明细查询');
      for (final phase in ['明细', '详情']) {
        if (phase == '详情') {
          await _tap(tester, '68017');
          expect(find.text('入库单 RK-000001'), findsOneWidget);
          expect(find.text('入库金额'), findsOneWidget);
          expect(find.text(total), findsNWidgets(priced ? 2 : 4));
          if (priced) {
            for (final text in ['云间织造', '¥12.34', '¥30.47']) {
              expect(find.text(text), findsOneWidget);
            }
          }
        }
        expect(find.text('单价').hitTestable(), findsOneWidget);
        expect(find.text('小计').hitTestable(), findsOneWidget);
        expect(find.text('¥0.00').hitTestable(), findsNWidgets(2));
        if (priced) {
          expect(cell('¥14.27').hitTestable(), findsOneWidget);
          expect(cell('¥42.81').hitTestable(), findsOneWidget);
        } else {
          expect(cell('—').hitTestable(), findsNWidgets(phase == '详情' ? 2 : 4));
        }
      }
    });
  }

  testWidgets('销售退货批次用整单金额，明细与详情按已保存单价显示色码及特殊货品小计', (tester) async {
    await _open(tester, SalesSection.returns, {
      'id': 1,
      'code': 'TH-000001',
      'warehouse_name': '成品仓',
      'posted_at': '2026-12-09',
      'posted_by_name': '销售',
      'customer_id': 3,
      'customer_name': '样衣客户',
      'quantity': 5,
      'amount': '43.03',
      'lines': [
        {..._sku, 'unit_price': '14.27'},
        {'style_name': '衣架', 'unit_price': '0.11', 'quantity': 2},
      ],
    });
    expect(find.text('¥43.03').hitTestable(), findsOneWidget);
    await _tap(tester, '明细查询');
    void expectRows() {
      for (final text in ['单价', '小计', '¥14.27', '¥42.81', '¥0.11', '¥0.22']) {
        expect(find.text(text).hitTestable(), findsOneWidget);
      }
    }

    expectRows();
    await _tap(tester, '衣架');
    expect(find.text('退货单 TH-000001'), findsOneWidget);
    expect(find.text('¥43.03'), findsOneWidget);
    expectRows();
  });

  test('特殊货品小计按有符号的分精确计算', () {
    expect(salesLineAmount('-0.11', 3), '-0.33');
    expect(salesLineAmount('99999999.99', 99999999), '9999999899000000.01');
  });
}
