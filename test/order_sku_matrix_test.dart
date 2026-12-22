import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/draft.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_line_terms.dart';
import 'package:garment_erp_android/order_sku_matrix.dart';
import 'package:garment_erp_android/order_style_inline_entry.dart';
import 'package:garment_erp_android/order_terms_editor.dart';
import 'package:garment_erp_android/sales_theme.dart';

const colors = ['燕麦', '雾蓝', '栗棕', '藏青'];
const sizes = ['S', 'M', 'L', 'XL', 'XXL'];
final style = StyleDetail(
  id: 1,
  code: '68026',
  name: '绞花圆领针织衫',
  salePrice: '128.00',
  skus: [
    for (final (r, color) in colors.indexed)
      for (final (c, size) in sizes.indexed)
        Sku(id: r * sizes.length + c + 1, color: color, size: size),
  ],
);

Finder field(int id) => find.descendant(
  of: find.byKey(ValueKey(id)),
  matching: find.byType(TextFormField),
);

Future<void> showEntry(
  WidgetTester tester, {
  StyleDetail? item,
  Future<StyleDetail> Function()? load,
  Size size = const Size(960, 640),
  double scale = 1,
  bool hasExistingStyle = false,
  int limit = 250,
  String adjustment = '0.00',
  StyleUnitPrices Function(StyleDetail, Sku)? draftPrice,
  void Function(Map<int, int>, OrderLineSelection, StylePriceChange, bool)?
  confirm,
}) async {
  await tester.runAsync(() async {
    final font = FontLoader('Noto Sans SC')
      ..addFont(rootBundle.load('assets/fonts/NotoSansSC-VF.ttf'));
    await font.load();
  });
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    MaterialApp(
      theme: salesTabletTheme,
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(scale),
          ),
          child: Padding(
            padding: const EdgeInsets.only(left: 104, top: 56),
            child: OrderStyleInlineEntry(
              load: load ?? () async => item ?? style,
              hasExistingStyle: hasExistingStyle,
              availableRows: limit,
              headerLabel: '不踩标',
              initialOrderType: OrderLineType.order,
              customerPriceAdjustment: adjustment,
              draftPrice: draftPrice,
              loadLabels: (_) async => (
                count: 1,
                hasNext: false,
                items: const [LabelCategory(id: 1, name: '侧缝标')],
              ),
              onCancel: () {},
              onConfirm: (_, result) => confirm?.call(
                result.added,
                result.newLine.selection,
                result.newLine.price,
                result.newLine.promotion,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> press(WidgetTester tester, String key) async {
  await tester.tap(
    find.descendant(
      of: find.byType(OrderQuantityPad),
      matching: find.text(key),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('弱网读取款式失败后允许原位重试，恢复后可直接录数', (tester) async {
    var tries = 0;
    await showEntry(
      tester,
      load: () async {
        if (++tries == 1) throw Exception('offline');
        return style;
      },
    );
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(tries, 2);
    expect(field(1).hitTestable(), findsOneWidget);
    await tester.enterText(field(1), '3');
    await tester.pumpAndSettle();
    expect(find.text('3 件'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('960 横屏显示完整五个尺码，键盘覆写移格、合计与要求同步', (tester) async {
    var count = 0;
    await showEntry(
      tester,
      confirm: (q, selection, change, promotional) {
        expect(promotional, isFalse);
        count++;
        expect(q[8], 5);
        expect(selection.terms.otherRequirements, '分色包装');
        expect(change, (manual: '-2.00', enteredPrice: null));
      },
    );
    expect(field(20).hitTestable(), findsOneWidget);
    expect(find.textContaining(RegExp('^(优惠|加价) ¥')), findsNothing);
    expect(find.byKey(const ValueKey(('price-mode', true))), findsNothing);
    expect(find.text('小计').hitTestable(), findsOneWidget);
    expect(find.text('合计').hitTestable(), findsOneWidget);
    for (final entry in {
      1: 2,
      2: 4,
      3: 4,
      4: 2,
      7: 2,
      8: 3,
      9: 1,
      13: 2,
      14: 2,
    }.entries) {
      await tester.enterText(field(entry.key), '${entry.value}');
    }
    await tester.enterText(
      find.byKey(const ValueKey('order-style-adjustment')),
      '-2',
    );
    await tester.enterText(find.widgetWithText(TextFormField, '其他要求'), '分色包装');
    await tester.pumpAndSettle();
    expect(find.text('22 件'), findsOneWidget);
    expect(find.text('¥2,772.00'), findsOneWidget);
    await tester.tap(field(8));
    await tester.pumpAndSettle();
    expect(find.text('雾蓝 / L'), findsOneWidget);
    final numericKey = find.ancestor(
      of: find.descendant(
        of: find.byType(OrderQuantityPad),
        matching: find.text('5'),
      ),
      matching: find.byType(InkWell),
    );
    expect(tester.getSize(numericKey).height, greaterThanOrEqualTo(48));
    expect(tester.getSize(numericKey).width, greaterThanOrEqualTo(48));
    await press(tester, '5');
    await press(tester, '下一格');
    expect(find.text('雾蓝 / XL'), findsOneWidget);
    expect(find.text('24 件'), findsOneWidget);
    expect(find.text('¥3,024.00'), findsOneWidget);
    await press(tester, '收起键盘');
    expect(find.text('分色包装'), findsOneWidget);
    await tester.tap(find.text('确认本款'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认本款'));
    await tester.pumpAndSettle();
    expect(count, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('成交价右侧仅显示生效的每件类型优惠，手输单价后隐藏，清空后恢复', (tester) async {
    await showEntry(tester, adjustment: '-2.50');
    final discount = find.text('优惠 ¥2.5');
    expect(tester.widget<Text>(discount).style?.color, salesInfoInk);
    expect(find.byTooltip('客户类型每件优惠 ¥2.5，已计入成交单价'), findsOneWidget);
    await tester.enterText(field(1), '2');
    await tester.tap(find.byTooltip('增加 1 元'));
    await tester.pumpAndSettle();
    final price = tester.getRect(find.text('¥126.5'));
    final tag = tester.getRect(discount);
    expect(tag.left, greaterThan(price.right));
    expect(tag.center.dy, inInclusiveRange(price.top, price.bottom));
    expect(find.text('¥253.00'), findsOneWidget);

    final unit = find.byKey(const ValueKey('order-style-unit-price'));
    await tester.enterText(unit, '100');
    await tester.pumpAndSettle();
    expect(discount, findsNothing);
    expect(find.text('¥202.00'), findsOneWidget);
    await tester.enterText(unit, '');
    await tester.pumpAndSettle();
    expect(discount, findsOneWidget);
    expect(find.text('¥253.00'), findsOneWidget);
  });

  testWidgets('特价仅在主动选用时替代基础价，客户调价和手调继续叠加', (tester) async {
    var confirmed = false;
    await showEntry(
      tester,
      item: StyleDetail(
        id: style.id,
        code: style.code,
        name: style.name,
        salePrice: '128.00',
        promotionPrice: '98.25',
        skus: style.skus,
      ),
      adjustment: '3.00',
      confirm: (quantities, _, change, promotional) {
        expect(promotional, isTrue);
        expect(change, (manual: '-2.00', enteredPrice: null));
        expect(quantities, {8: 2, 9: 1});
        confirmed = true;
      },
    );
    final promo = find.byKey(const ValueKey(('price-mode', true)));
    final regular = find.byKey(const ValueKey(('price-mode', false)));
    expect(promo.hitTestable(), findsOneWidget);
    expect(find.text('客户价 ¥131'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('order-style-adjustment')),
      '-2',
    );
    await tester.tap(field(8));
    await tester.pumpAndSettle();
    await press(tester, '2');
    await press(tester, '下一格');
    await press(tester, '1');
    expect(find.text('¥387.00'), findsOneWidget);
    await tester.tap(promo);
    await tester.pumpAndSettle();
    expect(find.text('客户价 ¥101.25'), findsOneWidget);
    expect(find.text('加价 ¥3'), findsOneWidget);
    expect(find.text('¥99.25'), findsOneWidget);
    expect(find.text('¥297.75'), findsOneWidget);
    expect(find.text('下一格').hitTestable(), findsOneWidget);
    expect(field(20).hitTestable(), findsOneWidget);
    final key = find.ancestor(
      of: find.descendant(
        of: find.byType(OrderQuantityPad),
        matching: find.text('5'),
      ),
      matching: find.byType(InkWell),
    );
    expect(tester.getSize(key).height, greaterThanOrEqualTo(48));
    await tester.tap(regular);
    await tester.pumpAndSettle();
    expect(find.text('¥387.00'), findsOneWidget);
    await tester.tap(promo);
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认本款'));
    expect(confirmed, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('手输价和每件调价独立，跨色码和切换特价后仍按同价计费', (tester) async {
    StylePriceChange? changed;
    bool? promotion;
    await showEntry(
      tester,
      item: const StyleDetail(
        id: 1,
        code: '68026',
        name: '针织衫',
        promotionPrice: '98.25',
        skus: [
          Sku(id: 1, color: '米', size: 'M', wholesalePrice: '128.00'),
          Sku(id: 2, color: '米', size: 'L', wholesalePrice: '138.00'),
        ],
      ),
      draftPrice: (_, sku) => sku.id == 1
          ? (regular: '120.50', promotion: '98.25', adjustment: '-1.25')
          : (regular: '138.00', promotion: '98.25', adjustment: '3.00'),
      confirm: (_, _, adjustments, promo) {
        changed = adjustments;
        promotion = promo;
      },
    );
    final unit = find.byKey(const ValueKey('order-style-unit-price'));
    expect(unit.hitTestable(), findsOneWidget);
    expect(tester.getSize(unit).height, greaterThanOrEqualTo(48));
    await tester.enterText(field(1), '2');
    await tester.enterText(field(2), '3');
    await tester.enterText(
      find.byKey(const ValueKey('order-style-adjustment')),
      '-4.25',
    );
    await tester.enterText(unit, '99.30');
    await tester.pumpAndSettle();
    expect(find.text('¥475.25'), findsOneWidget);
    expect(find.textContaining('本次同价'), findsOneWidget);
    await tester.tap(find.byTooltip('增加 1 元'));
    await tester.pumpAndSettle();
    expect(find.text('¥480.25'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey(('price-mode', true))));
    await tester.pumpAndSettle();
    expect(find.text('¥480.25'), findsOneWidget);
    await tester.tap(find.text('确认本款'));
    expect(changed, (manual: '-3.25', enteredPrice: '99.30'));
    expect(promotion, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('放大字直输非法金额阻止确认，手输零元不倒推负数调价', (tester) async {
    StylePriceChange? prices;
    await showEntry(
      tester,
      scale: 1.6,
      adjustment: '0.35',
      confirm: (_, _, change, _) => prices = change,
    );
    await tester.enterText(field(1), '2');
    final unit = find.byKey(const ValueKey('order-style-unit-price'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(unit);
    await tester.pumpAndSettle();
    expect(unit.hitTestable(), findsOneWidget);
    for (final value in ['-0.01', '0.001', '100000000']) {
      await tester.enterText(unit, value);
      await tester.pumpAndSettle();
      expect(find.textContaining('默认单价须为非负金额'), findsOneWidget);
      await tester.tap(find.text('确认本款'));
      expect(prices, isNull);
    }
    await tester.enterText(unit, '0');
    await tester.pumpAndSettle();
    expect(find.text('¥0.00'), findsWidgets);
    await tester.tap(find.text('确认本款'));
    expect(prices, (manual: '0.00', enteredPrice: '0.00'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('缺基础价时不能以直输绕过核价，选特价后同价显式传零', (tester) async {
    StylePriceChange? prices;
    await showEntry(
      tester,
      item: const StyleDetail(
        id: 1,
        code: 'A1',
        name: '仅特价',
        promotionPrice: '20.50',
        skus: [Sku(id: 9, color: '米', size: 'M')],
      ),
      confirm: (_, _, change, _) => prices = change,
    );
    await tester.enterText(field(9), '3');
    await tester.enterText(
      find.byKey(const ValueKey('order-style-unit-price')),
      '20.5',
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('缺少基础价'), findsOneWidget);
    await tester.tap(find.text('确认本款'));
    expect(prices, isNull);
    await tester.tap(find.byKey(const ValueKey(('price-mode', true))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认本款'));
    expect(prices, (manual: '0.00', enteredPrice: '20.50'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('仅有特价时显式选择后消除缺价提示', (tester) async {
    await showEntry(
      tester,
      adjustment: '-0.50',
      item: const StyleDetail(
        id: 1,
        code: 'A1',
        name: '仅特价',
        promotionPrice: '20.50',
        skus: [Sku(id: 9, color: '米', size: 'M')],
      ),
    );
    await tester.enterText(field(9), '3');
    await tester.pumpAndSettle();
    expect(find.textContaining('需补齐售价'), findsOneWidget);
    expect(find.text('优惠 ¥0.5'), findsNothing);
    await tester.tap(find.byKey(const ValueKey(('price-mode', true))));
    await tester.pumpAndSettle();
    expect(find.textContaining('需补齐售价'), findsNothing);
    expect(find.text('优惠 ¥0.5'), findsOneWidget);
    expect(find.text('¥60.00'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('同款重选只计算本次输入，跳过缺码，各规格按当前报价计价', (tester) async {
    await showEntry(
      tester,
      item: const StyleDetail(
        id: 2,
        code: 'A2',
        name: '多价',
        skus: [
          Sku(id: 3, color: '米', size: 'S', wholesalePrice: '18.50'),
          Sku(id: 4, color: '米', size: 'M', wholesalePrice: '20.00'),
          Sku(id: 6, color: '红', size: 'L', wholesalePrice: '29.25'),
        ],
      ),
      hasExistingStyle: true,
    );
    expect(field(4), findsOneWidget);
    expect(find.byType(OrderSkuMatrix), findsOneWidget);
    await tester.tap(field(3));
    await tester.pumpAndSettle();
    await press(tester, '3');
    await press(tester, '4');
    await press(tester, '退格');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.textContaining('已选'), findsNothing);
    expect(find.text('客户价 ¥20'), findsOneWidget);
    expect(tester.widget<TextFormField>(field(4)).controller!.text, isEmpty);
    await press(tester, '3');
    expect(find.text('6 件'), findsOneWidget);
    expect(find.text('¥115.50'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.text('红 / L'), findsOneWidget);
    expect(find.text('¥29.25'), findsNWidgets(2));
    await press(tester, '+1');
    expect(find.text('¥144.75'), findsOneWidget);
    await press(tester, '完成');
    await tester.enterText(
      find.byKey(const ValueKey('order-style-unit-price')),
      '20',
    );
    await tester.pumpAndSettle();
    expect(find.text('成交单价 · 本次同价'), findsOneWidget);
    expect(find.text('¥140.00'), findsOneWidget);
    expect(find.byType(OrderQuantityPad), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('定标校验从数字键盘返回本款要求，保留尚未确认的输入', (tester) async {
    var confirmed = false;
    await showEntry(tester, confirm: (_, _, _, _) => confirmed = true);
    await tester.tap(find.text('定标'));
    await tester.pumpAndSettle();
    await tester.tap(field(1));
    await tester.pumpAndSettle();
    await press(tester, '1');
    await tester.tap(find.text('确认本款'));
    await tester.pumpAndSettle();
    expect(confirmed, isFalse);
    expect(find.text('定标时必须选择具体要求。'), findsOneWidget);
    expect(find.text('1 件'), findsOneWidget);
  });

  testWidgets('超宽超长矩阵滚动后，颜色、尺码与合计仍对齐', (tester) async {
    await showEntry(
      tester,
      item: StyleDetail(
        id: 3,
        code: 'A3',
        name: '多色码',
        skus: [
          for (var r = 0; r < 7; r++)
            for (var c = 0; c < 9; c++)
              Sku(id: 9 * r + c, color: '色$r', size: '码$c'),
        ],
      ),
    );
    final corner = tester.getCenter(find.text('颜色'));
    final total = tester.getCenter(find.text('合计'));
    expect(field(62).hitTestable(), findsNothing);
    await tester.ensureVisible(field(62));
    await tester.pumpAndSettle();
    await tester.tap(field(62));
    await tester.pumpAndSettle();
    await press(tester, '7');
    expect(find.text('色6 / 码8'), findsOneWidget);
    expect(find.text('7 件'), findsOneWidget);
    expect(tester.getCenter(find.text('颜色')), corner);
    expect(tester.getCenter(find.text('合计')), total);
    final position = tester.getCenter(field(62));
    expect(tester.getCenter(find.text('色6')).dy, closeTo(position.dy, 1));
    expect(tester.getCenter(find.text('码8')).dx, closeTo(position.dx, 1));
    expect(tester.takeException(), isNull);
  });

  test('同一色码分别录 5 件 120 元和 2 件 110 元，重开草稿后仍保留两行', () {
    final draft = OrderDraft(styles: [style]);
    final first = draft.insertSaleSkus(1, {1: 5})[1]!;
    draft.lineNotes[first] = '门店自提';
    draft.styleOrderTypes[style.id] = OrderLineType.confirmedOrder;
    draft.orderLineTerms[first] = const OrderLineTerms(
      sizeRequirements: '袖长 58',
      otherRequirements: '分色包装',
    );
    draft.setSkuPriceMode(first, promotion: false, enteredPrice: '120.00');
    final before = draft.orderItems.single.toJson();
    final second = draft.insertSaleSkus(2, {1: 2})[1]!;
    expect(second, isNot(first));
    draft.setSkuPriceMode(second, promotion: false, enteredPrice: '110.00');
    expect(draft.saleRows.map((row) => row?.lineKey), [null, first, second]);

    final restored = OrderDraft.decode(draft.encode());
    expect(restored.orderItems.first.toJson(), before);
    for (final items in [restored.orderItems, restored.saleItems]) {
      expect(items.map((item) => item.skuId), [1, 1]);
      expect(items.map((item) => item.quantity), [5, 2]);
      expect(items.map((item) => item.enteredUnitPrice), ['120.00', '110.00']);
      expect(items.last.notes, isNull);
      expect(items.last.sizeRequirements, isNot('袖长 58'));
    }
    expect(restored.total, 7);
    expect(restored.estimatedAmount, '820.00');
    restored.removeSaleSkus({first});
    expect(restored.orderItems.single.skuId, 1);
    expect(restored.orderItems.single.quantity, 2);
    expect(restored.estimatedAmount, '220.00');
  });

  test('同款同价也新增独立行，件数上限按行校验，满 250 行不再追加', () {
    final draft = OrderDraft(styles: [style]);
    draft.insertSaleSkus(0, {1: maxSaleSkuQuantity});
    draft.insertSaleSkus(1, {1: 2});
    expect(draft.orderItems.map((item) => item.quantity), [
      maxSaleSkuQuantity,
      2,
    ]);
    expect(
      () => draft.insertSaleSkus(2, {2: 6, 1: maxSaleSkuQuantity + 1}),
      throwsFormatException,
    );
    expect(draft.saleLineCount, 2);
    draft.insertSaleSkus(2, {for (var i = 2; i < maxSaleLines; i++) i: 1});
    expect(draft.saleLineCount, maxSaleLines);
    expect(() => draft.insertSaleSkus(250, {1: 1}), throwsFormatException);
    expect(draft.saleLineCount, maxSaleLines);
    expect(draft.quantities[1], maxSaleSkuQuantity);
  });

  testWidgets('同款重选时数量、手输价、调价均留空，单独录入两件 110 元', (tester) async {
    final calls = <Map<int, int>>[];
    await showEntry(
      tester,
      item: const StyleDetail(
        id: 9,
        code: 'A05-2096',
        name: '开衫',
        salePrice: '120.00',
        skus: [Sku(id: 9, color: '橙红', size: 'F')],
      ),
      hasExistingStyle: true,
      limit: 1,
      confirm: (q, _, prices, _) {
        calls.add(q);
        expect(prices, (manual: '0.00', enteredPrice: '110.00'));
      },
    );
    final price = find.byKey(const ValueKey('order-style-unit-price'));
    for (final field in [
      field(9),
      price,
      find.byKey(const ValueKey('order-style-adjustment')),
    ]) {
      expect(tester.widget<TextFormField>(field).controller!.text, isEmpty);
    }
    expect(find.textContaining('已选'), findsNothing);
    expect(find.textContaining('追加'), findsNothing);
    expect(find.text('0 件'), findsOneWidget);
    expect(find.text('客户价 ¥120'), findsOneWidget);
    await tester.enterText(price, '110');
    await tester.tap(find.text('确认本款'));
    await tester.pumpAndSettle();
    expect(find.text('请至少填写一个规格的订货数量。'), findsOneWidget);
    expect(calls, isEmpty);
    await tester.enterText(field(9), '2');
    await tester.pumpAndSettle();
    expect(find.text('2 件'), findsOneWidget);
    expect(find.text('¥220.00'), findsOneWidget);
    await tester.tap(find.text('确认本款'));
    await tester.tap(find.text('确认本款'));
    await tester.pumpAndSettle();
    expect(calls, [
      {9: 2},
    ]);
  });

  testWidgets('同款再次录入独立计数，修改全款类型先核对，返回后数量保留', (tester) async {
    final calls = <Map<int, int>>[];
    await showEntry(
      tester,
      limit: 2,
      hasExistingStyle: true,
      confirm: (q, _, _, _) => calls.add(q),
    );
    await tester.tap(find.text('订单'));
    await tester.pumpAndSettle();
    await tester.enterText(field(1), '3');
    await tester.enterText(field(2), '2');
    await tester.pumpAndSettle();
    expect(find.text('¥640.00'), findsOneWidget);
    await tester.tap(find.text('确认本款'));
    await tester.pumpAndSettle();
    expect(find.text('同步修改同款要求？'), findsOneWidget);
    await tester.tap(find.text('继续编辑'));
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
    await tester.tap(find.text('确认本款'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('同步修改'));
    await tester.pumpAndSettle();
    expect(calls, [
      {1: 3, 2: 2},
    ]);
  });

  testWidgets('超出可录规格时禁止确认，清空多余格后可继续', (tester) async {
    var confirmed = false;
    await showEntry(
      tester,
      limit: 1,
      confirm: (_, _, _, _) => confirmed = true,
    );
    await tester.tap(field(1));
    await tester.pumpAndSettle();
    await press(tester, '2');
    await press(tester, '下一格');
    await press(tester, '1');
    expect(find.text('本单还可录入 1 条规格'), findsOneWidget);
    await tester.tap(find.text('确认本款'));
    expect(confirmed, isFalse);
    await press(tester, '清空');
    await tester.tap(find.text('确认本款'));
    await tester.pumpAndSettle();
    expect(confirmed, isTrue);
  });

  for (final (size, scale) in [
    (const Size(960, 640), 1.6),
    (const Size(1000, 420), 1.0),
    (const Size(1280, 720), 1.3),
  ]) {
    testWidgets('字体与紧凑窗口 $size × $scale，支持纵向滚动', (tester) async {
      await showEntry(tester, size: size, scale: scale);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(field(20));
      await tester.enterText(field(20), '12');
      await tester.pumpAndSettle();
      expect(find.text('12 件'), findsOneWidget);
      expect(find.text('确认本款').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
