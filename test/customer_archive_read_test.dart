import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/tablet_access.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Future<void> _openCustomers(WidgetTester tester, {bool portal = false}) async {
  const records = [
    {
      'id': 1,
      'name': '青禾门店',
      'contact': '顾店长',
      'wechat': 'qinghe_demo',
      'code': 'C01',
      'pricing_tag_name': '档口',
      'pricing_adjustment': '-2.50',
      'address': '旧收件处',
      'sample_address': '样衣收件处',
      'bulk_address': '大货总仓',
    },
    {
      'id': 2,
      'name': '青禾直播',
      'code': 'C02',
      'pricing_tag_name': '直播',
      'pricing_adjustment': '3.00',
    },
  ];
  var firstLoad = true;
  final api = ErpApi(
    client: MockClient((request) async {
      if (request.url.path == '/api/v1/customers/2/portal/') {
        final write = request.method == 'POST';
        if (write) {
          final body = jsonDecode(request.body);
          expect(body['action'], 'invite');
          expect(body['request_key'], isNotEmpty);
          expect(body.containsKey('grant_id'), isFalse);
        }
        return http.Response(
          jsonEncode({
            'ready': true,
            'stock_ready': true,
            'grants': [],
            'invite_url': write
                ? 'https://example.org/pukoi/?invite=sample'
                : '',
          }),
          200,
        );
      }
      expect(request.method, 'GET');
      final path = request.url.path;
      final list = path == ApiPath.customersList;
      final editable = path == ApiPath.customersRetrieve(1);
      if (editable && firstLoad) {
        firstLoad = false;
        throw http.ClientException('offline');
      }
      if (!list && !editable) expect(path, ApiPath.customersRetrieve(2));
      final data = list
          ? {'count': records.length, 'results': records}
          : editable
          ? {...records.first, 'style_prices': []}
          : records.last;
      return http.Response.bytes(
        utf8.encode(jsonEncode(data)),
        200,
        headers: {'x-can-change': '${list || editable}'},
      );
    }),
  );
  addTearDown(api.close);
  await tester.binding.setSurfaceSize(const Size(960, 640));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: salesTabletTheme,
      builder: (context, child) => TabletAccess(
        permissions: {if (portal) 'customer.manage_portal'},
        child: child!,
      ),
      home: SalesShell(
        section: SalesSection.customers,
        onNavigate: (_) {},
        onScan: null,
        onLogout: null,
        child: WorkspacePages(
          section: SalesSection.customers,
          api: api,
          employee: const LoginResult(
            token: 'test',
            employeeId: 1,
            username: 'staff',
            expiresAt: '2099-01-01',
          ),
          onNewOrder: () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('客户列表同时显示样衣与大货地址，并以颜色区分类型调价方向', (tester) async {
    await _openCustomers(tester);
    expect(find.textContaining('样衣收件处'), findsOneWidget);
    expect(find.textContaining('大货总仓'), findsOneWidget);
    expect(tester.widget<Text>(find.text('-2.50')).style?.color, salesInfoInk);
    expect(
      tester.widget<Text>(find.text('+3.00')).style?.color,
      salesOutgoingInk,
    );
  });

  testWidgets('大字号下客户列表保留行操作，详情可直接复制对应收货地址', (tester) async {
    final copied = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied.add(call.arguments['text'] as String);
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await _openCustomers(tester);
    final edit = find.text('编辑').first;
    expect(
      tester.getCenter(edit).dy,
      tester.getCenter(find.text('详情').first).dy,
    );
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(edit.hitTestable(), findsOneWidget);
    await tester.tap(find.text('青禾门店'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('重试'));
    await tester.pumpAndSettle();
    final copy = find.byTooltip('复制大货地址');
    await tester.ensureVisible(copy);
    await tester.pumpAndSettle();
    await tester.tap(copy);
    await tester.pumpAndSettle();
    expect(copied, ['大货总仓']);
    for (final label in ['联系人', '微信号']) {
      final button = find.byTooltip('复制$label');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
    }
    expect(copied, ['大货总仓', '顾店长', 'qinghe_demo']);
    expect(find.byTooltip('复制联系电话'), findsNothing);
    expect(find.text('编辑').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('客户详情重试成功后按权限开放操作，返回保留搜索', (tester) async {
    await _openCustomers(tester);
    final search = find.byKey(const ValueKey('list-keyword'));
    await tester.enterText(search, '青禾');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.text('青禾门店'));
    await tester.pumpAndSettle();
    expect(find.text('编辑'), findsNothing);
    expect(find.text('客户约定价'), findsNothing);
    await tester.tap(find.textContaining('重试'));
    await tester.pumpAndSettle();
    expect(find.text('客户约定价').hitTestable(), findsOneWidget);
    expect(find.text('编辑').hitTestable(), findsOneWidget);
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(search).controller!.text, '青禾');
    await tester.tap(find.text('青禾直播'));
    await tester.pumpAndSettle();
    expect(find.text('客户详情'), findsOneWidget);
    expect(find.text('客户约定价'), findsNothing);
    expect(find.text('编辑'), findsNothing);
  });

  testWidgets('微信邀请只对有授权管理权限的员工显示，可以生成二维码', (tester) async {
    await _openCustomers(tester, portal: true);
    await tester.tap(find.text('青禾直播'));
    await tester.pumpAndSettle();
    expect(find.text('发货物流'), findsNothing);
    expect(find.text('微信授权'), findsOneWidget);
    await tester.tap(find.text('微信授权'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('生成邀请'));
    await tester.pumpAndSettle();
    expect(find.text('复制邀请链接'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
