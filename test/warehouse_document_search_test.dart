import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:garment_erp_android/workspace_pages.dart';
import 'package:http/http.dart' as http;
import 'support/legacy_document_client.dart';

void main() {
  for (final (section, tab, label, directory, list) in [
    (
      SalesSection.purchase,
      '',
      '供应商',
      ApiPath.suppliersList,
      ApiPath.purchasesList,
    ),
    (
      SalesSection.products,
      '库存流水',
      '仓库',
      ApiPath.warehousesList,
      ApiPath.stockMovementsList,
    ),
    (
      SalesSection.receipt,
      '',
      '入库仓库',
      ApiPath.warehousesList,
      ApiPath.receiptsList,
    ),
  ]) {
    testWidgets('$list 从档案选名称并跨页搜索，可清空', (tester) async {
      final requests = <Uri>[];
      final api = ErpApi(
        client: legacyDocumentClient((request) async {
          final uri = request.url;
          requests.add(uri);
          final items = uri.path == directory
              ? [
                  {'id': 3, 'name': '云杉', 'code': 'C03', 'active': true},
                ]
              : [];
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'count': uri.path == list ? 2 : items.length,
                'next': uri.path == list && uri.queryParameters['page'] == '1'
                    ? '?page=2'
                    : null,
                'results': items,
              }),
            ),
            200,
          );
        }),
      );
      addTearDown(api.close);
      await tester.binding.setSurfaceSize(const Size(1000, 420));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WorkspacePages(
              section: section,
              api: api,
              employee: const LoginResult(
                token: 'qa',
                employeeId: 1,
                username: 'test',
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

      if (tab.isNotEmpty) await tap(find.text(tab));
      expect(requests.last.path, list);
      final field = switch (section) {
        SalesSection.purchase => 'supplier_id',
        SalesSection.receipt => 'warehouse_id',
        _ => 'search',
      };
      final document = field != 'search';
      final defaults = {if (document) 'is_void': 'false'};
      expect(requests.last.queryParameters, {...defaults, 'page': '1'});
      await tap(document ? find.byTooltip('展开$label') : find.text('选$label搜索'));
      expect(requests.last.path, directory);
      expect(requests.last.queryParameters['include_inactive'], 'true');
      await tap(find.text('云杉'));
      if (document) await tap(find.text('查询'));
      expect(requests.last.path, list);
      final value = document ? '3' : '云杉';
      expect(requests.last.queryParameters, {
        ...defaults,
        field: value,
        'page': '1',
      });
      await tap(find.text('下一页'));
      expect(requests.last.queryParameters, {
        ...defaults,
        field: value,
        'page': '2',
      });
      if (section == SalesSection.products) {
        await tap(find.text('当前库存'));
        await tap(find.text(tab));
        expect(requests.last.queryParameters, {
          ...defaults,
          field: value,
          'page': '2',
        });
      }
      if (document) {
        await tap(find.text('清除'));
      } else {
        final clear = find.byTooltip('清空搜索');
        await tester.ensureVisible(clear);
        final target = tester.getRect(clear);
        expect(target.width, greaterThanOrEqualTo(48));
        expect(target.height, greaterThanOrEqualTo(48));
        final input = tester.getRect(
          find.byKey(const ValueKey('list-keyword')),
        );
        expect(input.right, lessThanOrEqualTo(target.left));
        await tester.tapAt(Offset(input.right - 2, input.center.dy));
        await tester.pumpAndSettle();
        expect(find.byTooltip('清空搜索'), findsOneWidget);
        await tester.tapAt(target.bottomRight - const Offset(2, 2));
        await tester.pumpAndSettle();
      }
      expect(requests.last.queryParameters, {...defaults, 'page': '1'});
      expect(tester.takeException(), isNull);
    });
  }
}
