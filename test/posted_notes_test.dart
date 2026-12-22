import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/posted_notes.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('已过账单修改备注携带原文，冲突时保留输入', (tester) async {
    final calls = <http.Request>[];
    final api = ErpApi(
      client: MockClient((r) async {
        calls.add(r);
        return http.Response.bytes(
          utf8.encode(
            jsonEncode(
              calls.length == 1
                  ? {'detail': '请刷新后重试'}
                  : {'notes': '复核完成', 'is_modified': true},
            ),
          ),
          calls.length == 1 ? 409 : 200,
        );
      }),
    );
    addTearDown(api.close);
    bool? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                saved = await editPostedNotes(
                  context,
                  api: api,
                  token: 'test',
                  path: '/api/v1/shipments/2/',
                  code: 'XS-000001',
                  previousNotes: '原备注',
                );
              },
              child: const Text('备注'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('备注'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '复核完成');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(find.textContaining('请刷新后重试'), findsOneWidget);
    expect(find.text('复核完成'), findsOneWidget);
    expect(saved, isNull);
    expect(calls.single.method, 'PATCH');
    expect(calls.single.url.path, '/api/v1/shipments/2/notes/');
    expect(jsonDecode(calls.single.body), {
      'previous_notes': '原备注',
      'notes': '复核完成',
    });
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(saved, true);
  });
}
