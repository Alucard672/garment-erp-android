import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/trade_partner_forms.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Future<List<Map<String, dynamic>>> _open(
  WidgetTester tester, {
  String? previousAddress,
  Size size = const Size(960, 640),
  double scale = 1,
  bool rejectFirstSave = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetViewInsets);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final patches = <Map<String, dynamic>>[];
  final customer = Customer(
    id: 1,
    name: '测试店铺',
    code: '001',
    address: previousAddress,
    sampleAddress: '样衣寄到档口',
    bulkAddress: '大货发到总仓',
    pricingTagId: 7,
    pricingTagName: '品牌',
    pricingAdjustment: '3.25',
  );
  final api = ErpApi(
    client: MockClient((request) async {
      final path = request.url.path;
      if (path == ApiPath.customersIdentifiersRetrieve(1)) {
        return http.Response('{}', 404);
      }
      if (path == ApiPath.customerPricingTagsList) {
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'count': 1,
              'results': [
                {
                  'id': 7,
                  'name': '品牌',
                  'active': true,
                  'adjustment_amount': '3.25',
                },
              ],
            }),
          ),
          200,
          headers: {'x-can-change': 'true'},
        );
      }
      expect(path, ApiPath.customersPartialUpdate(1));
      expect(request.method, 'PATCH');
      patches.add(jsonDecode(request.body) as Map<String, dynamic>);
      if (rejectFirstSave && patches.length == 1) {
        throw http.ClientException('test');
      }
      return http.Response('{"id":1,"code":"002","name":"Success"}', 200);
    }),
  );
  addTearDown(api.close);
  await tester.pumpWidget(
    MaterialApp(
      theme: salesTabletTheme,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => editCustomerRecord(
              context,
              api: api,
              token: 'test',
              customer: customer,
              onRuleChanged: () {},
            ),
            child: const Text('编辑'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('编辑'));
  await tester.pumpAndSettle();
  return patches;
}

void main() {
  testWidgets('修改客户资料不重写历史地址、样衣地址、大货地址或类型', (tester) async {
    final patches = await _open(tester, previousAddress: '旧收货地址');
    expect(find.text('历史地址'), findsOneWidget);
    expect(find.text('旧收货地址').hitTestable(), findsNothing);
    expect(find.text('样衣寄到档口').hitTestable(), findsOneWidget);
    expect(find.text('大货发到总仓').hitTestable(), findsOneWidget);
    expect(find.text('新建类型'), findsNothing);
    await tester.enterText(find.byType(TextFormField).first, '002');
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(patches, [
      {'code': '002'},
    ]);
  });

  testWidgets('编辑客户时放大文字保留输入，只提交修改过的名称', (tester) async {
    final patches = await _open(tester, previousAddress: '旧收货地址');
    final info = find.text('基本信息');
    final pricing = find.text('销售定价');
    expect(tester.getTopLeft(pricing).dy, tester.getTopLeft(info).dy);
    await tester.enterText(
      find.byKey(const ValueKey(('customer-field', '客户名称'))),
      '新店名',
    );
    tester.platformDispatcher.textScaleFactorTestValue = 1.45;
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(pricing).dy,
      greaterThan(tester.getTopLeft(info).dy),
    );
    expect(find.text('新店名'), findsOneWidget);
    expect(find.text('每件调价 +3.25 元/件'), findsOneWidget);
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(patches, [
      {'name': '新店名'},
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('编辑保存失败时提示在顶部可见，重试保留输入', (tester) async {
    final patches = await _open(tester, scale: 1.6, rejectFirstSave: true);
    await tester.enterText(
      find.byKey(const ValueKey(('customer-field', '客户名称'))),
      '再次保存',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(patches, hasLength(1));
    expect(find.text('保存档案失败，请重试。').hitTestable(), findsOneWidget);
    expect(find.text('再次保存'), findsOneWidget);
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(patches, [
      {'name': '再次保存'},
      {'name': '再次保存'},
    ]);
    expect(find.text('编辑客户'), findsNothing);
  });

  testWidgets('小屏大字加减调价能手输，撤销不写入，再次打开仍是原值', (tester) async {
    final patches = await _open(
      tester,
      size: const Size(700, 500),
      scale: 1.45,
    );
    expect(find.text('历史地址'), findsNothing);
    await tester.tap(find.text('修改价格规则'));
    await tester.pumpAndSettle();
    final amount = find.widgetWithText(TextFormField, '每件调价（元）');
    final minus = find.byTooltip('每件减 1 元');
    expect(tester.getSize(minus).height, greaterThanOrEqualTo(48));
    await tester.tap(minus);
    await tester.pumpAndSettle();
    expect(find.text('+2.25'), findsOneWidget);
    await tester.enterText(amount, '2.555');
    tester.view.viewInsets = const FakeViewPadding(bottom: 200);
    await tester.pumpAndSettle();
    expect(find.text('请输入有效金额，最多两位小数'), findsOneWidget);
    await tester.enterText(amount, '-0.25');
    await tester.pumpAndSettle();
    expect(find.text('请输入有效金额，最多两位小数'), findsNothing);
    expect(find.text('保存规则').hitTestable(), findsOneWidget);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('每件加 1 元'));
    await tester.pumpAndSettle();
    expect(find.text('+0.75'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('放弃修改'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('修改价格规则'));
    await tester.pumpAndSettle();
    expect(find.text('3.25'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(find.text('每件调价 +3.25 元/件'), findsOneWidget);
    expect(patches, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
