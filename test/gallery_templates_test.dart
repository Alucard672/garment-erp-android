import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/design_system/gallery/gallery_business.dart';
import 'package:garment_erp_android/order_draft_form.dart';
import 'package:garment_erp_android/order_sku_matrix.dart';
import 'package:garment_erp_android/order_terms_editor.dart';
import 'package:garment_erp_android/record_pages.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/shipment_settlement.dart';

void main() {
  testWidgets('平板横屏可试用页面模板并返回，销售开单改量同步更新件数和应收', (tester) async {
    await tester.binding.setSurfaceSize(const Size(960, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(body: ListView(children: const [GalleryTemplates()])),
      ),
    );

    for (final page in const [
      '全局工作台外壳',
      '经营首页',
      '全宽查询表',
      '订货批次查询',
      '订货发货左右栏',
      '销售开单',
      '订货同页录款',
      '客户列表与详情',
      '客户档案录入',
      '供应商档案',
      '客户账款',
      '供应商账款',
      '双列表单',
      '单据详情',
      '统计页',
      '基本设置',
    ]) {
      final tile = find.widgetWithText(ListTile, page);
      await tester.ensureVisible(tile);
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(find.byType(GalleryTemplates), findsNothing, reason: page);
      expect(tester.takeException(), isNull, reason: page);

      if (page == '订货批次查询') {
        expect(find.text('编号+客户'), findsOneWidget);
        expect(find.text('成本'), findsNothing);
        await tester.tap(find.text('切换到管理员示例'));
        await tester.pumpAndSettle();
        expect(find.text('成本'), findsOneWidget);
        expect(find.text('¥1300.00'), findsOneWidget);
        await tester.tap(find.byTooltip('取消冻结客户及左侧列'));
        await tester.pumpAndSettle();
        expect(find.byTooltip('冻结客户及左侧列'), findsOneWidget);
      }
      if (page == '订货发货左右栏') {
        await tester.tap(find.text('0 件').first);
        await tester.pumpAndSettle();
        await tester.tap(find.text('填满待发 1 件'));
        await tester.pumpAndSettle();
        expect(find.text('1 件'), findsOneWidget);
        await tester.tap(find.text('下一行'));
        await tester.pumpAndSettle();
        expect(find.text('待发 2 件'), findsOneWidget);
        await tester.tap(find.text('收起键盘'));
        await tester.pumpAndSettle();
        expect(find.text('已选 1 行'), findsOneWidget);
      }
      if (page == '销售开单') {
        expect(find.byType(OrderDraftForm), findsOneWidget);
        Finder receivable(String value) => find.descendant(
          of: find.byType(DirectSaleTotals),
          matching: find.text(value),
        );
        expect(find.text('3  件', findRichText: true), findsOneWidget);
        expect(receivable('¥204.00'), findsWidgets);
        await tester.enterText(
          find.byKey(const ValueKey(('quantity', 1))),
          '3',
        );
        await tester.pumpAndSettle();
        expect(find.text('4  件', findRichText: true), findsOneWidget);
        expect(receivable('¥272.00'), findsWidgets);
        expect(find.text('单价（元）'), findsOneWidget);
        expect(find.byTooltip('调整单价'), findsNothing);
        await tester.tap(find.byKey(const ValueKey(('price-mode-row', 1))));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey(('price-mode', true))));
        await tester.enterText(
          find.byKey(const ValueKey('line-price-unit')),
          '55.75',
        );
        await tester.pumpAndSettle();
        expect(find.text('成交单价  ¥55.75'), findsOneWidget);
        await tester.enterText(
          find.byKey(const ValueKey('line-price-manual')),
          '-2',
        );
        await tester.pumpAndSettle();
        expect(find.text('成交单价  ¥53.75'), findsOneWidget);
        await tester.tap(find.text('确认单价'));
        await tester.pumpAndSettle();
        expect(receivable('¥229.25'), findsWidgets);
        await tester.tap(find.text('返回'));
      } else {
        expect(find.text('$page · 本地样例'), findsOneWidget);
        if (page == '客户账款' || page == '供应商账款') {
          final customer = page == '客户账款';
          final total = customer ? '¥1,550.60' : '¥2,780.00';
          final name = customer ? '南街服饰' : '南街制衣';
          final query = customer ? 'kh-02' : '南街';
          expect(find.text('本页合计'), findsOneWidget);
          expect(find.textContaining(total, findRichText: true), findsWidgets);
          expect(
            find.textContaining(
              customer ? '¥68.50' : '¥1,980.50',
              findRichText: true,
            ),
            findsWidgets,
          );
          await tester.enterText(
            find.byKey(const ValueKey('list-keyword')),
            query,
          );
          await tester.pumpAndSettle(const Duration(milliseconds: 400));
          await tester.tap(find.text('刷新'));
          await tester.pumpAndSettle();
          expect(find.text(customer ? '青禾衣舍' : '北街纺织'), findsNothing);
          expect(find.textContaining(total, findRichText: true), findsNothing);
          await tester.tap(find.text(name));
          await tester.pumpAndSettle();
          expect(find.text('$page · 只读样例'), findsOneWidget);
          expect(
            find.descendant(
              of: find.byType(DocumentDetailPage),
              matching: find.text(customer ? '¥68.50' : '¥799.50'),
            ),
            findsOneWidget,
          );
          expect(find.text(customer ? '确认核销' : '登记付款'), findsNothing);
          await tester.tap(find.byTooltip('关闭'));
          await tester.pumpAndSettle();
          expect(find.text(query), findsOneWidget);
          await tester.tap(find.byTooltip('清空搜索'));
          await tester.pumpAndSettle();
          expect(find.textContaining(total, findRichText: true), findsWidgets);
        }
        if (page == '客户列表与详情') {
          await tester.tap(find.text('青禾衣舍'));
          await tester.pumpAndSettle();
          expect(find.text('客户详情'), findsOneWidget);
          expect(find.text('-2.50 元/件'), findsOneWidget);
          await tester.tap(find.byTooltip('关闭'));
          await tester.pumpAndSettle();
        }
        if (page == '供应商档案') {
          expect(find.text('北街纺织'), findsNothing);
          await tester.tap(find.text('南街制衣'));
          await tester.pumpAndSettle();
          expect(find.text('供应商详情'), findsOneWidget);
          await tester.tap(find.byTooltip('关闭'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('编辑'));
          await tester.pumpAndSettle();
          expect(find.text('编辑供应商 · 本地试填'), findsOneWidget);
          expect(find.text('联系方式'), findsOneWidget);
          final name = find.byKey(const ValueKey(('customer-field', '供应商名称')));
          await tester.enterText(name, '南街成衣');
          await tester.tap(find.text('保存到样例'));
          await tester.pumpAndSettle();
          expect(find.text('南街成衣'), findsOneWidget);
          await tester.tap(find.text('新增供应商'));
          await tester.pumpAndSettle();
          await tester.enterText(name, '青禾纺织');
          await tester.tap(find.text('保存到样例'));
          await tester.pumpAndSettle();
          expect(find.text('青禾纺织'), findsOneWidget);
          expect(find.text('GY-3'), findsOneWidget);
          await tester.tap(find.byTooltip('档案范围'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('全部供应商（含停用）'));
          await tester.pumpAndSettle();
          expect(find.text('北街纺织'), findsOneWidget);
        }
        if (page == '客户档案录入') {
          expect(find.text('基本信息'), findsOneWidget);
          await tester.tap(find.byTooltip('客户类型'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('档口').last);
          await tester.pumpAndSettle();
          expect(find.text('每件调价 -2.50 元/件'), findsOneWidget);
        }
        if (page == '订货同页录款') {
          expect(find.text('XXL'), findsOneWidget);
          expect(find.text('客户约定价 ¥64'), findsOneWidget);
          expect(find.text('优惠 ¥3'), findsNothing);
          await tester.tap(find.byKey(const ValueKey(('price-mode', true))));
          await tester.pumpAndSettle();
          expect(find.text('优惠 ¥3'), findsOneWidget);
          expect(find.text('客户价 ¥55'), findsOneWidget);
          await tester.tap(find.byKey(const ValueKey(('price-mode', false))));
          await tester.pumpAndSettle();
          expect(find.text('优惠 ¥3'), findsNothing);
          final table = tester.getRect(find.byType(OrderSkuMatrix));
          final requirementPanel = find
              .ancestor(
                of: find.text('本款要求'),
                matching: find.byType(SalesPanel),
              )
              .first;
          final requirements = tester.getRect(requirementPanel);
          final quantityShare =
              table.width / (table.width + requirements.width);
          expect(quantityShare, closeTo(.60, .02));
          // 分段按钮的文字居中，左右栏间距应量到控件边缘。
          final choices = tester.getRect(
            find.byKey(const ValueKey(('order-requirement', '踩洗唛'))),
          );
          expect(requirements.left - table.right, inInclusiveRange(0, 20));
          expect(choices.left, greaterThan(requirements.left));
          expect(find.byType(OrderRequirementSwitch), findsNWidgets(3));
          expect(find.text('件包'), findsOneWidget);
          expect(
            find.byKey(const ValueKey('direct-style-notes')).hitTestable(),
            findsOneWidget,
          );
          expect(find.text('本款要求'), findsOneWidget);
          await tester.enterText(
            find.descendant(
              of: find.byKey(const ValueKey(1)),
              matching: find.byType(TextFormField),
            ),
            '3',
          );
          await tester.pumpAndSettle();
          await tester.enterText(
            find.byKey(const ValueKey('order-style-unit-price')),
            '63.70',
          );
          await tester.pumpAndSettle();
          expect(find.text('¥191.10'), findsOneWidget);
          await tester.tap(find.text('确认本款'));
          await tester.pumpAndSettle();
          expect(find.text('样例款已确认 · 3 件，可继续独立录入'), findsOneWidget);
        }
        if (page == '全宽查询表') {
          expect(find.text('规格数'), findsNothing);
          await tester.tap(find.text('全部列'));
          await tester.pumpAndSettle();
          expect(find.text('规格数'), findsOneWidget);
          expect(find.text('雾蓝、本白'), findsOneWidget);
          await tester.tap(find.text('下一页'));
          await tester.pumpAndSettle();
          expect(find.text('第 2 页'), findsOneWidget);
          expect(find.text('烟灰'), findsOneWidget);
          await tester.tap(find.text('常用列'));
          await tester.pumpAndSettle();
          expect(find.text('规格数'), findsNothing);
          expect(find.text('第 2 页'), findsOneWidget);
        }
        await tester.tap(find.byTooltip('返回'));
      }

      await tester.pumpAndSettle();
      expect(find.byType(GalleryTemplates), findsOneWidget, reason: page);
      expect(tester.takeException(), isNull, reason: page);
    }
  });
}
