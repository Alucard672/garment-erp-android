import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/style_details.dart';
import 'package:garment_erp_android/style_sales.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _item = {
  'id': 6,
  'code': 'M-6',
  'name': '圆领针织衫',
  'has_style_image': false,
  'active': true,
  'sale_status': 'on_sale',
  'is_new': true,
  'sale_price': '120.00',
  'promotion_price': '89.00',
  'can_mark_new': true,
  'may_edit_sales': true,
  'sales_version': 'v1',
  'skus': [
    {'id': 9, 'color': '燕麦', 'size': 'M'},
  ],
  'specification': {
    'revision': 7,
    'care_label': {},
    'bom': [],
    'measurements': [],
    'profile': {
      'piece_weight_grams': '280.000',
      'weight_base_size': 'M',
      'wash_process': '拉绒水洗',
      'precautions': '配色、对条、防脱线',
    },
  },
};

http.Response _json(Object data) =>
    http.Response.bytes(utf8.encode(jsonEncode(data)), 200);

Future<void> _open(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) respond, {
  ValueChanged<StyleDetail>? onUpdated,
}) async {
  final api = ErpApi(client: MockClient(respond));
  addTearDown(api.close);
  await tester.binding.setSurfaceSize(const Size(960, 640));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: salesTabletTheme,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showStyleDetails(
              context,
              api,
              'test',
              id: 6,
              code: 'M-6',
              onUpdated: onUpdated,
            ),
            child: const Text('打开商品'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('打开商品'));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String label) async {
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  test('新款与正常共用在售状态，兼容无新款标记和只接订货的旧商品', () {
    expect(StyleSaleState.read(SaleStatus.onSale, true), StyleSaleState.fresh);
    expect(
      StyleSaleState.read(SaleStatus.onSale, null),
      StyleSaleState.regular,
    );
    expect(StyleSaleState.regular.filters, {
      'sale_status': 'on_sale',
      'is_new': 'false',
    });
    expect(
      StyleSaleState.read(SaleStatus.offSale, true),
      StyleSaleState.offSale,
    );
    expect(StyleSaleState.sellThrough.filters, {'sale_status': 'sell_through'});
    expect(StyleSaleState.orderOnly.filters, {'sale_status': 'order_only'});
  });

  testWidgets('旧版和无销售维护权限仅展示资料，字段分组且不丢失克重和洗水要求', (tester) async {
    await _open(
      tester,
      (_) async => _json({..._item, 'may_edit_sales': null, 'is_new': null}),
    );
    expect(find.text('销售设置'), findsNothing);
    for (final label in [
      '正常',
      '¥120.00',
      '¥89.00',
      '280 克（M）',
      '拉绒水洗',
      '配色、对条、防脱线',
      '颜色与尺码',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('销售设置单独清除特价，网络错误重试同一请求，成功刷新列表和详情', (tester) async {
    final writes = <Map<String, dynamic>>[];
    StyleDetail? updated;
    await _open(tester, (request) async {
      if (request.method == 'GET') return _json(_item);
      expect(request.method, 'PATCH');
      expect(request.url.path, ApiPath.stylesSalesSettingsPartialUpdate(6));
      writes.add(jsonDecode(request.body));
      if (writes.length == 1) return http.Response('unavailable', 502);
      if (writes.length == 2) return http.Response('{}', 401);
      return _json({..._item, 'promotion_price': null});
    }, onUpdated: (value) => updated = value);
    await _tap(tester, '销售设置');
    final promo = find.byType(TextFormField).last;
    await tester.enterText(promo, '0');
    await _tap(tester, '保存');
    expect(find.text('特价须大于零'), findsOneWidget);
    expect(writes, isEmpty);
    await tester.enterText(promo, '');
    await _tap(tester, '保存');
    expect(writes.single, {
      'request_key': isNotEmpty,
      'expected_revision': 7,
      'expected_sales_version': 'v1',
      'promotion_price': null,
    });
    await _tap(tester, '重试保存');
    expect(writes.last, writes.first);
    await _tap(tester, '重试保存');
    expect(writes, hasLength(3));
    expect(writes.first, writes.last);
    expect(updated?.id, 6);
    expect(updated?.promotionPrice, isNull);
    expect(find.text('¥120.00'), findsOneWidget);
    expect(find.text('¥89.00'), findsNothing);
    expect(find.text('销售设置'), findsOneWidget);
  });

  testWidgets('不可重新标新时仅能选正常或其他状态，版本冲突重新读取不覆盖', (tester) async {
    final writes = <Map<String, dynamic>>[];
    var reads = 0;
    await _open(tester, (request) async {
      if (request.method == 'GET') {
        reads++;
        return _json({
          ..._item,
          'is_new': false,
          'can_mark_new': false,
          if (reads > 1) 'sale_price': '140.00',
        });
      }
      writes.add(jsonDecode(request.body));
      return http.Response('{"detail":"conflict"}', 409);
    });
    await _tap(tester, '销售设置');
    await tester.tap(find.byTooltip('销售状态'));
    await tester.pumpAndSettle();
    expect(find.text('新款'), findsNothing);
    await _tap(tester, '售完不补');
    await _tap(tester, '保存');
    expect(writes.single, {
      'request_key': isNotEmpty,
      'expected_revision': 7,
      'expected_sales_version': 'v1',
      'sale_status': 'sell_through',
      'is_new': false,
    });
    await _tap(tester, '重新读取');
    expect(writes, hasLength(1));
    expect(reads, 2);
    expect(find.text('¥140.00'), findsOneWidget);
    expect(find.text('售完不补'), findsNothing);
  });
}
