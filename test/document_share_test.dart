import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/document_share.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('发送多张图片并在员工确认后记录，网络重试不会再次调起微信', (tester) async {
    const channel = MethodChannel('garment_erp/document_share');
    final messenger = tester.binding.defaultBinaryMessenger;
    final returned = Completer<void>();
    final pages = [
      Uint8List.fromList([1, 2]),
      Uint8List.fromList([3, 4]),
    ];
    var opens = 0;
    var writes = 0;
    bool? saved;
    messenger.setMockMethodCallHandler(channel, (call) async {
      opens++;
      expect(call.method, 'sendImages');
      expect(call.arguments['pages'], equals(pages));
      if (opens == 3) {
        throw PlatformException(code: 'unavailable', message: '当前设备未安装微信。');
      }
      await returned.future;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final api = ErpApi(
      baseUrl: 'https://test.example',
      client: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/orders/3/confirm-share/');
        writes++;
        if (writes == 1) return http.Response('{"detail":"重试"}', 503);
        return http.Response(
          '{"share_confirmed_at":"2026-11-24T10:00:00+08:00"}',
          200,
        );
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => saved = await shareDocumentToWechat(
                context,
                api: api,
                token: 'test',
                documentPath: '/api/v1/orders/3/',
                code: 'DH-3',
                pages: pages,
              ),
              child: const Text('微信分享'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('微信分享'));
    await tester.pump();
    expect(find.text('已发送'), findsNothing);
    expect(writes, 0);
    returned.complete();
    await tester.pumpAndSettle();
    await tester.tap(find.text('未发送'));
    await tester.pumpAndSettle();
    expect(saved, false);
    expect(writes, 0);

    await tester.tap(find.text('微信分享'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('已发送'));
    await tester.pumpAndSettle();
    expect(writes, 1);
    await tester.tap(find.text('已发送'));
    await tester.pumpAndSettle();
    expect(saved, true);
    expect(writes, 2);
    expect(opens, 2);

    await tester.tap(find.text('微信分享'));
    await tester.pumpAndSettle();
    expect(find.text('当前设备未安装微信。'), findsOneWidget);
    expect(saved, false);
    expect(writes, 2);
  });
}
