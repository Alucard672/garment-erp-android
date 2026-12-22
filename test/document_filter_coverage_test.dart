import 'production_access_fixture.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_fulfillment.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _staff = LoginResult(
  token: 'test',
  employeeId: 1,
  username: 'staff',
  expiresAt: '2099-01-01',
);

Future<List<Uri>> _open(
  WidgetTester tester,
  SalesSection section, {
  bool short = false,
  bool production = false,
}) async {
  final requests = <Uri>[];
  final api = ErpApi(
    client: MockClient((request) async {
      final url = request.url;
      requests.add(url);
      final results = url.path == ApiPath.receiptsProductionSourcesList
          ? [
              for (final (id, productionId) in [(10, 1), (11, 1), (12, 2)])
                if (url.queryParameters['production_order_id'] == null ||
                    url.queryParameters['production_order_id'] ==
                        '$productionId')
                  {
                    'id': id,
                    'code': 'SH-$id',
                    'production_order_id': productionId,
                    'production_order_code': 'SC-$productionId',
                    'style_code': '68026',
                  },
            ]
          : [];
      return http.Response.bytes(
        utf8.encode(jsonEncode({'count': results.length, 'results': results})),
        200,
      );
    }),
  );
  addTearDown(api.close);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = short
      ? const Size(800, 420)
      : const Size(960, 640);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    MaterialApp(
      builder: production ? withProduction : null,
      theme: salesTabletTheme,
      home: MediaQuery(
        data: MediaQueryData(
          size: tester.view.physicalSize,
          textScaler: TextScaler.linear(short ? 1.6 : 1),
        ),
        child: SalesShell(
          section: section,
          onNavigate: (_) {},
          onScan: null,
          onLogout: null,
          child: section == SalesSection.fulfillment
              ? OrderFulfillment(api: api, employee: _staff)
              : WorkspacePages(
                  section: section,
                  api: api,
                  employee: _staff,
                  onNewOrder: () {},
                ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return requests;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _field(String key) => find.byKey(ValueKey('document-$key'));

void main() {
  testWidgets('默认不显示生产来源筛选，不请求生产单', (tester) async {
    final requests = await _open(tester, SalesSection.receipt);
    await _tap(tester, find.text('筛选'));
    expect(find.byTooltip('展开生产单'), findsNothing);
    expect(find.byTooltip('展开工序收回单'), findsNothing);
    expect(
      requests.any((uri) => uri.path == ApiPath.receiptsProductionSourcesList),
      isFalse,
    );
  });
  testWidgets('成衣入库可查已完成的生产来源，切换生产单清空收回单，取消恢复两级选择', (tester) async {
    final requests = await _open(
      tester,
      SalesSection.receipt,
      production: true,
    );
    expect(requests.single.path, ApiPath.receiptsSummariesList);
    expect(find.textContaining('物料'), findsNothing);
    await _tap(tester, find.text('筛选'));
    expect(requests, hasLength(1));
    await _tap(tester, find.byTooltip('展开生产单'));
    expect(requests.last.path, ApiPath.receiptsProductionSourcesList);
    expect(requests.last.queryParameters, {
      'include_complete': 'true',
      'page': '1',
    });
    expect(find.text('SC-1'), findsOneWidget);
    await _tap(tester, find.text('SC-1'));
    await _tap(tester, find.byTooltip('展开工序收回单'));
    expect(requests.last.queryParameters, {
      'include_complete': 'true',
      'production_order_id': '1',
      'page': '1',
    });
    await _tap(tester, find.text('SH-11'));
    await tester.enterText(_field('style_code'), '68026');
    await tester.enterText(_field('color'), '燕麦');
    await tester.enterText(_field('size'), 'M');
    await _tap(tester, find.text('查询'));
    expect(requests.last.path, ApiPath.receiptsSummariesList);
    expect(requests.last.queryParameters, {
      'is_void': 'false',
      'production_order_id': '1',
      'process_receipt_id': '11',
      'style_code': '68026',
      'color': '燕麦',
      'size': 'M',
      'page': '1',
    });
    await _tap(tester, find.text('筛选 (5)'));
    await _tap(tester, find.byTooltip('展开生产单'));
    await _tap(tester, find.text('SC-2'));
    expect(find.text('SH-11'), findsNothing);
    await tester.enterText(_field('size'), 'XL');
    final previous = requests.length;
    await _tap(tester, find.text('取消'));
    expect(requests, hasLength(previous));
    await _tap(tester, find.text('筛选 (5)'));
    for (final value in ['SC-1', 'SH-11', 'M']) {
      expect(find.text(value), findsOneWidget);
    }
    await _tap(tester, find.byTooltip('展开生产单'));
    await _tap(tester, find.text('SC-2'));
    await _tap(tester, find.text('查询'));
    expect(requests.last.queryParameters['production_order_id'], '2');
    expect(
      requests.last.queryParameters.containsKey('process_receipt_id'),
      isFalse,
    );
    await _tap(tester, find.text('清除'));
    expect(requests.last.queryParameters, {'is_void': 'false', 'page': '1'});
    expect(find.text('筛选'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('短横屏大字可用批次和备注查订货明细，待发可包含部分发货', (tester) async {
    final requests = await _open(tester, SalesSection.orders, short: true);
    await _tap(tester, find.text('明细查询'));
    await _tap(tester, find.text('筛选'));
    await _tap(tester, find.byTooltip('发货状态'));
    await _tap(tester, find.widgetWithText(PopupMenuItem<String>, '待发（含部分）'));
    Future<void> enter(String key, String value) async {
      await tester.ensureVisible(_field(key));
      await tester.enterText(_field(key), value);
      await tester.pumpAndSettle();
    }

    await enter('notes', '整单');
    await enter('line_notes', '明细');
    await enter('code_from', 'DH-003');
    await enter('code_to', 'DH-002');
    final before = requests.length;
    await _tap(tester, find.text('查询'));
    expect(find.text('结束批次不能小于起始批次'), findsOneWidget);
    expect(requests, hasLength(before));
    await enter('code_to', 'DH-008');
    await _tap(tester, find.text('查询'));
    expect(requests.last.path, ApiPath.ordersLinesList);
    expect(requests.last.queryParameters, {
      'pending': 'true',
      'code_from': 'DH-003',
      'code_to': 'DH-008',
      'notes': '整单',
      'line_notes': '明细',
      'is_void': 'false',
      'page': '1',
    });
    await _tap(tester, find.text('筛选 (5)'));
    expect(find.text('待发（含部分）'), findsOneWidget);
    await _tap(tester, find.text('清除'));
    expect(requests.last.queryParameters, {'is_void': 'false', 'page': '1'});
    expect(tester.takeException(), isNull);
  });

  testWidgets('销售开单批次与明细可独立按未结状态、款名和颜色查询', (tester) async {
    final requests = await _open(tester, SalesSection.fulfillment);
    for (final (mode, path, label) in [
      ('批次查询', ApiPath.shipmentsSummariesList, '未结'),
      ('明细查询', ApiPath.shipmentsLinesList, '已结'),
    ]) {
      await _tap(tester, find.text(mode));
      await _tap(tester, find.text('筛选'));
      await _tap(tester, find.byTooltip('是否未结'));
      await _tap(tester, find.widgetWithText(PopupMenuItem<String>, label));
      await tester.enterText(_field('style_name'), '针织');
      await tester.enterText(_field('color'), '雾蓝');
      await _tap(tester, find.text('查询'));
      expect(requests.last.path, path);
      expect(requests.last.queryParameters, {
        'is_void': 'false',
        'style_name': '针织',
        'color': '雾蓝',
        'unsettled': label == '未结' ? 'true' : 'false',
        'page': '1',
      });
      expect(find.text('筛选 (3)'), findsOneWidget);
    }
    await _tap(tester, find.text('批次查询'));
    expect(requests.last.queryParameters['unsettled'], 'true');
    expect(tester.takeException(), isNull);
  });
}
