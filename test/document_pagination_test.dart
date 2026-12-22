import 'dart:convert';

import 'package:flutter/material.dart';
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
  for (final legacy in [false, true]) {
    testWidgets(
      legacy ? '旧接口单张 51 行按 25 行分段并复用已取得的单据' : '订单摘要与 51 行明细独立分页，返回保留当前页',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(960, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final lines = List.generate(
          51,
          (i) => OrderLineRead(
            id: i + 1,
            skuId: i + 1,
            styleCode: 'K${i + 1}',
            styleName: '针织',
            color: '红',
            size: 'M',
            quantity: 1,
            unitPrice: '10.00',
            sent: 0,
          ).toJson(),
        );
        final summary = const OrderRead(
          id: 3,
          code: 'DH-000003',
          customerName: '青禾门店',
          confirmedAt: '2026-11-20',
          lines: [],
        ).toJson();
        final full = {...summary, 'lines': lines};
        final requests = <Uri>[];
        const source = ApiPath.ordersList;
        const summariesPath = ApiPath.ordersSummariesList;
        const linesPath = ApiPath.ordersLinesList;
        final api = ErpApi(
          client: MockClient((request) async {
            final uri = request.url;
            requests.add(uri);
            http.Response json(Object object) =>
                http.Response.bytes(utf8.encode(jsonEncode(object)), 200);
            if (uri.path == ApiPath.ordersRetrieve(3)) return json(full);
            if (legacy &&
                (uri.path == summariesPath || uri.path == linesPath)) {
              return http.Response('{"detail":"Not found"}', 404);
            }
            if (legacy && uri.path == source) {
              return json({
                'count': 1,
                'results': [full],
              });
            }
            if (!legacy && uri.path == summariesPath) {
              return json({
                'count': 1,
                'results': [
                  {
                    ...summary,
                    'ordered_quantity': 51,
                    'sent_quantity': 0,
                    'total_amount': '510.00',
                  },
                ],
              });
            }
            if (!legacy && uri.path == linesPath) {
              final page = int.parse(uri.queryParameters['page']!);
              final slice = lines.skip((page - 1) * 25).take(25);
              return json({
                'count': 51,
                'next': page < 3 ? '?page=${page + 1}' : null,
                'results': [
                  for (final line in slice)
                    {
                      ...summary,
                      'lines': [line],
                    },
                ],
              });
            }
            fail('意外请求 $uri');
          }),
        );
        addTearDown(api.close);
        await tester.pumpWidget(
          MaterialApp(
            theme: salesTabletTheme,
            home: Scaffold(
              body: WorkspaceDetails(
                section: SalesSection.orders,
                child: WorkspacePages(
                  section: SalesSection.orders,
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
          ),
        );
        await tester.pumpAndSettle();
        Future<void> tap(Finder finder) async {
          await tester.ensureVisible(finder);
          await tester.tap(finder);
          await tester.pumpAndSettle();
        }

        expect(requests.map((uri) => uri.path), [
          summariesPath,
          if (legacy) source,
        ]);
        expect(find.text('共 1 张单据'), findsOneWidget);
        expect(find.text('第 1 / 1 页'), findsOneWidget);
        final footer = find.byType(SalesListFooter);
        final next = find.widgetWithText(TextButton, '下一页');
        expect(tester.getTopRight(next).dx, tester.getTopRight(footer).dx - 12);
        expect(tester.widget<TextButton>(next).onPressed, isNull);
        expect(find.text('51'), findsWidgets);
        expect(find.text('¥510.00'), findsOneWidget);
        await tap(find.text('明细查询'));
        expect(requests.where((u) => u.path == linesPath), hasLength(1));
        final firstPageRequests = requests.length;
        void expectPage(int page, int count) {
          expect(
            find.text(legacy ? '单据第 1 / 1 页 · 明细第 $page/3 段' : '第 $page / 3 页'),
            findsOneWidget,
          );
          expect(
            find.text(
              legacy ? '共 1 张单据 · 本页 $count 行明细' : '共 51 行明细 · 本页 $count 行',
            ),
            findsOneWidget,
          );
          expect(find.text('K${1 + (page - 1) * 25}'), findsOneWidget);
        }

        expectPage(1, 25);
        await tap(find.text('下一页'));
        expectPage(2, 25);
        final secondPageRequests = requests.length;
        await tap(find.text('全部列'));
        await tap(find.text('常用列'));
        expect(requests.length, secondPageRequests);
        expectPage(2, 25);
        await tap(find.text('下一页'));
        expectPage(3, 1);
        expect(
          tester
              .widget<TextButton>(find.widgetWithText(TextButton, '下一页'))
              .onPressed,
          isNull,
        );
        await tap(find.text('K51'));
        expect(requests.last.path, ApiPath.ordersRetrieve(3));
        expect(find.text('订货单 DH-000003'), findsOneWidget);
        expect(find.text('51 / 0 件'), findsOneWidget);
        final afterRetrieve = requests.length;
        await tap(find.byTooltip('返回'));
        expectPage(3, 1);
        expect(requests.length, afterRetrieve);
        await tap(find.text('上一页'));
        expectPage(2, 25);
        if (legacy) {
          expect(requests.length, firstPageRequests + 1);
          expect(requests.where((uri) => uri.path == source), hasLength(2));
        } else {
          expect(
            requests
                .where((uri) => uri.path == linesPath)
                .map((uri) => uri.queryParameters['page']),
            ['1', '2', '3', '2'],
          );
          expect(requests.where((uri) => uri.path == source), isEmpty);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }
}
