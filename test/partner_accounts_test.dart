import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/partner_accounts.dart';
import 'package:garment_erp_android/sales_theme.dart';

CustomerReceivable _customer(int id, String net) => CustomerReceivable(
  id: id,
  code: 'C$id',
  name: '门店$id',
  receivableAmount: net,
);

SupplierBalanceRead _supplier(int id, String total, String paid, String due) =>
    SupplierBalanceRead(
      supplierId: id,
      supplierCode: 'G$id',
      supplierName: '制衣厂$id',
      receiptCount: 1,
      totalAmount: total,
      paidAmount: paid,
      outstandingAmount: due,
    );

Future<void> _show(WidgetTester tester, Widget list, {double scale = 1}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: salesTabletTheme,
      home: Scaffold(
        body: MediaQuery.withClampedTextScaling(
          minScaleFactor: scale,
          maxScaleFactor: scale,
          child: list,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void _total(String label, String amount) {
  final pattern = RegExp('$label\\s*¥${RegExp.escape(amount)}');
  expect(find.textContaining(pattern, findRichText: true), findsOneWidget);
}

void main() {
  testWidgets('客户待收与结余独立合计，翻页和搜索只汇总当前结果', (tester) async {
    int? opened;
    await _show(
      tester,
      CustomerBalanceList(
        revision: 0,
        onOpen: (row) => opened = row.id,
        onRefresh: () {},
        load: (query, page) async {
          final rows = query.isNotEmpty
              ? [_customer(2, '-6.20')]
              : page == 1
              ? [
                  _customer(1, '1000.09'),
                  _customer(2, '-6.20'),
                  _customer(3, '0.01'),
                ]
              : [_customer(4, '20.00')];
          return (
            items: rows,
            count: query.isEmpty ? 4 : 1,
            hasNext: query.isEmpty && page == 1,
          );
        },
      ),
    );
    _total('待收款', '1,000.10');
    _total('客户结余', '6.20');
    await tester.tap(find.text('下一页'));
    await tester.pumpAndSettle();
    _total('待收款', '20.00');
    _total('客户结余', '0.00');
    await tester.enterText(find.byKey(const ValueKey('list-keyword')), 'C2');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    _total('待收款', '0.00');
    _total('客户结余', '6.20');
    expect(find.text('核销'), findsNothing);
    await tester.tap(find.text('查看'));
    expect(opened, 2);
  });

  testWidgets('供应商账款放大字号后金额完整，明细、全部入库单与刷新可直接点选', (tester) async {
    await tester.binding.setSurfaceSize(const Size(740, 520));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final events = <String>[];
    final rows = [
      _supplier(1, '12345678.91', '1234567.80', '11111111.11'),
      _supplier(2, '0.20', '0.10', '0.10'),
    ];
    await _show(
      tester,
      SupplierBalanceList(
        revision: 0,
        onOpen: (row) => events.add(row.supplierCode),
        onRefresh: () => events.add('refresh'),
        onAllReceipts: () => events.add('receipts'),
        load: (_, _) async => (items: rows, count: rows.length, hasNext: false),
      ),
      scale: 1.6,
    );
    _total('应付', '12,345,679.11');
    _total('已付', '1,234,567.90');
    _total('未付', '11,111,111.21');
    for (final amount in [
      '¥12,345,678.91',
      '¥1,234,567.80',
      '¥11,111,111.11',
    ]) {
      final text = find.text(amount).hitTestable();
      expect(text, findsOneWidget);
      expect(
        tester.renderObject<RenderParagraph>(text).didExceedMaxLines,
        isFalse,
      );
    }
    await tester.tap(find.text('查看明细').first);
    await tester.tap(find.text('全部入库单'));
    await tester.tap(find.text('刷新'));
    expect(events, ['G1', 'receipts', 'refresh']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('缺少金额时保留可读行，隐藏不完整的本页合计', (tester) async {
    for (final list in [
      CustomerBalanceList(
        revision: 0,
        onOpen: (_) {},
        onRefresh: () {},
        load: (_, _) async => (
          items: [_customer(1, '8.80'), _customer(2, '')],
          count: 2,
          hasNext: false,
        ),
      ),
      SupplierBalanceList(
        revision: 0,
        onOpen: (_) {},
        onRefresh: () {},
        load: (_, _) async => (
          items: [_supplier(1, '8.80', '5.00', '')],
          count: 1,
          hasNext: false,
        ),
      ),
    ]) {
      await _show(tester, list);
      expect(find.text('¥8.80'), findsOneWidget);
      expect(find.text('—'), findsWidgets);
      expect(find.text('¥0.00'), findsNothing);
      expect(find.text('本页合计'), findsNothing);
    }
  });
}
