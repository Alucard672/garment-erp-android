import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/sample_workbench.dart';
import 'package:garment_erp_android/sales_shell.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('工单码与商品和订单分开处理', () {
    expect(SalesSection.forScannedCode('SYGD-11'), SalesSection.work);
    expect(sampleCode(' sygd-11 '), 11);
    expect(sampleCode('11'), 11);
    for (final bad in ['SYGD-0', 'http://example.com', 'DH-123456', '11-1']) {
      expect(sampleCode(bad), isNull);
    }
  });
  for (final queue in ['claim', 'mine', 'review', 'rework']) {
    testWidgets('扫码进入 $queue 只办理当前节点，重试复用提交编号', (tester) async {
      final writes = <Map<String, dynamic>>[];
      final api = ErpApi(
        baseUrl: 'https://example.com',
        client: MockClient((r) async {
          if (r.method == 'POST') {
            writes.add(jsonDecode(r.body) as Map<String, dynamic>);
            if (writes.length == 1) return http.Response('{}', 503);
            return http.Response('{}', 200);
          }
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'mine': 0,
                'claim': queue == 'rework' ? 1 : 0,
                'rework': 0,
                'review': 0,
                'more': false,
                queue: 1,
                'results': [
                  {
                    'id': 11,
                    'design_id': 3,
                    'design': 'D1',
                    'title': '毛衣',
                    'queue': queue,
                    'name': '复尺',
                    'step_id': 8,
                    'requires_review': true,
                    'quantity': 'M',
                    'instructions': '衣长',
                    'worker': '张师傅',
                    'feedback': queue == 'rework' ? '重做' : '',
                    'notes': '',
                    'has_photo': false,
                    'attempt_id': 9,
                    'nodes': [
                      {'id': 7, 'name': '织片'},
                      {'id': 8, 'name': '复尺'},
                    ],
                  },
                ],
              }),
            ),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SampleWorkbench(
              api: api,
              token: 'qa',
              initialCode: 'SYGD-11',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final action = queue == 'review'
          ? '确认退回'
          : queue == 'claim'
          ? '领取工序'
          : '提交审核';
      if (queue == 'review') {
        await tester.tap(find.text('退回返工'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(action));
        await tester.pumpAndSettle();
        expect(writes, isEmpty);
        await tester.enterText(find.byType(TextField), '重做');
        await tester.pump();
        expect(find.text('请填写返工原因'), findsNothing);
      }
      for (int i = 0; i < 2; i++) {
        await tester.tap(find.text(action).last);
        await tester.pumpAndSettle();
      }
      if (queue == 'rework') {
        expect(find.textContaining('返工要求'), findsOneWidget);
      }
      expect(writes.length, 2);
      expect(writes.first, writes.last);
      expect(
        writes.first[queue == 'review' ? 'restart_step_id' : 'step_id'],
        8,
      );
    });
  }
}
