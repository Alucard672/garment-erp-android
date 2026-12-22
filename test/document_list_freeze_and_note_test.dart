import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/record_pages.dart';
import 'package:garment_erp_android/sales_fields.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/style_details.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'support/legacy_document_client.dart';

void main() {
  testWidgets('批次列表冻结客户及左侧列，横滑仍可点行，取消冻结后客户随表滚动', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 650);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    const order = OrderRead(
      id: 3,
      code: 'DH-000003',
      customerName: '青禾门店',
      clerkName: '门店店员',
      dueDate: '2026-12-10',
      confirmedAt: '2026-11-20',
      notes: '稍后取货',
      lines: [],
    );
    var detailReads = 0;
    final api = ErpApi(
      client: legacyDocumentClient((request) async {
        Object response;
        if (request.url.path == ApiPath.ordersRetrieve(order.id)) {
          detailReads++;
          response = order.toJson();
        } else if (request.url.path == ApiPath.ordersList) {
          response = {
            'count': 1,
            'results': [order.toJson()],
          };
        } else {
          response = {'count': 0, 'results': []};
        }
        return http.Response.bytes(utf8.encode(jsonEncode(response)), 200);
      }),
    );
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: WorkspacePages(
            section: SalesSection.orders,
            api: api,
            employee: const LoginResult(
              token: 'test',
              employeeId: 1,
              username: '销售',
              expiresAt: '2099-01-01',
            ),
            onNewOrder: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final horizontal = find.byWidgetPredicate(
      (w) =>
          w is Scrollbar &&
          w.scrollbarOrientation == ScrollbarOrientation.bottom,
    );
    expect(horizontal, findsOneWidget);
    expect(find.text(order.customerName).hitTestable(), findsOneWidget);
    expect(find.text(order.code).hitTestable(), findsOneWidget);
    await tester.tap(find.text('全部列'));
    await tester.pumpAndSettle();
    expect(horizontal, findsOneWidget);
    final customer = find.text(order.customerName);
    final code = find.text(order.code);
    final right = find.text(order.notes!);
    final pin = find.byTooltip('取消冻结客户及左侧列');
    final customerAt = tester.getCenter(customer);
    final codeAt = tester.getCenter(code);
    final headerAt = tester.getCenter(pin);
    final rightAt = tester.getCenter(right);
    await tester.dragFrom(Offset(840, customerAt.dy), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(tester.getCenter(customer), customerAt);
    expect(tester.getCenter(code), codeAt);
    expect(tester.getCenter(pin), headerAt);
    expect(tester.getCenter(right).dx, lessThan(rightAt.dx - 100));
    expect(tester.getCenter(right).dy, closeTo(customerAt.dy, 1));

    for (final cell in [customer, right]) {
      expect(cell.hitTestable(), findsOneWidget);
      await tester.tap(cell);
      await tester.pumpAndSettle();
      expect(find.text('订货单 DH-000003'), findsOneWidget);
      await tester.tap(find.byTooltip('关闭'));
      await tester.pumpAndSettle();
      expect(tester.getCenter(customer), customerAt);
    }
    expect(detailReads, 2);

    await tester.tap(pin);
    await tester.pumpAndSettle();
    expect(find.byTooltip('冻结客户及左侧列'), findsOneWidget);
    final unfrozen = tester.getCenter(customer);
    await tester.dragFrom(Offset(840, customerAt.dy), const Offset(190, 0));
    await tester.pumpAndSettle();
    expect(tester.getCenter(customer).dx, greaterThan(unfrozen.dx + 20));
    expect(tester.takeException(), isNull);
  });

  for (final (scale, stopped) in [(1.0, false), (1.6, false), (1.6, true)]) {
    testWidgets('销售订货明细在常用列、全部列和冻结切换时同一行保持高度 · $scale · 停用 $stopped', (
      tester,
    ) async {
      await tester.runAsync(() async {
        final font = FontLoader('Noto Sans SC')
          ..addFont(rootBundle.load('assets/fonts/NotoSansSC-VF.ttf'));
        await font.load();
      });
      await tester.binding.setSurfaceSize(
        Size(
          stopped
              ? 900
              : scale == 1
              ? 960
              : 1280,
          800,
        ),
      );
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final order = OrderRead(
        id: 3,
        code: 'DH-000003',
        customerName: '青禾门店',
        isVoid: stopped,
        isModified: stopped,
        confirmedAt: '2026-11-20',
        dueDate: '2026-12-10',
        lines: [
          for (final (id, code) in [(7, 'K07'), (8, 'K08')])
            OrderLineRead(
              id: id,
              skuId: id,
              styleId: id,
              styleCode: code,
              styleName: '秋冬系列双面提花羊毛针织开衫',
              saleStatus: SaleStatus.onSale,
              color: '红',
              size: 'M',
              quantity: 5,
              sent: 0,
              unitPrice: '88.00',
              labelOverride: id == 7 ? '侧缝标' : null,
              sizeRequirements: id == 7 ? '袖长加 2 cm' : null,
              otherRequirements: id == 7 ? '分色包装' : null,
            ),
        ],
      );
      final api = ErpApi(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/images/style_image/')) {
            return http.Response.bytes(
              base64Decode(
                'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jRZkAAAAASUVORK5CYII=',
              ),
              200,
              headers: {'content-type': 'image/png'},
            );
          }
          final matches =
              !stopped || request.url.queryParameters['is_void'] == 'true';
          final items = [
            if (matches && request.url.path == ApiPath.ordersSummariesList)
              {...order.toJson(), 'ordered_quantity': 10, 'lines': []},
            if (matches && request.url.path == ApiPath.ordersLinesList)
              for (final line in order.lines)
                {
                  ...order.toJson(),
                  'lines': [line.toJson()],
                },
          ];
          return http.Response.bytes(
            utf8.encode(jsonEncode({'count': items.length, 'results': items})),
            200,
          );
        }),
      );
      addTearDown(api.close);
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
            body: WorkspacePages(
              section: SalesSection.orders,
              api: api,
              employee: const LoginResult(
                token: 'test',
                employeeId: 1,
                username: '销售',
                expiresAt: '2099-01-01',
              ),
              onNewOrder: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(find.text('明细查询'));
      if (stopped) {
        await tap(find.text('筛选'));
        await tap(find.byTooltip('单据状态'));
        await tap(find.widgetWithText(PopupMenuItem<String>, '已停用'));
        await tap(find.text('查询'));
      }
      if (scale == 1.0 && !stopped) {
        await tap(find.text('件包 否 · 定标 侧缝标 · 尺寸 袖长加 2 cm · 其他要求 分色包装'));
        expect(find.text('件包'), findsOneWidget);
        expect(find.text('否'), findsOneWidget);
        expect(find.text('侧缝标'), findsOneWidget);
        expect(find.text('袖长加 2 cm'), findsOneWidget);
        expect(find.text('分色包装'), findsOneWidget);
        await tap(find.text('关闭'));
      }
      final heights = <String, List<double>>{};
      void measure(String mode, {bool allColumns = false}) {
        final readings = <double>[];
        for (final code in ['K07', 'K08']) {
          final row = find.ancestor(
            of: find.text(code),
            matching: find.byType(SalesGrid),
          );
          final rect = tester.getRect(row);
          readings.add(rect.height);
          final content = <Finder>[
            find.byType(StylePhoto),
            if (stopped) find.text('已停用'),
            if (allColumns) ...[
              find.text(order.lines.first.styleName),
              find.text(SaleStatus.onSale.label),
            ],
          ];
          if (stopped) {
            final badge = find.descendant(of: row, matching: find.text('已停用'));
            final cell = find
                .ancestor(of: badge, matching: find.byType(InkWell))
                .first;
            final badgeRect = tester.getRect(badge);
            final cellRect = tester.getRect(cell);
            expect(badgeRect.left, greaterThanOrEqualTo(cellRect.left - 1));
            expect(badgeRect.right, lessThanOrEqualTo(cellRect.right + 1));
          }
          for (final widget in content) {
            final child = tester.getRect(
              find.descendant(of: row, matching: widget),
            );
            expect(child.top, greaterThanOrEqualTo(rect.top - 1));
            expect(child.bottom, lessThanOrEqualTo(rect.bottom + 1));
          }
        }
        heights[mode] = readings;
      }

      expect(find.text('分享'), findsNothing);
      expect(find.text('改动'), findsNothing);
      if (stopped) {
        expect(
          tester.widget<Text>(find.text(order.code).first).style!.color,
          salesErrorInk,
        );
      }
      measure('常用');
      await tap(find.text('全部列'));
      measure('全部 / 冻结', allColumns: true);
      await tap(find.byTooltip('取消冻结客户及左侧列'));
      measure('全部 / 未冻结', allColumns: true);
      await tap(find.text('常用列'));
      measure('恢复常用');
      for (final values in heights.values) {
        for (final (i, height) in values.indexed) {
          expect(
            height,
            closeTo(heights['常用']![i], 1),
            reason: '各模式实测行高 $heights',
          );
        }
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('双击实际备注输入框可放大编辑，多行保存回填，取消保留原值', (tester) async {
    final changes = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 320,
              child: SalesNoteField(
                initialValue: '送仓前电话联系',
                onChanged: changes.add,
                compact: true,
              ),
            ),
          ),
        ),
      ),
    );
    final field = find.descendant(
      of: find.byType(SalesNoteField),
      matching: find.byType(EditableText),
    );
    Future<Finder> expand() async {
      await tester.tap(field);
      await tester.pump(const Duration(milliseconds: 75));
      await tester.tap(field);
      await tester.pumpAndSettle();
      final editor = find.byWidgetPredicate(
        (w) => w is EditableText && (w.maxLines ?? 1) > 1,
      );
      expect(editor, findsOneWidget);
      expect(
        tester.getSize(editor).height,
        greaterThan(tester.getSize(field).height),
      );
      return editor;
    }

    final editor = await expand();
    expect(tester.widget<EditableText>(editor).controller.text, '送仓前电话联系');
    await tester.enterText(editor, '订货样衣\n袖口加宽');
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(field).controller.text, '订货样衣\n袖口加宽');
    expect(changes, ['订货样衣\n袖口加宽']);
    final reopened = await expand();
    expect(
      tester.widget<EditableText>(reopened).controller.text,
      changes.single,
    );
    await tester.enterText(reopened, '放弃修改');
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(field).controller.text, '订货样衣\n袖口加宽');
    expect(changes, hasLength(1));
    expect(tester.takeException(), isNull);
  });
}
