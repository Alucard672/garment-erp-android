import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_sku_matrix.dart';
import 'package:garment_erp_android/order_style_inline_entry.dart';
import 'package:garment_erp_android/order_terms_editor.dart';
import 'package:garment_erp_android/sale_code_entry.dart';
import 'package:garment_erp_android/sales_fields.dart';
import 'package:garment_erp_android/sales_theme.dart';

const _style = StyleDetail(
  id: 1,
  code: '68026',
  name: '绞花圆领针织衫',
  saleStatus: SaleStatus.sellThrough,
  salePrice: '128.00',
  promotionPrice: '98.25',
  skus: [
    Sku(id: 11, color: '燕麦', size: 'M'),
    Sku(id: 12, color: '燕麦', size: 'L'),
    Sku(id: 13, color: '雾蓝', size: 'L'),
  ],
);
const _pick = Style(id: 1, code: '68026', name: '绞花圆领针织衫');

Future<void> _open(
  WidgetTester tester, {
  double scale = 1,
  bool hasExistingStyle = false,
  int limit = 250,
  bool search = false,
  String? agreedPrice,
  OrderStyleConfirmation? confirm,
  StyleUnitPrices Function(StyleDetail, Sku)? draftPrice,
}) async {
  const size = Size(960, 640);
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.runAsync(() async {
    final font = FontLoader('Noto Sans SC')
      ..addFont(rootBundle.load('assets/fonts/NotoSansSC-VF.ttf'));
    await font.load();
  });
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
            padding: const EdgeInsets.only(left: 104),
            child: SaleCodeEntry(
              direct: true,
              customerSelected: true,
              customerName: '青禾衣舍',
              agreedPrice: (_) => agreedPrice,
              customerPriceAdjustment: '3.00',
              onHistory: () async {},
              initialStyle: search ? null : _pick,
              pickImage: () async => _pick,
              load: (_, _) async =>
                  const PaginatedStyleList(count: 1, results: [_pick]),
              styleEntry: (key, chosen, notes, confirmed, cancelled) =>
                  OrderStyleInlineEntry.direct(
                    key: key,
                    headerLabel: '不踩标',
                    loadLabels: (_) async => (
                      count: 1,
                      hasNext: false,
                      items: const [LabelCategory(id: 1, name: '侧缝标')],
                    ),
                    load: () async => _style,
                    hasExistingStyle: hasExistingStyle,
                    availableRows: limit,
                    agreedPrice: agreedPrice,
                    customerPriceAdjustment: '3.00',
                    initialNotes: notes,
                    draftPrice: draftPrice,
                    onConfirm: confirm ?? (_, _) {},
                    onCancel: cancelled,
                  ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _field(int id) => find.descendant(
  of: find.byKey(ValueKey(id)),
  matching: find.byType(TextFormField),
);

Future<void> _press(WidgetTester tester, String key) async {
  await tester.tap(
    find.descendant(
      of: find.byType(OrderQuantityPad),
      matching: find.text(key),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('直接开单显示客户约定价，主动选特价时叠加客户类型调价', (tester) async {
    await _open(tester, agreedPrice: '78.00');
    expect(find.text('默认单价'), findsOneWidget);
    expect(find.text('客户约定价 ¥78.00'), findsOneWidget);
    expect(find.text('约定价  ¥78.00'), findsOneWidget);
    expect(find.text('加价 ¥3'), findsNothing);
    await _press(tester, '2');
    expect(find.text('¥156.00'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey(('price-mode', true))));
    await tester.pumpAndSettle();
    final tag = find.text('加价 ¥3');
    expect(tester.widget<Text>(tag).style?.color, salesOutgoingInk);
    expect(find.text('客户价 ¥101.25'), findsOneWidget);
  });
  testWidgets('现货按款号查到精确匹配，连续开单保留数量和备注，特价叠加客户与手调且只能确认一次', (tester) async {
    var count = 0;
    await _open(
      tester,
      search: true,
      hasExistingStyle: true,
      confirm: (style, result) {
        final values = result.added;
        final selection = result.newLine.selection;
        final adjustment = result.newLine.price;
        final promotion = result.newLine.promotion;
        count++;
        expect(style.id, _style.id);
        expect(values, {11: 2, 13: 3});
        expect(selection.notes, '分色包装');
        expect(adjustment, (manual: '-2.00', enteredPrice: null));
        expect(promotion, isTrue);
      },
    );
    await tester.enterText(
      find.widgetWithText(TextField, '请输入款号'),
      _style.code,
    );
    await tester.tap(find.text('查询'));
    await tester.pumpAndSettle();
    expect(find.byType(OrderLineRequirementsFields), findsNothing);
    expect(find.byType(OrderStyleTypeField), findsNothing);
    expect(find.textContaining('售完不补'), findsOneWidget);
    expect(find.text('客户价 ¥131.00'), findsOneWidget);
    expect(find.text('加价 ¥3'), findsOneWidget);
    expect(find.textContaining('客户类型调价'), findsNothing);
    expect(_field(12), findsOneWidget);
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: _field(11),
              matching: find.byType(EditableText),
            ),
          )
          .focusNode
          .hasFocus,
      isTrue,
    );
    await _press(tester, '2');
    await _press(tester, '下一格');
    expect(find.textContaining('已选'), findsNothing);
    expect(tester.widget<TextFormField>(_field(12)).controller!.text, isEmpty);
    await _press(tester, '下一格');
    expect(find.text('雾蓝 / L'), findsOneWidget);
    await _press(tester, '3');
    await tester.tap(find.byKey(const ValueKey(('price-mode', true))));
    await tester.enterText(
      find.byKey(const ValueKey('order-style-adjustment')),
      '-2.00',
    );
    await tester.pumpAndSettle();
    expect(find.text('¥99.25'), findsOneWidget);
    expect(find.text('¥496.25'), findsOneWidget);
    await _press(tester, '完成');
    expect(find.text('¥198.50'), findsOneWidget);
    expect(find.text('¥297.75'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('direct-style-notes')),
      ' 分色包装 ',
    );
    await tester.tap(find.text('数字键盘'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认本款'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认本款'));
    await tester.pumpAndSettle();
    expect(count, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('现货按规格使用当前报价，切换价格来源仍保留客户调价', (tester) async {
    await _open(
      tester,
      draftPrice: (_, sku) => sku.id == 11
          ? (regular: '120.50', promotion: '98.25', adjustment: '-1.25')
          : (regular: '128.00', promotion: '98.25', adjustment: '3.00'),
    );
    expect(find.text('客户价 ¥119.25'), findsOneWidget);
    expect(find.text('优惠 ¥1.25'), findsOneWidget);
    await _press(tester, '2');
    await _press(tester, '下一格');
    await _press(tester, '1');
    expect(find.text('客户价 ¥131.00'), findsOneWidget);
    expect(find.text('优惠 ¥1.25'), findsNothing);
    expect(find.text('加价 ¥3'), findsOneWidget);
    expect(find.text('¥369.50'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey(('price-mode', true))));
    await tester.pumpAndSettle();
    expect(find.text('¥295.25'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('现货超行数、负成交单价或无数量均不能写入草稿', (tester) async {
    var count = 0;
    await _open(tester, limit: 1, confirm: (_, _) => count++);
    await tester.tap(find.text('确认本款'));
    await tester.pumpAndSettle();
    expect(find.text('请至少填写一个规格的销售数量。'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await _press(tester, '2');
    await _press(tester, '下一格');
    await _press(tester, '1');
    expect(find.text('本单还可录入 1 条规格'), findsOneWidget);
    await tester.tap(find.text('确认本款'));
    await _press(tester, '清空');
    await tester.enterText(
      find.byKey(const ValueKey('order-style-adjustment')),
      '-132',
    );
    await tester.pumpAndSettle();
    expect(find.text('请核对所选规格的成交单价'), findsOneWidget);
    expect(find.text('加价 ¥3'), findsNothing);
    await tester.tap(find.text('确认本款'));
    expect(count, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('现货放大字号后上下排列，可见备注、确认和系统键盘录数', (tester) async {
    await _open(tester, scale: 1.6);
    expect(find.byType(OrderQuantityPad), findsNothing);
    expect(
      tester
          .widget<EditableText>(
            find.descendant(
              of: _field(11),
              matching: find.byType(EditableText),
            ),
          )
          .keyboardType,
      TextInputType.number,
    );
    await tester.enterText(_field(11), '3');
    await tester.pumpAndSettle();
    expect(find.text('确认本款').hitTestable(), findsOneWidget);
    final notes = find.byKey(const ValueKey('direct-style-notes'));
    await tester.ensureVisible(notes);
    await tester.pumpAndSettle();
    await tester.enterText(notes, '分色包装');
    expect(find.text('分色包装'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
