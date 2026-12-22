import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/draft.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_draft_form.dart';
import 'package:garment_erp_android/sales_amount.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/shipment_settlement.dart';
import 'package:garment_erp_android/tablet_dialog.dart';

void main() {
  OrderDraft sale() => OrderDraft(
    styles: const [
      StyleDetail(
        id: 1,
        code: '68026',
        name: '绞花圆领针织衫',
        salePrice: '1197.00',
        skus: [Sku(id: 1, color: '燕麦', size: 'M')],
      ),
    ],
    quantities: {1: 2},
    salePayments: {
      PaymentMethod.cash: '500.00',
      PaymentMethod.wechat: '1500.00',
    },
  );

  Future<void> showPayment(
    WidgetTester tester,
    OrderDraft draft, {
    double scale = 1,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: StatefulBuilder(
              builder: (context, update) => DirectSaleSettlement(
                draft: draft,
                onPaymentChanged: (method, amount) =>
                    update(() => draft.salePayments[method] = amount),
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool canFill(WidgetTester tester) =>
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, '收齐余款'))
          .onPressed !=
      null;

  test('金额的千分位显示保持分币精度，缺少价格不当成零', () {
    expect(formatSaleMoney(null), '—');
    expect(formatSaleMoney(BigInt.zero), '¥0.00');
    expect(formatSaleMoney(-BigInt.from(123456789)), '¥-1,234,567.89');
    expect(
      formatSaleMoney(BigInt.parse('900719925474099199')),
      '¥9,007,199,254,740,991.99',
    );
  });

  testWidgets('现货收款输入即汇总，无需切换付款方式或移开焦点', (tester) async {
    final draft = sale()..salePayments.clear();
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: DirectSaleSettlement(
            draft: draft,
            onPaymentChanged: (method, amount) =>
                draft.salePayments[method] = amount,
          ),
        ),
      ),
    );
    final cash = find.byKey(
      const ValueKey(('sale-payment', PaymentMethod.cash)),
    );
    final totals = find.byType(DirectSaleTotals);
    Finder amount(String value) =>
        find.descendant(of: totals, matching: find.text(value));
    expect(amount('¥2,394.00'), findsNWidgets(2));
    expect(amount('¥0.00'), findsOneWidget);
    await tester.enterText(cash, '123.45');
    await tester.pump();
    expect(amount('¥123.45'), findsOneWidget);
    expect(amount('¥2,270.55'), findsOneWidget);
    expect(find.byTooltip('现金 · ¥123.45'), findsOneWidget);
    await tester.enterText(cash, '');
    await tester.pump();
    expect(amount('¥0.00'), findsOneWidget);
    expect(amount('¥2,394.00'), findsNWidgets(2));
    expect(find.byTooltip('现金 · 尚未收款'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('放大字号下修改数量和手调金额，合计应收不依赖付款方式且保留手输现金', (tester) async {
    final draft = sale()..salePayments.clear();
    await showPayment(tester, draft, scale: 1.6);
    expect(find.text('合计应收  ¥2,394.00'), findsOneWidget);
    expect(draft.salePaid, BigInt.zero);
    final cash = find.byKey(
      const ValueKey(('sale-payment', PaymentMethod.cash)),
    );
    await tester.enterText(cash, '100.01');
    await tester.pump();
    draft.quantities[1] = 3;
    await showPayment(tester, draft, scale: 1.6);
    expect(find.text('合计应收  ¥3,591.00'), findsOneWidget);
    expect(find.text('¥3,490.99'), findsOneWidget);
    draft.setSkuPriceAdjustment(1, '-2.00');
    await showPayment(tester, draft, scale: 1.6);
    expect(find.text('合计应收  ¥3,585.00'), findsOneWidget);
    expect(find.text('¥3,484.99'), findsOneWidget);
    expect(draft.salePayments, {PaymentMethod.cash: '100.01'});
    expect(find.text('现金收款'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('收款明细只核对，收齐余款仅补入已选方式且不重复收款', (tester) async {
    final draft = sale();
    await showPayment(tester, draft);
    expect(find.text('¥2,394.00'), findsOneWidget);
    expect(find.text('¥2,000.00'), findsOneWidget);
    expect(find.text('¥394.00'), findsOneWidget);
    expect(find.text('¥1,500.00'), findsOneWidget);
    expect(find.text('¥500.00'), findsOneWidget);
    await tester.tap(find.text('微信'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('收款明细'));
    await tester.pumpAndSettle();
    final dialog = find.byType(TabletDialog);
    expect(
      find.descendant(of: dialog, matching: find.byType(TextField)),
      findsNothing,
    );
    expect(
      find.descendant(of: dialog, matching: find.text('¥2,394.00')),
      findsNWidgets(2),
      reason: '未核销时货款和应收相同',
    );
    for (final amount in ['¥2,000.00', '¥394.00', '¥1,500.00', '¥500.00']) {
      expect(
        find.descendant(of: dialog, matching: find.text(amount)),
        findsOneWidget,
      );
    }
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
    expect(draft.salePayments, sale().salePayments);
    await tester.tap(find.text('收齐余款'));
    await tester.pumpAndSettle();
    expect(draft.salePayments, {
      PaymentMethod.cash: '500.00',
      PaymentMethod.wechat: '1894.00',
    });
    expect(draft.saleOutstanding, BigInt.zero);
    expect(find.text('¥1,894.00'), findsOneWidget);
    expect(find.text('1894.00'), findsOneWidget);
    expect(canFill(tester), isFalse);
  });

  testWidgets('收齐余款保留已核销的金额，明细可在放大字号下核对', (tester) async {
    final draft = sale()
      ..recordedSettlement = BigInt.from(10001)
      ..recordedTransfer = BigInt.from(5002);
    await showPayment(tester, draft, scale: 1.6);
    expect(find.text('¥344.01'), findsOneWidget);
    await tester.tap(find.text('收款明细'));
    await tester.pumpAndSettle();
    expect(find.text('已核销或转出'), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('收齐余款'));
    await tester.pumpAndSettle();
    expect(draft.salePayments[PaymentMethod.cash], '844.01');
    expect(draft.salePaymentError, isNull);
    expect(draft.saleOutstanding, BigInt.zero);
  });

  testWidgets('金额无效或超收时停止自动补款，切换分项仍保留原值', (tester) async {
    final draft = sale();
    await showPayment(tester, draft);
    final cash = find.byKey(
      const ValueKey(('sale-payment', PaymentMethod.cash)),
    );
    await tester.enterText(cash, '500.003');
    await tester.pumpAndSettle();
    expect(find.text('格式有误'), findsOneWidget);
    expect(canFill(tester), isFalse);
    await tester.tap(find.text('刷卡'));
    await tester.pumpAndSettle();
    expect(draft.salePayments[PaymentMethod.card], isNull);
    await tester.tap(find.text('现金'));
    await tester.pumpAndSettle();
    expect(find.text('500.003'), findsOneWidget);
    await tester.enterText(cash, '895.00');
    await tester.pumpAndSettle();
    expect(find.text('超收'), findsOneWidget);
    expect(find.text('¥1.00'), findsOneWidget);
    expect(find.text('分项实收合计不能超过本单应收。'), findsOneWidget);
    expect(canFill(tester), isFalse);
  });

  testWidgets('按订货开单沿用单一收款方式，核对不改款，补齐后禁止重复填写', (tester) async {
    var paid = '12.50';
    PaymentMethod? selected = PaymentMethod.wechat;
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, update) => ShipmentSettlement(
              total: '66.00',
              paid: paid,
              method: selected,
              onMethodChanged: (value) => update(() => selected = value),
              onPaidChanged: (value) => update(() => paid = value),
            ),
          ),
        ),
      ),
    );
    expect(find.text('本单欠款  ¥53.50'), findsOneWidget);
    await tester.tap(find.text('收款明细'));
    await tester.pumpAndSettle();
    final dialog = find.byType(TabletDialog);
    expect(
      find.descendant(of: dialog, matching: find.text('微信')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialog, matching: find.text('¥53.50')),
      findsOneWidget,
    );
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
    expect(paid, '12.50');
    await tester.tap(find.text('收齐余款'));
    await tester.pumpAndSettle();
    expect(selected, PaymentMethod.wechat);
    expect(paid, '66.00');
    final field = find.widgetWithText(TextFormField, '实收（元）');
    expect(tester.widget<TextFormField>(field).initialValue, '66.00');
    expect(find.text('本单欠款  ¥0.00'), findsOneWidget);
    expect(canFill(tester), isFalse);
  });

  testWidgets('打开行尾菜单不直接删除，特殊货品可编辑和移出指定行', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final draft = sale()
      ..addSaleSpecial(
        const OrderItemWrite(
          specialName: '包装费',
          unitPrice: '5.00',
          quantity: 1,
        ),
      );
    int? edited;
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: StatefulBuilder(
              builder: (context, update) => OrderDraftForm(
                draft: draft,
                direct: true,
                onPickDueDate: null,
                onPickPaymentMethod: null,
                onQuantityChanged: (_, _) {},
                onEditSpecial: (index) => edited = index,
                onRemoveSpecial: (index) =>
                    update(() => draft.removeSaleSpecial(index)),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('第 2 行操作'));
    await tester.pumpAndSettle();
    expect(find.text('移出明细'), findsOneWidget);
    expect(draft.specialLines, hasLength(1));
    await tester.tap(find.text('编辑特殊货品'));
    await tester.pumpAndSettle();
    expect(edited, 0);
    await tester.tap(find.byTooltip('第 2 行操作'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('移出明细'));
    await tester.pumpAndSettle();
    expect(find.text('包装费'), findsNothing);
    expect(find.text('68026'), findsOneWidget);
    expect(draft.specialLines, isEmpty);
    expect(draft.quantities, {1: 2});
  });

  testWidgets('单头收款区换行不切换当前收款方式', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final draft = sale();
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
              onPaymentChanged: (method, amount) =>
                  draft.salePayments[method] = amount,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('微信'));
    await tester.pumpAndSettle();
    expect(find.text('微信收款'), findsOneWidget);
    await tester.binding.setSurfaceSize(const Size(700, 640));
    await tester.pumpAndSettle();
    expect(find.text('微信收款'), findsNothing);
    await tester.tap(find.text('展开收款'));
    await tester.pumpAndSettle();
    expect(find.text('微信收款'), findsOneWidget);
    await tester.tap(find.text('收齐余款'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('收起收款'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('展开收款'));
    await tester.pumpAndSettle();
    expect(find.text('微信收款'), findsOneWidget);
    expect(draft.salePayments[PaymentMethod.wechat], '1894.00');
    expect(draft.salePayments[PaymentMethod.cash], '500.00');
  });
}
