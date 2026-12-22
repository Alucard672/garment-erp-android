import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/list_filter_fields.dart';
import 'package:garment_erp_android/record_pages.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/tablet_filter_panel.dart';
import 'package:garment_erp_android/wheel_date.dart';

void main() {
  testWidgets('工作台详情标题在横屏和大字下均可读，关闭目标不小于 48dp', (tester) async {
    var closed = false;
    for (final scale in [1.0, 1.6]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: salesTabletTheme,
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: DocumentDetailPage(
                title: '销售单 SO-20261207',
                status: '已保存',
                close: () => closed = true,
                children: [
                  facts([('客户', '针织客户')]),
                ],
              ),
            ),
          ),
        ),
      );
      expect(
        tester.widget<Text>(find.text('销售单 SO-20261207')).style?.fontSize,
        18,
      );
      final close = find.byTooltip('关闭');
      expect(tester.getSize(close).shortestSide, greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
      await tester.tap(close);
    }
    expect(closed, isTrue);
  });

  testWidgets('开单工具栏、列表操作和弹窗按钮共用字号与高度', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: Row(
            children: [
              SaleToolbarScope(
                compact: true,
                child: TabletAction('保存', primary: true, onPressed: () {}),
              ),
              TabletAction('新增', icon: Icons.add, onPressed: () {}),
              SalesRecordAction(label: '详情', onPressed: () {}),
              TextButton(onPressed: () {}, child: const Text('取消')),
              FilledButton(onPressed: () {}, child: const Text('确定')),
            ],
          ),
        ),
      ),
    );
    for (final label in ['保存', '新增', '详情', '取消', '确定']) {
      final text = find.text(label);
      final renderText = tester.widget<RichText>(
        find.descendant(of: text, matching: find.byType(RichText)),
      );
      final button = find
          .ancestor(
            of: text,
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
          )
          .first;
      expect(
        (renderText.text as TextSpan).style!.fontSize,
        TabletUi.body,
        reason: label,
      );
      expect(
        tester.getSize(button).height,
        TabletUi.fieldHeight,
        reason: label,
      );
    }
  });

  testWidgets('日期、菜单、文本查询和操作在横屏采用相同高度，随系统字体增大', (tester) async {
    final date = TextEditingController(text: '2026-11-24');
    addTearDown(date.dispose);
    Future<void> show(double scale) => tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: TabletFilterPanel(
              inlineActions: true,
              fields: [
                WheelDateInput(
                  label: '交货日期',
                  controller: date,
                  decoration: listFilterDecoration,
                  showFilterLabel: true,
                  onChanged: (_) {},
                ),
                ListFilterSelect(
                  label: '状态',
                  valueText: '全部',
                  options: const {'全部': '全部'},
                  onSelected: (_) {},
                ),
                const ListFilterLabel(
                  '关键词',
                  child: TextField(decoration: listFilterDecoration),
                ),
              ],
              actions: [TabletAction('查询', primary: true, onPressed: () {})],
            ),
          ),
        ),
      ),
    );
    for (final scale in [1.0, 1.6]) {
      await show(scale);
      final frames = find.byType(CompactFilterBox);
      final rect = tester.getRect(frames.first);
      final height = CompactFilterBox.fieldHeight(tester.element(frames.first));
      expect(rect.height, closeTo(height, 1));
      for (var index = 1; index < 3; index++) {
        expect(
          tester.getSize(frames.at(index)).height,
          closeTo(rect.height, 1),
        );
      }
      final action = tester.getRect(find.byType(TabletAction));
      expect(action.height, closeTo(rect.height, 1));
      if (scale == 1) {
        expect(rect.height, TabletUi.filterHeight);
        expect(action.top, closeTo(rect.top, 1));
      } else {
        expect(rect.height, greaterThan(50));
      }
      final editable = find.descendant(
        of: find.byType(WheelDateInput),
        matching: find.byType(EditableText),
      );
      expect(
        tester.widget<EditableText>(editable).style.fontSize,
        TabletUi.body,
      );
      expect(tester.getRect(editable).bottom, lessThanOrEqualTo(rect.bottom));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('货品与库存常驻查询在系统大字下容纳实际中文字形', (tester) async {
    await tester.runAsync(() async {
      final loader = FontLoader('Noto Sans SC')
        ..addFont(rootBundle.load('assets/fonts/NotoSansSC-VF.ttf'));
      await loader.load();
    });
    await tester.binding.setSurfaceSize(const Size(960, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final scale in [1.0, 1.3, 1.6]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: salesTabletTheme,
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: CatalogQueryBar(
                keyword: const ListFilterLabel('关键词', child: TextField()),
                quickFilter: ListFilterSelect<String>(
                  label: '商品状态',
                  valueText: '启用商品',
                  options: const {'active': '启用商品'},
                  onSelected: (_) {},
                ),
                applied: const {},
                onToggle: () {},
                onRemove: (_) {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final fields = find.byType(CompactFilterBox);
      final height = tester.getSize(fields.first).height;
      expect(tester.getSize(fields.last).height, height);
      expect(
        tester.getSize(find.byType(TabletAction)).height,
        greaterThanOrEqualTo(kMinInteractiveDimension),
      );
      expect(tester.takeException(), isNull, reason: '字号 $scale');
    }
  });

  testWidgets('普通表格文本继承数值单元格的字级', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: const Scaffold(
          body: SalesGrid(
            columns: [(title: '店员', width: 100), (title: '金额', width: 100)],
            rows: [
              [Text('员工甲'), SalesRecordText.currency('12.00')],
            ],
          ),
        ),
      ),
    );
    final nameStyle = DefaultTextStyle.of(
      tester.element(find.text('员工甲')),
    ).style;
    final priceStyle = tester.widget<Text>(find.text('¥12.00')).style!;
    expect(nameStyle.fontSize, priceStyle.fontSize);
    expect(nameStyle.height, priceStyle.height);
    expect(nameStyle.fontFeatures, priceStyle.fontFeatures);
    expect(nameStyle.fontSize, TabletUi.tableText);
  });
}
