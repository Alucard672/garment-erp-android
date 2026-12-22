import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/customer_price_directory.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const customer = Customer(id: 1, code: '601', name: '张三');
const style = StyleDetail(
  id: 2,
  code: 'A05-2096',
  name: '针织衫',
  salePrice: '80.00',
  skus: [],
);
const price = {
  'id': 12,
  'customer_id': 1,
  'style_id': 2,
  'customer_code': '601',
  'customer_name': '张三',
  'style_code': 'A05-2096',
  'style_name': '针织衫',
  'unit_price': '78.00',
  'sale_price': '80.00',
  'notes': '年度约定',
  'version': 2,
  'active': true,
};
http.Response jsonResponse(Object data) => http.Response.bytes(
  utf8.encode(jsonEncode(data)),
  200,
  headers: {'x-can-create': 'true', 'x-can-change': 'true'},
);
Future<void> open(
  WidgetTester tester,
  MockClient client, {
  Customer? owner,
  StyleDetail? product,
  double scale = 1,
}) async {
  tester.view.physicalSize = const Size(960, 640);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final api = ErpApi(client: client);
  addTearDown(api.close);
  await tester.pumpWidget(
    MaterialApp(
      theme: salesTabletTheme,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => openCustomerPrices(
              context,
              api,
              'employee',
              customer: owner,
              style: product,
            ),
            child: const Text('打开'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('打开'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('客户类型提示影响范围，确认后停用并刷新', (tester) async {
    var active = true;
    await open(
      tester,
      MockClient((request) async {
        if (request.method == 'PATCH') {
          expect(
            request.url.path,
            ApiPath.customerPricingTagsAvailabilityPartialUpdate(3),
          );
          active = jsonDecode(request.body)['active'] as bool;
          return jsonResponse({'active': active});
        }
        expect(request.url.queryParameters['include_inactive'], 'true');
        return jsonResponse({
          'count': 1,
          'results': [
            {
              'id': 3,
              'name': '档口',
              'adjustment_amount': '-3.00',
              'active': active,
            },
          ],
        });
      }),
      scale: 1.6,
    );
    expect(find.text('新建类型'), findsOneWidget);
    expect(find.text('-3.00 元/件'), findsOneWidget);
    await tester.tap(find.text('停用'));
    await tester.pumpAndSettle();
    expect(find.textContaining('绑定此类型的所有客户'), findsOneWidget);
    expect(active, isTrue);
    await tester.tap(find.text('确认停用'));
    await tester.pumpAndSettle();
    expect(active, isFalse);
    expect(find.text('启用'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('客户档案约定价带版本，角分保存后回读', (tester) async {
    Map<String, dynamic>? sent;
    await open(
      tester,
      MockClient((request) async {
        if (request.method == 'POST') {
          sent = jsonDecode(request.body) as Map<String, dynamic>;
          return jsonResponse({...price, ...?sent, 'version': 3});
        }
        expect(request.url.queryParameters['customer_id'], '1');
        return jsonResponse({
          'count': 1,
          'can_manage': true,
          'results': [
            {...price, ...?sent},
          ],
        });
      }),
      owner: customer,
    );
    expect(find.text('¥78 / 件'), findsOneWidget);
    expect(find.textContaining('A05-2096'), findsOneWidget);
    await tester.tap(find.text('修改'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '77.505');
    await tester.tap(find.text('保存约定价'));
    await tester.pumpAndSettle();
    expect(sent, isNull);
    await tester.enterText(find.byType(TextFormField).first, '77.5');
    await tester.tap(find.text('保存约定价'));
    await tester.pumpAndSettle();
    expect(sent, {
      'customer_id': 1,
      'style_id': 2,
      'expected_version': 2,
      'active': true,
      'unit_price': '77.50',
      'notes': '年度约定',
    });
    expect(find.text('¥77.5 / 件'), findsOneWidget);
  });
  testWidgets('货品详情按款展示客户价，普通查询权限不展示写操作', (tester) async {
    await open(
      tester,
      MockClient((request) async {
        expect(request.url.queryParameters['style_id'], '2');
        return jsonResponse({
          'count': 1,
          'can_manage': false,
          'results': [price],
        });
      }),
      product: style,
    );
    expect(find.textContaining('张三'), findsOneWidget);
    expect(find.text('新增约定价'), findsNothing);
    expect(find.text('修改'), findsNothing);
  });
}
