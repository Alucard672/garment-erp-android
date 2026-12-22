import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/record_pages.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  for (final allowed in [true, false, null]) {
    testWidgets('订货批次按接口授权显示成本与利润，固定客户及左侧列 · $allowed', (tester) async {
      await tester.runAsync(() async {
        final fonts = FontLoader('Noto Sans SC')
          ..addFont(rootBundle.load('assets/fonts/NotoSansSC-VF.ttf'));
        await fonts.load();
      });
      await tester.binding.setSurfaceSize(const Size(960, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final api = ErpApi(
        client: MockClient((request) async {
          if (request.url.path != ApiPath.ordersSummariesList) {
            return http.Response('{"count":0,"results":[]}', 200);
          }
          final row = {
            'id': 42,
            'code': 'DH-000042',
            'customer_code': '601',
            'customer_name': '门店',
            'confirmed_at': '2026-12-14T08:30:00+08:00',
            'summary_due_date': '2026-12-20',
            'clerk_name': '张三', 'order_type': 'replenishment',
            'ordered_quantity': 33, 'sent_quantity': 11,
            'total_amount': '3960.00', 'paid_amount': '300.00', 'lines': [],
            'can_view_order_costs': ?allowed,
            // An absent or negative grant must hide even an unexpected response value.
            'cost_amount': '4180.00', 'profit_amount': '-220.00',
          };
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'count': 2,
                'results': [
                  row,
                  {
                    ...row,
                    'id': 43,
                    'code': 'DH-000043',
                    'is_modified': true,
                    'cost_amount': null,
                    'profit_amount': null,
                    'multiple_due_dates': true,
                  },
                ],
              }),
            ),
            200,
          );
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
            child: WorkspacePages(
              section: SalesSection.orders,
              api: api,
              employee: LoginResult(
                token: 'test',
                employeeId: 2,
                username: allowed == true ? '主管' : 'admin',
                expiresAt: '2099-01-01',
              ),
              onNewOrder: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      SalesGrid grid() => tester.widget<SalesGrid>(find.byType(SalesGrid));
      expect(grid().columns.map((col) => col.title), [
        '序号',
        '类型',
        '批次',
        '订货日期',
        '交货日期',
        '编号+客户',
        '业务员',
        '已发',
        '未发',
        '总额',
        '已付',
        if (allowed == true) ...['成本', '利润'],
      ]);
      for (final label in [
        '补单',
        '601 门店',
        '张三',
        '11',
        '22',
        '¥3960.00',
        '¥300.00',
      ]) {
        expect(find.text(label), findsNWidgets(2));
      }
      expect(find.text('分款交期'), findsOneWidget);
      void checkCosts() {
        for (final text in ['成本', '利润', '¥4180.00', '¥-220.00']) {
          expect(
            find.text(text),
            allowed == true ? findsOneWidget : findsNothing,
          );
        }
      }

      checkCosts();
      final fixed = [
        '序号',
        '类型',
        '批次',
        '订货日期',
        '交货日期',
        '编号+客户',
        'DH-000042',
        '601 门店',
      ];
      final positions = {
        for (final title in fixed)
          title: tester.getCenter(find.text(title).first),
      };
      final before = tester.getCenter(find.text('业务员')).dx;
      await tester.drag(find.text('张三').first, const Offset(-470, 0));
      await tester.pumpAndSettle();
      for (final title in fixed) {
        expect(tester.getCenter(find.text(title).first), positions[title]);
      }
      expect(tester.getCenter(find.text('业务员')).dx, lessThan(before));
      expect(
        find.text(allowed == true ? '¥-220.00' : '¥300.00').first.hitTestable(),
        findsOneWidget,
      );
      await tester.tap(find.text('全部列'));
      await tester.pumpAndSettle();
      checkCosts();
      expect(find.text('分享'), findsNothing);
      expect(find.text('改动'), findsNothing);
      expect(find.text('已修改'), findsWidgets);
      expect(
        tester.widget<Text>(find.text('DH-000043')).style!.color,
        salesPrimary,
      );
      expect(
        tester.widget<Text>(find.text('DH-000042')).style!.color,
        isNot(salesErrorInk),
      );
      expect(find.text('33'), findsNWidgets(2));
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      for (final text in ['DH-000042', '2026-12-14', '2026-12-20', '编号+客户']) {
        final paragraph = tester.renderObject<RenderParagraph>(
          find.text(text).first,
        );
        expect(paragraph.didExceedMaxLines, isFalse, reason: text);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
