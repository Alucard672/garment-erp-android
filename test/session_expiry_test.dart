import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/draft.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/main.dart';
import 'package:garment_erp_android/sales_home.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

http.Response data(Object value, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(value)), status);

Future<void> login(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).first, 'staff');
  await tester.enterText(find.byType(TextField).last, 'fake password');
  await tester.tap(find.text('登录'));
  await tester.pumpAndSettle();
}

Future<void> app(
  WidgetTester tester,
  Future<void> Function() body, {
  Duration life = const Duration(hours: 8),
  Future<http.Response> Function()? summary,
  Future<http.Response> Function()? signIn,
}) async {
  tester.view.physicalSize = const Size(1100, 760);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty();
  addTearDown(() => SharedPreferencesAsyncPlatform.instance = null);
  int logins = 0;
  final client = MockClient((request) async {
    if (request.url.path == ApiPath.authLoginCreate) {
      if (signIn != null) return signIn();
      return data({
        'token': 'token-${++logins}',
        'employee_id': 1,
        'username': 'staff',
        'expires_at': DateTime.now().toUtc().add(life).toIso8601String(),
        'default_warehouse': {'id': 1, 'name': '成衣仓', 'code': 'W1'},
      });
    }
    if (request.url.path == ApiPath.authCapabilitiesRetrieve) {
      return http.Response(
        '{"permissions":["sales.view_order","fulfillment.view_shipment"]}',
        200,
      );
    }
    if (request.url.path == ApiPath.salesSummaryRetrieve) {
      if (summary != null) return summary();
      return data({
        'order_count': 0,
        'shipment_count': 0,
        'ordered': 0,
        'sent': 0,
      });
    }
    expect(request.method, 'GET', reason: '过期不自动提交或重发业务请求');
    return data({'count': 0, 'results': []});
  });
  await http.runWithClient(() async {
    await tester.pumpWidget(const ErpApp());
    await tester.pumpAndSettle();
    await body();
    await tester.pumpWidget(const SizedBox());
  }, () => client);
}

void main() {
  testWidgets('登录凭据错误只显示密码错误，网络失败保留密码', (tester) async {
    var offline = false;
    await app(
      tester,
      () async {
        await login(tester);
        expect(find.text('密码错误'), findsOneWidget);
        expect(find.textContaining('请求 ID'), findsNothing);
        final password = find.byType(TextField).last;
        expect(tester.widget<TextField>(password).controller!.text, isEmpty);
        offline = true;
        await login(tester);
        expect(find.textContaining('检查网络'), findsOneWidget);
        expect(
          tester.widget<TextField>(password).controller!.text,
          'fake password',
        );
      },
      signIn: () async {
        if (offline) throw http.ClientException('offline');
        return data({
          'code': 'invalid_credentials',
          'detail': '账号或密码错误。',
          'request_id': 'test',
        }, 401);
      },
    );
  });

  test('登录失败、无权限不结束会话，携带令牌的 JSON 和款图 401 都能触发', () async {
    final revoked = <String>[];
    final api = ErpApi(
      onUnauthorized: revoked.add,
      client: MockClient(
        (request) async => http.Response(
          'denied',
          request.headers['Authorization'] == 'Bearer forbidden' ? 403 : 401,
        ),
      ),
    );
    addTearDown(api.close);
    await expectLater(api.login('staff', 'bad'), throwsA(isA<ApiFailure>()));
    await expectLater(api.summary('forbidden'), throwsA(isA<ApiFailure>()));
    expect(revoked, isEmpty);
    await expectLater(api.summary('old'), throwsA(isA<ApiFailure>()));
    await expectLater(
      api.styleImage('image', 1, kind: 'style'),
      throwsA(isA<ApiFailure>()),
    );
    expect(revoked, ['old', 'image']);
  });
  testWidgets('收到 401 关闭弹窗并允许重登，先前会话迟到的 401 不影响新登录', (tester) async {
    final delayed = Completer<http.Response>();
    var count = 0;
    await app(
      tester,
      () async {
        await login(tester);
        final home = tester.widget<SalesHome>(find.byType(SalesHome));
        unawaited(
          showDialog<void>(
            context: tester.element(find.byType(SalesHome)),
            builder: (_) => const AlertDialog(content: Text('单据弹窗')),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('单据弹窗'), findsOneWidget);
        final pending = expectLater(
          home.loadSummary(),
          throwsA(isA<ApiFailure>()),
        );
        await tester.pump();
        await expectLater(home.loadSummary(), throwsA(isA<ApiFailure>()));
        await tester.pumpAndSettle();
        expect(find.text('单据弹窗'), findsNothing);
        expect(find.text('登录已过期，请重新登录。'), findsOneWidget);
        expect(
          tester
              .widget<TextField>(find.byType(TextField).first)
              .controller!
              .text,
          'staff',
        );
        expect(
          tester
              .widget<TextField>(find.byType(TextField).last)
              .controller!
              .text,
          isEmpty,
        );
        await login(tester);
        delayed.complete(data({}, 401));
        await pending;
        await tester.pumpAndSettle();
        expect(find.byType(SalesHome), findsOneWidget);
      },
      summary: () async {
        count++;
        if (count == 2) return delayed.future;
        return data({}, count == 3 ? 401 : 403);
      },
    );
  });
  testWidgets('不用下一次请求也会到期，已录入的现货单先保留在该员工草稿', (tester) async {
    await app(tester, () async {
      final storage = DraftStorage(
        1,
        serverUrl: 'http://10.0.2.2:8001',
        direct: true,
      );
      await storage.write(
        OrderDraft(
          styles: const [
            StyleDetail(
              id: 1,
              code: 'A10',
              name: '上衣',
              salePrice: '12.00',
              skus: [Sku(id: 2, color: '青', size: 'M')],
            ),
          ],
          quantities: {2: 1},
        ),
      );
      await login(tester);
      await tester.tap(find.text('继续开单'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey(('sku-note', 2))),
        '袖长加一',
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 65));
      await tester.pumpAndSettle();
      expect(find.text('员工登录'), findsOneWidget);
      expect((await storage.read()).lineNotes[2], '袖长加一');
    }, life: const Duration(minutes: 1));
  });
}
