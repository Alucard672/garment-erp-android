import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:garment_erp_android/assortment_share_image.dart';
import 'package:garment_erp_android/generated/api_schema.dart';
import 'package:qr_flutter/qr_flutter.dart';

const _url =
    'https://catalog.example.com/api/v1/public/assortment/'
    'f25a149d-564a-4f80-b119-672869b3e22c/';
const _card = AssortmentShareRead(
  url: _url,
  title: '简上服饰 · 68001 羊毛开衫',
  description: '浅灰 / 米白 / 黑色 · S / M / L',
  expiresAt: '2026-12-17T17:30:00Z',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final font = FontLoader('Noto Sans SC')
      ..addFont(rootBundle.load('assets/fonts/NotoSansSC-VF.ttf'));
    await font.load();
  });

  test('到期时间取自分享快照，按北京时间跨日显示，异常日期不推算有效期', () async {
    expect(assortmentExpiryText(_card), '链接有效至 2026-12-18 01:30');
    final invalid = AssortmentShareRead.fromJson({
      ..._card.toJson(),
      'expires_at': 'invalid',
    });
    expect(assortmentExpiryText(invalid), isNull);
    await expectLater(renderAssortmentImage(invalid), throwsFormatException);
  });

  test('没有款图或款图损坏时保留同一张可识别的货盘图，不含网页点击提示', () async {
    final card = AssortmentShareRead.fromJson({
      ..._card.toJson(),
      'title': '简上服饰 · 商品货盘（共 5 款）',
      'description': '羊毛开衫、针织长裙、毛衣等 · 点击查看款式和色码',
    });
    final png = await renderAssortmentImage(card);
    await _checkPngAndQr(png);
    final clean = AssortmentShareRead.fromJson({
      ...card.toJson(),
      'description': '羊毛开衫、针织长裙、毛衣等',
    });
    expect(
      await renderAssortmentImage(clean, thumbnail: Uint8List.fromList([1, 2])),
      orderedEquals(png),
    );
  });

  test('多款生产分享图片仅保留长按识别二维码提示，移除网页点击指引', () async {
    const production = AssortmentShareRead(
      url: _url,
      shareTemplate: ShareTemplate.production,
      title: '简上服饰 · 生产款单（共 2 款）',
      description: 'A01、A02',
      expiresAt: '2026-12-17T17:30:00Z',
    );
    final fromWeb = AssortmentShareRead.fromJson({
      ...production.toJson(),
      'description': 'A01、A02 · 点击查看生产资料',
    });
    final png = await renderAssortmentImage(fromWeb);
    await _checkPngAndQr(png);
    expect(png, orderedEquals(await renderAssortmentImage(production)));
  });

  test('公开款图与长款号、色码按内容增高，二维码仍是原始完整链接', () async {
    final asset = await rootBundle.load('assets/branding/order-knit.png');
    final photo = Uint8List.sublistView(asset);
    final plain = await renderAssortmentImage(_card);
    final pictured = await renderAssortmentImage(_card, thumbnail: photo);
    final long = await renderAssortmentImage(
      AssortmentShareRead.fromJson({
        ..._card.toJson(),
        'title': '简上服饰 · 68001-2026 复古绞花针织圆领落肩宽松羊毛套头衫',
        'description':
            '浅灰 / 米白 / 朱红 / 藏青 / 茶褐 / 姜黄 / 橄榄绿 · XS / S / M / L / XL / XXL',
      }),
      thumbnail: photo,
    );
    final picturedHeight = await _checkPngAndQr(pictured);
    expect(picturedHeight, greaterThan(await _checkPngAndQr(plain)));
    expect(await _checkPngAndQr(long), greaterThan(picturedHeight));
  });
}

Future<int> _checkPngAndQr(Uint8List png) async {
  expect(png.take(8), [137, 80, 78, 71, 13, 10, 26, 10]);
  final codec = await ui.instantiateImageCodec(png);
  final image = (await codec.getNextFrame()).image;
  codec.dispose();
  try {
    final width = image.width;
    expect(width, 1080);
    expect(image.height, greaterThan(width));
    final rgba = (await image.toByteData())!;
    int pixel(int x, int y) => rgba.getUint32((y * width + x) * 4);

    // Locate the top-left finder, then check every module and its quiet zone.
    final qr = QrImage(
      QrCode.fromData(data: _url, errorCorrectLevel: QrErrorCorrectLevel.M),
    );
    const black = 0x000000ff, white = 0xffffffff;
    var top = 0;
    while (top < image.height && pixel(width ~/ 3, top) != black) {
      top++;
    }
    expect(top, lessThan(image.height));
    final left = Iterable<int>.generate(
      width,
    ).firstWhere((x) => pixel(x, top) == black);
    final step = (width - 2 * left) ~/ qr.moduleCount;
    expect(step, greaterThan(0));
    for (var y = -4; y < qr.moduleCount + 4; y++) {
      for (var x = -4; x < qr.moduleCount + 4; x++) {
        final inside =
            x >= 0 && y >= 0 && x < qr.moduleCount && y < qr.moduleCount;
        final expected = inside && qr.isDark(y, x) ? black : white;
        final actual = pixel(
          left + x * step + step ~/ 2,
          top + y * step + step ~/ 2,
        );
        if (actual != expected) fail('二维码模块 ($x, $y) 与快照链接不符');
      }
    }
    return image.height;
  } finally {
    image.dispose();
  }
}
