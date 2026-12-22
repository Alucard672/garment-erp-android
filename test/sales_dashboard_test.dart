import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/sales_dashboard.dart';
import 'package:garment_erp_android/sales_theme.dart';

void main() {
  for (final scale in [1.0, 1.6]) {
    testWidgets('首页交期切换、热销详情、趋势与指标跳转 $scale', (tester) async {
      tester.view.physicalSize = const Size(830, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      HomeQueue queue(String date, int id) => HomeQueue(
        orders: 1,
        quantity: 6,
        rows: [
          HomeRecord(
            documentId: id,
            code: 'DH-00000$id',
            customer: '门店名称很长的客户名称测试$id',
            date: date,
            quantity: 6,
          ),
        ],
      );
      final board = SalesDashboard(
        days: [
          for (var i = 1; i <= 14; i++)
            HomeDay(
              date: '2026-12-${i.toString().padLeft(2, '0')}',
              ordered: i,
              sent: i * 2,
              orders: 1,
              shipments: 2,
            ),
        ],
        canViewStyles: true,
        canShip: true,
        styles: const [
          HomeStyle(
            styleId: 1,
            code: 'YS-012501',
            name: '针织毛衣长款开衫',
            hasImage: false,
            quantity: 56,
          ),
        ],
        overdue: queue('2026-12-11', 1),
        today: queue('2026-12-14', 2),
        tomorrow: queue('2026-12-15', 3),
      );
      HomeList? selected;
      int? order, style;
      await tester.pumpWidget(
        MaterialApp(
          theme: salesTabletTheme,
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: SingleChildScrollView(
                child: SalesBoard(
                  data: board,
                  resume: null,
                  onList: (kind) => selected = kind,
                  onDue: (row) => order = row.documentId,
                  onStyle: (row) => style = row.styleId,
                  photo: (_) => const Icon(Icons.checkroom),
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('逾期 3 天'), findsOneWidget);
      Future<void> tap(String label) async {
        final item = find.text(label);
        await tester.ensureVisible(item);
        await tester.pumpAndSettle();
        await tester.tap(item);
        await tester.pumpAndSettle();
      }

      await tap('今日发货 · 2 单');
      expect(selected, HomeList.shipments);
      await tap('今天');
      expect(find.text('逾期 3 天'), findsNothing);
      await tap('配货 ›');
      expect(order, 2);
      await tap('YS-012501');
      expect(style, 1);
      await tap('近 14 天');
      expect(find.text('12/01'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
