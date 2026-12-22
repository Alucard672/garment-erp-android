import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/draft.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/line_price_picker.dart';
import 'package:garment_erp_android/sales_theme.dart';

const _sku = Sku(id: 42, color: '米色', size: 'M');
const _style = StyleDetail(
  id: 8,
  code: '68026',
  name: '针织衫',
  salePrice: '128.00',
  promotionPrice: '98.25',
  skus: [_sku],
);
OrderDraft _draft() => OrderDraft(
  styles: [_style],
  customer: const Customer(
    id: 1,
    code: 'C01',
    name: '青禾衣舍',
    pricingAdjustment: '3.00',
  ),
  quantities: {42: 3},
);

Future<void> _open(
  WidgetTester tester,
  OrderDraft draft, {
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = scale == 1
      ? const Size(960, 640)
      : const Size(700, 500);
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetViewInsets);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    MaterialApp(
      theme: salesTabletTheme,
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              final result = await pickLinePrice(context, draft, _style, _sku);
              if (result != null) {
                draft.setSkuPriceMode(
                  _sku.id,
                  promotion: result.promotion,
                  manual: result.manual,
                  enteredPrice: result.enteredPrice,
                );
              }
            },
            child: const Text('改单价'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('改单价'));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

void main() {
  final unit = find.byKey(const ValueKey('line-price-unit'));
  final manual = find.byKey(const ValueKey('line-price-manual'));
  final special = find.byKey(const ValueKey(('price-mode', true)));
  testWidgets('约定价替代类型调价，切特价才计类型调价，手动改价后清空恢复约定', (tester) async {
    final draft = _draft()
      ..customer = const Customer(
        id: 1,
        code: 'C01',
        name: '甲',
        pricingAdjustment: '-3.00',
        stylePrices: [CustomerStylePrice(styleId: 8, unitPrice: '78.00')],
      );
    await _open(tester, draft);
    expect(find.text('客户约定价 ¥78.00'), findsOneWidget);
    expect(find.textContaining('类型调价'), findsNothing);
    await tester.tap(special);
    await tester.pumpAndSettle();
    expect(find.text('成交单价  ¥95.25'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey(('price-mode', false))));
    await tester.enterText(unit, '69.50');
    await tester.tap(find.byTooltip('增加 1 元'));
    await tester.pumpAndSettle();
    expect(find.text('成交单价  ¥70.50'), findsOneWidget);
    await tester.tap(find.byTooltip('恢复客户价'));
    await tester.pumpAndSettle();
    expect(find.text('成交单价  ¥79.00'), findsOneWidget);
    await _tap(tester, '确认单价');
    expect(draft.estimatedAmount, '237.00');
    expect(draft.orderItems.single.enteredUnitPrice, isNull);
  });
  testWidgets('客户价 120 手输 100 元，步进调价后保存重开仍为 100 + 1', (tester) async {
    final draft = _draft()
      ..recordedPricingCustomerId = 1
      ..hasPricingSnapshot = true
      ..recordedCustomerPriceAdjustments[42] = '0.00'
      ..editPrices[42] = '120.00';
    await _open(tester, draft);
    expect(find.text('客户价 ¥120.00'), findsOneWidget);
    await tester.enterText(unit, '100');
    await tester.pumpAndSettle();
    expect(find.text('成交单价  ¥100.00'), findsOneWidget);
    expect(find.text('-20.00'), findsNothing);
    await tester.tap(find.byTooltip('增加 1 元'));
    await tester.pumpAndSettle();
    expect(find.text('成交单价  ¥101.00'), findsOneWidget);
    await _tap(tester, '确认单价');
    expect(draft.estimatedAmount, '303.00');
    for (final row in [draft.orderItems.single, draft.saleItems.single]) {
      expect(row.enteredUnitPrice, '100.00');
      expect(row.unitPriceAdjustment, '1.00');
      expect(row.expectedUnitPrice, '101.00');
    }
    await _tap(tester, '改单价');
    expect(find.text('100.00'), findsOneWidget);
    expect(find.text('1.00'), findsOneWidget);
    await tester.tap(find.byTooltip('减少 1 元'));
    await tester.pumpAndSettle();
    expect(find.text('成交单价  ¥100.00'), findsOneWidget);
    await tester.tap(find.byTooltip('恢复客户价'));
    await tester.pumpAndSettle();
    expect(find.text('成交单价  ¥120.00'), findsOneWidget);
    await _tap(tester, '取消');
    expect(draft.estimatedAmount, '303.00');
  });

  testWidgets('原单同客切换特价直输保持成交价，明细手调只算一次', (tester) async {
    final draft = _draft()
      ..recordedPricingCustomerId = 1
      ..hasPricingSnapshot = true
      ..recordedCustomerPriceAdjustments[42] = '-1.25'
      ..editPrices[42] = '120.50'
      ..setSkuPriceAdjustment(42, '-3.50');
    await _open(tester, draft);
    expect(find.text('客户价 ¥119.25'), findsOneWidget);
    expect(find.text('成交单价  ¥115.75'), findsOneWidget);
    await tester.enterText(unit, '96.10');
    await tester.pumpAndSettle();
    expect(find.text('-3.50'), findsOneWidget);
    await tester.tap(special);
    await tester.pumpAndSettle();
    expect(find.text('客户价 ¥97.00'), findsOneWidget);
    expect(find.text('-3.50'), findsOneWidget);
    expect(find.text('成交单价  ¥92.60'), findsOneWidget);
    expect(draft.skuPriceAdjustments[42], '-3.50');
    await _tap(tester, '确认单价');
    final item = draft.orderItems.single;
    expect(item.expectedUnitPrice, '92.60');
    expect(item.enteredUnitPrice, '96.10');
    expect(item.usePromotionPrice, isTrue);
    expect(item.unitPriceAdjustment, '-3.50');
    expect(item.unitDiscountAmount, isNull);
    expect(item.discountPercent, isNull);
    expect(draft.estimatedAmount, '277.80');
  });

  testWidgets('直输零元替换历史折扣，草稿恢复和销售订货核价一致', (tester) async {
    final draft = _draft()..skuDiscounts[42] = '80.00';
    await _open(tester, draft);
    expect(find.text('成交单价  ¥104.80'), findsOneWidget);
    await tester.enterText(unit, '0');
    await tester.pumpAndSettle();
    await _tap(tester, '确认单价');
    expect(draft.skuDiscounts, isEmpty);
    final restored = OrderDraft.decode(draft.encode());
    for (final item in [
      restored.orderItems.single,
      restored.saleItems.single,
    ]) {
      expect(item.expectedUnitPrice, '0.00');
      expect(item.enteredUnitPrice, '0.00');
      expect(item.unitPriceAdjustment, '0.00');
      expect(item.discountPercent, isNull);
    }
  });

  testWidgets('大字小屏输入错误阻止提交，改用传统调价并取消不影响原单', (tester) async {
    final draft = _draft()..setSkuPriceAdjustment(42, '-9.00');
    await _open(tester, draft, scale: 1.5);
    await tester.ensureVisible(unit);
    await tester.tap(unit);
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 180);
    await tester.pumpAndSettle();
    tester.testTextInput.enterText('0.001');
    await tester.pumpAndSettle();
    expect(find.textContaining('须为非负金额'), findsOneWidget);
    await _tap(tester, '确认单价');
    expect(find.text('确认单价'), findsOneWidget);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await tester.enterText(unit, '90.00');
    await tester.pumpAndSettle();
    await tester.enterText(manual, '2.50');
    await tester.pumpAndSettle();
    expect(find.text('成交单价  ¥92.50'), findsOneWidget);
    await _tap(tester, '取消');
    expect(draft.orderItems.single.expectedUnitPrice, '122.00');
    expect(tester.takeException(), isNull);
  });

  testWidgets('原单折扣不修改时保留，直输客户价则用零调价清除旧折扣', (tester) async {
    final draft = _draft()..skuDiscounts[42] = '80.00';
    await _open(tester, draft);
    await _tap(tester, '确认单价');
    expect(draft.orderItems.single.discountPercent, '80.00');
    await _tap(tester, '改单价');
    await tester.enterText(unit, '131.00');
    await tester.pumpAndSettle();
    await _tap(tester, '确认单价');
    final line = draft.orderItems.single;
    expect(line.expectedUnitPrice, '131.00');
    expect(line.unitPriceAdjustment, '0.00');
    expect(line.discountPercent, isNull);
  });
}
