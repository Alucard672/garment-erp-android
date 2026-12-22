import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/label_category_settings.dart';
import 'package:garment_erp_android/label_requirement.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response jsonResponse(
  Object data, {
  int status = 200,
  bool writable = false,
}) => http.Response.bytes(
  utf8.encode(jsonEncode(data)),
  status,
  headers: {'x-can-create': '$writable', 'x-can-change': '$writable'},
);

Map<String, dynamic> row(int id, [String? name]) => {
  'id': id,
  'name': name ?? (id == 0 ? '不踩标' : '选项$id'),
  'active': true,
  'sort_order': id,
};
Map<String, dynamic> pageOf(List<Map<String, dynamic>> rows, int page) => {
  'count': rows.length,
  'next': page * 25 < rows.length ? '?page=${page + 1}' : null,
  'results': rows.skip((page - 1) * 25).take(25).toList(),
};

void main() {
  testWidgets('维护按页读取；缺省项只出现一次，修改或新增后刷新当前页', (tester) async {
    final rows = List.generate(27, (i) => row(i));
    final pages = <int>[];
    final writes = <String>[];
    final api = ErpApi(
      client: MockClient((request) async {
        final path = request.url.path;
        if (request.method == 'GET') {
          expect(path, ApiPath.labelCategoriesPagesList);
          final page = int.parse(request.url.queryParameters['page']!);
          pages.add(page);
          return jsonResponse(pageOf(rows, page), writable: true);
        }
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        writes.add(request.method);
        if (request.method == 'PATCH') {
          expect(path, ApiPath.labelCategoriesPartialUpdate(25));
          rows[25] = row(25, body['name'] as String);
          return jsonResponse(rows[25]);
        }
        expect(path, ApiPath.labelCategoriesCreate);
        rows.add(row(rows.length, body['name'] as String));
        return jsonResponse(rows.last, status: 201);
      }),
    );
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: LabelCategoryPanel(api: api, token: 'test', onSelect: (_) {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(pages, [1]);
    expect(find.text('系统默认'), findsOneWidget);
    expect(find.text('选项25'), findsNothing);
    await tester.tap(find.text('下一页'));
    await tester.pumpAndSettle();
    expect(pages, [1, 2]);
    expect(find.text('系统默认'), findsNothing);
    await tester.tap(find.text('编辑').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '更名');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(find.text('更名'), findsOneWidget);
    await tester.tap(find.text('新增定标要求'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '新类别');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(find.text('新类别'), findsOneWidget);
    expect(pages, [1, 2, 2, 2]);
    expect(writes, ['PATCH', 'POST']);
  });

  testWidgets('定标选项手动翻页，保留已停用的单据选值，第二页可选', (tester) async {
    final rows = List.generate(27, (i) => row(i));
    final pages = <int>[];
    final api = ErpApi(
      client: MockClient((request) async {
        expect(request.url.path, ApiPath.labelRequirementsPagesList);
        final page = int.parse(request.url.queryParameters['page']!);
        pages.add(page);
        return jsonResponse(pageOf(rows, page));
      }),
    );
    addTearDown(api.close);
    String? chosen;
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => chosen = await chooseLabelRequirement(
                context,
                api: api,
                token: 'test',
                selected: '历史类别',
              ),
              child: const Text('选择'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('选择'));
    await tester.pumpAndSettle();
    expect(pages, [1]);
    expect(find.textContaining('历史类别'), findsOneWidget);
    expect(find.text('不踩标'), findsOneWidget);
    await tester.tap(find.text('下一页'));
    await tester.pumpAndSettle();
    expect(pages, [1, 2]);
    expect(find.text('不踩标'), findsNothing);
    await tester.tap(find.text('选项26'));
    await tester.pumpAndSettle();
    expect(chosen, '选项26');
  });

  testWidgets('旧服务提示重试并保留历史值，读取不会回落旧全表', (tester) async {
    final paths = <String>[];
    final api = ErpApi(
      client: MockClient((request) async {
        paths.add(request.url.path);
        return jsonResponse({'detail': '找不到该接口'}, status: 404);
      }),
    );
    addTearDown(api.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => chooseLabelRequirement(
                context,
                api: api,
                token: 'test',
                selected: '历史类别',
              ),
              child: const Text('选择'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('选择'));
    await tester.pumpAndSettle();
    expect(find.textContaining('历史类别'), findsOneWidget);
    await tester.tap(find.textContaining('请升级服务后重试'));
    await tester.pumpAndSettle();
    expect(paths, [
      ApiPath.labelRequirementsPagesList,
      ApiPath.labelRequirementsPagesList,
    ]);
  });
}
