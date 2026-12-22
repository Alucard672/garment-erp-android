import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_sku_matrix.dart';
import 'package:garment_erp_android/order_style_inline_entry.dart';
import 'package:garment_erp_android/order_terms_editor.dart';
import 'package:garment_erp_android/sale_code_entry.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/sales_theme.dart';

const _style = Style(id: 5, code: '68026', name: '绞花圆领针织衫');
const _detail = StyleDetail(
  id: 5,
  code: '68026',
  name: '绞花圆领针织衫',
  salePrice: '128.00',
  promotionPrice: '98.25',
  specification: StyleSpecificationRead(
    bom: [],
    measurements: [Measurement(size: 'M', point: '衣长', value: '60')],
    careLabel: CareLabel(),
  ),
  skus: [
    Sku(id: 11, color: '燕麦', size: 'M'),
    Sku(id: 12, color: '燕麦', size: 'L'),
  ],
);

Future<void> _open(
  WidgetTester tester, {
  required bool direct,
  ValueChanged<OrderLineSelection>? onConfirm,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(960, 640);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetViewInsets);
  await tester.pumpWidget(
    MaterialApp(
      theme: salesTabletTheme,
      home: SalesShell(
        section: direct ? SalesSection.fulfillment : SalesSection.orders,
        onNavigate: (_) {},
        onScan: null,
        onLogout: null,
        child: SaleCodeEntry(
          direct: direct,
          customerSelected: true,
          onHistory: () async {},
          initialStyle: _style,
          load: (_, _) async =>
              const PaginatedStyleList(count: 1, results: [_style]),
          styleEntry: (key, chosen, notes, confirmed, cancelled) => direct
              ? OrderStyleInlineEntry.direct(
                  key: key,
                  headerLabel: '不踩标',
                  loadLabels: (_) async => (
                    count: 1,
                    hasNext: false,
                    items: const [LabelCategory(id: 1, name: '侧缝标')],
                  ),
                  load: () async => _detail,
                  availableRows: 250,
                  customerPriceAdjustment: '0.00',
                  onConfirm: (_, result) =>
                      onConfirm?.call(result.newLine.selection),
                  onCancel: cancelled,
                )
              : OrderStyleInlineEntry(
                  key: key,
                  load: () async => _detail,
                  availableRows: 250,
                  customerPriceAdjustment: '0.00',
                  headerLabel: '不踩标',
                  initialOrderType: OrderLineType.order,
                  loadLabels: (_) async => (
                    count: 1,
                    hasNext: false,
                    items: const [LabelCategory(id: 1, name: '侧缝标')],
                  ),
                  onConfirm: (_, result) =>
                      onConfirm?.call(result.newLine.selection),
                  onCancel: cancelled,
                ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

EditableText _editable(WidgetTester tester, Finder field) => tester.widget(
  find.descendant(of: field, matching: find.byType(EditableText)),
);

// Keep the actual input connection. WidgetTester.enterText would refocus a
// newly mounted field, hiding a real keyboard dismissal on the size transition.
Future<void> _resizeIme(
  WidgetTester tester,
  Finder field,
  double height,
) async {
  final focus = _editable(tester, field).focusNode;
  expect(focus.hasPrimaryFocus, isTrue);
  tester.view.viewInsets = FakeViewPadding(bottom: height);
  await tester.pumpAndSettle();
  expect(_editable(tester, field).focusNode, same(focus));
  expect(focus.hasPrimaryFocus, isTrue);
  expect(tester.testTextInput.hasAnyClients, isTrue);
  if (height > 0) expect(field.hitTestable(), findsOneWidget);
}

void main() {
  for (final direct in [true, false]) {
    testWidgets('${direct ? "现货" : "订货"}成交价在 IME 高度变化后仍能输入，再改调价只叠加一次', (
      tester,
    ) async {
      await _open(tester, direct: direct);
      final target = find.byKey(const ValueKey('order-style-unit-price'));
      final manual = find.byKey(const ValueKey('order-style-adjustment'));
      await tester.tap(target);
      await tester.pumpAndSettle();
      await _resizeIme(tester, target, 270);
      tester.testTextInput.enterText('118.');
      await _resizeIme(tester, target, 315);
      tester.testTextInput.enterText('118.85');
      await _resizeIme(tester, target, 0);
      expect(_editable(tester, manual).controller.text, isEmpty);
      await tester.enterText(manual, '-2.50');
      await tester.pumpAndSettle();
      expect(find.text('¥116.35'), findsOneWidget);
      expect(_editable(tester, target).controller.text, '118.85');
      expect(tester.takeException(), isNull);
    });

    testWidgets('${direct ? "现货" : "订货"}调价在系统键盘弹出和收回后连续输入，方向键不切换色码', (
      tester,
    ) async {
      await _open(tester, direct: direct);
      final field = find.byKey(const ValueKey('order-style-adjustment'));
      await tester.tap(field);
      await tester.pumpAndSettle();
      await _resizeIme(tester, field, 270);
      tester.testTextInput.enterText('-2.50');
      await tester.pumpAndSettle();
      expect(find.text(direct ? '¥125.50' : '¥125.5'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(_editable(tester, field).controller.selection.extentOffset, 4);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(_editable(tester, field).controller.selection.extentOffset, 5);
      expect(
        tester.widget<OrderSkuMatrix>(find.byType(OrderSkuMatrix)).active.id,
        11,
      );
      await _resizeIme(tester, field, 0);
      tester.testTextInput.enterText('3.00');
      await tester.pumpAndSettle();
      expect(find.text(direct ? '¥131.00' : '¥131'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('${direct ? "现货" : "订货"}定标后尺寸表仍可直接调整，备注和要求随本款确认', (
      tester,
    ) async {
      OrderLineSelection? saved;
      await _open(tester, direct: direct, onConfirm: (value) => saved = value);
      Future<void> tap(String label) async {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
      }

      await tester.tap(find.byKey(const ValueKey(11)));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(OrderQuantityPad),
          matching: find.text('2'),
        ),
      );
      await tester.pumpAndSettle();
      final measurements = find.text('尺寸表');
      final origin = tester.getCenter(measurements);
      await tap('本款要求');
      await tap('定标');
      expect(measurements.hitTestable(), findsOneWidget);
      await tap('确认本款');
      expect(saved, isNull);
      expect(find.text('定标时必须选择具体要求。'), findsOneWidget);
      await tap('请选择定标要求');
      await tap('侧缝标');
      expect(measurements.hitTestable(), findsOneWidget);
      expect(tester.getCenter(measurements), origin);
      await tap('尺寸表');
      final cell = find.byKey(const ValueKey(('measurement', 0, 0, 2)));
      await tester.enterText(cell, '62.5');
      await tap('确认尺寸');
      final other = find.widgetWithText(TextFormField, '其他要求');
      await tester.ensureVisible(other);
      await tester.enterText(other, '纸袋包装');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('direct-style-notes')));
      await tester.pumpAndSettle();
      final notes = find.byKey(const ValueKey('direct-style-notes'));
      await _resizeIme(tester, notes, 280);
      tester.testTextInput.enterText('周五自提');
      await _resizeIme(tester, notes, 0);
      await tap('数字键盘');
      await tap('确认本款');
      expect(saved?.notes, '周五自提');
      expect(saved?.terms.otherRequirements, '纸袋包装');
      expect(saved?.terms.labelOverride, '侧缝标');
      expect(
        saved?.terms.measurementTables?.single.rows.single.edits.single.value,
        '62.5',
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('现货从调价切回色码后，物理键盘只切换数量格', (tester) async {
    await _open(tester, direct: true);
    final price = find.byKey(const ValueKey('order-style-adjustment'));
    await tester.tap(price);
    await tester.pumpAndSettle();
    await _resizeIme(tester, price, 270);
    tester.testTextInput.enterText('-3.25');
    await tester.pumpAndSettle();
    final first = find.byKey(const ValueKey(11));
    await tester.tap(first);
    await tester.pumpAndSettle();
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(_editable(tester, first).focusNode.hasPrimaryFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    final next = find.byKey(const ValueKey(12));
    expect(_editable(tester, next).focusNode.hasPrimaryFocus, isTrue);
    expect(_editable(tester, price).controller.text, '-3.25');
    expect(tester.takeException(), isNull);
  });

  testWidgets('现货点明细备注即聚焦，中文组词跨键盘高度变化，返回数量键盘后保留原文', (tester) async {
    await _open(tester, direct: true);
    await tester.tap(find.byKey(const ValueKey('direct-style-notes')));
    await tester.pumpAndSettle();
    final field = find.byKey(const ValueKey('direct-style-notes'));
    await _resizeIme(tester, field, 260);
    tester.testTextInput.updateEditingValue(
      const TextEditingValue(
        text: 'fen',
        composing: TextRange(start: 0, end: 3),
        selection: TextSelection.collapsed(offset: 3),
      ),
    );
    await _resizeIme(tester, field, 316);
    expect(
      _editable(tester, field).controller.value.composing,
      const TextRange(start: 0, end: 3),
    );
    tester.testTextInput.enterText('分色包装');
    await tester.pumpAndSettle();
    await _resizeIme(tester, field, 0);
    await tester.tap(find.text('数字键盘'));
    await tester.pumpAndSettle();
    expect(find.byType(OrderQuantityPad), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('direct-style-notes')));
    await tester.pumpAndSettle();
    expect(_editable(tester, field).controller.text, '分色包装');
    expect(_editable(tester, field).focusNode.hasPrimaryFocus, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('订货切换本款要求与数量键盘保留其他要求及尺寸表入口', (tester) async {
    await _open(tester, direct: false);
    final field = find.widgetWithText(TextFormField, '其他要求');
    await tester.ensureVisible(field);
    await tester.pumpAndSettle();
    await tester.tap(field);
    await tester.pumpAndSettle();
    await _resizeIme(tester, field, 280);
    tester.testTextInput.enterText('分色包装');
    await tester.pumpAndSettle();
    await _resizeIme(tester, field, 0);
    await tester.tap(find.text('数字键盘'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('本款要求'));
    await tester.pumpAndSettle();
    expect(_editable(tester, field).controller.text, '分色包装');
    await tester.ensureVisible(find.text('尺寸表'));
    await tester.pumpAndSettle();
    expect(find.text('尺寸表').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
