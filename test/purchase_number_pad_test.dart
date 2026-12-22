import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_sku_matrix.dart';
import 'package:garment_erp_android/purchase_number_pad.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/wheel_date.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

Finder _field(String hint) => find.byWidgetPredicate(
  (w) => w is TextField && w.decoration?.hintText == hint,
);

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _keys(
  WidgetTester tester,
  List<String> keys, {
  bool matrix = false,
}) async {
  for (final key in keys) {
    await _tap(
      tester,
      find
          .descendant(
            of: find.byType(matrix ? OrderQuantityPad : PurchaseNumberPad),
            matching: find.text(key),
          )
          .last,
    );
  }
}

Future<List<Map<String, dynamic>>> _open(
  WidgetTester tester,
  SalesSection section, {
  double scale = 1,
}) async {
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
  await tester.binding.setSurfaceSize(const Size(960, 640));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final submitted = <Map<String, dynamic>>[];
  const material = {
    'id': 7,
    'code': 'M07',
    'name': '精梳棉纱',
    'material_type': '纱线',
    'base_unit': '公斤',
    'has_image': false,
    'yarn_count': '32s',
    'supplier_name': '青禾纺织',
  };
  const style = {'id': 8, 'code': '68026', 'name': '圆领针织衫'};
  final api = ErpApi(
    client: MockClient((request) async {
      if (request.method == 'POST') {
        expect(
          request.url.path,
          section == SalesSection.purchase
              ? ApiPath.purchasesCreate
              : ApiPath.receiptsCreate,
        );
        submitted.add(jsonDecode(request.body) as Map<String, dynamic>);
        return http.Response('{"id": 91, "code": "D91"}', 201);
      }
      final body = switch (request.url.path) {
        ApiPath.garmentPayablesCapabilitiesRetrieve => {
          'can_view': true,
          'can_pay': true,
          'can_reverse': true,
        },
        ApiPath.suppliersList => {
          'count': 1,
          'results': [
            {'id': 4, 'code': 'S04', 'name': '青禾纺织'},
          ],
        },
        ApiPath.warehousesList => {
          'count': 1,
          'results': [
            {'id': 3, 'code': 'W03', 'name': '成衣仓'},
          ],
        },
        ApiPath.materialsList => {
          'count': 1,
          'results': [material],
        },
        final path when path == ApiPath.materialsRetrieve(7) => {
          ...material,
          'supplier_code': 'S04',
          'edit_version': '1',
          'color_version': '1',
          'can_edit_colors': false,
          'profile': {
            'colors': [
              {'code': 'M01', 'name': '米白'},
              {'code': 'M02', 'name': '藏蓝'},
            ],
          },
        },
        ApiPath.stylesList => {
          'count': 1,
          'results': [style],
        },
        final path when path == ApiPath.stylesRetrieve(8) => {
          ...style,
          'skus': [
            {'id': 81, 'color': '燕麦', 'size': 'M'},
            {'id': 82, 'color': '燕麦', 'size': 'L'},
          ],
        },
        _ => {'count': 0, 'results': []},
      };
      return http.Response.bytes(utf8.encode(jsonEncode(body)), 200);
    }),
  );
  addTearDown(api.close);
  final app = MaterialApp(
    theme: salesTabletTheme,
    debugShowCheckedModeBanner: false,
    builder: (context, child) => MediaQuery.withClampedTextScaling(
      minScaleFactor: scale,
      maxScaleFactor: scale,
      child: child!,
    ),
    home: SalesShell(
      section: section,
      onScan: null,
      onLogout: null,
      onNavigate: (_) {},
      child: WorkspacePages(
        section: section,
        api: api,
        employee: const LoginResult(
          token: 'test',
          employeeId: 1,
          username: 'purchaser',
          expiresAt: '2099-01-01',
        ),
        onNewOrder: () {},
      ),
    ),
  );
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
  await _tap(
    tester,
    find.text(section == SalesSection.purchase ? '新增采购订货' : '新增采购入库'),
  );
  return submitted;
}

void main() {
  testWidgets('采购按色号与单位连续录数，切换单价和行不串值，整单一次舍入', (tester) async {
    final submitted = await _open(tester, SalesSection.purchase);
    await _tap(tester, find.text('选择供应商'));
    await _tap(tester, find.text('青禾纺织'));
    tester
            .widget<WheelDateInput>(find.byType(WheelDateInput).last)
            .controller
            .text =
        '2099-12-31';
    await _tap(tester, find.byTooltip('选择物料'));
    await _tap(tester, find.text('精梳棉纱'));
    await _tap(tester, find.text('M01'));
    await _tap(tester, find.text('M01'));
    await _tap(tester, find.text('M02'));
    expect(find.byType(PurchaseNumberPad), findsOneWidget);
    await _keys(tester, [
      '1',
      '小数点',
      '2',
      '5',
      '0',
      '+1',
      '-1',
      '单价',
      '2',
      '小数点',
      '0',
      '0',
      '4',
      '0',
    ]);
    expect(find.text('本行小计 ¥2.51'), findsOneWidget);
    await _tap(tester, find.byTooltip('展开款号'));
    await _tap(tester, find.text('68026'));
    await _tap(tester, find.byTooltip('展开成衣颜色'));
    await _tap(tester, find.text('燕麦'));
    await _tap(tester, find.text('新增采购明细'));
    await tester.enterText(_field('物料名称'), '罗纹带');
    await tester.enterText(_field('单位'), '米');
    await _tap(tester, _field('采购数量').first);
    await _keys(tester, ['下一行', '小数点', '5', '单价', '1', '小数点', '0', '1']);
    expect(find.text('1.25 公斤 / 0.5 米'), findsOneWidget);
    expect(find.text('采购合计 ¥3.01'), findsOneWidget);
    expect(submitted, isEmpty);
    await _keys(tester, ['完成']);
    expect(find.byType(PurchaseNumberPad), findsNothing);
    await _tap(tester, _field('采购单价').first);
    expect(find.byType(PurchaseNumberPad), findsOneWidget);
    await _tap(tester, find.text('保存'));
    final lines = submitted.single['lines'] as List;
    expect(lines.first['quantity'], '1.250');
    expect(lines.first['unit_price'], '2.0040');
    expect(lines.first['material_id'], 7);
    expect(lines.first['color_code'], 'M02');
    expect(lines.first['garment_style_id'], 8);
    expect(lines.first['garment_color'], '燕麦');
    expect(lines.last['unit'], '米');
    expect(lines.last['quantity'], '0.5');
    expect(lines.last['unit_price'], '1.01');
  });

  testWidgets('入库色码批量添加后可直接改件数、加减和下一行，汇总同步', (tester) async {
    final submitted = await _open(tester, SalesSection.receipt);
    await _tap(tester, find.text('选择入库仓库'));
    await _tap(tester, find.text('成衣仓'));
    final source = find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.hintText == '请输入',
    );
    await tester.enterText(source.first, 'RK-000561');
    await _tap(tester, find.text('点击录入下一款'));
    await _tap(tester, find.text('圆领针织衫'));
    await _keys(tester, ['1', '下一格', '2'], matrix: true);
    await _tap(tester, find.text('确认添加'));
    expect(find.text('2  行', findRichText: true), findsOneWidget);
    expect(find.text('入库合计'), findsOneWidget);
    expect(find.text('3  件', findRichText: true), findsOneWidget);
    expect(find.byType(PurchaseNumberPad), findsNothing);
    await _tap(tester, _field('入库件数').first);
    await _keys(tester, ['4', '+1', '下一行', '清空', '1', '2', '退格', '0', '-1']);
    expect(find.text('2  行', findRichText: true), findsOneWidget);
    expect(find.text('入库合计'), findsOneWidget);
    expect(find.text('14  件', findRichText: true), findsOneWidget);
    await _keys(tester, ['完成']);
    expect(submitted, isEmpty);
    await _tap(tester, _field('采购单价').first);
    await _keys(tester, ['1', '小数点', '2', '5', '下一行', '2', '完成']);
    expect(find.text('¥24.25'), findsNWidgets(2));
    await _tap(tester, find.text('确认入库'));
    expect(submitted, isEmpty);
    expect(find.text('请先选择厂家'), findsOneWidget);
    await _tap(tester, find.text('请先选择厂家'));
    await _tap(tester, find.text('青禾纺织'));
    await _tap(tester, find.text('确认入库'));
    expect(submitted.single['supplier_id'], 4);
    expect(submitted.single.containsKey('paid_amount'), isFalse);
    expect(submitted.single.containsKey('payment_method'), isFalse);
    final lines = submitted.single['lines'] as List;
    expect(lines.first['unit_price'], '1.25');
    expect(lines.last['unit_price'], '2.00');
    expect(lines.first['quantity'], 5);
    expect(lines.last['quantity'], 9);
    expect(submitted.single['warehouse_id'], 3);
  });

  testWidgets('短屏大字保持系统输入，删除活动行后不丢前一行小数', (tester) async {
    await _open(tester, SalesSection.purchase, scale: 1.3);
    await tester.binding.setSurfaceSize(const Size(840, 470));
    await tester.pumpAndSettle();
    expect(find.byType(PurchaseNumberPad), findsNothing);
    final quantity = _field('采购数量').first;
    expect(
      tester.widget<TextField>(quantity).keyboardType,
      const TextInputType.numberWithOptions(decimal: true),
    );
    await tester.enterText(quantity, '12.345');
    await _tap(tester, find.text('新增采购明细'));
    await _tap(tester, find.byTooltip('移除该行').last);
    expect(tester.widget<TextField>(quantity).controller!.text, '12.345');
    expect(tester.takeException(), isNull);
  });
}
