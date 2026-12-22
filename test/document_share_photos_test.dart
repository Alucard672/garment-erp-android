import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/api.dart';
import 'package:garment_erp_android/document_share_data.dart';
import 'package:garment_erp_android/document_share_photos.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

ShareItem _item(String code, [int? id]) =>
    ShareItem(title: code, quantityText: '1 件', styleCode: code, styleId: id);

Future<Uint8List> _png() async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(const ui.Color(0xff225533), ui.BlendMode.src);
  final picture = recorder.endRecording();
  final image = await picture.toImage(640, 320);
  try {
    return (await image.toByteData(
      format: ui.ImageByteFormat.png,
    ))!.buffer.asUint8List();
  } finally {
    image.dispose();
    picture.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('有款号 ID 直接取授权缩略图，跨页复用后随页面释放', () async {
    final png = await _png();
    final urls = <Uri>[];
    final api = ErpApi(
      client: MockClient((request) async {
        urls.add(request.url);
        expect(request.headers['authorization'], 'Bearer staff');
        expect(request.url.queryParameters, {'thumbnail': 'true'});
        return http.Response.bytes(png, 200);
      }),
    );
    final loader = SharePhotoLoader(api, 'staff');
    addTearDown(loader.dispose);
    final a = _item('A', 3), legacyA = _item('A'), b = _item('B', 4);
    final first = await loader.loadPage([a, legacyA, b]);
    expect(first[legacyA], same(first[a]));
    expect([first[a]!.width, first[a]!.height], [160, 80]);
    expect(
      urls.map((uri) => uri.path),
      unorderedEquals([
        '/api/v1/styles/3/images/style_image/',
        '/api/v1/styles/4/images/style_image/',
      ]),
    );

    final next = await loader.loadPage([legacyA]);
    expect(next[legacyA], same(first[a]));
    expect(first[b]!.debugDisposed, isTrue);
    expect(first[a]!.debugDisposed, isFalse);
    expect(urls, hasLength(2));
    loader.dispose();
    expect(next[legacyA]!.debugDisposed, isTrue);
  });

  test('旧单仅有款号时搜索停用档案，逐页完整匹配并只下载匹配图片', () async {
    final png = await _png();
    final pages = <String?>[], downloaded = <String>[];
    final api = ErpApi(
      client: MockClient((request) async {
        final url = request.url;
        if (url.path.endsWith('/catalog/')) {
          final query = url.queryParameters;
          expect(query['search'], 'A-1');
          expect(query['status'], 'all');
          expect(query['has_image'], 'true');
          pages.add(query['page']);
          final second = pages.length == 2;
          return http.Response(
            jsonEncode({
              'count': 2,
              'next': second ? null : '/api/v1/styles/catalog/?page=2',
              'results': [
                {
                  'id': second ? 22 : 11,
                  'code': second ? 'A-1' : 'A-11',
                  'name': 'style',
                  'active': false,
                  'has_style_image': true,
                },
              ],
            }),
            200,
          );
        }
        downloaded.add(url.path);
        return http.Response.bytes(png, 200);
      }),
    );
    final loader = SharePhotoLoader(api, 'staff');
    addTearDown(loader.dispose);
    final old = _item('A-1');
    expect(await loader.loadPage([old]), contains(old));
    expect(await loader.loadPage([old]), contains(old));
    expect(pages, ['1', '2']);
    expect(downloaded, ['/api/v1/styles/22/images/style_image/']);
  });

  test('缺图、无权、破损或无款号均可继续分页，且同次导出不会重复索取', () async {
    var requests = 0;
    final api = ErpApi(
      client: MockClient((request) async {
        requests++;
        if (request.url.path.endsWith('/catalog/')) {
          return http.Response('{"count":0,"next":null,"results":[]}', 200);
        }
        if (request.url.path.contains('/8/')) return http.Response('', 403);
        if (request.url.path.contains('/9/')) {
          return http.Response('bad image', 200);
        }
        return http.Response('', 404);
      }),
    );
    final loader = SharePhotoLoader(api, 'staff');
    addTearDown(loader.dispose);
    final items = [
      _item(''),
      _item('old'),
      _item('A', 7),
      _item('B', 8),
      _item('C', 9),
    ];
    expect(await loader.loadPage(items), isEmpty);
    expect(await loader.loadPage(items), isEmpty);
    expect(requests, 4);
  });
}
