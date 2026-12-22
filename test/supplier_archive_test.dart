import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

http.Response _response(
  Object data, {
  bool canCreate = false,
  bool canChange = false,
  int status = 200,
}) => http.Response.bytes(
  utf8.encode(jsonEncode(data)),
  status,
  headers: {'x-can-create': '$canCreate', 'x-can-change': '$canChange'},
);

Future<void> _openSuppliers(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) send,
) async {
  final api = ErpApi(client: MockClient(send));
  addTearDown(api.close);
  await tester.binding.setSurfaceSize(const Size(960, 640));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: salesTabletTheme,
      home: SalesShell(
        section: SalesSection.suppliers,
        onNavigate: (_) {},
        onScan: null,
        onLogout: null,
        child: WorkspacePages(
          section: SalesSection.suppliers,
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
  testWidgets('供应商列表按权限显示操作，详情只读时返回保留搜索和含停用筛选', (tester) async {
    const active = {'id': 1, 'code': 'S01', 'name': '青禾纺织', 'active': true};
    const inactive = {'id': 2, 'code': 'S02', 'name': '青禾制衣', 'active': false};
    late Map<String, String> query;
    await _openSuppliers(tester, (request) async {
      expect(request.method, 'GET');
      if (request.url.path == ApiPath.suppliersRetrieve(2)) {
        expect(request.url.queryParameters['include_inactive'], 'true');
        return _response(inactive);
      }
      expect(request.url.path, ApiPath.suppliersList);
      query = request.url.queryParameters;
      final rows = [active, if (query['include_inactive'] == 'true') inactive];
      return _response({
        'count': rows.length,
        'results': rows,
      }, canChange: true);
    });
    expect(find.text('新增供应商'), findsNothing);
    expect(find.text('编辑').hitTestable(), findsOneWidget);
    expect(find.text('青禾制衣'), findsNothing);
    final keyword = find.byKey(const ValueKey('list-keyword'));
    await tester.enterText(keyword, '青禾');
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    await tester.tap(find.byTooltip('档案范围'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('全部供应商（含停用）'));
    await tester.pumpAndSettle();
    expect(query['search'], '青禾');
    expect(query['include_inactive'], 'true');
    expect(find.text('青禾制衣'), findsOneWidget);
    await tester.tap(find.text('青禾制衣'));
    await tester.pumpAndSettle();
    expect(find.text('供应商详情'), findsOneWidget);
    expect(find.text('停用'), findsOneWidget);
    expect(find.byTooltip('复制供应商编号'), findsOneWidget);
    expect(find.text('编辑'), findsNothing);
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(keyword).controller!.text, '青禾');
    expect(find.text('全部供应商（含停用）'), findsOneWidget);
    expect(find.text('青禾制衣'), findsOneWidget);
  });

  testWidgets('大字号可直接编辑供应商，重复编号保留输入，仅提交变化字段', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final supplier = {'id': 1, 'code': 'S01', 'name': '青禾纺织', 'active': true};
    final patches = <Map<String, dynamic>>[];
    await _openSuppliers(tester, (request) async {
      if (request.url.path == ApiPath.suppliersList) {
        return _response({
          'count': 1,
          'results': [supplier],
        }, canChange: true);
      }
      expect(request.url.path, ApiPath.suppliersRetrieve(1));
      if (request.method == 'PATCH') {
        patches.add(jsonDecode(request.body) as Map<String, dynamic>);
        if (patches.length == 1) {
          return _response({'detail': '供应商编号已存在'}, status: 400);
        }
        supplier['code'] = patches.last['code'] as String;
      }
      return _response(supplier, canChange: true);
    });
    final edit = find.text('编辑').hitTestable();
    expect(tester.getCenter(edit).dy, tester.getCenter(find.text('详情')).dy);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    final code = find.byType(TextFormField).first;
    await tester.enterText(code, 'S02');
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(find.textContaining('供应商编号已存在'), findsOneWidget);
    expect(find.text('S02'), findsOneWidget);
    expect(find.text('青禾纺织'), findsOneWidget);
    await tester.enterText(code, 'S03');
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(patches, [
      {'code': 'S02'},
      {'code': 'S03'},
    ]);
    expect(find.text('S03'), findsOneWidget);
    expect(find.text('编辑供应商'), findsNothing);
  });

  for (final code in ['', 'S21']) {
    final mode = code.isEmpty ? '自动编号，丢响应后用原请求重试' : '手填编号';
    testWidgets('新增供应商$mode，保存成功刷新列表', (tester) async {
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
      final attempts = <Map<String, dynamic>>[];
      final firstResponse = Completer<void>();
      final supplier = <String, dynamic>{
        'id': 1,
        'code': code.isEmpty ? 'S01' : code,
        'name': '青禾纺织',
        'active': true,
      };
      await _openSuppliers(tester, (request) async {
        if (request.method == 'POST') {
          expect(request.url.path, ApiPath.suppliersCreate);
          attempts.add(jsonDecode(request.body) as Map<String, dynamic>);
          await firstResponse.future;
          if (code.isEmpty && attempts.length == 1) {
            throw http.ClientException('lost response');
          }
          for (final field in ['contact', 'phone', 'wechat']) {
            supplier[field] = attempts.last[field] ?? '';
          }
          return _response(supplier, status: 201);
        }
        expect(request.url.path, ApiPath.suppliersList);
        final records = [if (attempts.isNotEmpty) supplier];
        return _response({
          'count': records.length,
          'results': records,
        }, canCreate: true);
      });
      await tester.tap(find.text('新增供应商'));
      await tester.pumpAndSettle();
      expect(find.text('新增供应商'), findsOneWidget);
      expect(find.text('供应商编号'), findsOneWidget);
      expect(find.text('供应商名称'), findsOneWidget);
      final fields = find.byType(TextFormField);
      if (code.isNotEmpty) await tester.enterText(fields.first, code);
      final save = find.text('保存');
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(attempts, isEmpty);
      await tester.enterText(fields.at(1), '青禾纺织');
      if (code.isEmpty) {
        await tester.enterText(fields.at(2), ' 张师傅 ');
        await tester.enterText(fields.at(3), '0571-12345');
        await tester.enterText(fields.at(4), 'supplier_demo');
      }
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.tap(save);
      firstResponse.complete();
      await tester.pumpAndSettle();
      expect(attempts, hasLength(1));
      expect(attempts.single, {
        'name': '青禾纺织',
        if (code.isNotEmpty) 'code': code,
        if (code.isEmpty) ...{
          'contact': '张师傅',
          'phone': '0571-12345',
          'wechat': 'supplier_demo',
        },
        'request_key': isNotEmpty,
      });
      if (code.isEmpty) {
        await tester.tap(find.text('重试提交'));
        await tester.pumpAndSettle();
        expect(attempts, hasLength(2));
        expect(attempts.last, attempts.first);
      }
      expect(find.text('青禾纺织'), findsOneWidget);
      expect(find.text(supplier['code'] as String), findsOneWidget);
      if (code.isEmpty) {
        expect(find.text('张师傅'), findsOneWidget);
        expect(find.text('0571-12345'), findsOneWidget);
        expect(find.text('supplier_demo'), findsOneWidget);
      }
      expect(find.text('编辑'), findsNothing);
    });
  }
}
