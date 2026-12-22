import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/list_filter_fields.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/special_goods.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late List<Uri> requests;
  late ErpApi api;

  setUp(() {
    requests = [];
    final goods = List.generate(
      52,
      (index) => SpecialGoodData(
        id: index + 1,
        code: 'G${index + 1}',
        name: '货品${index + 1}',
        deduct: index.isOdd,
      ),
    );
    api = ErpApi(
      client: MockClient((request) async {
        final uri = request.url;
        expect(uri.path, ApiPath.specialGoodsList);
        requests.add(uri);
        final params = uri.queryParameters;
        final page = int.parse(params['page']!);
        final filtered = goods
            .where(
              (item) =>
                  (params['code'] == null || item.code == params['code']) &&
                  (params['deduct'] != 'false' || item.deduct != true) &&
                  (params['search'] == null ||
                      item.name.contains(params['search']!)),
            )
            .toList();
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'count': filtered.length,
              'next': page * 25 < filtered.length ? '?page=${page + 1}' : null,
              'results': filtered
                  .skip((page - 1) * 25)
                  .take(25)
                  .map((item) => item.toJson())
                  .toList(),
            }),
          ),
          200,
        );
      }),
    );
    addTearDown(api.close);
  });

  testWidgets('特殊货品设置按页请求并保留翻页控制', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: SpecialGoodsSettings(api: api, token: 'test', onSelect: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(requests.map((uri) => uri.queryParameters['page']), ['1']);
    expect(find.text('货品26'), findsNothing);
    await tester.tap(find.text('下一页'));
    await tester.pumpAndSettle();
    expect(requests.map((uri) => uri.queryParameters['page']), ['1', '2']);
    expect(find.text('货品26'), findsOneWidget);
  });

  testWidgets('选择特殊货品时才查询，可搜索其他页正数货品，修改按原编号定位', (tester) async {
    OrderItemWrite? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              child: const Text('开单'),
              onPressed: () async {
                selected = await openSpecialGoods(
                  context,
                  api,
                  'test',
                  selected,
                  true,
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('开单'));
    await tester.pumpAndSettle();
    expect(requests, isEmpty);
    final lookup = find.descendant(
      of: find.byType(ListFilterLookup<SpecialGoodData>),
      matching: find.byType(TextField),
    );
    await tester.tap(lookup);
    await tester.pumpAndSettle();
    expect(requests.single.queryParameters, {'page': '1', 'deduct': 'false'});
    await tester.enterText(lookup, '货品51');
    await tester.pump(const Duration(milliseconds: 260));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters['search'], '货品51');
    await tester.tap(find.widgetWithText(MenuItemButton, '货品51'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '5.00');
    await tester.tap(find.text('添加'));
    await tester.pumpAndSettle();
    expect(selected?.specialCode, 'G51');
    expect(selected?.unitPrice, '5.00');
    await tester.tap(find.text('开单'));
    await tester.pumpAndSettle();
    expect(requests.last.queryParameters, {
      'page': '1',
      'code': 'G51',
      'deduct': 'false',
    });
    expect(tester.widget<TextField>(lookup).controller?.text, '货品51');
  });
}
