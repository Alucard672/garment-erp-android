import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/document_entry.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/order_sku_matrix.dart';
import 'package:garment_erp_android/receipt_sku_picker.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/tablet_dialog.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

const _style = Style(id: 7, code: '68026', name: '绞花圆领针织衫');
const _skus = [
  Sku(id: 11, color: '燕麦', size: 'M', wholesalePrice: '128.00'),
  Sku(id: 12, color: '燕麦', size: 'L', wholesalePrice: '138.00'),
  Sku(id: 13, color: '雾蓝', size: 'L', wholesalePrice: '148.00'),
  Sku(id: 14, color: '栗棕', size: 'M', wholesalePrice: '158.00'),
];

Future<void> _tap(WidgetTester tester, String text) async {
  final target = find.text(text).last;
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _press(WidgetTester tester, String text) async {
  await tester.tap(
    find.descendant(
      of: find.byType(OrderQuantityPad),
      matching: find.text(text),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _open(
  WidgetTester tester,
  DocumentKind kind, {
  double scale = 1,
  Size size = const Size(960, 640),
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
  final api = ErpApi(
    client: MockClient((request) async {
      expect(request.method, 'GET');
      final result = switch (request.url.path) {
        ApiPath.garmentPayablesCapabilitiesRetrieve => {
          'can_view': true,
          'can_pay': true,
          'can_reverse': true,
        },
        ApiPath.stylesList => {
          'count': 1,
          'results': [_style.toJson()],
        },
        final path when path == ApiPath.stylesRetrieve(7) => {
          ..._style.toJson(),
          'skus': _skus.map((sku) => sku.toJson()).toList(),
        },
        _ => throw StateError('Unexpected request ${request.url}'),
      };
      return http.Response.bytes(utf8.encode(jsonEncode(result)), 200);
    }),
  );
  addTearDown(api.close);
  await tester.pumpWidget(
    MaterialApp(
      theme: salesTabletTheme,
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: scale,
        maxScaleFactor: scale,
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => openDocumentEntry(
              context,
              kind: kind,
              api: api,
              employee: const LoginResult(
                token: 'test',
                employeeId: 1,
                username: 'tester',
                expiresAt: '2099-12-01',
              ),
            ),
            child: const Text('打开单据'),
          ),
        ),
      ),
    ),
  );
  await _tap(tester, '打开单据');
  await _tap(tester, '点击录入下一款');
  await _tap(tester, _style.name);
}

void main() {
  for (final kind in [DocumentKind.returns, DocumentKind.receipt]) {
    testWidgets('${kind.title}批量选色码，取消无写入，跳过已有规格和不可选组合', (tester) async {
      final label = kind == DocumentKind.returns ? '退货' : '入库';
      await _open(tester, kind);
      expect(find.byType(OrderSkuMatrix), findsOneWidget);
      expect(find.textContaining('$label数量'), findsOneWidget);
      await _press(tester, '6');
      await _tap(tester, '取消');
      expect(find.text('0  行', findRichText: true), findsOneWidget);
      expect(find.text('$label合计'), findsOneWidget);
      expect(find.text('0  件', findRichText: true), findsOneWidget);
      await _tap(tester, '点击录入下一款');
      await _tap(tester, _style.name);
      expect(find.text('已选 0 行 · 合计 0 件'), findsOneWidget);
      await _press(tester, '4');
      await _press(tester, '下一格');
      await _press(tester, '下一格');
      await _press(tester, '3');
      expect(find.text('雾蓝 / L　3 件'), findsOneWidget);
      expect(find.text('已选 2 行 · 合计 7 件'), findsOneWidget);
      await _tap(tester, '确认添加');
      expect(find.text('2  行', findRichText: true), findsOneWidget);
      expect(find.text('$label合计'), findsOneWidget);
      expect(find.text('7  件', findRichText: true), findsOneWidget);
      if (kind == DocumentKind.returns) {
        expect(find.text('128.00'), findsOneWidget);
        expect(find.text('148.00'), findsOneWidget);
      }
      await _tap(tester, '点击录入下一款');
      await _tap(tester, _style.name);
      expect(
        tester
            .widget<OrderSkuMatrix>(find.byType(OrderSkuMatrix))
            .skus
            .map((sku) => sku.id),
        [12, 14],
      );
      await _press(tester, '2');
      await _tap(tester, '确认添加');
      expect(find.text('3  行', findRichText: true), findsOneWidget);
      expect(find.text('$label合计'), findsOneWidget);
      expect(find.text('9  件', findRichText: true), findsOneWidget);
      await _tap(tester, '点击录入下一款');
      await _tap(tester, _style.name);
      expect(find.byType(OrderSkuMatrix), findsNothing);
      await _tap(tester, '栗棕 / M');
      expect(find.text('4  行', findRichText: true), findsOneWidget);
      expect(find.text('$label合计'), findsOneWidget);
      expect(find.text('9  件', findRichText: true), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  for (final kind in [DocumentKind.receipt, DocumentKind.returns]) {
    testWidgets('${kind.title} 整款填价、逐行改单价和删行均会重算', (tester) async {
      await _open(tester, kind);
      final returns = kind == DocumentKind.returns;
      await _press(tester, '3');
      await _press(tester, '下一格');
      await _press(tester, '2');
      final price = find.descendant(
        of: find.byType(ReceiptSkuPicker),
        matching: find.byWidgetPredicate(
          (w) =>
              w is TextField && w.decoration?.labelText?.contains('单价') == true,
        ),
      );
      await tester.enterText(price, '1.001');
      await tester.pumpAndSettle();
      expect(find.text('最多8位整数和2位小数'), findsOneWidget);
      await _tap(tester, '确认添加');
      expect(find.byType(ReceiptSkuPicker), findsOneWidget);
      await tester.enterText(price, '0.10');
      await tester.pumpAndSettle();
      expect(find.text('本款金额  ¥0.50'), findsOneWidget);
      await _tap(tester, '确认添加');
      expect(find.text('¥0.50'), findsNWidgets(returns ? 1 : 2));
      final fields = find.byWidgetPredicate(
        (w) =>
            w is TextField &&
            w.decoration?.hintText == (returns ? '退货单价' : '采购单价'),
      );
      expect(fields, findsNWidgets(2));
      await tester.enterText(fields.last, '');
      await tester.pumpAndSettle();
      expect(find.text('未填单价'), findsOneWidget);
      expect(find.text('¥0.50'), findsNothing);
      await tester.enterText(fields.last, '0');
      await tester.pumpAndSettle();
      expect(find.text('¥0.30'), findsNWidgets(returns ? 1 : 2));
      await tester.enterText(fields.last, '16.75');
      await tester.pumpAndSettle();
      expect(find.text('¥33.80'), findsNWidgets(returns ? 1 : 2));
      if (find.byTooltip('收起键盘').evaluate().isNotEmpty) {
        await tester.tap(find.byTooltip('收起键盘'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.byTooltip('移除该行').first);
      await tester.pumpAndSettle();
      expect(find.text('¥33.50'), findsNWidgets(returns ? 1 : 2));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('不能超出本单剩余行数，清空后才可确认', (tester) async {
    List<ReceiptSkuPick>? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showTabletPageDialog<List<ReceiptSkuPick>>(
                  context,
                  height: 488,
                  builder: (_) => const ReceiptSkuPicker(
                    style: _style,
                    skus: _skus,
                    availableRows: 1,
                    returns: true,
                  ),
                );
              },
              child: const Text('选择'),
            ),
          ),
        ),
      ),
    );
    await _tap(tester, '选择');
    await _tap(tester, '确认添加');
    expect(find.byType(OrderSkuMatrix), findsOneWidget);
    await _press(tester, '8');
    await _press(tester, '下一格');
    await _press(tester, '7');
    expect(find.text('已选 2 行，本单还可添加 1 行'), findsOneWidget);
    await _tap(tester, '确认添加');
    expect(result, isNull);
    await _press(tester, '清空');
    await _tap(tester, '确认添加');
    expect(result, [(sku: _skus.first, quantity: 8, unitPrice: '128.00')]);
  });
  testWidgets('收起后点选其他格继续录数，最后一格完成不会直接写入', (tester) async {
    await _open(
      tester,
      DocumentKind.receipt,
      scale: 1.3,
      size: const Size(1280, 760),
    );
    await _press(tester, '9');
    await _press(tester, '收起键盘');
    expect(find.byType(OrderQuantityPad), findsNothing);
    await tester.tap(find.byKey(const ValueKey(14)));
    await tester.pumpAndSettle();
    await _press(tester, '1');
    await _press(tester, '完成');
    expect(find.byType(OrderQuantityPad), findsNothing);
    expect(find.text('已选 2 行 · 合计 10 件'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('0  行', findRichText: true), findsOneWidget);
    expect(find.text('入库合计'), findsOneWidget);
    expect(find.text('0  件', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (size, scale) in const [
    (Size(960, 640), 1.6),
    (Size(700, 600), 1.0),
  ]) {
    testWidgets('紧凑窗口或大字下仍可逐个选择色码 $size × $scale', (tester) async {
      await _open(tester, DocumentKind.receipt, scale: scale, size: size);
      expect(find.byType(OrderSkuMatrix), findsNothing);
      await _tap(tester, '燕麦 / M');
      expect(find.text('1  行', findRichText: true), findsOneWidget);
      expect(find.text('入库合计'), findsOneWidget);
      expect(find.text('0  件', findRichText: true), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
