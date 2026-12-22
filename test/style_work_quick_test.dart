import 'production_access_fixture.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/style_details.dart';
import 'package:garment_erp_android/style_work_requirements.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  Future<void> open(WidgetTester tester, MockClient client) async {
    final api = ErpApi(baseUrl: 'https://erp.example', client: client);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: StyleWorkRequirements(api: api, token: 'test', styleId: 31),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('切换到颜色尺码核对后仍能继续填写织机要求', (tester) async {
    tester.view.physicalSize = const Size(1024, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var reads = 0;
    final api = ErpApi(
      baseUrl: 'https://erp.example',
      client: MockClient((request) async {
        if (request.url.path.endsWith('/work-requirements/')) {
          reads++;
          return http.Response('{"may_create":true,"results":[]}', 200);
        }
        return http.Response(
          '{"id":31,"code":"S031","name":"Knit","skus":[]}',
          200,
        );
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        builder: withProduction,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showStyleDetails(context, api, 'test', id: 31, code: 'S031'),
              child: const Text('详情'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('详情'));
    await tester.pumpAndSettle();
    expect(reads, 0);
    await tester.tap(find.text('生产要求'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '核对肩宽');
    await tester.tap(find.text('颜色尺码').first);
    await tester.pumpAndSettle();
    expect(find.text('核对肩宽'), findsNothing);
    await tester.tap(find.text('生产要求'));
    await tester.pumpAndSettle();
    expect(reads, 1);
    expect(find.text('核对肩宽'), findsOneWidget);
    api.close();
  });

  testWidgets('无编辑权限时空列表只读', (tester) async {
    await open(
      tester,
      MockClient(
        (_) async => http.Response('{"may_create":false,"results":[]}', 200),
      ),
    );
    expect(find.text('暂无生产要求。'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('织机要求可直接录入，重试保留编号与其它工序，保存后显示记录', (tester) async {
    final sent = <Map<String, dynamic>>[];
    await open(
      tester,
      MockClient((request) async {
        expect(request.url.path, '/api/v1/styles/31/work-requirements/');
        if (request.method == 'GET') {
          return http.Response('{"may_create":true,"results":[]}', 200);
        }
        expect(request.method, 'POST');
        final body =
            jsonDecode(utf8.decode(request.bodyBytes)) as Map<String, dynamic>;
        sent.add(body);
        if (sent.length == 1) return http.Response('{"detail":"retry"}', 503);
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              ...body,
              'id': 98,
              'revision': 1,
              'photos': [],
              'may_edit': true,
              'may_track': false,
            }),
          ),
          201,
        );
      }),
    );
    final inputs = find.byType(TextField);
    expect(inputs, findsNWidgets(7));
    await tester.enterText(inputs.at(1), '双线套口');
    await tester.enterText(inputs.first, '领口双层');
    await tester.pump();
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text('保存').first);
      await tester.pumpAndSettle();
      if (i == 0) expect(find.text('领口双层'), findsOneWidget);
    }
    expect(sent, hasLength(2));
    expect(sent.first['category'], 'knitting');
    expect(sent.first['notes'], '领口双层');
    expect(sent.first['request_key'], isNotEmpty);
    expect(sent.first, sent.last);
    expect(
      find.descendant(
        of: find.byType(ExpansionTile),
        matching: find.text('领口双层'),
      ),
      findsOneWidget,
    );
    expect(find.text('双线套口'), findsOneWidget);
  });
}
