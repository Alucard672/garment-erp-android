import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/production_follow_up.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/wheel_date.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('销售创建，生产逐日回填，销售刷新查看最终结果', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1100, 690));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var created = false;
    var completed = false;
    var createAttempts = 0;
    final completions = <String>[];
    final createKeys = <String>[];
    List<dynamic> results = [];
    Map<String, dynamic> record() => {
      'id': 7,
      'order_code': 'DH-7',
      'customer_name': '佳佳服饰',
      'notes': '核对下周出货',
      'created_by_name': '小王',
      'created_at': '2026-11-29T08:00:00Z',
      'completed_by_name': completed ? '厂长' : null,
      'completed_at': completed ? '2026-11-29T09:00:00Z' : null,
      'results': results,
    };
    final api = ErpApi(
      client: MockClient((request) async {
        final path = request.url.path;
        final sales = request.headers['authorization'] == 'Bearer sales';
        final payload = request.body.isEmpty
            ? null
            : jsonDecode(request.body) as Map<String, dynamic>;
        Object body;
        var status = 200;
        switch (path) {
          case ApiPath.productionFollowUpsCapabilitiesRetrieve:
            body = {'can_create': sales, 'can_complete': !sales};
          case ApiPath.ordersSummariesList:
            body = {
              'count': 1,
              'results': [
                const OrderRead(
                  id: 9,
                  code: 'DH-7',
                  customerName: '佳佳服饰',
                  confirmedAt: '2026-11-29',
                  lines: [],
                ).toJson(),
              ],
            };
          case ApiPath.productionFollowUpsList:
            if (request.method == 'POST') {
              expect(sales, isTrue);
              expect(payload!['order_id'], 9);
              expect(payload['notes'], '核对下周出货');
              createKeys.add(payload['request_key'] as String);
              created = true;
              if (createAttempts++ == 0) {
                throw http.ClientException('response lost');
              }
              if (createAttempts == 2) return http.Response('{}', 401);
              body = record();
              status = 201;
            } else {
              body = {
                'count': created ? 1 : 0,
                'results': [if (created) record()],
              };
            }
          case '/api/v1/production-follow-ups/7/':
            body = {
              ...record(),
              'variants': [
                if (!completed) {'style_code': 'A01', 'color': '米白'},
                if (!completed) {'style_code': 'A01', 'color': '藏蓝'},
              ],
            };
          case '/api/v1/production-follow-ups/7/complete/':
            expect(sales, isFalse);
            completions.add(request.body);
            if (completions.length == 1) return http.Response('{}', 401);
            results = payload!['results'] as List<dynamic>;
            completed = true;
            body = record();
          default:
            throw StateError('Unexpected request: $path');
        }
        return http.Response.bytes(utf8.encode(jsonEncode(body)), status);
      }),
    );
    addTearDown(api.close);

    Future<void> open(String role) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: salesTabletTheme,
          home: Scaffold(
            body: ProductionFollowUp(
              key: ValueKey(role),
              api: api,
              token: role,
              records: (_) => const SizedBox.shrink(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> tap(String label) async {
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    await open('sales');
    await tap('新增跟单任务');
    await tap('选择订货单');
    await tap('DH-7');
    await tester.enterText(find.byType(TextField).last, '核对下周出货');
    await tap('创建任务');
    await tap('重试创建');
    await tap('重试创建');
    expect(createAttempts, 3);
    expect(createKeys.toSet(), hasLength(1));
    expect(find.text('待回填'), findsOneWidget);

    await open('factory');
    expect(find.text('新增跟单任务'), findsNothing);
    await tap('查看');
    await tap('提交并完成');
    expect(find.textContaining('第 1 行需要'), findsOneWidget);
    await tap('增加出货明细');
    for (final (i, color) in ['米白', '藏蓝'].indexed) {
      await tester.tap(
        find.byType(DropdownButtonFormField<FollowUpVariant>).at(i),
      );
      await tester.pumpAndSettle();
      await tap('A01 / $color');
      tester
              .widget<WheelDateInput>(find.byType(WheelDateInput).at(i))
              .controller
              .text =
          '2026-12-0${4 + i}';
      final quantities = find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == '预计出货数量',
      );
      await tester.enterText(quantities.at(i), '${9 + i}');
    }
    await tap('提交并完成');
    await tap('重试提交');
    expect(completions.last, completions.first);
    expect(find.text('已完成'), findsOneWidget);
    expect(results, [
      {
        'style_code': 'A01',
        'color': '米白',
        'expected_on': '2026-12-04',
        'quantity': 9,
      },
      {
        'style_code': 'A01',
        'color': '藏蓝',
        'expected_on': '2026-12-05',
        'quantity': 10,
      },
    ]);

    await open('sales');
    await tap('刷新');
    await tap('查看');
    expect(find.text('已完成 · 回填人 厂长'), findsOneWidget);
    expect(find.text('2026-12-04'), findsOneWidget);
    expect(find.text('10 件'), findsOneWidget);
    expect(find.text('提交并完成'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
