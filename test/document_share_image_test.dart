import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/document_share_image.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _secret = '绝不可向客户展示';
const _item = ShipmentLineRead(
  id: 71,
  styleId: 7,
  styleCode: 'A0001',
  styleName: '毛衣',
  color: '红色',
  size: 'M',
  unitPrice: '22.33',
  quantity: 3,
  returnable: 2,
  notes: _secret,
);
const _deduction = ShipmentLineRead(
  id: 72,
  styleCode: '',
  styleName: '',
  specialName: '抹零',
  color: '',
  size: '',
  unitPrice: '-0.99',
  quantity: 1,
  returnable: 0,
);
ShipmentRead _sale({
  List<ShipmentLineRead> lines = const [_item, _deduction],
  bool voided = false,
}) => ShipmentRead(
  id: 41,
  code: 'XS-41',
  orderCode: '',
  customer: '张三',
  customerCode: '0007',
  warehouseName: _secret,
  labelRequirement: _secret,
  clerkName: _secret,
  notes: _secret,
  quantity: 4,
  postedAt: '2026-11-22T15:00:00',
  businessDate: '2026-11-20',
  // 66.99 - 0.99 plus a 20.00 balance brought forward.
  grossAmount: voided ? '0.00' : '86.00',
  paidAmount: voided ? '0.00' : '60.33',
  receivableAmount: '25.67',
  outstandingAmount: voided ? '0.00' : '10.67',
  isVoid: voided,
  lines: lines,
);

String visibleContent(ShareSheet sheet) => jsonEncode([
  sheet.title,
  sheet.code,
  sheet.details,
  sheet.totals,
  for (final item in sheet.items)
    [
      item.title,
      item.subtitle,
      item.quantityText,
      item.quantities,
      item.unitPrice,
      item.subtotal,
      item.details,
    ],
]);

void main() {
  testWidgets('销售单打印将页图交给 Android 打印服务', (tester) async {
    const channel = MethodChannel('garment_erp/document_print');
    final messenger = tester.binding.defaultBinaryMessenger;
    MethodCall? printRequest;
    messenger.setMockMethodCallHandler(channel, (call) async {
      printRequest = call;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final api = ErpApi(
      client: MockClient((request) async {
        expect(request.method, 'GET');
        return http.Response('', 404);
      }),
    );
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DocumentShareButton(api: api, token: 'test', document: _sale()),
        ),
      ),
    );
    await tester.runAsync(() async {
      await tester.tap(find.text('打印'));
      for (var i = 0; i < 100 && printRequest == null; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
      }
    });
    await tester.pumpAndSettle();
    expect(printRequest?.method, 'print');
    expect(printRequest?.arguments['code'], 'XS-41');
    expect((printRequest?.arguments['pages'] as List).single, isA<Uint8List>());
    expect(find.text('发送到微信'), findsNothing);
  });

  TestWidgetsFlutterBinding.ensureInitialized();

  test('订货分享附上已保存的尺寸表，修改值以红字渲染', () async {
    const table = OrderMeasurementTable(
      title: '尺寸表（cm）',
      headings: ['测量部位', 'L 洗水后'],
      editableColumns: [1],
      rows: [
        OrderMeasurementRow(
          values: ['袖长', '58.00'],
          edits: [OrderMeasurementEdit(column: 1, value: '60.5')],
        ),
      ],
    );
    final sheet = ShareSheet.fromDocument(
      OrderRead(
        id: 1,
        code: 'DH-01',
        customerName: '示例客户',
        confirmedAt: '2099-01-01',
        lines: [
          for (final (index, color) in ['红', '白'].indexed)
            OrderLineRead(
              id: index + 1,
              styleCode: 'A001',
              styleName: '开衫',
              color: color,
              size: 'L',
              quantity: 1,
              unitPrice: '20.00',
              sent: 0,
              measurementTables: const [table],
            ),
        ],
      ),
    );
    expect(sheet.measurements.single.variants, ['红 / L', '白 / L']);
    expect(
      sheet.measurements.single.table.rows.single.edits.single.value,
      '60.5',
    );
    final pages = await sheet.render();
    expect(pages, hasLength(2));
    final codec = await ui.instantiateImageCodec(pages.last);
    final image = (await codec.getNextFrame()).image;
    final data = (await image.toByteData())!;
    var red = 0;
    for (var i = 0; i < data.lengthInBytes; i += 4) {
      if (data.getUint32(i) == 0xb92823ff) red++;
    }
    expect(red, greaterThan(0));
    image.dispose();
    codec.dispose();
  });

  test('销售单分享只取对客字段，分别显示原单成交、实收和当前欠款', () {
    final sheet = ShareSheet.fromDocument(_sale());
    expect(sheet.path, '/api/v1/shipments/41/');
    expect(sheet.details, {'客户': '张三', '开单日期': '2026-11-20'});
    final first = sheet.items.first;
    expect(
      (first.title, first.subtitle, first.unitPrice, first.subtotal),
      ('A0001', '毛衣', '22.33', '66.99'),
    );
    expect(first.quantities, {
      '红色': {'M': 3},
    });
    final last = sheet.items.last;
    expect(
      (last.title, last.quantityText, last.unitPrice, last.subtotal),
      ('抹零', '1 件', '-0.99', '-0.99'),
    );
    expect(last.quantities, isEmpty);
    expect(sheet.totals, {
      '转入账款': '¥20.00',
      '本单应收': '¥86.00',
      '开单实收': '¥60.33',
      '当前欠款': '¥10.67',
    });
    expect(visibleContent(sheet), isNot(contains(_secret)));
    final voided = ShareSheet.fromDocument(_sale(voided: true));
    expect(voided.voided, isTrue);
    expect(voided.totals.values.every((amount) => amount == '¥0.00'), isTrue);
  });

  test('订货、入库、采购和退货分别选用本单路径和公开明细', () {
    final docs = <Object>[
      const OrderRead(
        id: 1,
        code: 'DH',
        customerName: '张三',
        dueDate: '2026-12-10',
        confirmedAt: '2026-11-23',
        notes: _secret,
        labelRequirement: _secret,
        depositAmount: '2.50',
        lines: [
          OrderLineRead(
            id: 1,
            styleCode: 'A',
            styleName: '毛衣',
            color: '白',
            size: 'S',
            quantity: 2,
            unitPrice: '1.25',
            sent: 0,
            labelOverride: _secret,
            sizeRequirements: _secret,
            otherRequirements: _secret,
            notes: _secret,
          ),
        ],
      ),
      const PurchaseOrderRead(
        id: 2,
        code: 'CG',
        supplierName: '供应商A',
        orderedOn: '2026-11-22',
        dueOn: '',
        totalAmount: '30.87',
        notes: _secret,
        lines: [
          PurchaseLineRead(
            id: 1,
            item: '纱线',
            materialCode: 'M-2',
            colorCode: '01',
            unit: '公斤',
            quantity: '2.500',
            unitPrice: '12.3460',
            receivedQuantity: '0',
            subtotal: '30.87',
            notes: _secret,
          ),
        ],
      ),
      const ReceiptRead(
        id: 3,
        code: 'RK',
        warehouseName: '仓库',
        sourceRef: _secret,
        operatorName: _secret,
        receivedAt: '2026-11-20',
        notes: _secret,
        lines: [
          ReceiptLineRead(
            id: 99,
            styleCode: 'A',
            styleName: '毛衣',
            color: '红',
            size: 'S',
            quantity: 3,
            notes: _secret,
          ),
        ],
      ),
      const SalesReturnRead(
        id: 4,
        code: 'TH',
        customerId: 1,
        customerName: '张三',
        warehouseName: '仓库',
        postedByName: _secret,
        postedAt: '2026-11-22',
        notes: _secret,
        amount: '11.50',
        lines: [
          SalesReturnLineRead(
            styleCode: 'A',
            styleName: '毛衣',
            color: '红',
            size: 'S',
            unitPrice: '5.75',
            quantity: 2,
            notes: _secret,
          ),
        ],
      ),
      const ReturnRequestRead(
        id: 5,
        code: 'SQ',
        shipmentCode: 'XS-10',
        customer: '张三',
        styleCode: 'A',
        quantity: 2,
        reason: _secret,
        createdAt: '2026-11-23',
        notes: _secret,
      ),
    ];
    final sheets = docs.map(ShareSheet.fromDocument).toList();
    expect(sheets.map((s) => s.path), [
      '/api/v1/orders/1/',
      '/api/v1/purchases/2/',
      '/api/v1/receipts/3/',
      '/api/v1/sales-returns/4/',
      '/api/v1/returns/5/',
    ]);
    for (final sheet in sheets) {
      expect(sheet.items, hasLength(1));
      expect(visibleContent(sheet), isNot(contains(_secret)));
    }
    expect(sheets[0].totals, {'订货金额': '¥2.50', '约定首付': '¥2.50'});
    final material = sheets[1].items.single;
    expect(
      (
        material.title,
        material.subtitle,
        material.details['物料色号'],
        material.quantityText,
        material.unitPrice,
        material.subtotal,
      ),
      ('M-2', '纱线', '01', '2.500 公斤', '12.3460', '30.87'),
    );
    expect(sheets[2].totals, {'入库合计': '3 件'});
    expect(sheets[3].totals, {'退货金额': '¥11.50'});
    expect(sheets[4].details['销售单号'], 'XS-10');
  });

  test('长单据逐页输出可解码 PNG，首行及末行都保留', () async {
    final lines = List.generate(
      75,
      (i) => ShipmentLineRead(
        id: i,
        styleCode: 'SKU-${i + 1}',
        styleName: '多行商品名称' * 6,
        color: '红色',
        size: 'L',
        unitPrice: '9.99',
        quantity: 1,
        returnable: 1,
      ),
    );
    final sheet = ShareSheet.fromDocument(_sale(lines: lines));
    final renderedItems = <ShareItem>[];
    final pages = await sheet.render(
      loadPhotos: (items) async {
        renderedItems.addAll(items);
        return {};
      },
    );
    expect(
      renderedItems.map((item) => item.title),
      lines.map((line) => line.styleCode),
    );
    expect(pages.length, greaterThan(2));
    for (final page in pages) {
      expect(page.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
      final codec = await ui.instantiateImageCodec(page);
      final image = (await codec.getNextFrame()).image;
      expect(image.width, 1080);
      expect(image.height, inInclusiveRange(1350, 2010));
      image.dispose();
      codec.dispose();
    }
  });

  test('大数量或长尺码自动减少每组列数，各列依次完整输出', () {
    final quantities = {
      '红': {
        for (final size in ['S', 'M', 'L', 'XL', '2XL']) size: 99999999,
        '加长定制尺码': 1,
      },
    };
    final item = ShareItem(
      title: 'A',
      quantityText: '',
      quantities: quantities,
    );
    final bands = shareSizeBands(item);
    expect(bands.length, greaterThan(1));
    expect(bands.expand((b) => b), item.sizes);
    expect(bands.every((band) => band.length < 5), isTrue);
  });

  test('导出位图内含款图，缺图时照常输出竖图', () async {
    const sheet = ShareSheet(
      title: '采购入库单',
      code: 'RK-TEST',
      path: '',
      details: {},
      items: [
        ShareItem(
          title: 'A',
          styleId: 1,
          quantityText: '3 件',
          quantities: {
            '红色': {'M': 3},
          },
        ),
      ],
    );
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(const Color(0xfffe019a), BlendMode.src);
    final picture = recorder.endRecording();
    final photo = await picture.toImage(12, 12);
    addTearDown(photo.dispose);
    addTearDown(picture.dispose);
    for (final withPhoto in [false, true]) {
      final pages = await sheet.render(
        loadPhotos: (items) async => {if (withPhoto) items.single: photo},
      );
      final decoder = await ui.instantiateImageCodec(pages.single);
      final image = (await decoder.getNextFrame()).image;
      expect(image.height, greaterThan(image.width));
      final pixels = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      var containsPhoto = false;
      for (var i = 0; i < pixels.lengthInBytes; i += 4) {
        if (pixels.getUint32(i) == 0xfe019aff) {
          containsPhoto = true;
          break;
        }
      }
      expect(containsPhoto, withPhoto);
      image.dispose();
      decoder.dispose();
    }
  });

  testWidgets('员工先预览，取消或拒绝发送不写分享状态', (tester) async {
    const channel = MethodChannel('garment_erp/document_share');
    var sends = 0;
    var requests = 0;
    var changed = 0;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      expect(call.method, 'sendImages');
      expect(call.arguments['pages'], isNotEmpty);
      sends++;
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    final api = ErpApi(
      client: MockClient((request) async {
        if (request.method == 'GET') {
          expect(request.url.path, contains('/styles/7/images/'));
          return http.Response('', 404);
        }
        expect(request.url.path, '/api/v1/shipments/41/confirm-share/');
        requests++;
        return requests == 1
            ? http.Response('{}', 503)
            : http.Response(
                '{"share_confirmed_at":"2026-11-24T09:00:00Z"}',
                200,
              );
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DocumentShareButton(
            api: api,
            token: 'test',
            document: _sale(),
            onShared: () => changed++,
          ),
        ),
      ),
    );
    Future<void> settle() async {
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pumpAndSettle();
    }

    Future<void> preview() async {
      await tester.runAsync(() async {
        await tester.tap(find.text('微信分享'));
        // Wait for the asynchronous engine PNG encoder before advancing the
        // fake-time dialog transition.
        for (int i = 0; i < 100; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 10));
          await tester.pump();
          if (find.text('发送到微信').evaluate().isNotEmpty) break;
        }
      });
      await tester.pumpAndSettle();
      expect(find.text('分享预览 · XS-41'), findsOneWidget);
    }

    await preview();
    await tester.tap(find.byTooltip('关闭'));
    await settle();
    expect((sends, requests, changed), (0, 0, 0));
    await preview();
    await tester.tap(find.text('发送到微信'));
    await settle();
    await tester.tap(find.text('未发送'));
    await settle();
    expect((sends, requests, changed), (1, 0, 0));
    await preview();
    await tester.tap(find.text('发送到微信'));
    await settle();
    await tester.tap(find.text('已发送'));
    await settle();
    expect((sends, requests, changed), (2, 1, 0));
    await tester.tap(find.text('已发送'));
    await settle();
    expect((sends, requests, changed), (2, 2, 1));
  });
}
