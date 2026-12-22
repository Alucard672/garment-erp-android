import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/draft.dart';
import 'package:garment_erp_android/sale_revision.dart';
import 'package:garment_erp_android/order_line_terms.dart';
import 'package:garment_erp_android/document_share_data.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_fulfillment.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/tablet_dialog.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _user = LoginResult(
  token: 'test',
  employeeId: 1,
  username: '销售',
  expiresAt: '2099-12-01',
);

ShipmentRead _sale({
  bool? direct = true,
  String? label = '侧缝标',
  bool special = false,
}) => ShipmentRead.fromJson({
  'id': direct == true ? 7 : 8,
  'code': direct == true ? 'XS-7' : 'XS-8',
  'is_direct': direct,
  'order_code': direct == true ? '' : 'DH-1',
  'customer': '青禾衣舍',
  'warehouse_name': '成衣仓',
  'quantity': 3,
  'posted_at': '2026-12-13T12:00:00Z',
  'label_requirement': '整单主标',
  'lines': [
    {
      'id': 11,
      'sku_id': special ? null : 12,
      'style_code': special ? '' : '68026',
      'style_name': special ? '' : '针织衫',
      if (special) 'special_name': '包装费',
      'color': special ? '' : '雾蓝',
      'size': special ? '' : 'M',
      'quantity': 3,
      'returnable': 3,
      'unit_price': '128.00',
      'label_override': label,
      'notes': '门店自提',
      'size_requirements': '袖长加 1 cm',
      'other_requirements': '分色包装',
      'measurement_tables': [
        {
          'title': '成衣尺寸表（cm）',
          'headings': ['测量部位', 'M 洗水前', 'M 洗水后'],
          'editable_columns': [1, 2],
          'rows': [
            {
              'values': ['胸围', '59.25', '55.00'],
              'edits': [
                {'column': 2, 'value': '60.50'},
              ],
            },
          ],
        },
      ],
    },
  ],
});

Future<void> _show(WidgetTester tester, ShipmentRead sale) async {
  await tester.binding.setSurfaceSize(const Size(960, 640));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final api = ErpApi(
    client: MockClient((request) async {
      throw StateError('查看已保存的要求不应重读现款资料 ${request.url}');
    }),
  );
  addTearDown(api.close);
  await tester.pumpWidget(
    MaterialApp(
      theme: salesTabletTheme,
      home: SalesShell(
        section: SalesSection.fulfillment,
        onNavigate: (_) {},
        onScan: null,
        onLogout: null,
        child: Builder(
          builder: (context) => TextButton(
            onPressed: () => showShipmentDetails(
              context,
              sale,
              api: api,
              token: _user.token,
              employee: _user,
            ),
            child: const Text('查看单据'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('查看单据'));
  await tester.pumpAndSettle();
}

void main() {
  test('直开单复制、草稿恢复和修改都保留明细备注与款式要求，不发送订货类型或订单优惠', () async {
    final sale = ShipmentRead.fromJson({
      ..._sale().toJson(),
      'customer_id': 7,
      'clerk_id': 12,
    });
    final written = <Map<String, dynamic>>[];
    final api = ErpApi(
      client: MockClient((r) async {
        expect(r.url.path, ApiPath.shipmentsReviseCreate(sale.id));
        written.add(
          (jsonDecode(r.body)['lines'] as List).single as Map<String, dynamic>,
        );
        return http.Response.bytes(utf8.encode(jsonEncode(sale.toJson())), 200);
      }),
    );
    addTearDown(api.close);
    final editor = SalesDocumentEdit.sale(sale);
    final draft = await editor.load(api, 'test');
    final restored = OrderDraft.decode(draft.copyForNewSale().encode());
    final item = restored.saleItems.single.toJson();
    await editor.save(api, 'test', draft);
    for (final row in [item, written.single]) {
      expect(row['notes'], '门店自提');
      expect(row['label_override'], '侧缝标');
      expect(row['size_requirements'], '袖长加 1 cm');
      expect(row['other_requirements'], '分色包装');
      expect(
        row['measurement_tables'],
        sale.lines.single.toJson()['measurement_tables'],
      );
      expect(row.containsKey('order_type'), isFalse);
      expect(row.containsKey('unit_discount_amount'), isFalse);
    }
    draft.orderLineTerms[12] = const OrderLineTerms(
      labelOverride: '不踩标',
      measurementTables: [],
    );
    await editor.save(api, 'test', draft);
    expect(written.last['measurement_tables'], isEmpty);
    expect(written.last['other_requirements'], '');
  });

  testWidgets('销售详情按行显示合并发货的原始订货单号', (tester) async {
    final sale = _sale(direct: false);
    final combined = ShipmentRead.fromJson({
      ...sale.toJson(),
      'is_combined': true,
      'order_code': 'DH-1、DH-2',
      'lines': [
        for (final id in [1, 2])
          {
            ...sale.lines.single.toJson(),
            'id': id,
            'source_order_id': id,
            'source_order_code': 'DH-$id',
          },
      ],
    });
    await _show(tester, combined);
    expect(find.text('DH-1'), findsOneWidget);
    expect(find.text('DH-2'), findsOneWidget);
  });

  testWidgets('已保存现货详情显示本款定标、其他要求、备注和尺寸快照，改值标色且只读', (tester) async {
    final sale = _sale();
    await _show(tester, sale);
    expect(find.text('销售单 XS-7'), findsOneWidget);
    expect(find.text('本款要求'), findsOneWidget);
    expect(find.text('整单主标'), findsOneWidget);
    final summary = find.textContaining('定标 侧缝标');
    await tester.ensureVisible(summary);
    await tester.tap(summary);
    await tester.pumpAndSettle();
    final dialog = find.byType(TabletDialog);
    for (final text in [
      '68026 · 雾蓝 · M',
      '侧缝标',
      '袖长加 1 cm',
      '分色包装',
      '门店自提',
      '成衣尺寸表（cm）',
      '胸围',
      'M 洗水后',
      '59.25',
      '60.50',
    ]) {
      expect(
        find.descendant(of: dialog, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
    expect(find.byTooltip('原值 55.00'), findsOneWidget);
    expect(tester.widget<Text>(find.text('60.50')).style?.color, salesErrorInk);
    expect(
      find.descendant(of: dialog, matching: find.byType(TextField)),
      findsNothing,
    );
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
    expect(
      sale.lines.single.measurementTables!.single.rows.single.values.last,
      '55.00',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('销售明细查询仅现货行可查本款要求，未指定行级定标时采用本单定标', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final api = ErpApi(
      client: MockClient((request) async {
        final items = [
          _sale(label: null).toJson(),
          _sale(direct: false).toJson(),
        ];
        return http.Response.bytes(
          utf8.encode(jsonEncode({'count': items.length, 'results': items})),
          200,
        );
      }),
    );
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: OrderFulfillment(api: api, employee: _user),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('明细查询'));
    await tester.pumpAndSettle();
    expect(find.text('本款要求'), findsOneWidget);
    expect(find.textContaining('定标 侧缝标'), findsNothing);
    final summary = find.textContaining('定标 整单主标');
    await tester.ensureVisible(summary);
    await tester.tap(summary);
    await tester.pumpAndSettle();
    expect(find.text('整单主标'), findsOneWidget);
    expect(find.text('60.50'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final direct in [false, null]) {
    testWidgets('非直接开单详情不带入现货行要求（isDirect=$direct）', (tester) async {
      await _show(tester, _sale(direct: direct));
      expect(find.text('原订货单'), findsOneWidget);
      expect(find.text('本款要求'), findsNothing);
      expect(find.textContaining('分色包装'), findsNothing);
      expect(find.text('门店自提'), findsOneWidget);
    });
  }

  testWidgets('特殊货品保留行备注且不应用普通款要求', (tester) async {
    await _show(tester, _sale(special: true));
    expect(find.text('包装费'), findsOneWidget);
    expect(find.textContaining('侧缝标'), findsNothing);
    expect(find.text('门店自提'), findsOneWidget);
  });

  test('现货查看本款要求仍不将内部资料带入分享和打印', () {
    for (final printing in [false, true]) {
      final share = ShareSheet.fromDocument(_sale(), printing: printing);
      expect(share.measurements, isEmpty);
      expect(share.items.single.details, isEmpty);
      expect(share.details.keys, ['客户', '开单日期']);
    }
  });
}
