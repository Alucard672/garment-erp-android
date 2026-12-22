import 'production_access_fixture.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:garment_erp_android/product_assortment.dart';
import 'package:garment_erp_android/sales_theme.dart';
import 'package:garment_erp_android/style_details.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:qr_flutter/qr_flutter.dart';

const _card = AssortmentShareRead(
  url:
      'https://catalog.example.com/api/v1/public/assortment/'
      'f25a149d-564a-4f80-b119-672869b3e22c/',
  title: 'A-1 · 羊毛开衫',
  description: '浅灰、黑色 · S / M / L',
  expiresAt: '2026-12-17T17:30:00Z',
);

void main() {
  const channel = MethodChannel('garment_erp/document_share');

  test('缩略图只读同一公开快照，不携带员工凭据，不跟随跳转', () async {
    final requests = <Uri>[];
    final api = ErpApi(
      client: MockClient((req) async {
        requests.add(req.url);
        expect(req.headers.containsKey('Authorization'), isFalse);
        expect(req.followRedirects, isFalse);
        return http.Response.bytes(
          [1, 2, 3],
          200,
          headers: {'content-type': 'image/jpeg'},
        );
      }),
    );
    addTearDown(api.close);
    expect(await api.assortmentThumbnail(_card.url, 1), [1, 2, 3]);
    expect(requests.single.toString(), '${_card.url}images/1/?thumbnail=true');
    expect(
      await api.assortmentThumbnail('http://catalog.example.com/', 0),
      isNull,
    );
    expect(await api.assortmentThumbnail(_card.url, -1), isNull);
    expect(requests, hasLength(1));
  });

  test('图片缺失、超过上限或网络异常时不阻塞卡片', () async {
    final api = ErpApi(
      client: MockClient((req) async {
        return switch (req.url.pathSegments.reversed.elementAt(1)) {
          '0' => http.Response('', 404),
          '1' => http.Response(
            'error',
            200,
            headers: {'content-type': 'text/html'},
          ),
          '2' => http.Response.bytes(
            Uint8List(512 * 1024 + 1),
            200,
            headers: {'content-type': 'image/jpeg'},
          ),
          _ => throw http.ClientException('offline'),
        };
      }),
    );
    addTearDown(api.close);
    for (var index = 0; index < 4; index++) {
      expect(await api.assortmentThumbnail(_card.url, index), isNull);
    }
  });

  testWidgets('点击分享到微信直接传网页卡片和缩略图，防重复点击，失败后可重试', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <MethodCall>[];
    final thumbnail = Completer<Uint8List?>();
    var loads = 0;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'isAssortmentShareConfigured') return true;
      calls.add(call);
      if (calls.length == 1) {
        throw PlatformException(code: 'unavailable', message: '当前设备未安装微信。');
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(
      MaterialApp(
        theme: salesTabletTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showAssortmentShare(
                context,
                _card,
                loadThumbnail: () {
                  loads++;
                  return thumbnail.future;
                },
              ),
              child: const Text('打开'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(loads, 0);
    final button = find.text('分享到微信');
    await tester.tap(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(loads, 1);
    expect(calls, isEmpty);
    thumbnail.complete(Uint8List.fromList([1, 2, 3]));
    await tester.pumpAndSettle();
    expect(find.text('当前设备未安装微信。'), findsOneWidget);
    expect(calls.single.method, 'sendAssortmentLink');
    expect(calls.single.arguments, {
      'url': _card.url,
      'title': _card.title,
      'description': _card.description,
      'thumbnail': [1, 2, 3],
    });
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(calls.map((item) => item.method), [
      'sendAssortmentLink',
      'sendAssortmentLink',
    ]);
    expect(find.textContaining('已发送'), findsNothing);
    expect(find.text('当前设备未安装微信。'), findsNothing);
    expect(find.byType(QrImageView), findsOneWidget);
  });

  testWidgets('普通平板隐藏生产资料且不沿用分享工序偏好', (tester) async {
    Map<String, dynamic>? sent;
    final api = ErpApi(
      client: MockClient((request) async {
        if (request.url.path == ApiPath.assortmentSections) {
          return http.Response('{"show_processes":true}', 200);
        }
        if (request.url.path == ApiPath.assortmentSharesCreate) {
          sent = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({..._card.toJson(), 'sheet_confirmed': true}),
            200,
          );
        }
        return http.Response(
          '{"id":1,"code":"A01","name":"Knit","skus":[]}',
          200,
        );
      }),
    );
    addTearDown(api.close);
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    showStyleDetails(
      tester.element(find.byType(Scaffold)),
      api,
      'test',
      id: 1,
      code: 'A01',
    );
    await tester.pumpAndSettle();
    expect(find.text('工序与工艺'), findsNothing);
    expect(find.text('生产要求'), findsNothing);
    await tester.tap(find.text('分享商品'));
    await tester.pumpAndSettle();
    expect(find.text('分享给生产'), findsNothing);
    expect(find.text('生产工序'), findsNothing);
    await tester.tap(find.text('生成链接'));
    await tester.pumpAndSettle();
    expect(sent?['share_template'], 'customer');
    expect(sent?['customer_sheet']['show_processes'], false);
  });

  testWidgets('未配置移动应用时单款仍可扫码，默认隐藏价格，复制和预览复用原链接', (tester) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    final methods = <String>[];
    String? copied;
    var imageRequests = 0;
    var clipboardUnavailable = true;
    messenger.setMockMethodCallHandler(channel, (call) async {
      methods.add(call.method);
      if (call.method == 'isAssortmentShareConfigured') return false;
      if (call.method == 'sendImages') {
        imageRequests++;
        expect((call.arguments['pages'] as List).single, isA<Uint8List>());
        throw PlatformException(code: 'unavailable', message: '当前设备未安装微信。');
      }
      expect(call.method, 'openAssortmentPage');
      expect(call.arguments['url'], _card.url);
      throw PlatformException(code: 'unavailable', message: '当前设备无法打开货盘网页。');
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        if (clipboardUnavailable) throw PlatformException(code: 'unavailable');
        copied = call.arguments['text'];
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    const preview = MethodChannel('garment_erp/report_preview');
    final pages = <int>[];
    var downloads = 0;
    messenger.setMockMethodCallHandler(preview, (call) async {
      if (call.method == 'open') return 2;
      if (call.method == 'page') {
        pages.add(call.arguments['page'] as int);
        return base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
        );
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(preview, null));
    final shares = <Map<String, dynamic>>[];
    final api = ErpApi(
      client: MockClient((request) async {
        if (request.url.path == ApiPath.reportContent(3)) {
          downloads++;
          return http.Response('%PDF-', 200);
        }
        if (request.url.path == ApiPath.styleReports(1)) {
          return http.Response(
            '{"reports":[{"id":3,"code":"A-1","name":"QA.pdf","mime":"application/pdf"}]}',
            200,
          );
        }
        if (request.url.path == ApiPath.assortmentSections) {
          return http.Response(
            request.method == 'GET'
                ? '{"show_processes":true}'
                : '{"rows":[{"key":"step-1-0","code":"A-1","label":"step","unit":"pc","price":"1.2345"},{"key":"style-2","code":"B-2","label":"cardigan","unit":"pc","price":"110.00"}],"reports":[{"id":3,"code":"A-1","name":"QA.pdf","mime":"application/pdf"}]}',
            200,
          );
        }
        final publish = request.url.path == ApiPath.assortmentSharesCreate;
        if (publish) {
          shares.add(jsonDecode(request.body) as Map<String, dynamic>);
        }
        final payload = publish
            ? {..._card.toJson(), 'sheet_confirmed': true}
            : {
                'id': 1,
                'code': 'A-1',
                'name': '羊毛开衫',
                'sale_price': '123.45',
                'skus': [],
                'has_style_image': false,
              };
        return http.Response.bytes(utf8.encode(jsonEncode(payload)), 200);
      }),
    );
    addTearDown(api.close);
    await tester.binding.setSurfaceSize(const Size(960, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        builder: withProduction,
        theme: salesTabletTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  showStyleDetails(context, api, 'test', id: 1, code: 'A-1'),
              child: const Text('查看款式'),
            ),
          ),
        ),
      ),
    );
    Future<void> tap(String text) async {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    await tap('查看款式');
    await tester.ensureVisible(find.text('附件'));
    await tap('附件');
    expect(find.text('QA.pdf'), findsOneWidget);
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
    await tester.tap(find.byTooltip('下一页'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    await tap('整页显示');
    expect(find.text('适合宽度'), findsOneWidget);
    expect(pages, [0, 1]);
    expect(downloads, 1);
    await tap('分享商品');
    await tap('修改报价 / 选择报告');
    expect(find.text('1.2345'), findsOneWidget);
    await tap('取价');
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      '1.2345',
    );
    await tap('A-1 · QA.pdf');
    await tester.enterText(find.byType(TextFormField), '8.50');
    await tap('B-2');
    expect(find.text('110.00'), findsOneWidget);
    expect(find.text('A-1 · QA.pdf'), findsNothing);
    await tap('A-1');
    expect(find.text('8.50'), findsOneWidget);
    await tap('确定');
    expect(find.text('展示售价'), findsOneWidget);
    await tap('生成链接');
    expect(shares.single['customer_sheet']['report_ids'], [3]);
    expect(shares.single['customer_sheet']['show_processes'], true);
    expect(shares.single['customer_sheet']['prices'], [
      {'key': 'step-1-0', 'price': '8.50'},
    ]);
    expect(shares.single['share_template'], 'customer');
    expect(shares.single['style_ids'], [1]);
    expect(shares.single['show_price'], isFalse);
    expect(shares.single, isNot(contains('use_promotion_price')));
    expect(methods, isEmpty);
    expect(find.text('分享到微信'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('链接有效至 2026-12-18 01:30'), findsOneWidget);
    await tap('预览网页');
    expect(find.text('当前设备无法打开货盘网页。'), findsOneWidget);
    await tap('复制链接');
    expect(find.text('当前设备无法打开货盘网页。'), findsNothing);
    expect(find.textContaining('复制失败'), findsOneWidget);
    expect(copied, isNull);
    clipboardUnavailable = false;
    await tap('复制链接');
    expect(copied, _card.url);
    expect(find.textContaining('复制失败'), findsNothing);
    expect(find.textContaining('链接已复制'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('分享到微信'));
      for (var attempt = 0; attempt < 50; attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        await tester.pump();
        if (find.text('发送图片到微信').evaluate().isNotEmpty) break;
      }
    });
    await tester.pumpAndSettle();
    expect(find.textContaining('尚未开通微信卡片直发'), findsOneWidget);
    expect(methods, ['openAssortmentPage', 'isAssortmentShareConfigured']);
    expect(imageRequests, 0);
    await tap('发送图片到微信');
    expect(imageRequests, 1);
    expect(find.text('当前设备未安装微信。'), findsOneWidget);
    await tap('返回扫码');
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('分享到微信'), findsOneWidget);
    expect(shares, hasLength(1));
  });

  testWidgets('单款生产分享无需库存权限，旧服务未确认模板时阻止展示，重试保留请求键', (tester) async {
    final requests = <Map<String, dynamic>>[];
    final api = ErpApi(
      client: MockClient((request) async {
        final path = request.url.path;
        expect(path, isNot(ApiPath.authCapabilitiesRetrieve));
        if (path == ApiPath.assortmentSharesCreate) {
          requests.add(jsonDecode(request.body) as Map<String, dynamic>);
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                ..._card.toJson(),
                if (requests.length == 3) 'share_template': 'customer',
                if (requests.length == 4) 'share_template': 'production',
              }),
            ),
            201,
          );
        }
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'id': 1,
              'code': 'A-1',
              'name': '针织开衫',
              'skus': [],
              'has_style_image': false,
              'promotion_price': '56.00',
            }),
          ),
          200,
        );
      }),
    );
    addTearDown(api.close);
    await tester.binding.setSurfaceSize(const Size(960, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        builder: withProduction,
        theme: salesTabletTheme,
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () =>
                  showStyleDetails(context, api, 'test', id: 1, code: 'A-1'),
              child: const Text('查看款式'),
            ),
          ),
        ),
      ),
    );
    Future<void> tap(String text) async {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    await tap('查看款式');
    await tap('分享商品');
    await tap('展示特价');
    await tap('分享给生产');
    expect(find.text('展示特价'), findsNothing);
    expect(find.textContaining('针型、工序、纱线、支数、克重、辅料和尺寸表'), findsOneWidget);
    expect(find.textContaining('7 天'), findsOneWidget);
    await tap('生成链接');
    expect(find.textContaining('未确认所选分享模板'), findsOneWidget);
    expect(find.byType(QrImageView), findsNothing);
    expect(requests.single['style_ids'], [1]);
    expect(requests.single['share_template'], 'production');
    expect(requests.single['show_price'], isFalse);
    expect(requests.single, isNot(contains('use_promotion_price')));
    await tap('生成链接');
    expect(requests[0], requests[1]);
    await tap('分享给客户');
    expect(find.textContaining('未确认所选分享模板'), findsNothing);
    await tap('分享给生产');
    await tap('生成链接');
    expect(requests[2]['request_key'], isNot(requests[1]['request_key']));
    expect(find.textContaining('未确认所选分享模板'), findsOneWidget);
    await tap('生成链接');
    expect(requests[3], requests[2]);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('用手机微信扫码打开生产资料'), findsOneWidget);
    await tap('关闭');
    await tap('分享商品');
    expect(find.text('不展示价格'), findsOneWidget);
  });

  for (final size in [const Size(960, 640), const Size(1000, 420)]) {
    testWidgets('旧版宿主上 1.6 倍字号仍能扫码和关闭分享窗口 $size', (tester) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: salesTabletTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(1.6)),
            child: child!,
          ),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showAssortmentShare(context, _card),
                child: const Text('打开'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      expect(find.text('分享到微信').hitTestable(), findsOneWidget);
      expect(find.text('用手机微信扫码打开商品页'), findsOneWidget);
      final qr = tester.getRect(find.byType(QrImageView));
      expect(qr.width, greaterThanOrEqualTo(180));
      expect(qr.bottom, lessThan(tester.getTopLeft(find.text('复制链接')).dy));
      expect(find.text('预览网页').hitTestable(), findsOneWidget);
      expect(find.text('复制链接').hitTestable(), findsOneWidget);
      await tester.tap(find.text('关闭'));
      await tester.pumpAndSettle();
      expect(find.byType(QrImageView), findsNothing);
    });
  }
}
