import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'api.dart';
import 'document_share_data.dart';
import 'generated/api_schema.dart';

/// One loader belongs to one export and one signed-in employee.
class SharePhotoLoader {
  SharePhotoLoader(this._api, this._token);

  final ErpApi _api;
  final String _token;
  final _idsByCode = <String, int?>{};
  final _missingPhotos = <int>{};
  final _pageImages = <int, ui.Image>{};

  /// The returned images are borrowed until the next page loads or [dispose].
  Future<Map<ShareItem, ui.Image>> loadPage(Iterable<ShareItem> items) async {
    final page = items.toList();
    for (final item in page) {
      if (item.styleId != null && item.styleCode.isNotEmpty) {
        _idsByCode[item.styleCode] = item.styleId;
      }
    }
    final unknownCodes = {
      for (final item in page)
        if (item.styleId == null &&
            item.styleCode.isNotEmpty &&
            !_idsByCode.containsKey(item.styleCode))
          item.styleCode,
    };
    await _parallelFor(unknownCodes, (code) async {
      _idsByCode[code] = await _findStyle(code);
    });

    final ids = <ShareItem, int>{
      for (final item in page)
        item: ?(item.styleId ?? _idsByCode[item.styleCode]),
    };
    final needed = ids.values.toSet();
    _pageImages.removeWhere((id, image) {
      if (needed.contains(id)) return false;
      image.dispose();
      return true;
    });
    await _parallelFor(
      needed.where(
        (id) => !_pageImages.containsKey(id) && !_missingPhotos.contains(id),
      ),
      (id) async {
        final photo = await _photo(id);
        if (photo == null) {
          _missingPhotos.add(id);
        } else {
          _pageImages[id] = photo;
        }
      },
    );
    return {
      for (final entry in ids.entries) entry.key: ?_pageImages[entry.value],
    };
  }

  Future<int?> _findStyle(String code) async {
    try {
      for (var page = 1; ; page++) {
        final result = await _api.list(
          token: _token,
          path: ApiPath.stylesCatalogList,
          decode: StyleCatalogRead.fromJson,
          search: code,
          query: const {
            'status': 'all',
            'has_image': 'true',
            'sales_only': 'true',
          },
          page: page,
        );
        for (final style in result.items) {
          if (style.code == code) return style.hasStyleImage ? style.id : null;
        }
        if (!result.hasNext) return null;
      }
    } on Exception {
      return null;
    }
  }

  Future<ui.Image?> _photo(int id) async {
    try {
      final bytes = await _api.styleImage(
        _token,
        id,
        kind: 'style_image',
        thumbnail: true,
      );
      return bytes == null || bytes.isEmpty ? null : await _decode(bytes);
    } on Exception {
      return null;
    }
  }

  static Future<ui.Image> _decode(Uint8List bytes) async {
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    try {
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      // Older servers can return an original for a thumbnail request.
      final scale = math.min(
        1.0,
        160 / math.max(descriptor.width, descriptor.height),
      );
      codec = await descriptor.instantiateCodec(
        targetWidth: math.max(1, (descriptor.width * scale).round()),
        targetHeight: math.max(1, (descriptor.height * scale).round()),
      );
      return (await codec.getNextFrame()).image;
    } finally {
      codec?.dispose();
      descriptor?.dispose();
      buffer.dispose();
    }
  }

  void dispose() {
    for (final image in _pageImages.values) {
      image.dispose();
    }
    _pageImages.clear();
    _missingPhotos.clear();
    _idsByCode.clear();
  }
}

Future<void> _parallelFor<T>(
  Iterable<T> items,
  Future<void> Function(T) run,
) async {
  final pending = items.toList();
  final iterator = pending.iterator;
  Future<void> worker() async {
    while (iterator.moveNext()) {
      await run(iterator.current);
    }
  }

  await Future.wait(
    List.generate(math.min(4, pending.length), (_) => worker()),
  );
}
