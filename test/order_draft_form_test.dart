import 'package:garment_erp_android/wheel_date.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:garment_erp_android/tablet_dialog.dart';
import 'package:garment_erp_android/tablet_filter_panel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/design_system/components/document_totals_bar.dart';
import 'package:garment_erp_android/draft.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/label_requirement.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_style_inline_entry.dart';
import 'package:garment_erp_android/order_sku_matrix.dart';
import 'package:garment_erp_android/main.dart';
import 'package:garment_erp_android/order_draft_form.dart';
import 'package:garment_erp_android/order_line_terms.dart';
import 'package:garment_erp_android/order_terms_editor.dart';
import 'package:garment_erp_android/sales_fields.dart';
import 'package:garment_erp_android/sale_clipboard.dart';
import 'package:garment_erp_android/sale_code_entry.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/shipment_settlement.dart';
import 'package:garment_erp_android/style_sales.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/legacy_document_client.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

final _enteredPrice = find.byKey(const ValueKey('order-style-unit-price'));
final _manualPrice = find.byKey(const ValueKey('order-style-adjustment'));
final _lineNotes = find.byKey(const ValueKey('direct-style-notes'));

void _expectFreshEntry(WidgetTester tester, {required String customerPrice}) {
  expect(find.textContaining('已选'), findsNothing);
  expect(find.textContaining('追加'), findsNothing);
  expect(find.text('0 件'), findsWidgets);
  expect(find.text('客户价 ¥$customerPrice'), findsOneWidget);
  expect(find.text('¥$customerPrice'), findsWidgets);
  expect(find.text('尺寸表').hitTestable(), findsOneWidget);
  expect(_enteredPrice.hitTestable(), findsOneWidget);
  expect(_manualPrice.hitTestable(), findsOneWidget);
  expect(_lineNotes.hitTestable(), findsOneWidget);
  expect(tester.widget<TextFormField>(_enteredPrice).controller!.text, isEmpty);
  expect(tester.widget<TextFormField>(_manualPrice).controller!.text, isEmpty);
  expect(tester.widget<TextField>(_lineNotes).controller!.text, isEmpty);
  final fields = find.descendant(
    of: find.byType(OrderSkuMatrix),
    matching: find.byType(TextFormField),
  );
  expect(fields, findsWidgets);
  for (final field in tester.widgetList<TextFormField>(fields)) {
    expect(field.controller!.text, isEmpty);
  }
}

bool _requirement(WidgetTester tester, String label) => tester
    .widget<OrderRequirementSwitch>(
      find.byKey(ValueKey(('order-requirement', label))),
    )
    .value;

void main() {
  testWidgets('放大字号的窄收款区按操作顺序显示且可切换五种方式', (tester) async {
    final draft = OrderDraft();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
            child: SingleChildScrollView(
              child: SizedBox(
                width: 286,
                child: DirectSaleSettlement(
                  draft: draft,
                  onPaymentChanged: (method, amount) =>
                      draft.salePayments[method] = amount,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final cash = find.byKey(
      const ValueKey(('sale-payment', PaymentMethod.cash)),
    );
    expect(
      tester.getTopLeft(find.text('现金收款')).dy,
      lessThan(tester.getTopLeft(find.text('应收')).dy),
    );
    await tester.enterText(cash, '12.50');
    await tester.ensureVisible(find.text('汇款'));
    await tester.tap(find.text('汇款'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey(('sale-payment', PaymentMethod.bankTransfer))),
      findsOneWidget,
    );
    expect(find.byTooltip('现金 · ¥12.50'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('款号页键盘跟随输入框，窄屏用系统键盘并保留查询和备注', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 540));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: SaleCodeEntry(
          direct: true,
          customerSelected: false,
          load: (query, page) async => const PaginatedStyleList(
            count: 1,
            results: [Style(id: 2, code: 'S02', name: '针织衫')],
          ),
          styleEntry: (_, _, _, _, _) => const SizedBox.shrink(),
          onHistory: () async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    final code = find.widgetWithText(TextField, '请输入款号');
    expect(
      tester.getSize(code).height,
      lessThanOrEqualTo(TabletUi.fieldHeight + 2),
    );
    expect(find.text('隐藏'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('隐藏'), findsNothing);
    expect(code, findsOneWidget);
    await tester.tap(code);
    await tester.pumpAndSettle();
    expect(find.text('隐藏'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('隐藏'), findsNothing);
    await tester.enterText(code, 'S0');
    await tester.tap(find.text('查询'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'S02'), findsOneWidget);
    expect(find.text('折扣'), findsNothing);
    await tester.binding.setSurfaceSize(const Size(380, 640));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(code).controller!.text, 'S0');
    expect(tester.widget<TextField>(code).keyboardType, TextInputType.text);
    expect(find.text('备注').hitTestable(), findsOneWidget);
    expect(find.byTooltip('购买记录').hitTestable(), findsOneWidget);
    await tester.binding.setSurfaceSize(const Size(840, 300));
    await tester.pumpAndSettle();
    await tester.tap(code);
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(code).keyboardType, TextInputType.text);
    expect(find.text('隐藏'), findsNothing);
  });

  test('粘贴表格解析四列、表头和换行，并拒绝错误数量', () {
    expect(parseSaleClipboard('款号\t颜色\t尺码\t数量\r\nA101\t红\tM\t2'), [
      (code: 'A101', color: '红', size: 'M', quantity: 2),
    ]);
    expect(() => parseSaleClipboard('A101\t红\tM\t0'), throwsFormatException);
    expect(() => parseSaleClipboard('A101\t红\tM'), throwsFormatException);
  });

  test('复制订货保留客户约定和行顺序，允许换客且不会带入待重试或收款', () {
    const style = StyleDetail(
      id: 10,
      code: 'K001',
      name: '外套',
      salePrice: '100.00',
      skus: [Sku(id: 11, color: '墨绿', size: 'M')],
    );
    final source = OrderDraft(
      customer: const Customer(id: 1, code: 'C1', name: '旧客户'),
      orderType: OrderType.sample,
      dueDate: '2026-12-22',
      businessDate: '2026-11-20',
      depositPercent: '20.00',
      paymentTermDays: 15,
      paymentMethod: PaymentMethod.cash,
      paidAmount: '35.00',
      styles: [style],
      notes: '分批发',
      saleRows: [],
      pending: const OrderWrite(
        customerId: 1,
        dueDate: '2026-12-22',
        requestKey: 'previous',
        lines: [],
      ),
    );
    source.addSaleSpecial(
      const OrderItemWrite(specialName: '运费', quantity: 1, unitPrice: '5.00'),
    );
    final key = source.insertSaleSkus(1, {11: 3})[11]!;
    source.orderLineTerms[key] = const OrderLineTerms(
      labelOverride: '侧缝标',
      sewWashLabel: true,
      dueDate: '2026-12-21',
      sizeRequirements: '袖长增加 2 cm',
      otherRequirements: '分袋',
    );
    source.lineNotes[key] = '补样';
    source.skuDiscounts[key] = '80';
    final copy = source.copyForNewOrder();
    expect(copy.pending, isNull);
    expect(copy.businessDate, isNull);
    expect(copy.paymentMethod, PaymentMethod.cash);
    expect(copy.salePayments, isEmpty);
    expect(copy.orderType, OrderType.sample);
    expect(copy.depositPercent, '20.00');
    expect(copy.paymentTermDays, 15);
    expect(copy.orderItems.map((i) => i.quantity), [1, 3]);
    expect(copy.netUnitPrice(style, style.skus.single), '100.00');
    expect(copy.orderItems.last.unitDiscountAmount, anyOf(isNull, '0.00'));
    expect(copy.orderItems.last.sizeRequirements, '袖长增加 2 cm');
    expect(copy.orderItems.last.labelOverride, '侧缝标');
    expect(copy.orderItems.last.sewWashLabel, isTrue);
    expect(copy.orderItems.last.styleDueDate, '2026-12-21');
    expect(copy.saleItems.last.toJson(), isNot(contains('style_due_date')));
    expect(copy.saleItems.last.sewWashLabel, isTrue);
    expect(copy.orderItems.last.notes, '补样');
    copy.customer = const Customer(id: 2, code: 'C2', name: '新客户');
    copy.quantities[key] = 1;
    expect(source.quantities[key], 3);
    expect(source.customer!.id, 1);
    expect(source.pending!.requestKey, 'previous');
  });

  test('旧草稿可以保留货品，多色码回填遇到已有行时顺延', () {
    const original = StyleDetail(
      id: 2,
      code: 'S02',
      name: '针织衫',
      skus: [Sku(id: 4, color: '红', size: 'M')],
    );
    final old = OrderDraft(
      styles: [original],
      quantities: {4: 1},
      specialLines: [
        const OrderItemWrite(
          specialName: '包装袋',
          quantity: 1,
          unitPrice: '1.00',
        ),
      ],
    );
    final draft = OrderDraft.decode(old.encode());
    draft.removeSaleSkus({4});
    draft.quantities.remove(4);
    draft.insertSaleSkus(0, {5: 2, 6: 3});
    expect(draft.saleRows.map((row) => row?.lineKey), [5, 6, null]);
    expect(draft.saleRows[2]?.specialIndex, 0);
    expect(draft.saleItems.map((item) => item.quantity), [2, 3, 1]);
    draft.removeSaleSpecial(0);
    expect(draft.saleRows.map((row) => row?.lineKey), [5, 6]);
  });

  testWidgets('横屏显示两款商品的颜色尺码矩阵与合计', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1080, 610));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    const sizes = ['XS', 'S', 'M', 'L', 'XL', '2XL'];
    final styles = [
      for (final (index, colors) in [
        ['红色', '白色', '墨绿'],
        ['浅灰', '米白'],
      ].indexed)
        StyleDetail(
          id: index + 1,
          code: 'A000${index + 1}',
          name: index == 0 ? '圆领毛衣' : '针织开衫',
          salePrice: '22.00',
          skus: [
            for (final (row, color) in colors.indexed)
              for (final (column, size) in sizes.indexed)
                Sku(
                  id: index * 100 + row * sizes.length + column + 1,
                  color: color,
                  size: size,
                ),
          ],
        ),
    ];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            children: [
              OrderDraftForm(
                draft: OrderDraft(
                  styles: styles,
                  quantities: {
                    for (final style in styles)
                      for (final sku in style.skus.take(4)) sku.id: 1,
                  },
                ),
                stylePhoto: (_) => const SizedBox.square(dimension: 40),
                onPickCustomer: () {},
                onPickDueDate: (_) {},
                onPickPaymentMethod: () {},
                onRemoveStyle: (_) {},
                onQuantityChanged: (_, _) {},
              ),
            ],
          ),
        ),
      ),
    );
    final matrices = tester.widgetList<DataTable>(find.byType(DataTable));
    expect(matrices, hasLength(2));
    expect(matrices.every((table) => table.columns.length == 9), isTrue);
    expect(
      matrices.every((table) => table.dataRowMinHeight! >= TabletUi.rowHeight),
      isTrue,
    );
    expect(tester.getBottomLeft(find.text('共 4 件').last).dy, lessThan(610));
    expect(tester.takeException(), isNull);
  });

  testWidgets('订货单头保留自由备注，样品快捷词在明细设置', (tester) async {
    final draft = OrderDraft(notes: '客户自提', labelRequirement: '侧缝标');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: OrderDraftForm(
              draft: draft,
              onPickCustomer: null,
              onPickDueDate: null,
              onPickPaymentMethod: null,
              onQuantityChanged: (_, _) {},
              onNotesChanged: (value) => draft.notes = value,
            ),
          ),
        ),
      ),
    );
    expect(find.text('侧缝标'), findsOneWidget);
    expect(find.text('发样'), findsNothing);
    expect(find.text('换色'), findsNothing);
    await tester.enterText(
      find.widgetWithText(TextFormField, '客户自提'),
      '客户自提，提前联系',
    );
    expect(draft.notes, '客户自提，提前联系');
    expect(OrderDraft.decode(draft.encode()).labelRequirement, '侧缝标');
  });

  testWidgets('逐款优惠直接选择，本款要求可以带入尺寸编辑', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    OrderLineSelection? saved = (terms: const OrderLineTerms(), notes: '');
    const spec = StyleSpecificationRead(
      careLabel: CareLabel(),
      bom: [],
      measurements: [Measurement(size: 'M', point: '袖长', value: '59')],
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, refresh) => Row(
              children: [
                OrderAllowancePicker(
                  value: saved!.terms.allowance,
                  original: '125.00',
                  onChanged: (v) => refresh(
                    () => saved = (
                      terms: saved!.terms.withAllowance(v),
                      notes: saved!.notes,
                    ),
                  ),
                ),
                OrderRequirementsButton(
                  selection: saved!,
                  headerLabel: '侧缝标',
                  labels: (_) async => (
                    items: const [
                      LabelCategory(id: 0, name: '不踩标'),
                      LabelCategory(id: 1, name: '侧缝标'),
                      LabelCategory(id: 2, name: '洗水标'),
                    ],
                    count: 3,
                    hasNext: false,
                  ),
                  loadSizes: () async => spec,
                  onChanged: (v) => refresh(() => saved = v),
                ),
                Text('成交单价　${saved!.terms.priceAfter('125.00')}'),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('选择单价优惠'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('¥5'));
    await tester.pumpAndSettle();
    expect(find.text('成交单价　120.00'), findsOneWidget);
    expect(find.byType(Dialog), findsNothing);
    await tester.tap(find.text('本款要求'));
    await tester.pumpAndSettle();
    expect(find.text('退样'), findsNothing);
    expect(find.text('退货'), findsNothing);
    await tester.tap(find.byTooltip('带入商品尺寸'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('M 袖长 59cm'));
    await tester.pumpAndSettle();
    expect(find.text('M 袖长 59cm'), findsOneWidget);
    await tester.tap(find.text('补样'));
    await tester.tap(find.text('拍照样'));
    await tester.enterText(
      find.widgetWithText(TextFormField, '尺寸要求'),
      '袖长增加2cm',
    );
    await tester.enterText(find.widgetWithText(TextFormField, '其他要求'), '分色包装');
    expect(find.textContaining('随单头'), findsNothing);
    expect(
      tester
          .widget<OrderRequirementSwitch>(
            find.byKey(const ValueKey(('order-requirement', '定标'))),
          )
          .value,
      isTrue,
    );
    final labelField = find.text('侧缝标');
    await tester.ensureVisible(labelField);
    await tester.pumpAndSettle();
    await tester.tap(labelField);
    await tester.pumpAndSettle();
    await tester.tap(find.text('洗水标').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(saved!.terms.allowance, '5.00');
    expect(saved!.terms.labelOverride, '洗水标');
    expect(saved!.terms.sizeRequirements, '袖长增加2cm');
    expect(saved!.terms.otherRequirements, '分色包装');
    expect(saved!.notes, '补样、拍照样');
  });

  testWidgets('本款定标需要单独选择实际要求，不定标使用明确取值', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    OrderLineSelection? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OrderRequirementsButton(
            selection: (
              terms: const OrderLineTerms(labelOverride: '不踩标'),
              notes: '',
            ),
            headerLabel: '侧缝标',
            labels: (_) async => (
              items: const [
                LabelCategory(id: 0, name: '不踩标'),
                LabelCategory(id: 1, name: '洗水标'),
              ],
              count: 2,
              hasNext: false,
            ),
            onChanged: (value) => saved = value,
          ),
        ),
      ),
    );
    await tester.tap(find.text('本款要求'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<OrderRequirementSwitch>(
            find.byKey(const ValueKey(('order-requirement', '定标'))),
          )
          .value,
      isFalse,
    );
    await tester.tap(find.byKey(const ValueKey(('order-requirement', '定标'))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(saved, isNull);
    expect(find.text('定标时必须选择具体要求。'), findsOneWidget);
    await tester.tap(find.text('请选择定标要求'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, '不踩标'), findsNothing);
    await tester.tap(find.text('洗水标'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(saved!.terms.labelOverride, '洗水标');
  });

  testWidgets('首付按比例计算，可以清空付款约定', (tester) async {
    OrderPaymentTerms? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              child: const Text('打开'),
              onPressed: () async {
                saved = await editOrderPaymentTerms(
                  context,
                  percent: '10.00',
                  days: 15,
                  amount: '1000.00',
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    final percent = find.widgetWithText(TextFormField, '约定首付比例');
    final days = find.widgetWithText(TextFormField, '付款周期');
    await tester.enterText(percent, '30');
    await tester.pump();
    expect(find.text('约定首付金额　¥300.00'), findsOneWidget);
    await tester.enterText(percent, '');
    await tester.enterText(days, '');
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(saved, (percent: null, days: null));
  });

  testWidgets('定标类别从服务端加载，列表可上下滑动后选择', (tester) async {
    final api = ErpApi(
      client: MockClient((request) async {
        expect(request.url.path, ApiPath.labelRequirementsPagesList);
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'count': 13,
              'results': [
                {'id': 0, 'name': '不踩标'},
                for (var i = 1; i <= 12; i++) {'id': i, 'name': '定标选项 $i'},
              ],
            }),
          ),
          200,
        );
      }),
    );
    addTearDown(api.close);
    String? selection;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                selection = await chooseLabelRequirement(
                  context,
                  api: api,
                  token: 'test',
                  selected: '不踩标',
                );
              },
              child: const Text('选择定标要求'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('选择定标要求'));
    await tester.pumpAndSettle();
    expect(find.text('不踩标'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('定标选项 12'),
      110,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(find.text('定标选项 12'));
    await tester.pumpAndSettle();
    expect(selection, '定标选项 12');
  });

  testWidgets('销售明细从选中的空行回填多个色码并保存位置', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    const style = StyleDetail(
      id: 2,
      code: 'S02',
      name: '针织衫',
      salePrice: '20.00',
      promotionPrice: '16.00',
      hasStyleImage: true,
      skus: [
        Sku(id: 4, color: '红', size: 'M'),
        Sku(id: 5, color: '蓝', size: 'M'),
      ],
    );
    var thumbnailRequests = 0;
    final client = MockClient((request) async {
      if (request.url.path == ApiPath.stylesImagesRetrieve(2, 'style_image')) {
        if (request.url.queryParameters['thumbnail'] == 'true') {
          thumbnailRequests++;
        }
        return http.Response.bytes(
          base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
          ),
          200,
        );
      }
      final result = switch (request.url.path) {
        ApiPath.authCapabilitiesRetrieve => {'permissions': <String>[]},
        ApiPath.authLoginCreate => {
          'token': 'test',
          'employee_id': 1,
          'username': 'tester',
          'expires_at': '2099-01-01T00:00:00Z',
          'default_warehouse': {'id': 3, 'code': 'W03', 'name': '成品仓'},
        },
        ApiPath.salesSummaryRetrieve => {
          'order_count': 0,
          'shipment_count': 0,
          'ordered': 0,
          'sent': 0,
        },
        ApiPath.shipmentsList => {'count': 0, 'results': []},
        ApiPath.stylesList => {
          'count': 1,
          'results': [
            const Style(
              id: 2,
              code: 'S02',
              name: '针织衫',
              hasStyleImage: true,
            ).toJson(),
          ],
        },
        _ when request.url.path == ApiPath.stylesRetrieve(2) => style.toJson(),
        _ => throw StateError('Unexpected request ${request.url}'),
      };
      return http.Response.bytes(utf8.encode(jsonEncode(result)), 200);
    });

    await http.runWithClient(() async {
      await tester.pumpWidget(const ErpApp());
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'tester');
      await tester.enterText(find.byType(TextField).at(1), 'test-password');
      await tester.tap(find.text('登录'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('销售开单'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('明细查询'));
      await tester.pumpAndSettle();
      final keyword = find.byKey(const ValueKey('list-keyword'));
      await tester.enterText(keyword, 'XS-查找');
      await tester.tap(find.text('查询'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('开单'));
      await tester.pumpAndSettle();

      final orderNote = find.descendant(
        of: find.byType(SalesNoteField),
        matching: find.byType(TextField),
      );
      await tester.enterText(orderNote, '先留备注');
      await tester.tap(find.text('返回'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('保留并返回'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(keyword).controller!.text, 'XS-查找');
      await tester.tap(find.text('开单'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(orderNote).controller!.text, '先留备注');

      expect(find.text('取未保存'), findsNothing);
      final toolbar = [
        '图片选款',
        '粘贴',
        '挂单',
        '更多',
        '返回',
        '保存并记账',
      ].map((label) => tester.getCenter(find.text(label))).toList();
      for (var i = 1; i < toolbar.length; i++) {
        expect(toolbar[i].dy, closeTo(toolbar.first.dy, 1));
        expect(toolbar[i].dx, greaterThan(toolbar[i - 1].dx));
      }
      expect(find.byTooltip('新增客户'), findsOneWidget);
      expect(find.text('添加货品'), findsNothing);
      expect(find.text('点击录入下一款'), findsOneWidget);
      expect(find.text('输入款号'), findsNWidgets(7));
      expect(
        tester.getCenter(find.text('现金收款')).dx,
        greaterThan(tester.getCenter(find.text('经手人')).dx),
      );
      expect(find.text('未提交'), findsOneWidget);
      await tester.tap(find.text('紧凑行高'));
      await tester.pumpAndSettle();
      expect(find.text('舒适行高'), findsOneWidget);
      final entryTable = find.descendant(
        of: find.byKey(const ValueKey('sale-entry-grid')),
        matching: find.byType(Table),
      );
      final grid = tester.renderObject<RenderTable>(entryTable);
      for (var row = 1; row <= 10; row++) {
        expect(grid.getRowBox(row).height, TabletUi.rowHeight);
      }
      await tester.tap(find.text('图片选款'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('针织衫'));
      await tester.pumpAndSettle();
      expect(find.text('现货录款'), findsOneWidget);
      expect(find.text('往来管理').hitTestable(), findsOneWidget);
      expect(find.byType(OrderQuantityPad), findsOneWidget);
      expect(find.byType(OrderStyleTypeField), findsNothing);
      await tester.tap(find.text('取消本款'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey(('quantity', 4))), findsNothing);

      final thirdRow = find.byKey(const ValueKey(('sale-style-row', 2)));
      await tester.ensureVisible(thirdRow);
      // Tapping the blank quantity cell starts selection at that same row.
      final quantityHeading = find.descendant(
        of: entryTable,
        matching: find.text('数量'),
      );
      await tester.tapAt(
        Offset(
          tester.getCenter(quantityHeading).dx,
          tester.getCenter(thirdRow).dy,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('现货录款'), findsOneWidget);
      expect(find.text('往来管理').hitTestable(), findsOneWidget);
      expect(tester.getSize(find.byType(SaleCodeEntry)).width, lessThan(1200));
      expect(find.text('零批价'), findsNothing);
      expect(find.text('打包价'), findsNothing);
      final codeInput = find.widgetWithText(TextField, '请输入款号');
      final editableCode = find.descendant(
        of: codeInput,
        matching: find.byType(EditableText),
      );
      expect(
        tester.widget<EditableText>(editableCode).focusNode.hasFocus,
        isTrue,
      );
      await tester.enterText(
        find.byKey(const ValueKey('sale-code-notes')),
        '门店自提',
      );
      await tester.enterText(codeInput, 'S0');
      tester.view.viewInsets = const FakeViewPadding(bottom: 660);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      await tester.tap(find.text('查询'));
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      final resultTile = find.widgetWithText(ListTile, 'S02');
      expect(
        find.descendant(of: resultTile, matching: find.byType(Image)),
        findsOneWidget,
      );
      final resultThumbnails = thumbnailRequests;
      expect(resultThumbnails, greaterThan(0));
      await tester.tap(resultTile);
      await tester.pumpAndSettle();
      expect(find.text('款号  S02'), findsOneWidget);
      expect(find.widgetWithText(AppBar, '现货录款'), findsOneWidget);
      expect(find.byType(OrderSkuMatrix), findsOneWidget);
      expect(find.byType(OrderLineRequirementsFields), findsNothing);
      await tester.tap(find.byKey(const ValueKey(('price-mode', true))));
      await tester.pumpAndSettle();
      expect(find.text('¥16.00'), findsNWidgets(2));
      for (final key in ['2', '下一格', '3', '完成']) {
        await tester.tap(
          find.descendant(
            of: find.byType(OrderQuantityPad),
            matching: find.text(key),
          ),
        );
        await tester.pumpAndSettle();
      }
      expect(find.text('5 件'), findsOneWidget);
      expect(find.text('¥80.00'), findsOneWidget);
      expect(find.text('门店自提'), findsOneWidget);
      await tester.tap(find.text('确认本款'));
      await tester.pumpAndSettle();
      expect(find.text('现货录款'), findsOneWidget);
      expect(find.text('已将 S02 加入草稿'), findsOneWidget);
      expect(find.text('合计应收  ¥80.00').hitTestable(), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.widgetWithText(TextField, '请输入款号'))
            .controller!
            .text,
        isEmpty,
      );
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey(('quantity', 4))), findsOneWidget);
      expect(find.byKey(const ValueKey(('quantity', 5))), findsOneWidget);
      final table = tester.widget<Table>(find.byType(Table));
      expect(table.children[1].key, const ValueKey(('empty', 0)));
      expect(table.children[2].key, const ValueKey(('empty', 1)));
      expect(table.children[3].key, const ValueKey(4));
      expect(table.children[4].key, const ValueKey(5));
      expect(
        find.descendant(of: entryTable, matching: find.byTooltip('放大 S02 款式图')),
        findsNWidgets(2),
      );
      // One thumbnail in the style editor, one shared by both draft rows.
      expect(thumbnailRequests - resultThumbnails, 2);
      expect(
        tester.renderObject<RenderTable>(entryTable).getRowBox(3).height,
        TabletUi.rowHeight,
      );
      expect(
        tester.renderObject<RenderTable>(entryTable).getRowBox(0).height,
        TabletUi.fieldHeight,
      );
      expect(find.text('¥80.00'), findsNWidgets(2));
      expect(find.text('合计应收  ¥80.00').hitTestable(), findsOneWidget);
      expect(find.text('特价 · S02'), findsNWidgets(2));
      // Selecting the same style again starts a new entry at the regular
      // customer price. The two original promotional rows stay untouched.
      await tester.tap(find.text('图片选款'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('针织衫').hitTestable());
      await tester.pumpAndSettle();
      _expectFreshEntry(tester, customerPrice: '20.00');
      expect(
        tester
            .widget<StylePriceSelector>(find.byType(StylePriceSelector))
            .promotion,
        isFalse,
      );
      await tester.tap(
        find.descendant(
          of: find.byType(OrderQuantityPad),
          matching: find.text('2'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('2 件'), findsWidgets);
      expect(find.text('¥40.00'), findsOneWidget);
      await tester.tap(find.text('确认本款'));
      await tester.pumpAndSettle();
      expect(find.text('合计应收  ¥120.00').hitTestable(), findsOneWidget);
      expect(find.text('特价 · S02'), findsNWidgets(2));
      expect(
        tester
            .widget<TextFormField>(find.byKey(const ValueKey(('quantity', 4))))
            .controller!
            .text,
        '2',
      );
      expect(find.text('门店自提'), findsNWidgets(2));
      // Removing only the repeated red M row keeps the first two rows.
      await tester.tap(find.byTooltip('第 5 行操作'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('移出明细'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('移除'));
      await tester.pumpAndSettle();
      expect(find.text('合计应收  ¥80.00').hitTestable(), findsOneWidget);
      expect(find.text('特价 · S02'), findsNWidgets(2));
      for (final id in [4, 5]) {
        await tester.tap(find.byKey(ValueKey(('price-mode-row', id))));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey(('price-mode', false))));
        await tester.pumpAndSettle();
        expect(find.text('成交单价  ¥20.00'), findsOneWidget);
        await tester.tap(find.text('确认单价'));
        await tester.pumpAndSettle();
      }
      expect(find.text('特价 · S02'), findsNothing);
      expect(find.text('¥100.00'), findsNWidgets(2));
      for (final cell in [
        find.byKey(const ValueKey(('quantity', 4))),
        find.byKey(const ValueKey(('sku-note', 4))),
      ]) {
        final field = tester.widget<TextField>(
          find.descendant(of: cell, matching: find.byType(TextField)),
        );
        if (field.keyboardType == TextInputType.number) {
          expect(field.decoration!.enabledBorder, isA<OutlineInputBorder>());
        } else {
          expect(field.decoration!.enabledBorder, InputBorder.none);
        }
        final focused = field.decoration!.focusedBorder!;
        expect(focused.borderSide.color, salesPrimary);
        expect(focused.borderSide.width, 2);
        expect(field.style!.fontSize, TabletUi.tableText);
        expect(field.decoration!.hintStyle!.fontSize, TabletUi.tableText);
      }
      expect(find.byTooltip('调整单价'), findsNothing);
      final cash = find.byKey(
        const ValueKey(('sale-payment', PaymentMethod.cash)),
      );
      final wechat = find.byKey(
        const ValueKey(('sale-payment', PaymentMethod.wechat)),
      );
      expect(wechat, findsNothing);
      final totals = find.byType(DirectSaleTotals);
      Finder amount(String value) =>
          find.descendant(of: totals, matching: find.text(value));
      final quantity = find.byKey(const ValueKey(('quantity', 4)));
      await tester.enterText(quantity, '3');
      await tester.pump();
      expect(amount('¥120.00'), findsNWidgets(2));
      expect(find.text('合计应收  ¥120.00').hitTestable(), findsOneWidget);
      expect(amount('¥0.00'), findsOneWidget);
      await tester.enterText(quantity, '2');
      await tester.pump();
      expect(amount('¥100.00'), findsNWidgets(2));
      expect(find.text('合计应收  ¥100.00').hitTestable(), findsOneWidget);
      await tester.enterText(cash, '20');
      await tester.pump();
      expect(amount('¥20.00'), findsOneWidget);
      expect(amount('¥80.00'), findsOneWidget);
      expect(find.byTooltip('现金 · ¥20.00'), findsOneWidget);
      await tester.tap(find.text('微信'));
      await tester.pumpAndSettle();
      expect(cash, findsNothing);
      expect(tester.widget<TextFormField>(wechat).initialValue, '80.00');
      await tester.enterText(wechat, '10.50');
      await tester.pump();
      expect(amount('¥30.50'), findsOneWidget);
      expect(amount('¥69.50'), findsOneWidget);
      await tester.tap(find.text('现金'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextFormField>(cash).initialValue, '20');
      expect(find.byTooltip('微信 · ¥10.50'), findsOneWidget);
      expect(find.byTooltip('现金 · ¥20.00'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.text('¥30.50'), findsOneWidget);
      expect(find.text('¥69.50'), findsOneWidget);
      await tester.tap(find.text('更多'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('保存草稿'));
      await tester.pumpAndSettle();
      final draft = await DraftStorage(
        1,
        serverUrl: ErpApi.configuredUrl,
        direct: true,
      ).read();
      expect(draft.quantities, {4: 2, 5: 3});
      expect(draft.lineNotes, {4: '门店自提', 5: '门店自提'});
      expect(draft.orderLineTerms.keys, unorderedEquals([4, 5]));
      expect(
        draft.saleItems.map((item) => item.labelOverride),
        everyElement('不踩标'),
      );
      expect(
        draft.saleItems.map((item) => item.orderType),
        everyElement(isNull),
      );
      expect(draft.saleRows.map((row) => row?.lineKey), [null, null, 4, 5]);
      expect(draft.skuPriceAdjustments, isEmpty);
      expect(draft.salePayments[PaymentMethod.wechat], '10.50');
      await tester.tap(find.text('挂单'));
      await tester.pumpAndSettle();
      expect(find.text('输入款号'), findsNWidgets(9));
      await tester.tap(find.text('首页'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('选择挂单'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('未选客户'));
      await tester.pumpAndSettle();
      expect(find.text('¥100.00'), findsOneWidget);
      expect(find.text('¥30.50'), findsOneWidget);
      final storage = DraftStorage(
        1,
        serverUrl: ErpApi.configuredUrl,
        direct: true,
      );
      expect(await storage.parkedSales(), isEmpty);
      expect((await storage.read()).quantities, {4: 2, 5: 3});
      // Use the row itself to correct a saved line. The blue row keeps
      // its original unit price and note.
      await tester.tap(find.byKey(const ValueKey(('price-mode-row', 4))));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('line-price-unit')),
        '19',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认单价'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey(('sku-note', 4))),
        '红色另装',
      );
      await tester.pumpAndSettle();
      expect(find.text('合计应收  ¥98.00'), findsOneWidget);
      await tester.tap(find.text('更多'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('保存草稿'));
      await tester.pumpAndSettle();
      final edited = await storage.read();
      expect(edited.quantities, {4: 2, 5: 3});
      expect(edited.skuEnteredPrices, {4: '19.00'});
      expect(edited.lineNotes, {4: '红色另装', 5: '门店自提'});
      expect(edited.saleRows.map((row) => row?.lineKey), [null, null, 4, 5]);
    }, () => client);
  });

  testWidgets('现货表格为大额小计保留完整宽度', (tester) async {
    const style = StyleDetail(
      id: 1,
      code: 'A001',
      name: '针织套衫',
      salePrice: '123456.78',
      skus: [Sku(id: 2, color: '黑', size: 'M')],
    );
    final draft = OrderDraft(styles: [style], quantities: {2: 80000000});
    await tester.binding.setSurfaceSize(const Size(960, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: OrderDraftForm(
              draft: draft,
              direct: true,
              onPickDueDate: null,
              onPickPaymentMethod: null,
              onQuantityChanged: (_, _) {},
            ),
          ),
        ),
      ),
    );
    final subtotal = find.text('9876542400000.00');
    expect(subtotal, findsOneWidget);
    final paragraph = tester.renderObject<RenderParagraph>(subtotal);
    expect(
      paragraph.getMinIntrinsicWidth(double.infinity),
      lessThanOrEqualTo(paragraph.size.width + 0.01),
    );
    final baseline = tester
        .renderObject<RenderTable>(find.byType(Table))
        .getRowBox(1);
    expect(baseline.height, 40);
    expect(tester.takeException(), isNull);
  });

  testWidgets('现货发货独立保存并重试，成功后返回销售单列表', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1200, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    const serverUrl = 'http://10.0.2.2:8001';
    final orderStorage = DraftStorage(1, serverUrl: serverUrl);
    final directStorage = DraftStorage(1, serverUrl: serverUrl, direct: true);
    await orderStorage.write(
      OrderDraft(
        notes: '另一个订货草稿',
        styles: const [
          StyleDetail(
            id: 3,
            code: 'S03',
            name: '测试短袖',
            hasStyleImage: false,
            skus: [Sku(id: 6, color: '白', size: 'L')],
          ),
        ],
        quantities: {6: 1},
      ),
    );
    await directStorage.write(
      OrderDraft(
        customer: const Customer(id: 1, code: 'C01', name: '测试客户'),
        styles: const [
          StyleDetail(
            id: 2,
            code: 'S02',
            name: '测试圆领',
            salePrice: '68.50',
            skus: [Sku(id: 4, color: '米白', size: 'M')],
          ),
        ],
        quantities: {4: 2},
        lineNotes: {4: '门店自提'},
        skuEnteredPrices: {4: '67.00'},
        skuPriceAdjustments: {4: '1.50'},
        orderLineTerms: {
          4: const OrderLineTerms(
            sewWashLabel: true,
            otherRequirements: '复查袖口',
          ),
        },
      ),
    );
    final requests = <String>[];
    final historyFilters = <String>[];
    http.Response jsonResponse(Object data, int status) =>
        http.Response.bytes(utf8.encode(jsonEncode(data)), status);
    final client = MockClient((request) async {
      switch (request.url.path) {
        case ApiPath.authCapabilitiesRetrieve:
          return jsonResponse({
            'permissions': ['sales.view_order', 'fulfillment.view_shipment'],
          }, 200);
        case ApiPath.authLoginCreate:
          return jsonResponse({
            'token': 'test',
            'employee_id': 1,
            'username': 'tester',
            'expires_at': '2099-01-01T00:00:00Z',
            'default_warehouse': {'id': 3, 'code': 'W03', 'name': '成品仓'},
          }, 200);
        case ApiPath.stylesList
            when request.url.queryParameters['search'] == 'S02':
          return jsonResponse({
            'count': 1,
            'results': [
              {'id': 2, 'code': 'S02', 'name': '测试圆领'},
            ],
          }, 200);
        case ApiPath.stylesList:
        case ApiPath.ordersList:
          return jsonResponse({'count': 0, 'results': []}, 200);
        case ApiPath.shipmentsSummariesList:
        case ApiPath.shipmentsList:
          if (request.url.queryParameters['customer_id']
              case final customerId?) {
            historyFilters.add(customerId);
          }
          return jsonResponse({'count': 0, 'results': []}, 200);
        case final path when path == ApiPath.customersReceivableDetail(1):
          return jsonResponse({
            'id': 1,
            'code': 'C01',
            'name': '测试客户',
            'receivable_amount': '-15.00',
            'shipments': [],
          }, 200);
        case ApiPath.salesSummaryRetrieve:
          return jsonResponse({
            'order_count': 3,
            'shipment_count': 2,
            'ordered': 90,
            'sent': 30,
          }, 200);
        case ApiPath.staffClerksList:
          return jsonResponse({
            'count': 1,
            'results': [
              {'id': 5, 'username': 'clerk', 'name': '李店员'},
            ],
          }, 200);
        case ApiPath.shipmentsDirectCreate:
          expect(request.method, 'POST');
          requests.add(request.body);
          if (requests.length == 1) throw http.ClientException('lost response');
          return jsonResponse({'id': 8, 'code': 'XS-8'}, 201);
        default:
          throw StateError('Unexpected request ${request.url}');
      }
    });
    await http.runWithClient(() async {
      await tester.pumpWidget(const ErpApp());
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'tester');
      await tester.enterText(find.byType(TextField).at(1), 'test-password');
      await tester.tap(find.text('登录'));
      await tester.pumpAndSettle();
      expect(find.text('经营情况'), findsOneWidget);
      expect(find.text('已发件数'), findsOneWidget);
      expect(find.text('30 件', findRichText: true), findsOneWidget);
      expect(find.text('扫码'), findsOneWidget);
      await tester.tap(find.text('销售开单'));
      await tester.pumpAndSettle();
      expect(find.textContaining('销售工作台  /'), findsNothing);
      expect(find.byTooltip('扫码'), findsNothing);
      expect(find.text('扫码'), findsNothing);
      expect(
        tester.getSize(find.byKey(const ValueKey('list-keyword'))).width,
        lessThanOrEqualTo(390),
      );
      await tester.tap(find.text('开单'));
      await tester.pumpAndSettle();
      expect(find.text('新增发货'), findsNothing);
      expect(find.text('现货销售单'), findsOneWidget);

      expect(find.text('约定交期'), findsNothing);
      expect(find.text('客户结余 ¥15.00'), findsOneWidget);
      // The OPPO Pad Mini reports 960dp in landscape, including the side rail.
      await tester.binding.setSurfaceSize(const Size(960, 640));
      await tester.pumpAndSettle();
      final saleGrid = find.byKey(const ValueKey('sale-entry-grid'));
      Finder saleField(String label) => find.byWidgetPredicate(
        (widget) => widget is SalesFieldSurface && widget.label == label,
      );
      final navRight = tester.getTopRight(find.text('首页')).dx;
      expect(tester.getTopLeft(saleGrid).dx, greaterThan(navRight));
      expect(
        tester.getTopLeft(saleGrid).dy - tester.getTopLeft(saleField('客户')).dy,
        lessThanOrEqualTo(145),
        reason: '横屏单头只占三行',
      );
      final firstRow = tester.getCenter(saleField('客户')).dy;
      expect(tester.getCenter(saleField('经手人')).dy, firstRow);
      final secondRow = tester.getCenter(saleField('开单日期')).dy;
      final thirdRow = tester.getCenter(saleField('定标要求')).dy;
      expect(firstRow, lessThan(secondRow));
      expect(secondRow, lessThan(thirdRow));
      expect(tester.getCenter(saleField('默认发货仓库')).dy, secondRow);
      expect(tester.getCenter(saleField('整单备注')).dy, thirdRow);
      for (final label in ['客户', '开单日期', '默认发货仓库', '定标要求', '整单备注']) {
        final rect = tester.getRect(saleField(label));
        expect(rect.left, greaterThan(navRight), reason: label);
        expect(rect.right, lessThanOrEqualTo(960), reason: label);
        expect(
          rect.bottom,
          lessThanOrEqualTo(tester.getTopLeft(saleGrid).dy),
          reason: label,
        );
      }
      final firstQuantity = find.byKey(const ValueKey(('quantity', 4)));
      expect(firstQuantity.hitTestable(), findsOneWidget);
      final entryTable = find.descendant(
        of: saleGrid,
        matching: find.byType(Table),
      );
      void checkDensity(int rows, double height) {
        final table = tester.renderObject<RenderTable>(entryTable);
        expect(table.getRowBox(1).height, height);
        final lastBottom =
            tester.getTopLeft(entryTable).dy + table.getRowBox(rows).bottom;
        expect(
          lastBottom,
          lessThanOrEqualTo(
            tester.getTopLeft(find.byType(DirectSaleTotals)).dy,
          ),
          reason: '960 × 640 横屏须完整显示 $rows 行',
        );
      }

      checkDensity(8, 40);
      await tester.tap(find.text('紧凑行高'));
      await tester.pumpAndSettle();
      checkDensity(10, TabletUi.rowHeight);
      expect(find.text('合计应收  ¥137.00').hitTestable(), findsOneWidget);
      await tester.enterText(firstQuantity, '3');
      await tester.pump();
      expect(find.text('合计应收  ¥205.50').hitTestable(), findsOneWidget);
      await tester.enterText(firstQuantity, '2');
      await tester.pump();
      expect(find.text('合计应收  ¥137.00').hitTestable(), findsOneWidget);
      await tester.tap(find.text('舒适行高'));
      await tester.pumpAndSettle();
      await tester.tap(firstQuantity);
      await tester.pumpAndSettle();
      final active = tester.widget<Table>(entryTable).children[1];
      expect((active.decoration! as BoxDecoration).color, salesCanvas);
      await tester.tap(find.byTooltip('第 1 行操作'));
      await tester.pumpAndSettle();
      expect(find.text('移出明细'), findsOneWidget);
      await tester.tap(firstQuantity);
      await tester.pumpAndSettle();
      expect(find.text('移出明细'), findsNothing);
      expect(
        find.byKey(const ValueKey(('sku-note', 4))).hitTestable(),
        findsOneWidget,
      );
      expect(find.byTooltip('第 1 行操作').hitTestable(), findsOneWidget);
      expect(
        tester
            .getTopRight(
              find.descendant(of: saleGrid, matching: find.text('操作')),
            )
            .dx,
        lessThanOrEqualTo(960),
      );
      expect(find.text('微信').hitTestable(), findsOneWidget);
      expect(
        find
            .byKey(const ValueKey(('sale-payment', PaymentMethod.cash)))
            .hitTestable(),
        findsOneWidget,
      );
      await tester.tap(saleField('开单日期'));
      await tester.pumpAndSettle();
      expect(find.byType(BusinessCalendar), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(const Size(1200, 720));
      await tester.pumpAndSettle();
      await tester.tap(find.text('更多'));
      await tester.pumpAndSettle();
      expect(find.text('特殊货品'), findsOneWidget);
      await tester.tap(find.text('历史记录'));
      await tester.pumpAndSettle();
      expect(find.text('当前客户的销售记录'), findsOneWidget);
      expect(historyFilters, ['1']);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('点击录入下一款'));
      await tester.pumpAndSettle();
      final codeBox = find.widgetWithText(TextField, '请输入款号');
      await tester.enterText(codeBox, 'A0001');
      await tester.tap(find.text('购买记录'));
      await tester.pumpAndSettle();
      expect(find.text('当前客户的销售记录'), findsOneWidget);
      expect(historyFilters, ['1', '1']);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(codeBox).controller!.text, 'A0001');
      // Re-entering a saved SKU copies the style flags, never its price or note.
      await tester.binding.setSurfaceSize(const Size(960, 640));
      await tester.pumpAndSettle();
      await tester.enterText(codeBox, 'S02');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      _expectFreshEntry(tester, customerPrice: '68.50');
      await tester.tap(
        find.descendant(
          of: find.byType(OrderQuantityPad),
          matching: find.text('1'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('收起键盘'));
      await tester.pumpAndSettle();
      expect(find.text('本款要求'), findsOneWidget);
      expect(_requirement(tester, '踩洗唛'), isTrue);
      expect(_requirement(tester, '件包'), isFalse);
      await tester.ensureVisible(find.text('件包'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('件包'));
      await tester.pumpAndSettle();
      expect(_requirement(tester, '件包'), isTrue);
      await tester.enterText(_enteredPrice, '65');
      await tester.tap(find.byTooltip('增加 1 元'));
      await tester.enterText(_lineNotes, '改为快递');
      await tester.pumpAndSettle();
      expect(find.text('¥66.00'), findsWidgets);
      await tester.tap(find.text('确认本款'));
      await tester.pumpAndSettle();
      expect(find.text('同步修改同款要求？'), findsOneWidget);
      await tester.tap(find.text('同步修改'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(codeBox).controller!.text, isEmpty);
      expect(find.text('合计应收  ¥203.00'), findsOneWidget);
      expect(requests, isEmpty);
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      await tester.binding.setSurfaceSize(const Size(1200, 720));
      await tester.pumpAndSettle();
      expect(tester.widget<TextFormField>(firstQuantity).controller!.text, '2');
      expect(find.text('改为快递'), findsOneWidget);
      expect(find.byType(DataTable), findsNothing);
      final submit = find.widgetWithText(TabletAction, '保存并记账');
      expect(find.text('发货仓'), findsOneWidget);
      expect(find.text('成品仓'), findsOneWidget);
      expect(find.text('选择仓库'), findsNothing);
      expect(
        tester.getTopLeft(submit).dy,
        lessThan(tester.getTopLeft(find.text('客户')).dy),
      );
      await tester.tap(find.text('返回'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('保留并返回'));
      await tester.pumpAndSettle();
      expect(find.text('开单'), findsOneWidget);
      await tester.tap(find.text('开单'));
      await tester.pumpAndSettle();
      expect(find.text('新增发货'), findsNothing);
      expect(find.text('现货销售单'), findsOneWidget);
      expect(find.text('成品仓'), findsOneWidget);
      final clerk = find.widgetWithText(SalesFieldSurface, '经手人');
      await tester.tap(clerk);
      await tester.pumpAndSettle();
      await tester.tap(find.text('李店员'));
      await tester.pumpAndSettle();
      expect(find.text('李店员'), findsOneWidget);
      await tester.tap(find.byTooltip('清除经手人'));
      await tester.pumpAndSettle();
      expect(find.text('未选择'), findsOneWidget);
      await tester.tap(clerk);
      await tester.pumpAndSettle();
      await tester.tap(find.text('李店员'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey(('sale-payment', PaymentMethod.cash))),
        '8.35',
      );
      await tester.tap(find.text('微信'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey(('sale-payment', PaymentMethod.wechat))),
        '12.60',
      );
      await tester.tap(saleField('开单日期'));
      await tester.pumpAndSettle();
      tester
          .widget<BusinessCalendar>(find.byType(BusinessCalendar))
          .onDateChanged(DateTime(2040, 6, 25));
      await tester.pumpAndSettle();
      expect(find.text('2040-06-25'), findsOneWidget);
      await tester.tap(submit);
      await tester.pumpAndSettle();

      expect(requests, hasLength(1));
      final payload = jsonDecode(requests.single) as Map<String, dynamic>;
      expect(payload['business_date'], '2040-06-25');
      expect(payload['warehouse_id'], 3);
      expect(payload['use_default_warehouse'], isTrue);
      expect(payload['clerk_id'], 5);
      expect(payload['payment_method'], isNull);
      expect(payload['payment_breakdown'], containsPair('cash', '8.35'));
      expect(payload['payment_breakdown'], containsPair('wechat', '12.60'));
      expect(payload.containsKey('due_date'), isFalse);
      final lines = (payload['lines'] as List).cast<Map<String, dynamic>>();
      expect(lines, hasLength(2));
      for (final line in lines) {
        expect(line['sku_id'], 4);
        expect(line['independent_packaging'], isTrue);
        expect(line['sew_wash_label'], isTrue);
        expect(line['order_type'], isNull);
        expect(line['style_due_date'], isNull);
      }
      final original = lines.first;
      expect(original['quantity'], 2);
      expect(original['notes'], '门店自提');
      expect(original['entered_unit_price'], '67.00');
      expect(original['unit_price_adjustment'], '1.50');
      expect(original['expected_unit_price'], '68.50');
      expect(original['other_requirements'], '复查袖口');
      final extra = lines.last;
      expect(extra['quantity'], 1);
      expect(extra['notes'], '改为快递');
      expect(extra['entered_unit_price'], '65.00');
      expect(extra['unit_price_adjustment'], '1.00');
      expect(extra['expected_unit_price'], '66.00');
      expect(extra['other_requirements'], anyOf(isNull, isEmpty));
      expect(
        (await directStorage.read()).pendingShipment?.requestKey,
        payload['request_key'],
      );
      expect(find.text('待核对'), findsOneWidget);
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, '收齐余款'))
            .onPressed,
        isNull,
      );
      await tester.tap(find.text('重试保存'));
      await tester.pumpAndSettle();
      expect(requests, [requests.first, requests.first]);
      expect(find.text('发货单 XS-8 已保存。'), findsOneWidget);
      expect(find.text('开单'), findsOneWidget);
      expect((await directStorage.read()).customer, isNull);
      expect((await orderStorage.read()).notes, '另一个订货草稿');

      await tester.tap(find.text('销售订货'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('新增客户订货'));
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(find.widgetWithText(TabletAction, '保存')).dx,
        greaterThan(tester.getCenter(find.widgetWithText(TextButton, '返回')).dx),
      );
      await tester.tap(find.text('返回'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('清空并返回'));
      await tester.pumpAndSettle();
      expect(find.text('新增客户订货'), findsOneWidget);
      expect((await orderStorage.read()).hasLines, isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => client);
  });

  testWidgets('无基础售价时带调价的本款仍可确认到草稿', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Map<int, int>? confirmedQuantities;
    String? adjustment;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OrderStyleInlineEntry(
            load: () async => const StyleDetail(
              id: 5,
              code: 'A05-2096',
              name: '圆领开衫',
              skus: [Sku(id: 10, color: '橘红', size: 'F')],
            ),
            availableRows: 10,
            headerLabel: '不踩标',
            loadLabels: (_) async =>
                (count: 0, hasNext: false, items: <LabelCategory>[]),
            customerPriceAdjustment: '0.00',
            initialOrderType: OrderLineType.order,
            onCancel: () {},
            onConfirm: (_, result) {
              confirmedQuantities = result.added;
              adjustment = result.newLine.price.manual;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey(10)),
        matching: find.byType(TextFormField),
      ),
      '1',
    );
    await tester.enterText(
      find.byKey(const ValueKey('order-style-adjustment')),
      '2',
    );
    await tester.pumpAndSettle();
    expect(find.text('取消本款'), findsOneWidget);
    expect(find.textContaining('保存整单前需补齐售价'), findsOneWidget);
    await tester.tap(find.text('确认本款'));
    await tester.pumpAndSettle();
    expect(confirmedQuantities, {10: 1});
    expect(adjustment, '2.00');
  });

  testWidgets('保存订单直接提交，失败时保留录入并可重试同一次请求', (tester) async {
    await tester.runAsync(() async {
      final font = FontLoader('Noto Sans SC')
        ..addFont(rootBundle.load('assets/fonts/NotoSansSC-VF.ttf'));
      await font.load();
    });
    await tester.binding.setSurfaceSize(const Size(1200, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
    final storage = DraftStorage(1, serverUrl: 'http://10.0.2.2:8001');
    await storage.write(
      OrderDraft(
        customer: const Customer(id: 1, code: 'C01', name: '测试客户'),
        dueDate: '2026-12-01',
        styles: const [
          StyleDetail(
            id: 2,
            code: 'S02',
            name: '测试圆领',
            salePrice: '68.50',
            hasStyleImage: true,
            skus: [Sku(id: 4, color: '米白', size: 'M')],
          ),
        ],
        quantities: {4: 6},
      ),
    );
    final requests = <String>[];
    final imageRequests = <Uri>[];
    const saved = {
      'id': 3,
      'code': 'SO-3',
      'customer_name': '测试客户',
      'due_date': '2026-12-01',
      'confirmed_at': '2026-11-17T08:00:00Z',
      'lines': [],
    };
    http.Response jsonResponse(Object data, int status) =>
        http.Response.bytes(utf8.encode(jsonEncode(data)), status);
    final client = legacyDocumentClient((request) async {
      if (request.url.path == ApiPath.stylesList) {
        return jsonResponse({
          'count': 3,
          'results': [
            {'id': 2, 'code': 'S02', 'name': '测试圆领'},
            {'id': 5, 'code': 'S05', 'name': '测试翻领'},
            {'id': 6, 'code': 'S06', 'name': '测试开衫'},
          ],
        }, 200);
      }
      if (request.url.path == ApiPath.stylesRetrieve(5)) {
        return jsonResponse({
          'id': 5,
          'code': 'S05',
          'name': '测试翻领',
          'has_style_image': false,
          'sale_price': '76.00',
          'specification': const StyleSpecificationRead(
            bom: [],
            measurements: [],
            sizeTable: [
              SizeRowRead(
                pointId: 1,
                point: '袖长',
                values: [
                  SizeCellRead(sizeId: 1, size: 'M', afterWash: '56'),
                  SizeCellRead(sizeId: 2, size: 'L', afterWash: '58'),
                ],
              ),
            ],
            sizeOptions: SizeTableOptions(
              templateName: '',
              columns: ['after_wash'],
            ),
            careLabel: CareLabel(),
          ).toJson(),
          'skus': [
            {'id': 11, 'color': '黑色', 'size': 'M'},
            {'id': 10, 'color': '黑色', 'size': 'L'},
          ],
        }, 200);
      }
      if (request.url.path == ApiPath.stylesRetrieve(6)) {
        return jsonResponse(
          const StyleDetail(
            id: 6,
            code: 'S06',
            name: '测试开衫',
            salePrice: '40.00',
            skus: [Sku(id: 13, color: '藏蓝', size: 'F')],
          ).toJson(),
          200,
        );
      }
      if (request.url.path == ApiPath.labelRequirementsPagesList) {
        return jsonResponse({
          'count': 1,
          'results': [
            {'id': 1, 'name': '侧缝标'},
          ],
        }, 200);
      }
      if (request.url.path == '/api/v1/styles/2/images/style_image/') {
        expect(request.headers['authorization'], 'Bearer test');
        imageRequests.add(request.url);
        return http.Response.bytes(
          base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
          ),
          200,
          headers: {'content-type': 'image/png'},
        );
      }
      if (request.url.path == ApiPath.authLoginCreate) {
        return http.Response(
          '{"token":"test","employee_id":1,"username":"tester","expires_at":"2099-01-01T00:00:00Z"}',
          200,
        );
      }
      if (request.url.path == ApiPath.authCapabilitiesRetrieve) {
        return http.Response(
          '{"permissions":["sales.view_order","fulfillment.view_shipment"]}',
          200,
        );
      }
      if (request.url.path == ApiPath.salesSummaryRetrieve) {
        return jsonResponse({
          'order_count': 0,
          'shipment_count': 0,
          'ordered': 0,
          'sent': 0,
        }, 200);
      }
      if (request.url.path == ApiPath.ordersDepositCapabilitiesRetrieve) {
        return jsonResponse({'can_record_deposit': true}, 200);
      }
      if (request.method == 'GET') {
        expect(request.url.path, ApiPath.ordersList);
        return jsonResponse({
          'count': requests.length == 3 ? 1 : 0,
          'results': requests.length == 3 ? [saved] : [],
        }, 200);
      }
      expect(request.url.path, ApiPath.ordersWithDepositCreate);
      requests.add(request.body);
      if (requests.length == 1) {
        return jsonResponse({
          'detail': '请检查输入内容。',
          'code': 'invalid',
          'request_id': 'trace-2',
          'field_errors': [
            {'path': 'lines[1].quantity', 'label': '数量', 'message': '请核对数量。'},
          ],
        }, 400);
      }
      if (requests.length == 2) throw http.ClientException('lost response');
      return jsonResponse(saved, 201);
    });
    await http.runWithClient(() async {
      await tester.pumpWidget(const ErpApp());
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'tester');
      await tester.enterText(find.byType(TextField).at(1), 'test-password');
      await tester.tap(find.text('登录'));
      await tester.pumpAndSettle();
      expect(find.text('欢迎回来，tester'), findsOneWidget);
      expect(imageRequests.single.queryParameters['thumbnail'], 'true');
      await tester.tap(find.text('新增客户订货'));
      await tester.pumpAndSettle();

      expect(find.text('返回'), findsOneWidget);
      expect(find.text('保存草稿'), findsNothing);
      Rect fieldBox(String label) => tester.getRect(
        find
            .descendant(
              of: find.widgetWithText(SalesFieldSurface, label),
              matching: find.byType(InkWell),
            )
            .first,
      );
      expect(find.text('订单类型'), findsNothing);
      expect(find.byType(DirectSaleSettlement), findsNothing);
      expect(find.text('实收'), findsNothing);
      for (final labels in [
        ['客户', '店员', '首付/账期', '付款方式'],
        ['订货日期', '整单备注'],
      ]) {
        for (final label in labels) {
          expect(fieldBox(label).center.dy, fieldBox(labels.first).center.dy);
          expect(fieldBox(label).height, 42);
        }
      }
      expect(
        tester.getCenter(find.byKey(const ValueKey('order-deposit-input'))).dy,
        closeTo(fieldBox('订货日期').center.dy, 1),
      );
      expect(fieldBox('首付/账期').left, greaterThan(fieldBox('店员').right));
      expect(fieldBox('客户').bottom, lessThan(fieldBox('订货日期').top));
      expect(find.text('是否定标'), findsNothing);
      expect(find.text('定标要求'), findsNothing);
      final grid = find.byKey(const ValueKey('order-entry-grid'));
      expect(
        find.descendant(of: grid, matching: find.text('68.5')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: grid, matching: find.text('已发')),
        findsNothing,
      );
      await tester.binding.setSurfaceSize(const Size(960, 640));
      await tester.pumpAndSettle();
      expect(find.byTooltip('本款要求').hitTestable(), findsOneWidget);
      expect(find.byTooltip('第 1 行操作').hitTestable(), findsOneWidget);
      expect(find.text('约定交期'), findsNothing);
      expect(find.text('踩洗唛'), findsOneWidget);
      expect(find.text('定标'), findsOneWidget);
      expect(fieldBox('订货日期').width, greaterThan(70));
      final entryTable = find.descendant(
        of: grid,
        matching: find.byType(Table),
      );
      void verifyDensity(int rows, double height) {
        final table = tester.renderObject<RenderTable>(entryTable);
        expect(table.getRowBox(1).height, height);
        expect(
          tester.getTopLeft(entryTable).dy + table.getRowBox(rows).bottom,
          lessThanOrEqualTo(
            tester.getTopLeft(find.byType(DocumentTotalsBar)).dy,
          ),
        );
      }

      verifyDensity(8, 40);
      expect(find.text('点击录入下一款'), findsOneWidget);
      await tester.tap(find.text('紧凑行高'));
      await tester.pumpAndSettle();
      verifyDensity(10, TabletUi.rowHeight);
      await tester.tap(find.byKey(const ValueKey(('quantity', 4))));
      await tester.pumpAndSettle();
      final active = tester.widget<Table>(entryTable).children[1];
      expect((active.decoration! as BoxDecoration).color, salesCanvas);
      await tester.tap(find.text('舒适行高'));
      await tester.pumpAndSettle();
      verifyDensity(8, 40);
      await tester.binding.setSurfaceSize(const Size(1200, 720));
      await tester.pumpAndSettle();
      final blank = find.byKey(const ValueKey(('order-style-row', 1)));
      expect(blank, findsOneWidget);
      expect(find.byTooltip('放大 S02 款式图'), findsOneWidget);
      expect(imageRequests, hasLength(2));
      expect(imageRequests.last.queryParameters['thumbnail'], 'true');

      await tester.tap(find.text('图片选款'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('测试翻领'));
      await tester.pumpAndSettle();
      expect(find.text('订货录款'), findsOneWidget);
      expect(find.text('客户价 ¥76'), findsOneWidget);
      await tester.enterText(
        find.descendant(
          of: find.byKey(const ValueKey(10)),
          matching: find.byType(TextFormField),
        ),
        '1',
      );
      await tester.tap(find.byTooltip('减少 1 元'));
      await tester.pumpAndSettle();
      expect(find.text('¥75'), findsOneWidget);
      expect(find.text('¥75.00'), findsOneWidget);
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('继续编辑'));
      await tester.pumpAndSettle();
      expect(find.text('¥75'), findsOneWidget);
      expect(find.text('¥75.00'), findsOneWidget);
      await tester.tap(find.text('取消本款'));
      await tester.pumpAndSettle();
      expect(find.text('6  件', findRichText: true), findsOneWidget);
      expect(requests, isEmpty);

      await tester.tap(blank);
      await tester.pumpAndSettle();
      final code = find.widgetWithText(TextField, '请输入款号');
      await tester.enterText(code, 'S05');
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'S05'));
      await tester.pumpAndSettle();
      final orderTypeControl = find.byType(OrderStyleTypeField);
      expect(find.text('往来管理').hitTestable(), findsOneWidget);
      expect(find.text('普通'), findsOneWidget);
      expect(find.widgetWithText(ActionChip, '发样'), findsNothing);
      expect(
        tester.widget<OrderStyleTypeField>(orderTypeControl).value,
        OrderLineType.order,
      );
      await tester.tap(find.text('样衣'));
      await tester.pumpAndSettle();
      expect(requests, isEmpty);
      await tester.tap(find.text('取消本款'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'S05'), findsOneWidget);
      expect(orderTypeControl, findsNothing);
      expect(requests, isEmpty);
      await tester.tap(find.text('查询'));
      await tester.pumpAndSettle();
      expect(find.text('订货录款'), findsOneWidget);
      expect(find.text('款号  S05'), findsOneWidget);
      expect(find.text('本款要求'), findsOneWidget);
      expect(
        tester.widget<OrderStyleTypeField>(orderTypeControl).value,
        OrderLineType.order,
      );
      await tester.tap(find.text('拍照样'));
      await tester.pumpAndSettle();
      final matrixField = find.descendant(
        of: find.byKey(const ValueKey(10)),
        matching: find.byType(TextFormField),
      );
      expect(
        find.byKey(const ValueKey('direct-style-notes')).hitTestable(),
        findsOneWidget,
      );
      expect(find.widgetWithText(TextFormField, '尺寸要求'), findsNothing);
      expect(find.text('请填写订货数量后确认'), findsOneWidget);
      await tester.tap(find.text('确认本款'));
      await tester.pumpAndSettle();
      expect(find.text('请至少填写一个规格的订货数量。'), findsOneWidget);
      expect(find.text('订货录款'), findsOneWidget);
      expect(requests, isEmpty);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tester.enterText(matrixField, '2');
      final adjustment = find.byKey(const ValueKey('order-style-adjustment'));
      final adjustmentInput = find.descendant(
        of: adjustment,
        matching: find.byType(TextField),
      );
      expect(
        tester.widget<TextField>(adjustmentInput).textAlign,
        TextAlign.center,
      );
      expect(find.text('客户价 ¥76'), findsOneWidget);
      expect(
        tester.getTopLeft(adjustment).dx,
        greaterThan(tester.getTopRight(matrixField).dx),
      );
      await tester.enterText(adjustment, '5');
      await tester.pump();
      expect(find.text('¥81'), findsOneWidget);
      await tester.tap(find.byTooltip('增加 1 元'));
      await tester.pump();
      expect(find.text('¥82'), findsOneWidget);
      await tester.tap(find.byTooltip('减少 1 元'));
      await tester.pump();
      expect(find.text('¥81'), findsOneWidget);
      await tester.enterText(adjustment, '-77');
      await tester.pump();
      expect(
        find.widgetWithText(TabletAction, '确认本款').evaluate().single.widget,
        isA<TabletAction>().having(
          (action) => action.onPressed,
          'onPressed',
          isNull,
        ),
      );
      await tester.enterText(matrixField, '1');
      await tester.enterText(
        find.byKey(const ValueKey('order-style-unit-price')),
        '75',
      );
      await tester.enterText(adjustment, '+3.50');
      await tester.enterText(_lineNotes, '袖口加固');
      await tester.tap(find.text('件包'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('定标'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('请选择定标要求'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('侧缝标'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('尺寸表'));
      await tester.pumpAndSettle();
      expect(find.text('尺寸表（cm）'), findsOneWidget);
      expect(find.text('测量部位'), findsOneWidget);
      expect(find.text('M 成衣尺寸'), findsOneWidget);
      expect(find.text('L 成衣尺寸'), findsOneWidget);
      final editedSize = find.byKey(const ValueKey(('measurement', 0, 0, 2)));
      final matchingText = find.descendant(
        of: editedSize,
        matching: find.byType(TextField),
      );
      await tester.ensureVisible(editedSize);
      final originalColor = tester.widget<TextField>(matchingText).style!.color;
      await tester.enterText(editedSize, '60.5');
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(matchingText).style!.color,
        const Color(0xffb92823),
      );
      await tester.enterText(editedSize, '58.00');
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(matchingText).style!.color,
        originalColor,
      );
      await tester.enterText(editedSize, '60.5');
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认尺寸'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.widgetWithText(TextFormField, '其他要求'));
      await tester.enterText(
        find.widgetWithText(TextFormField, '其他要求'),
        '发样前拍照',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认本款'));
      await tester.pumpAndSettle();
      expect(requests, isEmpty);
      expect(find.text('订货录款'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.widgetWithText(TextField, '请输入款号'))
            .controller!
            .text,
        isEmpty,
      );
      // The same black L can be added a second time at a distinct price.
      await tester.enterText(code, 'S05');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      _expectFreshEntry(tester, customerPrice: '76');
      expect(
        tester.widget<OrderStyleTypeField>(orderTypeControl).value,
        OrderLineType.photoSample,
      );
      expect(find.text('本款要求'), findsOneWidget);
      expect(_requirement(tester, '件包'), isTrue);
      expect(_requirement(tester, '定标'), isTrue);
      expect(find.text('侧缝标'), findsOneWidget);
      expect(find.text('发样前拍照'), findsNothing);
      await tester.tap(find.text('尺寸表'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(matchingText).controller!.text, '58');
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      await tester.enterText(matrixField, '1');
      await tester.enterText(_enteredPrice, '74');
      await tester.tap(find.byTooltip('减少 1 元'));
      await tester.enterText(_lineNotes, '另装');
      await tester.pumpAndSettle();
      expect(find.text('¥73'), findsWidgets);
      await tester.tap(find.text('确认本款'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(code).controller!.text, isEmpty);
      expect(requests, isEmpty);
      await tester.enterText(code, 'S06');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      final nextQuantity = find.descendant(
        of: find.byKey(const ValueKey(13)),
        matching: find.byType(TextFormField),
      );
      expect(nextQuantity, findsOneWidget);
      expect(
        tester.widget<OrderStyleTypeField>(orderTypeControl).value,
        OrderLineType.order,
      );
      await tester.enterText(nextQuantity, '1');
      await tester.pumpAndSettle();
      await tester.tap(find.text('确认本款'));
      await tester.pumpAndSettle();
      expect(find.text('订货录款'), findsOneWidget);
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      expect(orderTypeControl, findsNothing);
      expect(find.textContaining('定标 侧缝标'), findsNWidgets(2));
      expect(
        find.descendant(of: grid, matching: find.text('78.5')),
        findsWidgets,
      );
      expect(
        find.descendant(of: grid, matching: find.text('73')),
        findsWidgets,
      );
      expect(find.text('¥602.50'), findsOneWidget);
      // Edit the first black L using its own controls. Price, notes and
      // measurements must stay independent of the newly added black L.
      await tester.tap(find.byKey(const ValueKey(('price-mode-row', 10))));
      await tester.pumpAndSettle();
      final lineUnit = find.byKey(const ValueKey('line-price-unit'));
      expect(tester.widget<TextFormField>(lineUnit).controller!.text, '75.00');
      await tester.enterText(lineUnit, '74');
      await tester.tap(find.byTooltip('减少 1 元'));
      await tester.pumpAndSettle();
      expect(find.text('成交单价  ¥76.50'), findsOneWidget);
      await tester.tap(find.text('确认单价'));
      await tester.pumpAndSettle();
      final requirementButton = find.byTooltip('本款要求').at(1);
      await tester.ensureVisible(requirementButton);
      await tester.tap(requirementButton);
      await tester.pumpAndSettle();
      expect(find.text('发样前拍照'), findsOneWidget);
      expect(tester.widget<TextField>(matchingText).controller!.text, '60.5');
      expect(
        tester.widget<TextField>(matchingText).style!.color,
        const Color(0xffb92823),
      );
      await tester.enterText(editedSize, '61');
      await tester.enterText(
        find.widgetWithText(TextFormField, '明细备注'),
        '袖口双线加固',
      );
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: grid, matching: find.text('76.5')),
        findsWidgets,
      );
      expect(
        find.descendant(of: grid, matching: find.text('73')),
        findsWidgets,
      );
      expect(find.text('9  件', findRichText: true), findsOneWidget);
      expect(find.text('预计金额'), findsOneWidget);
      expect(find.text('¥600.50'), findsOneWidget);
      final remove = find.byTooltip('第 2 行操作');
      await tester.ensureVisible(remove);
      await tester.tap(remove);
      await tester.pumpAndSettle();
      await tester.tap(find.text('移出明细'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(find.text('9  件', findRichText: true), findsOneWidget);

      final deposit = find.byKey(const ValueKey('order-deposit-input'));
      await tester.enterText(deposit, '610.10');
      await tester.pumpAndSettle();
      expect(find.textContaining('实收定金不能超过订货金额'), findsOneWidget);
      await tester.enterText(deposit, '100.20');
      await tester.pumpAndSettle();
      expect(find.textContaining('请选择定金收款方式'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('order-deposit-method')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('微信').last);
      await tester.pumpAndSettle();
      expect(find.text('¥500.30'), findsOneWidget);
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(requests, hasLength(1));
      expect(find.byType(TabletDialog), findsNothing);
      expect(find.text('第 2 行 · 数量 · 请核对数量。（请求 ID trace-2）'), findsOneWidget);
      expect(find.text('9  件', findRichText: true), findsOneWidget);

      final payload = jsonDecode(requests.first) as Map<String, dynamic>;
      expect(payload['deposit_paid_amount'], '100.20');
      expect(payload['deposit_payment_method'], 'wechat');
      expect(payload['order_type'], 'regular');
      expect(payload['unit_price'], isNull);
      expect(payload['clerk_id'], isNull);
      expect(
        (payload['lines'] as List).map(
          (line) => [line['sku_id'], line['quantity']],
        ),
        [
          [4, 6],
          [10, 1],
          [10, 1],
          [13, 1],
        ],
      );
      expect((payload['lines'] as List).map((line) => line['order_type']), [
        'order',
        'photo_sample',
        'photo_sample',
        'order',
      ]);
      final addedLine = (payload['lines'] as List)[1] as Map<String, dynamic>;
      expect(addedLine['label_override'], '侧缝标');
      expect(addedLine['independent_packaging'], isTrue);
      expect(addedLine['entered_unit_price'], '74.00');
      expect(addedLine['unit_price_adjustment'], '2.50');
      expect(addedLine['expected_unit_price'], '76.50');
      final extraLine = (payload['lines'] as List)[2] as Map<String, dynamic>;
      expect(extraLine['label_override'], '侧缝标');
      expect(extraLine['independent_packaging'], isTrue);
      expect(extraLine['entered_unit_price'], '74.00');
      expect(extraLine['unit_price_adjustment'], '-1.00');
      expect(extraLine['expected_unit_price'], '73.00');
      expect(extraLine['notes'], '另装');
      expect(extraLine['measurement_tables'], isNull);
      expect(extraLine['other_requirements'], anyOf(isNull, isEmpty));
      final nextLine = (payload['lines'] as List).last as Map<String, dynamic>;
      expect(nextLine['label_override'], '不踩标');
      expect(nextLine['independent_packaging'], isNot(isTrue));
      expect(nextLine['entered_unit_price'], isNull);
      expect(nextLine['unit_price_adjustment'], isNull);
      expect(addedLine['notes'], '袖口双线加固');
      expect(nextLine['notes'], anyOf(isNull, isEmpty));
      expect(addedLine['size_requirements'], anyOf(isNull, isEmpty));
      final tables = addedLine['measurement_tables'] as List;
      final table = OrderMeasurementTable.fromJson(
        tables.single as Map<String, dynamic>,
      );
      expect(table.headings, ['测量部位', 'M 成衣尺寸', 'L 成衣尺寸']);
      expect(table.rows.single.values, ['袖长', '56', '58']);
      expect(table.rows.single.edits.single.toJson(), {
        'column': 2,
        'value': '61',
      });
      expect(nextLine['measurement_tables'], isNull);
      expect(addedLine['other_requirements'], '发样前拍照');
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(requests, hasLength(2));
      final stored = await storage.read();
      expect(stored.pending?.lines.length, 4);
      expect(stored.pending?.depositPaidAmount, '100.20');
      expect(stored.depositInput, '100.20');
      expect(stored.depositMethod, PaymentMethod.wechat);
      expect(stored.copyForNewOrder().hasDeposit, isFalse);
      await tester.tap(find.text('重试保存'));
      await tester.pumpAndSettle();
      expect(requests, hasLength(3));
      expect(requests[2], requests[1]);
      expect(
        imageRequests.map((uri) => uri.queryParameters['thumbnail']),
        everyElement('true'),
      );
      expect(find.text('订单 SO-3 已保存。'), findsOneWidget);
      expect(find.text('SO-3'), findsOneWidget);
      expect((await storage.read()).customer, isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }, () => client);
  });

  testWidgets('单头字段并排，数量和备注绑定各自的规格行', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1040, 520));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final selected = <String>[];
    final changes = <int, int>{};
    final lineNotes = <int, String>{};
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          inputDecorationTheme: const InputDecorationTheme(
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          ),
        ),
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              OrderDraftForm(
                draft: OrderDraft(
                  customer: const Customer(id: 1, code: 'C01', name: '测试客户'),
                  dueDate: '2026-12-01',
                  paymentMethod: PaymentMethod.wechat,
                  styles: const [
                    StyleDetail(
                      id: 2,
                      code: 'S02',
                      name: '测试圆领',
                      skus: [
                        Sku(id: 4, color: '米白', size: 'M'),
                        Sku(id: 5, color: '米白', size: 'L'),
                      ],
                    ),
                  ],
                  quantities: {4: 6, 5: 0},
                ),
                onPickCustomer: () => selected.add('customer'),
                onPickDueDate: (_) => selected.add('date'),
                onPickPaymentMethod: () => selected.add('payment'),
                onQuantityChanged: (sku, quantity) => changes[sku] = quantity,
                onLineNotesChanged: (sku, notes) => lineNotes[sku] = notes,
              ),
            ],
          ),
        ),
      ),
    );

    final customer = find.text('C01  测试客户');
    final date = find.text('2026-12-01');
    final payment = find.text('微信');
    final product = find.text('测试圆领');
    final quantity = find.byWidgetPredicate(
      (widget) => widget is TextFormField && widget.initialValue == '6',
    );
    expect(tester.getTopLeft(customer).dy, tester.getTopLeft(date).dy);
    expect(tester.getTopLeft(customer).dy, tester.getTopLeft(payment).dy);
    expect(
      tester.getTopLeft(find.text('客户')).dy,
      tester.getTopLeft(find.text('整单备注')).dy,
    );
    expect(
      tester.getSize(find.widgetWithText(SalesFieldSurface, '整单备注')).height,
      tester.getSize(find.widgetWithText(SalesFieldSurface, '客户')).height,
    );
    expect(
      tester.getTopLeft(product).dy,
      greaterThan(tester.getBottomLeft(customer).dy),
    );
    await tester.tap(customer);
    await tester.tap(date);
    await tester.tap(payment);
    expect(selected, ['customer', 'date', 'payment']);
    await tester.enterText(quantity, '12');
    expect(changes, {4: 12});

    await tester.tap(find.byTooltip('米白 明细备注'));
    await tester.pumpAndSettle();
    final noteField = find.descendant(
      of: find.byType(TabletDialog),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(noteField, '单独装箱');
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('L').last);
    await tester.pumpAndSettle();
    await tester.enterText(noteField, '另加吊牌');
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(lineNotes, {4: '单独装箱', 5: '另加吊牌'});

    await tester.binding.setSurfaceSize(const Size(390, 620));
    await tester.pump();
    expect(find.text('明细备注'), findsOneWidget);
    expect(
      tester.getTopLeft(date).dy,
      greaterThan(tester.getBottomLeft(customer).dy),
    );
    expect(tester.takeException(), isNull);
  });
}
