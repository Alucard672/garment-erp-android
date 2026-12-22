import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/document_list_filters.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/tablet_filter_panel.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('采购明细按门店与实际款色查询，更换款号清空旧颜色', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 700);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final requests = <Uri>[];
    final api = ErpApi(
      client: MockClient((req) async {
        requests.add(req.url);
        final styles = [
          for (final id in [1, 2]) {'id': id, 'code': 'A0$id', 'name': '针织'},
        ];
        final path = req.url.path;
        final Object result;
        if (path == ApiPath.storesList) {
          result = {
            'count': 1,
            'results': [
              {'id': 3, 'code': 'S03', 'name': '南店'},
            ],
          };
        } else if (path == ApiPath.stylesList) {
          result = {'count': 2, 'results': styles};
        } else {
          final first = path == ApiPath.stylesRetrieve(1);
          result = {
            ...styles[first ? 0 : 1],
            'skus': [
              for (final (n, size) in ['S', 'M'].indexed)
                {'id': n + 1, 'color': first ? '朱红' : '雾蓝', 'size': size},
            ],
          };
        }
        return http.Response.bytes(utf8.encode(jsonEncode(result)), 200);
      }),
    );
    addTearDown(api.close);
    Map<String, String> applied = {};
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DocumentListFilters(
            kind: DocumentListKind.purchase,
            detail: true,
            api: api,
            token: 'test',
            initialSearch: '',
            onApply: (values) => applied = values,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> tap(Finder finder) async {
      await tester.tap(finder);
      await tester.pumpAndSettle();
    }

    expect(find.text('物料名称'), findsNothing);
    expect(find.text('整单备注'), findsNothing);
    expect(find.byTooltip('展开成衣颜色'), findsNothing);
    final clear = tester.getRect(find.widgetWithText(TabletAction, '清除'));
    expect(clear.right, closeTo(1190, 1));
    await tap(find.byTooltip('展开订货门店'));
    await tap(find.text('南店'));
    await tap(find.byTooltip('展开款号'));
    await tap(find.text('A01'));
    await tap(find.byTooltip('展开成衣颜色'));
    expect(requests.last.path, ApiPath.stylesRetrieve(1));
    expect(find.text('朱红'), findsOneWidget);
    await tap(find.text('朱红'));
    await tap(find.text('查询'));
    expect(applied, {
      'is_void': 'false',
      'store_id': '3',
      'garment_style_id': '1',
      'garment_color': '朱红',
    });
    await tap(find.byTooltip('展开款号'));
    await tap(find.text('A02'));
    await tap(find.byTooltip('展开成衣颜色'));
    expect(requests.last.path, ApiPath.stylesRetrieve(2));
    expect(find.text('朱红'), findsNothing);
    expect(find.text('雾蓝'), findsOneWidget);
    await tap(find.text('全部颜色').last);
    await tap(find.text('查询'));
    expect(applied.containsKey('garment_color'), isFalse);
    await tap(find.text('清除'));
    expect(applied, {'is_void': 'false'});
  });
}
