import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/dispatch_quantity_pad.dart';
import 'package:garment_erp_android/dispatch_workbench.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/record_pages.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

Future<void> _open(WidgetTester tester, {double scale = 1}) async {
  await tester.runAsync(() async {
    final font = FontLoader('Noto Sans SC')
      ..addFont(rootBundle.load('assets/fonts/NotoSansSC-VF.ttf'));
    await font.load();
  });
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
  // Width remaining after the navigation rail and workspace margins.
  await tester.binding.setSurfaceSize(const Size(844, 580));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final api = ErpApi(
    client: MockClient((request) async {
      final dimension = request.url.queryParameters['dimension'];
      final (title, subtitle) = switch (dimension) {
        'customer' => ('龙生', '601'),
        'style' => ('A05-2096', '圆领开衫'),
        _ => ('DH-000035', '龙生'),
      };
      final result = switch (request.url.path) {
        ApiPath.dispatchGroupsList => {
          'count': 1,
          'results': [
            DispatchGroup(
              key: '1',
              title: title,
              subtitle: subtitle,
              ordered: 6,
              sent: 0,
              pending: 6,
              lineCount: 3,
            ).toJson(),
          ],
        },
        ApiPath.dispatchLinesList => {
          'count': 3,
          'colors': ['橙红'],
          'results': [
            for (final (id, available, production) in [
              (1, 0, 100),
              (2, null, 0),
              (3, -1, 5),
            ])
              DispatchLine(
                orderLineId: id,
                orderId: id,
                orderCode: 'DH-00003${id + 4}',
                orderDate: '2026-12-11',
                dueDate: '2026-12-18',
                customerId: 1,
                customerName: '龙生',
                styleId: 1,
                styleCode: 'A05-2096',
                styleName: '圆领开衫',
                color: id == 2 ? '燕麦灰拼藏青色' : '橙红',
                size: 'F(均码)',
                quantity: 2,
                sent: 0,
                pending: 2,
                available: available,
                inProductionQuantity: production,
                unitPrice: '120',
                notes: '',
              ).toJson(),
          ],
        },
        _ => null,
      };
      if (result == null) return http.Response('', 404);
      return http.Response.bytes(utf8.encode(jsonEncode(result)), 200);
    }),
  );
  addTearDown(api.close);
  await tester.pumpWidget(
    MaterialApp(
      theme: salesTabletTheme,
      home: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(scale)),
        child: Scaffold(
          body: DispatchWorkbench(
            api: api,
            employee: const LoginResult(
              token: 't',
              employeeId: 1,
              username: '店员',
              expiresAt: '',
            ),
            checkout: (_, _, _) async => null,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('dispatch-customer')));
  await tester.pumpAndSettle();
  if (find.byType(SalesGrid).evaluate().isEmpty) {
    await tester.tap(find.text('龙生').first);
    await tester.pumpAndSettle();
  }
}

void main() {
  final grid = find.byType(SalesGrid);
  Finder cell(String text) =>
      find.descendant(of: grid, matching: find.text(text, findRichText: true));

  testWidgets('按客户去掉重复来源列，库存和在产分开，配货仍以未发为限', (tester) async {
    await _open(tester);
    expect(cell('客户 / 批次'), findsNothing);
    expect(cell('龙生'), findsNothing);
    expect(cell('DH-000035'), findsNothing);
    expect(
      find.byTooltip('A05-2096 · 橙红 · F(均码) · 龙生 · DH-000035'),
      findsOneWidget,
    );
    final today = DateTime.now()
        .toUtc()
        .add(const Duration(hours: 8))
        .toIso8601String()
        .split('T')
        .first;
    expect(cell(today), findsNWidgets(3));
    await tester.tap(find.byKey(const ValueKey('dispatch-delivery-1')));
    await tester.pumpAndSettle();
    expect(find.text('2026-12-18'), findsOneWidget);
    expect(find.textContaining('单价'), findsOneWidget);
    await tester.tap(find.text('关闭'));
    await tester.pumpAndSettle();
    for (final (title, value) in [('在库', '-1'), ('在产', '100')]) {
      expect(
        tester.getCenter(cell(title)).dx,
        closeTo(tester.getCenter(cell(value)).dx, 0.5),
      );
    }
    expect(
      find.byKey(const ValueKey('scrollable-detail-columns')),
      findsNothing,
    );
    final increment = find.byKey(const ValueKey('dispatch-qty-plus-1'));
    for (int i = 0; i < 2; i++) {
      await tester.tap(increment);
      await tester.pump();
    }
    expect(tester.widget<IconButton>(increment).onPressed, isNull);
    await tester.tap(
      find.descendant(of: grid, matching: find.byType(TextFormField)).first,
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<DispatchQuantityPad>(find.byType(DispatchQuantityPad))
          .maximum,
      2,
    );
    expect(cell('100').hitTestable(), findsOneWidget);
    expect(cell('DH-000035'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final scale in [1.0, 1.6]) {
    testWidgets('带款图的颜色和均码可完整核对 · 字号 $scale', (tester) async {
      await _open(tester, scale: scale);
      for (final text in ['橙红 / F(均码)', '燕麦灰拼藏青色 / F(均码)']) {
        final label = cell(text).first;
        expect(label.hitTestable(), findsOneWidget);
        final paragraph = tester.renderObject<RenderParagraph>(label);
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(paragraph.text.style?.fontWeight, FontWeight.w700);
      }
      if (scale == 1) {
        await tester.tap(find.byKey(const ValueKey('dispatch-style')));
        await tester.pumpAndSettle();
        expect(cell('客户 / 批次'), findsOneWidget);
        expect(cell('DH-000035').hitTestable(), findsOneWidget);
        expect(cell('橙红\nF(均码)').first.hitTestable(), findsOneWidget);
        final longColor = tester.renderObject<RenderParagraph>(
          cell('燕麦灰拼藏青色\nF(均码)'),
        );
        expect(longColor.didExceedMaxLines, isFalse);
        expect(
          find.byKey(const ValueKey('dispatch-qty-plus-1')).hitTestable(),
          findsOneWidget,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }
}
