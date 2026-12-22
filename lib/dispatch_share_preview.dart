import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api.dart';
import 'dispatch_share_data.dart';
import 'dispatch_share_image.dart';
import 'dispatch_share_xlsx.dart';
import 'document_share_data.dart';
import 'document_share_photos.dart';
import 'sales_theme.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

const _channel = MethodChannel('garment_erp/document_share');

Uint8List _encodeWorkbook((DispatchShareData, Map<int, Uint8List>) input) =>
    buildDispatchWorkbook(input.$1, input.$2);

Future<void> showDispatchSharePreview(
  BuildContext context, {
  required DispatchShareData data,
  required ErpApi api,
  required String token,
}) => showTabletPageDialog<void>(
  context,
  width: 900,
  height: 460,
  barrierDismissible: false,
  builder: (_) => _DispatchSharePreview(data: data, api: api, token: token),
);

class _DispatchSharePreview extends StatefulWidget {
  const _DispatchSharePreview({
    required this.data,
    required this.api,
    required this.token,
  });

  final DispatchShareData data;
  final ErpApi api;
  final String token;

  @override
  State<_DispatchSharePreview> createState() => _DispatchSharePreviewState();
}

class _DispatchSharePreviewState extends State<_DispatchSharePreview> {
  Map<int, Uint8List>? _photos;
  String? _generating;
  bool get _sharing => _generating != null;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPhotos();
  }

  Future<void> _loadPhotos() async {
    final byStyle = <int, ShareItem>{};
    for (final row in widget.data.rows) {
      if (row.line.styleId case final id?) {
        byStyle.putIfAbsent(
          id,
          () => ShareItem(
            title: row.line.styleCode,
            styleId: id,
            quantityText: '',
          ),
        );
      }
    }
    final loader = SharePhotoLoader(widget.api, widget.token);
    final bytesByStyle = <int, Uint8List>{};
    try {
      final images = await loader.loadPage(byStyle.values);
      for (final entry in images.entries) {
        if (!mounted) return;
        try {
          bytesByStyle[entry.key.styleId!] = await _thumbnail(entry.value);
        } on Exception {
          // Keep the row available if this thumbnail cannot be encoded.
        }
      }
    } finally {
      loader.dispose();
    }
    if (!mounted) return;
    setState(() {
      _photos = {
        for (final row in widget.data.rows)
          row.line.orderLineId: ?bytesByStyle[row.line.styleId],
      };
    });
  }

  static Future<Uint8List> _thumbnail(ui.Image image) async {
    const side = 136;
    final source = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    final square = Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble());
    final fit = applyBoxFit(BoxFit.contain, source.size, square.size);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawImageRect(
      image,
      source,
      Alignment.center.inscribe(fit.destination, square),
      Paint()..filterQuality = FilterQuality.medium,
    );
    final picture = recorder.endRecording();
    try {
      final thumb = await picture.toImage(side, side);
      try {
        final data = await thumb.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) throw const FormatException('无法读取款式缩略图');
        return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } finally {
        thumb.dispose();
      }
    } finally {
      picture.dispose();
    }
  }

  Future<void> _share({required bool images}) async {
    final photos = _photos;
    if (_sharing || photos == null) return;
    final data = widget.data;
    setState(() {
      _generating = images ? '图片' : 'Excel';
      _error = null;
    });
    try {
      if (images) {
        final pages = await renderDispatchShareImages(data, photos);
        if (!mounted) return;
        await _channel.invokeMethod<void>('shareOutstandingImages', {
          'pages': pages,
        });
      } else {
        final bytes = await compute(_encodeWorkbook, (data, photos));
        if (!mounted) return;
        await _channel.invokeMethod<void>('shareWorkbook', {
          'name': data.fileName(DateTime.now()),
          'bytes': bytes,
        });
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is PlatformException
              ? error.message ?? '无法打开系统分享，请重试。'
              : '${images ? '图片' : 'Excel'}生成失败，请重试。',
        );
      }
    } finally {
      if (mounted) setState(() => _generating = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final photos = _photos;
    final missing = data.rows.length - (photos?.length ?? 0);
    final colors = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_sharing,
      child: TabletEscapeScope(
        onEscape: () => Navigator.maybePop(context),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                data.title,
                style: Theme.of(context).textTheme.titleLarge,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                '本页已选 ${data.rows.length} 行 · 订货 ${data.ordered} 件 · 未发 ${data.pending} 件 · 已加入配货 ${data.packed} 件',
              ),
              Text(
                '明细查询时间 ${data.queriedText}',
                style: const TextStyle(color: salesMuted),
              ),
              if (data.needsReview)
                Text(
                  '有明细的已加入配货数超过未发数，请核对。',
                  style: TextStyle(color: colors.error),
                ),
              if (photos == null)
                const Text('正在读取款图…')
              else if (missing > 0)
                Text('$missing 行无可用款图，附件会保留这些明细。'),
              const SizedBox(height: 8),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, bounds) => SingleChildScrollView(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(minWidth: bounds.maxWidth),
                        child: DataTable(
                          horizontalMargin: 10,
                          columnSpacing: 13,
                          dataRowMinHeight: 42,
                          dataRowMaxHeight: 48,
                          headingRowHeight: 36,
                          headingRowColor: const WidgetStatePropertyAll(
                            salesTableHeader,
                          ),
                          columns: [
                            for (final (position, name)
                                in DispatchShareData.columns.indexed)
                              DataColumn(
                                label: Text(name),
                                numeric: position >= 6,
                              ),
                          ],
                          rows: [
                            for (final row in data.rows)
                              DataRow(
                                cells: [
                                  for (final (position, value)
                                      in data
                                          .values(
                                            row,
                                            hasPhoto:
                                                photos?.containsKey(
                                                  row.line.orderLineId,
                                                ) ??
                                                false,
                                          )
                                          .indexed)
                                    DataCell(
                                      position == 1 &&
                                              photos?[row.line.orderLineId] !=
                                                  null
                                          ? Image.memory(
                                              photos![row.line.orderLineId]!,
                                              width: 38,
                                              height: 38,
                                            )
                                          : Text('$value'),
                                    ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (_error case final error?)
                Text(error, style: TextStyle(color: colors.error)),
              const Divider(height: 12),
              Wrap(
                alignment: WrapAlignment.end,
                spacing: 8,
                runSpacing: 4,
                children: [
                  TabletAction(
                    '取消',
                    onPressed: _sharing ? null : () => Navigator.pop(context),
                  ),
                  TabletAction(
                    _generating == '图片' ? '正在生成图片…' : '分享图片',
                    onPressed: _sharing || photos == null
                        ? null
                        : () => _share(images: true),
                  ),
                  TabletAction(
                    _generating == 'Excel' ? '正在生成 Excel…' : '分享 Excel',
                    primary: true,
                    onPressed: _sharing || photos == null
                        ? null
                        : () => _share(images: false),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
