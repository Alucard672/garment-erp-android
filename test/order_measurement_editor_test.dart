import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_line_terms.dart';
import 'package:garment_erp_android/order_sku_matrix.dart';
import 'package:garment_erp_android/order_style_inline_entry.dart';
import 'package:garment_erp_android/order_terms_editor.dart';
import 'package:garment_erp_android/sale_code_entry.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/wheel_date.dart';

const _style = Style(id: 5, code: 'A05-2096', name: '丝羊绒圆领开衫');
final _spec = StyleSpecificationRead(
  bom: const [],
  measurements: const [],
  careLabel: const CareLabel(),
  sizeOptions: const SizeTableOptions(
    columns: ['method', 'after_wash', 'tolerance'],
    templateName: '',
  ),
  sizeTable: [
    for (final (i, (name, method, value)) in [
      ('胸围', '腋下 2cm 横量', '55.00'),
      ('身长', '领窝点至罗纹脚', '61.00'),
      ('肩宽', '总肩宽连边', '50.00'),
      ('下摆宽', '罗纹中部横量', '49.00'),
      ('袖长', '肩点到袖口', '54.00'),
      ('袖宽', '腋下平量', '17.50'),
      ('领宽', '领宽直量', '19.50'),
    ].indexed)
      SizeRowRead(
        pointId: i + 1,
        point: name,
        method: method,
        tolerance: i == 0 ? '1.50' : null,
        values: [SizeCellRead(sizeId: 1, size: 'F(均码)', afterWash: value)],
      ),
  ],
);
final _notes = find.byKey(const ValueKey('direct-style-notes'));
final _quantity = find.descendant(
  of: find.byKey(const ValueKey(11)),
  matching: find.byType(TextFormField),
);
Finder _cell(int row, [int column = 2]) =>
    find.byKey(ValueKey(('measurement', 0, row, column)));
Finder _step(int row, bool increase, {int column = 2}) =>
    find.byKey(ValueKey(('measurement-step', 0, row, column, increase)));
Finder _tolerance(int row, [int column = 3]) =>
    find.byKey(ValueKey(('measurement-tolerance', 0, row, column)));
void _expectTolerance(
  WidgetTester tester,
  int row,
  String value, {
  int column = 3,
}) {
  expect(_cell(row, column), findsNothing);
  expect(_step(row, true, column: column), findsNothing);
  expect(_step(row, false, column: column), findsNothing);
  expect(tester.widget<Text>(_tolerance(row, column)).data, value);
}

Finder _remove(int row) => find.byKey(ValueKey(('measurement-delete', 0, row)));
TextField _input(WidgetTester tester, Finder finder) => tester.widget(
  find.descendant(of: finder, matching: find.byType(TextField)),
);
Finder _switch(String label) =>
    find.byKey(ValueKey(('order-requirement', label)));

Future<void> _toggle(WidgetTester tester, String label, bool value) async {
  final control = _switch(label);
  expect(tester.widget<OrderRequirementSwitch>(control).value, !value);
  await _tap(tester, control);
  expect(tester.widget<OrderRequirementSwitch>(control).value, value);
  expect(
    find.descendant(of: control, matching: find.text(value ? '是' : '否')),
    findsOneWidget,
  );
  expect(
    find.descendant(of: control, matching: find.text(value ? '否' : '是')),
    findsNothing,
  );
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  if (finder.hitTestable().evaluate().isEmpty) {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _show(
  WidgetTester tester, {
  bool direct = false,
  bool empty = false,
  double scale = 1,
  String? due = '2026-12-20',
  Size size = const Size(960, 640),
  void Function(OrderLineSelection selection, OrderLineType? type)? onConfirm,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetViewInsets);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.runAsync(() async {
    await (FontLoader(
      'Noto Sans SC',
    )..addFont(rootBundle.load('assets/fonts/NotoSansSC-VF.ttf'))).load();
  });
  Future<StyleDetail> load() async => StyleDetail(
    id: 5,
    code: _style.code,
    name: _style.name,
    specification: empty ? null : _spec,
    salePrice: '120.00',
    skus: const [Sku(id: 11, color: '橘红', size: 'F(均码)')],
  );
  Future<({int count, bool hasNext, List<LabelCategory> items})> labels(
    int page,
  ) async => (
    count: 1,
    hasNext: false,
    items: const [LabelCategory(id: 4, name: '侧缝标')],
  );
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
          customerName: '青禾衣舍',
          onHistory: () async {},
          initialStyle: _style,
          load: (_, _) async =>
              const PaginatedStyleList(count: 1, results: [_style]),
          styleEntry: (key, chosen, notes, confirmed, cancelled) => direct
              ? OrderStyleInlineEntry.direct(
                  key: key,
                  headerLabel: '不踩标',
                  loadLabels: labels,
                  load: load,
                  availableRows: 250,
                  customerPriceAdjustment: '0.00',
                  onConfirm: (_, result) =>
                      onConfirm?.call(result.newLine.selection, null),
                  onCancel: cancelled,
                )
              : OrderStyleInlineEntry(
                  key: key,
                  headerLabel: '不踩标',
                  loadLabels: labels,
                  load: load,
                  initialOrderType: OrderLineType.order,
                  initialDueDate: due,
                  initialOrderDate: '2026-12-14',
                  availableRows: 250,
                  customerPriceAdjustment: '0.00',
                  onConfirm: (_, result) => onConfirm?.call(
                    result.newLine.selection,
                    result.orderType,
                  ),
                  onCancel: cancelled,
                ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('六四分栏，左侧备注随本款保存，订单与普通并存，洗唛、定标、交期独立', (tester) async {
    OrderLineSelection? result;
    OrderLineType? type;
    await _show(
      tester,
      onConfirm: (selection, chosen) {
        result = selection;
        type = chosen;
      },
    );
    expect(_notes.hitTestable(), findsOneWidget);
    expect(
      tester.getTopLeft(_notes).dy,
      greaterThan(tester.getBottomLeft(_quantity).dy),
    );
    expect(tester.getSize(_notes).height, greaterThan(120));
    expect(
      tester.getTopRight(_notes).dx,
      lessThan(tester.getTopLeft(find.text('踩洗唛')).dx),
    );
    expect(find.text('普通'), findsOneWidget);
    await _tap(tester, find.text('订单'));
    await tester.enterText(_quantity, '6');
    await tester.enterText(_notes, '请分色包装');
    await _toggle(tester, '踩洗唛', true);
    expect(find.text('请选择定标要求'), findsNothing);
    await _toggle(tester, '定标', true);
    await _tap(tester, find.text('请选择定标要求'));
    await _tap(tester, find.text('侧缝标'));
    await _tap(tester, find.text('2026-12-20'));
    final calendar = tester.widget<BusinessCalendar>(
      find.byType(BusinessCalendar),
    );
    expect(calendar.firstDate, DateTime(2026, 12, 14));
    await _tap(tester, find.text('25'));
    await _tap(tester, find.text('数字键盘'));
    expect(find.byType(OrderQuantityPad), findsOneWidget);
    expect(find.text('请分色包装'), findsOneWidget);
    await _tap(tester, find.text('本款要求'));
    expect(find.text('2026-12-25'), findsOneWidget);
    await _tap(tester, find.text('确认本款'));
    expect(result!.notes, '请分色包装');
    expect(result!.terms.sewWashLabel, isTrue);
    expect(result!.terms.independentPackaging, isFalse);
    expect(result!.terms.labelOverride, '侧缝标');
    expect(result!.terms.dueDate, '2026-12-25');
    expect(type!.code, 'confirmed_order');
    expect(tester.takeException(), isNull);
  });

  testWidgets('现货可选踩洗唛且不定标，没有交期和本款类型', (tester) async {
    OrderLineSelection? result;
    await _show(tester, direct: true, onConfirm: (value, _) => result = value);
    await tester.enterText(_quantity, '3');
    await _tap(tester, find.text('本款要求'));
    expect(find.text('约定交期'), findsNothing);
    expect(find.text('本款类型'), findsNothing);
    await _toggle(tester, '踩洗唛', true);
    await _toggle(tester, '定标', true);
    await _toggle(tester, '定标', false);
    await _tap(tester, find.text('尺寸表'));
    _expectTolerance(tester, 0, '1.50');
    await _tap(tester, _step(0, true));
    await _tap(tester, find.text('确认尺寸'));
    await _tap(tester, find.text('确认本款'));
    final row = result!.terms.measurementTables!.single.rows.first;
    expect(row.values.last, '1.50');
    expect(row.edits.single.value, '55.5');
    expect(result!.terms.labelOverride, '不踩标');
    expect(result!.terms.sewWashLabel, isTrue);
    expect(result!.terms.dueDate, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('已有交期早于订货日期无法确认，可清空并保留未约定', (tester) async {
    OrderLineSelection? result;
    await _show(
      tester,
      due: '2026-12-01',
      onConfirm: (value, _) => result = value,
    );
    await tester.enterText(_quantity, '2');
    await tester.pumpAndSettle();
    await _tap(tester, find.text('确认本款'));
    expect(find.text('交期不能早于订货日期。'), findsOneWidget);
    expect(result, isNull);
    await _tap(tester, find.byTooltip('清除交货日期'));
    await _tap(tester, find.text('确认本款'));
    expect(result!.terms.dueDate, isNull);
  });

  testWidgets('半单位步进、手输和撤销精确回到原值，增删只修改本单快照', (tester) async {
    OrderLineSelection? result;
    await _show(tester, onConfirm: (value, _) => result = value);
    await tester.enterText(_quantity, '6');
    await _tap(tester, find.text('尺寸表'));
    expect(find.text('F(均码) 成衣尺寸'), findsOneWidget);
    _expectTolerance(tester, 0, '1.50');
    _expectTolerance(tester, 1, '—');
    expect(tester.getSize(_step(0, true)).width, greaterThanOrEqualTo(48));
    await _tap(tester, _step(0, true));
    expect(_input(tester, _cell(0)).controller!.text, '55.5');
    expect(_input(tester, _cell(0)).style!.color, const Color(0xffb92823));
    await _tap(tester, _step(0, false));
    expect(_input(tester, _cell(0)).controller!.text, '55.00');
    expect(_input(tester, _cell(0)).style!.color, salesInk);
    await tester.enterText(_cell(1), '60.125');
    await tester.pumpAndSettle();
    await _tap(tester, _step(1, true));
    expect(_input(tester, _cell(1)).controller!.text, '60.625');
    await _tap(tester, _remove(0));
    expect(find.text('胸围'), findsNothing);
    expect(_input(tester, _cell(0)).controller!.text, '60.625');
    await _tap(tester, find.text('撤销'));
    expect(find.text('胸围'), findsOneWidget);
    await _tap(tester, _remove(0));
    await _tap(tester, find.text('新增部位'));
    expect(find.byKey(const ValueKey(('measurement-name', 3))), findsNothing);
    await _tap(tester, find.text('添加部位'));
    expect(find.text('请填写测量部位'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey(('measurement-name', 0))),
      '袖口',
    );
    await tester.enterText(
      find.byKey(const ValueKey(('measurement-name', 1))),
      '自然平量',
    );
    await _tap(tester, find.text('添加部位'));
    _expectTolerance(tester, 6, '—');
    await tester.enterText(_cell(6), '13.25');
    await tester.pumpAndSettle();
    await _tap(tester, find.text('确认尺寸'));
    await _tap(tester, find.text('尺寸表'));
    await _tap(tester, _remove(1));
    await _tap(tester, find.text('取消'));
    await _tap(tester, find.text('确认本款'));
    final table = result!.terms.measurementTables!.single;
    expect(table.rows.length, 7);
    expect(table.headings, ['测量部位', '测量方法', 'F(均码) 成衣尺寸', '公差']);
    expect(table.rows.first.values.first, '身长');
    expect(table.rows.first.edits.single.value, '60.625');
    expect(table.rows.last.values.take(2), ['袖口', '自然平量']);
    expect(table.rows.last.edits.single.value, '13.25');
    expect(table.rows.last.values.last, isEmpty);
    expect(_spec.sizeTable!.first.point, '胸围');
    expect(_spec.sizeTable![1].values.single.afterWash, '61.00');
    expect(tester.takeException(), isNull);
  });

  testWidgets('大字窄屏商品无尺寸可自行添加，阻止非法数字，保留键盘手输', (tester) async {
    OrderLineSelection? result;
    await _show(
      tester,
      scale: 1.45,
      size: const Size(700, 500),
      empty: true,
      onConfirm: (value, _) => result = value,
    );
    await tester.enterText(_quantity, '1');
    await _tap(tester, find.byTooltip('尺寸表'));
    await _tap(tester, find.text('新增部位'));
    expect(find.byKey(const ValueKey(('measurement-name', 3))), findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey(('measurement-name', 0))),
      '袖口',
    );
    await _tap(tester, find.text('添加部位'));
    _expectTolerance(tester, 0, '—');
    await _tap(tester, _cell(0));
    tester.view.viewInsets = const FakeViewPadding(bottom: 180);
    await tester.pumpAndSettle();
    tester.testTextInput.enterText('12.12345');
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await _tap(tester, find.text('确认尺寸'));
    expect(find.text('请核对尺寸表中的数字。'), findsOneWidget);
    await tester.enterText(_cell(0), '12.5');
    await _tap(tester, find.text('确认尺寸'));
    await _tap(tester, find.text('确认本款'));
    expect(
      result!.terms.measurementTables!.single.rows.single.edits.single.value,
      '12.5',
    );
    expect(tester.takeException(), isNull);
  });

  for (final width in [1280.0, 960.0]) {
    testWidgets('明细要求 $width 同屏展示完整单码表，洗唛和定标等宽等高且独立', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, width == 960 ? 640 : 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      OrderLineSelection? result;
      var reads = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: salesTabletTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async {
                  result = await editOrderLineTerms(
                    context,
                    initial: const (terms: OrderLineTerms(), notes: '分色包装'),
                    headerLabel: '不踩标',
                    labels: (_) async => (
                      count: 0,
                      items: const <LabelCategory>[],
                      hasNext: false,
                    ),
                    loadSizes: () async {
                      reads++;
                      return _spec;
                    },
                    orderTypeField: const Text('本款类型'),
                  );
                },
                child: const Text('打开明细'),
              ),
            ),
          ),
        ),
      );
      await _tap(tester, find.text('打开明细'));
      final label = _switch('定标');
      final wash = _switch('踩洗唛');
      final packaging = _switch('件包');
      expect(tester.getSize(label), tester.getSize(wash));
      expect(tester.getSize(packaging), tester.getSize(label));
      expect(tester.widget<OrderRequirementSwitch>(packaging).value, isFalse);
      await _toggle(tester, '件包', true);
      expect(tester.widget<OrderRequirementSwitch>(label).value, isFalse);
      expect(tester.widget<OrderRequirementSwitch>(wash).value, isFalse);
      expect(tester.getSize(label).height, greaterThanOrEqualTo(48));
      await _toggle(tester, '踩洗唛', true);
      await _toggle(tester, '定标', true);
      expect(find.text('请选择定标要求'), findsOneWidget);
      await _toggle(tester, '定标', false);
      await _tap(tester, find.text('补样'));
      if (width == 960) await _tap(tester, find.text('尺寸表'));
      for (final item in [
        find.text('测量方法'),
        find.text('腋下 2cm 横量'),
        find.text('公差'),
        _tolerance(0),
        _remove(6),
      ]) {
        expect(item.hitTestable(), findsOneWidget);
      }
      expect(
        find.byKey(const ValueKey('scrollable-detail-columns')),
        findsNothing,
      );
      _expectTolerance(tester, 0, '1.50');
      await _tap(tester, _step(0, true));
      if (width == 960) {
        await _tap(tester, find.text('明细'));
        expect(find.text('分色包装、补样'), findsOneWidget);
        await _tap(tester, find.text('尺寸表'));
      }
      expect(_input(tester, _cell(0)).controller!.text, '55.5');
      await _tap(tester, find.text('确定'));
      expect(
        result!.terms.measurementTables!.single.rows.first.edits.single.value,
        '55.5',
      );
      expect(result!.notes, '分色包装、补样');
      expect(result!.terms.sewWashLabel, isTrue);
      expect(result!.terms.independentPackaging, isTrue);
      expect(result!.terms.labelOverride, '不踩标');
      expect(reads, 1);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('旧版允许偏差列只读，修改标准尺寸时保留公差原值、历史改值及精度', (tester) async {
    const table = OrderMeasurementTable(
      title: '原尺寸记录（cm）',
      headings: ['尺码', '测量部位', '标准尺寸', '允许偏差 ±'],
      editableColumns: [2, 3],
      rows: [
        OrderMeasurementRow(
          values: ['M', '胸围', '50.00', '0.50'],
          edits: [OrderMeasurementEdit(column: 3, value: '0.7500')],
        ),
      ],
    );
    OrderLineSelection? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await editOrderLineTerms(
                  context,
                  initial: const (
                    terms: OrderLineTerms(measurementTables: [table]),
                    notes: '',
                  ),
                  headerLabel: '不踩标',
                  labels: (_) async => (
                    count: 0,
                    items: const <LabelCategory>[],
                    hasNext: false,
                  ),
                );
              },
              child: const Text('编辑'),
            ),
          ),
        ),
      ),
    );
    await _tap(tester, find.text('编辑'));
    await _tap(tester, find.text('尺寸表'));
    _expectTolerance(tester, 0, '0.7500');
    await _tap(tester, _step(0, true));
    _expectTolerance(tester, 0, '0.7500');
    await _tap(tester, find.text('确定'));
    final saved = result!.terms.measurementTables!.single;
    expect(saved.headings, table.headings);
    expect(saved.editableColumns, table.editableColumns);
    expect(saved.rows.single.values, table.rows.single.values);
    expect(saved.rows.single.edits.map((e) => (e.column, e.value)), [
      (2, '50.5'),
      (3, '0.7500'),
    ]);
  });

  testWidgets('历史仅删部位的快照无数值改动，重开不改原始标题与订单内容', (tester) async {
    const table = OrderMeasurementTable(
      title: '尺寸表（cm）',
      headings: ['测量部位', 'M 洗水后', '公差'],
      editableColumns: [1],
      rows: [
        OrderMeasurementRow(values: ['胸围', '50.00', '± 1.00'], edits: []),
      ],
    );
    OrderLineSelection? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await editOrderLineTerms(
                  context,
                  initial: const (
                    terms: OrderLineTerms(
                      measurementTables: [table],
                      sewWashLabel: true,
                    ),
                    notes: '',
                  ),
                  headerLabel: '不踩标',
                  labels: (_) async => (
                    count: 0,
                    items: const <LabelCategory>[],
                    hasNext: false,
                  ),
                );
              },
              child: const Text('编辑'),
            ),
          ),
        ),
      ),
    );
    await _tap(tester, find.text('编辑'));
    await _tap(tester, find.text('尺寸表'));
    expect(find.text('M 成衣尺寸'), findsOneWidget);
    _expectTolerance(tester, 0, '± 1.00', column: 2);
    await _tap(tester, find.text('新增部位'));
    expect(find.byKey(const ValueKey(('measurement-name', 2))), findsNothing);
    await _tap(tester, find.text('取消').last);
    await _tap(tester, find.text('确定'));
    expect(result!.terms.measurementTables!.single.toJson(), table.toJson());
    expect(result!.terms.sewWashLabel, isTrue);
  });
}
