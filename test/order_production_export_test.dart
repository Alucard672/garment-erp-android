import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_production_export.dart';
import 'package:garment_erp_android/order_production_sheet.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

OrderLineRead _line(
  int id,
  String style,
  String color,
  String size,
  int quantity, {
  int? styleId,
  String? special,
  String? notes,
}) => OrderLineRead(
  id: id,
  styleId: styleId,
  styleCode: style,
  styleName: '验收款',
  color: color,
  size: size,
  quantity: quantity,
  sent: 2,
  unitPrice: '100.00',
  specialName: special,
  notes: notes,
);

OrderRead _order(List<OrderLineRead> lines, {bool voided = false}) => OrderRead(
  id: 5,
  code: 'DH-000005',
  customerName: '测试客户',
  confirmedAt: '2026-11-16T17:08:00Z',
  dueDate: '2026-11-27',
  labelRequirement: '不踩标',
  lines: lines,
  isVoid: voided,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('按订单原数量分款合并同色码，特殊货品与作废订单不进入工艺单', () {
    final lines = [
      _line(1, 'A001', '粉色', 'S', 30, styleId: 1),
      _line(2, 'A001', '粉色', 'S', 2),
      _line(3, 'A001', '白色', 'M', 20, styleId: 1),
      _line(4, 'A002', '绿色', 'L', 15, styleId: 2),
      _line(5, 'FREIGHT', '', '', 1, special: '运费'),
    ];
    final order = _order(lines);
    final styles = OrderProductionStyle.fromOrder(order);
    expect(styles.map((style) => style.code), ['A001', 'A002']);
    expect(OrderProductionSheet(order: order, style: styles.first).quantities, {
      '粉色': {'S': 32},
      '白色': {'M': 20},
    });
    expect(
      OrderProductionStyle.fromOrder(_order(lines, voided: true)),
      isEmpty,
    );
  });

  test('工艺单的尺寸区使用订单快照和红色的修改值', () async {
    final order = _order(const [
      OrderLineRead(
        id: 1,
        styleCode: 'A001',
        styleName: '开衫',
        color: '红',
        size: 'M',
        quantity: 1,
        unitPrice: '20.00',
        sent: 0,
        measurementTables: [
          OrderMeasurementTable(
            title: '尺寸表（cm）',
            headings: ['部位', 'M 洗水后'],
            editableColumns: [1],
            rows: [
              OrderMeasurementRow(
                values: ['胸围', '55.00'],
                edits: [OrderMeasurementEdit(column: 1, value: '60.5')],
              ),
            ],
          ),
        ],
      ),
    ]);
    final pages = await OrderProductionSheet(
      order: order,
      style: OrderProductionStyle.fromOrder(order).single,
    ).render();
    final codec = await ui.instantiateImageCodec(pages.first);
    final image = (await codec.getNextFrame()).image;
    final data = (await image.toByteData())!;
    var red = 0;
    for (var y = 215; y < 350; y++) {
      for (var x = 1100; x < image.width; x++) {
        if (data.getUint32((y * image.width + x) * 4) == 0xb92823ff) red++;
      }
    }
    expect(red, greaterThan(0));
    image.dispose();
    codec.dispose();
  });

  testWidgets('长表和长备注生成可解码的分页 PNG', (tester) async {
    final order = _order([
      for (var index = 1; index <= 20; index++)
        _line(index, 'A001', '颜色 $index', 'M', 30, notes: '尺寸按各色码要求核对。' * 30),
    ]);
    final specification = StyleSpecificationRead(
      bom: const [],
      measurements: const [],
      careLabel: const CareLabel(),
      sizeTable: [
        for (var index = 1; index <= 25; index++)
          SizeRowRead(
            pointId: index,
            point: '部位 $index',
            method: '折边平量',
            tolerance: '1.50',
            values: const [
              SizeCellRead(
                sizeId: 1,
                size: 'M',
                beforeWash: '50.00',
                afterWash: '48.50',
              ),
            ],
          ),
      ],
    );
    await tester.runAsync(() async {
      final pages = await OrderProductionSheet(
        order: order,
        style: OrderProductionStyle.fromOrder(order).single,
        specification: specification,
      ).render();
      expect(pages.length, greaterThan(1));
      for (final bytes in pages) {
        expect(bytes.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
        final codec = await ui.instantiateImageCodec(bytes);
        final image = (await codec.getNextFrame()).image;
        expect(image.width, 1600);
        expect(image.height, lessThanOrEqualTo(1600));
        final pixels = (await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        ))!;
        for (var y = 0; y < 75; y++) {
          for (var x = 0; x < 100; x++) {
            expect(
              pixels.getUint32((y * image.width + x) * 4),
              0xffffffff,
              reason: '测量文字不能落在左上角的留白区域',
            );
          }
        }
        image.dispose();
        codec.dispose();
      }
    });
  });

  testWidgets('从订单读完整明细，切换款号后按当前款保存 PNG', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final order = _order([
      _line(1, 'A001', '粉色', 'S', 30, styleId: 1),
      _line(2, 'A002', '白色', 'M', 20, styleId: 2),
    ]);
    final requests = <String>[];
    final api = ErpApi(
      client: MockClient((request) async {
        requests.add(request.url.path);
        if (request.url.path == '/api/v1/styles/2/images/style_image/') {
          return http.Response.bytes(
            base64Decode(
              'iVBORw0KGgoAAAANSUhEUgAAAAQAAAAGCAIAAABrW6giAAAAE0lEQVR4nGOcOXMmAwwwwVlkcgCKZgHXY52jagAAAABJRU5ErkJggg==',
            ),
            200,
            headers: {'content-type': 'image/png'},
          );
        }
        final Object response = switch (request.url.path) {
          '/api/v1/orders/5/' => order.toJson(),
          '/api/v1/styles/1/' => const StyleDetail(
            id: 1,
            code: 'A001',
            name: '验收款',
            skus: [],
          ).toJson(),
          '/api/v1/styles/2/' => const StyleDetail(
            id: 2,
            code: 'A002',
            name: '验收款',
            skus: [],
            hasStyleImage: true,
          ).toJson(),
          _ => throw StateError('Unexpected request ${request.url}'),
        };
        return http.Response.bytes(utf8.encode(jsonEncode(response)), 200);
      }),
    );
    addTearDown(api.close);
    const channel = MethodChannel('garment_erp/production_image_export');
    MethodCall? saving;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      saving = call;
      return true;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OrderProductionExportButton(
            api: api,
            token: 'staff',
            order: _order([order.lines.first]),
          ),
        ),
      ),
    );
    await tester.tap(find.text('导出工艺单'));
    Future<void> waitForPreview() async {
      for (var attempt = 0; attempt < 30; attempt++) {
        await tester.pump(const Duration(milliseconds: 40));
        if (find.text('保存 PNG').evaluate().isNotEmpty) return;
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
      }
      expect(find.text('保存 PNG'), findsOneWidget);
    }

    await waitForPreview();
    final selector = tester.widget<DropdownButton<int>>(
      find.byType(DropdownButton<int>),
    );
    selector.onChanged!(1);
    await waitForPreview();
    await tester.tap(find.text('保存 PNG'));
    await tester.pumpAndSettle();
    expect(requests, [
      '/api/v1/orders/5/',
      '/api/v1/styles/1/',
      '/api/v1/styles/2/',
      '/api/v1/styles/2/images/style_image/',
    ]);
    expect(saving?.method, 'savePng');
    expect(saving?.arguments['name'], '工艺单-DH-000005-A002.png');
    expect((saving?.arguments['bytes'] as Uint8List).take(4), [
      137,
      80,
      78,
      71,
    ]);
    expect(find.text('已保存 PNG 图片'), findsOneWidget);
  });
}
