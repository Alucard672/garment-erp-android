import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/dispatch_due_date.dart';
import 'package:garment_erp_android/dispatch_workbench.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  testWidgets('交期以中国业务日期换色，覆盖逾期、当日和每段端点', (tester) async {
    final now = DateTime.utc(2026, 11, 24, 16, 30);
    const colors = {
      '2026-11-24': Color(0xff68726e),
      '2026-11-25': salesInk,
      '2026-11-28': salesInk,
      '2026-11-29': Color(0xff245ca3),
      '2026-12-01': Color(0xff245ca3),
      '2026-12-02': Color(0xff805900),
      '2026-12-04': Color(0xff805900),
      '2026-12-05': salesErrorInk,
    };
    await tester.pumpWidget(
      MaterialApp(
        home: Column(
          children: [
            for (final date in colors.keys) DispatchDueDate(date, now: now),
            DispatchDueDate(null, now: now, orderType: OrderType.replenishment),
            DispatchDueDate('', now: now, orderType: OrderType.replenishment),
            DispatchDueDate(
              '2026-11-21',
              now: now,
              orderType: OrderType.regular,
            ),
            DispatchDueDate(
              '2026-11-26',
              now: now,
              orderType: OrderType.replenishment,
            ),
            DispatchDueDate(
              '2026-12-03',
              now: now,
              orderType: OrderType.sample,
            ),
          ],
        ),
      ),
    );
    for (final entry in colors.entries) {
      expect(
        tester.widget<Text>(find.text(entry.key)).style?.color,
        entry.value,
        reason: entry.key,
      );
    }
    final contrast =
        1.05 / (DispatchDueColors.sevenToNineDays.computeLuminance() + .05);
    expect(contrast, greaterThanOrEqualTo(4.5));
    for (final (date, days) in [
      ('2026-12-02', 7),
      ('2026-12-04', 9),
      ('2026-12-05', 10),
    ]) {
      final description = '交期 $date，距交期 $days 天';
      expect(find.byTooltip(description), findsOneWidget);
      expect(tester.widget<Text>(find.text(date)).semanticsLabel, description);
    }
    expect(find.text('—'), findsNothing);
    expect(
      tester.widget<Text>(find.text('2026-11-21')).style?.color,
      salesErrorInk,
    );
    final chip = tester.widget<DecoratedBox>(
      find
          .ancestor(
            of: find.text('2026-11-21'),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect((chip.decoration as BoxDecoration).color, const Color(0xfffce8e6));
    expect(tester.widget<Text>(find.text('2026-11-26')).style?.color, salesInk);
    expect(
      tester.widget<Text>(find.text('2026-12-03')).style?.color,
      const Color(0xff805900),
    );
  });

  testWidgets('客户与款号明细并排显示订货日和交期，按交期重查所有页', (tester) async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    await tester.binding.setSurfaceSize(const Size(1512, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final requests = <Uri>[];
    final api = ErpApi(
      client: MockClient((request) async {
        final uri = request.url;
        final isGroups = uri.path == ApiPath.dispatchGroupsList;
        final page = int.parse(uri.queryParameters['page']!);
        final lateFirst = uri.queryParameters['ordering'] == '-due_date';
        final later = (page == 1) == lateFirst;
        if (!isGroups) requests.add(uri);
        final json = isGroups
            ? {
                'count': 1,
                'results': [
                  {
                    'key': '1',
                    'title': '演示分组',
                    'subtitle': '',
                    'ordered': 2,
                    'sent': 0,
                    'pending': 2,
                    'line_count': 2,
                    'nearest_due_date': '2026-12-01',
                  },
                ],
              }
            : {
                'count': 2,
                'next': page == 1 ? '/page2' : null,
                'colors': [],
                'results': [
                  {
                    'order_line_id': later ? 2 : 1,
                    'order_id': 1,
                    'order_code': 'DH-1',
                    'customer_id': 1,
                    'customer_name': '客户甲',
                    'order_date': '2026-11-20',
                    'due_date': later ? '2026-12-05' : '2026-12-01',
                    'style_code': 'A001',
                    'style_name': '样衣',
                    'color': '红',
                    'size': 'M',
                    'quantity': 1,
                    'sent': 0,
                    'pending': 1,
                    'unit_price': '10.00',
                    'notes': '',
                  },
                ],
              };
        return http.Response.bytes(utf8.encode(jsonEncode(json)), 200);
      }),
    );
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: DispatchWorkbench(
            api: api,
            employee: const LoginResult(
              token: 't',
              employeeId: 2,
              username: 'tester',
              expiresAt: '',
            ),
            checkout: (_, _, _) async => null,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final sort = find.byKey(const ValueKey('dispatch-sort-due'));
    for (final dimension in ['batch', 'customer', 'style']) {
      await tester.tap(find.byKey(ValueKey('dispatch-$dimension')));
      await tester.pumpAndSettle();
      final start = requests.last.queryParameters;
      expect(start['dimension'], dimension);
      expect(start['ordering'], 'due_date');
      if (dimension != 'batch') {
        expect(
          tester.getCenter(find.text('订货日期')).dx,
          lessThan(tester.getCenter(sort).dx),
        );
      }
      await tester.tap(find.byTooltip('下一页'));
      await tester.pumpAndSettle();
      expect(requests.last.queryParameters['page'], '2');
      expect(find.byTooltip('原约定交期 2026-12-05 · 按原约定交期排序'), findsOneWidget);
      await tester.tap(sort);
      await tester.pumpAndSettle();
      expect(requests.last.queryParameters['page'], '1');
      expect(requests.last.queryParameters['ordering'], '-due_date');
      expect(find.byTooltip('原约定交期 2026-12-05 · 按原约定交期排序'), findsOneWidget);
      await tester.tap(sort);
      await tester.pumpAndSettle();
      expect(find.byTooltip('原约定交期 2026-12-01 · 按原约定交期排序'), findsOneWidget);
    }
  });
}
