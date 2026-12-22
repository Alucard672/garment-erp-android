import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'generated/api_schema.dart';
import 'sales_theme.dart';

const _width = 1080;
const _inset = 60.0;

String? assortmentExpiryText(AssortmentShareRead card) {
  final instant = DateTime.tryParse(card.expiresAt);
  if (instant == null) return null;
  final chinaTime = instant.toUtc().add(const Duration(hours: 8));
  final deadline = chinaTime.toIso8601String().substring(0, 16);
  return '链接有效至 ${deadline.replaceFirst('T', ' ')}';
}

/// Only the published snapshot and its optional public cover belong on the PNG.
Future<Uint8List> renderAssortmentImage(
  AssortmentShareRead card, {
  Uint8List? thumbnail,
}) async {
  final expiry = assortmentExpiryText(card);
  if (expiry == null) throw const FormatException('商品链接有效期无效');
  final qr = QrCode.fromData(
    data: card.url,
    errorCorrectLevel: QrErrorCorrectLevel.M,
  );
  final photo = await _decodeCover(thumbnail);
  ui.Picture? picture;
  ui.Image? image;
  try {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final height = _draw(canvas, card, photo, qr, expiry);
    picture = recorder.endRecording();
    image = await picture.toImage(_width, height);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) throw StateError('无法生成商品分享图片');
    return Uint8List.sublistView(bytes);
  } finally {
    image?.dispose();
    picture?.dispose();
    photo?.dispose();
  }
}

Future<ui.Image?> _decodeCover(Uint8List? bytes) async {
  if (bytes == null || bytes.isEmpty) return null;
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  ui.ImageDescriptor? descriptor;
  ui.Codec? codec;
  try {
    descriptor = await ui.ImageDescriptor.encoded(buffer);
    final wide = descriptor.width >= descriptor.height;
    codec = await descriptor.instantiateCodec(
      targetWidth: wide && descriptor.width > _width ? _width : null,
      targetHeight: !wide && descriptor.height > _width ? _width : null,
    );
    return (await codec.getNextFrame()).image;
  } on Exception {
    // An unreadable cover must not block sharing the original QR code.
    return null;
  } finally {
    codec?.dispose();
    descriptor?.dispose();
    buffer.dispose();
  }
}

int _draw(
  Canvas canvas,
  AssortmentShareRead card,
  ui.Image? photo,
  QrCode qr,
  String expiry,
) {
  var y = 60.0;
  void text(
    String value,
    double size,
    Color color, {
    FontWeight weight = FontWeight.w400,
  }) {
    const contentWidth = _width - 2 * _inset;
    final style = TextStyle(
      fontFamily: 'Noto Sans SC',
      fontSize: size,
      fontWeight: weight,
      height: 1.35,
      color: color,
    );
    final painter = TextPainter(
      text: TextSpan(text: value, style: style),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 5,
      ellipsis: '…',
    )..layout(minWidth: contentWidth, maxWidth: contentWidth);
    // Keep each group of colors, sizes or prices together if they wrap.
    if (value.contains(' · ') && painter.computeLineMetrics().length > 1) {
      painter.text = TextSpan(
        text: value.replaceAll(' · ', '\n'),
        style: style,
      );
      painter.layout(minWidth: contentWidth, maxWidth: contentWidth);
    }
    painter.paint(canvas, Offset(_inset, y));
    y += painter.height;
    painter.dispose();
  }

  canvas.drawColor(salesPrimary, BlendMode.src);
  const prefix = '$brandName · ';
  var title = card.title;
  if (title.startsWith(prefix)) {
    text(brandName, 38, salesRailForeground, weight: FontWeight.w500);
    y += 14;
    title = title.substring(prefix.length);
  }
  text(title, 60, salesPaper, weight: FontWeight.w700);

  // The web preview can end with an instruction to tap a link. On an image
  // the recipient needs to long-press the QR code instead.
  final description = card.description.trim().replaceFirst(
    RegExp(r'(^| · )点击查看(款式和色码|款式详情|生产资料)$'),
    '',
  );
  if (description.isNotEmpty) {
    y += 20;
    text(description, 40, salesRailForeground);
  }
  y += 60;
  if (photo != null) {
    final frame = Rect.fromLTWH(0, y, _width.toDouble(), 600);
    canvas.drawRect(frame, Paint()..color = salesTableHeader);
    paintImage(canvas: canvas, rect: frame, image: photo, fit: BoxFit.contain);
    y += frame.height;
  }

  // Fit whole-pixel modules and at least four white modules on every edge.
  final box = photo == null ? 744 : 600;
  final step = box ~/ (qr.moduleCount + 8);
  final side = qr.moduleCount * step;
  canvas.drawRect(
    Rect.fromLTWH(0, y, _width.toDouble(), box + 240),
    Paint()..color = salesPaper,
  );
  canvas.save();
  canvas.translate(
    ((_width - side) / 2).floorToDouble(),
    y + 20 + ((box - side) ~/ 2),
  );
  QrPainter.withQr(
    qr: qr,
    gapless: true,
  ).paint(canvas, Size.square(side.toDouble()));
  canvas.restore();
  y += box + 20;
  text(
    card.shareTemplate == ShareTemplate.production
        ? '长按识别二维码查看生产资料'
        : '长按识别二维码查看商品',
    48,
    salesPrimary,
    weight: FontWeight.w600,
  );
  y += 14;
  text(expiry, 36, salesMuted);
  return (y + 60).ceil();
}
