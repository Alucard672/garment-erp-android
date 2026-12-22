import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/draft.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_draft_form.dart';
import 'package:garment_erp_android/order_line_terms.dart';
import 'package:garment_erp_android/sales_theme.dart';

void main() {
  for (final scale in [1.0, 1.35]) {
    testWidgets('窄屏订货横滑保持款色码和本款要求对齐，字号 $scale', (tester) async {
      await tester.binding.setSurfaceSize(const Size(560, 500));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final draft = OrderDraft(
        styles: const [
          StyleDetail(
            id: 2,
            code: 'S02',
            name: '针织衫',
            salePrice: '128.00',
            skus: [Sku(id: 4, color: '燕麦', size: 'M')],
          ),
        ],
        dueDate: '2040-12-25',
        depositPercent: '20.00',
        paymentTermDays: 30,
        paymentMethod: PaymentMethod.wechat,
        quantities: {4: 5},
        orderLineTerms: {4: const OrderLineTerms(otherRequirements: '分色包装')},
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: salesTabletTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: OrderDraftForm(
                draft: draft,
                orderLineEntry: true,
                onQuantityChanged: (id, amount) =>
                    draft.quantities[id] = amount,
                onLineNotesChanged: (id, notes) => draft.lineNotes[id] = notes,
                onRemoveSku: (_, _, _) {},
                onEditOrderLine: (_, _, _) {},
                onPickPaymentMethod: () {},
                onClearDueDate: () {},
                onPickDueDate: (_) {},
              ),
            ),
          ),
        ),
      );
      expect(find.textContaining('30天'), findsOneWidget);
      expect(find.text('微信'), findsOneWidget);
      final code = find.text('S02');
      final quantity = find.byKey(const ValueKey(('quantity', 4)));
      await tester.ensureVisible(quantity);
      await tester.enterText(quantity, '9');
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.ensureVisible(
        find.byKey(const ValueKey('order-entry-grid')),
      );
      await tester.pumpAndSettle();
      final anchor = tester.getCenter(code);
      await tester.drag(
        find.byKey(const ValueKey('scrollable-detail-columns')),
        const Offset(-520, 0),
      );
      await tester.pumpAndSettle();
      expect(tester.getCenter(code), anchor);
      expect(find.byTooltip('第 1 行操作').hitTestable(), findsOneWidget);
      final requirements = find.text('其他要求 分色包装');
      await tester.ensureVisible(requirements);
      await tester.pumpAndSettle();
      expect(requirements.hitTestable(), findsOneWidget);
      expect(tester.getCenter(code), anchor);
      await tester.enterText(find.byKey(const ValueKey(('sku-note', 4))), '并箱');
      expect(draft.quantities[4], 9);
      expect(draft.lineNotes[4], '并箱');
      expect(tester.takeException(), isNull);
    });
  }
}
