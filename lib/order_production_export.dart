import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api.dart';
import 'generated/api_schema.dart';
import 'order_production_sheet.dart';
import 'sales_theme.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

const _exportChannel = MethodChannel('garment_erp/production_image_export');

class OrderProductionExportButton extends StatelessWidget {
  const OrderProductionExportButton({
    super.key,
    required this.api,
    required this.token,
    required this.order,
  });

  final ErpApi api;
  final String token;
  final OrderRead order;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => showTabletPageDialog<void>(
        context,
        builder: (_) => _ProductionExport(api: api, token: token, order: order),
      ),
      icon: const Icon(Icons.download_outlined, size: 17),
      label: const Text('导出工艺单'),
    );
  }
}

class _ProductionExport extends StatefulWidget {
  const _ProductionExport({
    required this.api,
    required this.token,
    required this.order,
  });

  final ErpApi api;
  final String token;
  final OrderRead order;

  @override
  State<_ProductionExport> createState() => _ProductionExportState();
}

class _ProductionExportState extends State<_ProductionExport> {
  late Future<OrderRead> _order = _loadOrder();
  Future<List<Uint8List>>? _images;
  int _style = 0;
  int _page = 0;
  bool _saving = false;
  String? _saveMessage;
  bool _saveError = false;

  Future<OrderRead> _loadOrder() async {
    final order = await widget.api.order(widget.token, widget.order.id);
    if (OrderProductionStyle.fromOrder(order).isEmpty) {
      throw const ApiFailure(400, '这张订单没有可导出的有效成衣明细。');
    }
    return order;
  }

  Future<List<Uint8List>> _render(
    OrderRead order,
    OrderProductionStyle style,
  ) async {
    final id = style.id;
    StyleDetail? detail;
    if (id != null) {
      try {
        detail = await widget.api.style(widget.token, id);
      } on ApiFailure catch (error) {
        if (error.status != 404) rethrow;
      }
    }
    final spec = detail?.specification;
    final photo =
        id != null &&
            (spec?.hasStyleImage == true || detail?.hasStyleImage == true)
        ? await widget.api.styleImage(widget.token, id, kind: 'style_image')
        : null;
    return OrderProductionSheet(
      order: order,
      style: style,
      specification: spec,
      photo: photo,
    ).render();
  }

  Future<void> _save(
    OrderRead order,
    OrderProductionStyle style,
    List<Uint8List> images,
  ) async {
    if (_saving) return;
    final page = _page;
    setState(() {
      _saving = true;
      _saveMessage = null;
    });
    final filename = [
      '工艺单',
      order.code,
      style.code,
      if (images.length > 1) '${page + 1}',
    ].join('-').replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_');
    try {
      final saved = await _exportChannel.invokeMethod<bool>('savePng', {
        'name': '$filename.png',
        'bytes': images[page],
      });
      if (mounted && saved == true) {
        setState(() {
          _saveError = false;
          _saveMessage = '已保存 PNG 图片';
        });
      }
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() {
          _saveError = true;
          _saveMessage = error.message ?? '保存失败，请重试。';
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _openOrder(OrderRead order) {
    final styles = OrderProductionStyle.fromOrder(order);
    final style = styles[_style];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (styles.length > 1)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: DropdownButton<int>(
              isExpanded: true,
              value: _style,
              onChanged: _saving
                  ? null
                  : (index) {
                      if (index == null || index == _style) return;
                      setState(() {
                        _style = index;
                        _page = 0;
                        _images = null;
                        _saveMessage = null;
                      });
                    },
              items: [
                for (final (index, entry) in styles.indexed)
                  DropdownMenuItem(
                    value: index,
                    child: Text(
                      '${entry.code} · ${entry.name}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          ),
        Expanded(
          child: FutureBuilder<List<Uint8List>>(
            key: ValueKey(_style),
            future: _images ??= _render(order, style),
            builder: (context, state) {
              if (state.connectionState != ConnectionState.done) {
                return const Center(
                  child: CircularProgressIndicator(semanticsLabel: '正在生成工艺单'),
                );
              }
              if (state.hasError) {
                return _ExportError(
                  message: requestFailure(state.error!, '无法生成工艺单，请重试。'),
                  retry: () => setState(() => _images = null),
                );
              }
              final pages = state.requireData;
              return Column(
                children: [
                  Expanded(
                    child: Container(
                      margin: const EdgeInsets.symmetric(horizontal: 14),
                      color: salesCanvas,
                      child: Center(
                        child: InteractiveViewer(
                          key: ValueKey((_style, _page)),
                          maxScale: 5,
                          child: Image.memory(
                            pages[_page],
                            semanticLabel: '${style.code} 尺寸工艺单',
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      spacing: 8,
                      children: [
                        if (pages.length > 1) ...[
                          IconButton(
                            tooltip: '上一页',
                            onPressed: _saving || _page == 0
                                ? null
                                : () => setState(() {
                                    _page--;
                                    _saveMessage = null;
                                  }),
                            icon: const Icon(Icons.chevron_left),
                          ),
                          Text('${_page + 1} / ${pages.length}'),
                          IconButton(
                            tooltip: '下一页',
                            onPressed: _saving || _page + 1 == pages.length
                                ? null
                                : () => setState(() {
                                    _page++;
                                    _saveMessage = null;
                                  }),
                            icon: const Icon(Icons.chevron_right),
                          ),
                        ],
                        Expanded(
                          child: _saveMessage == null
                              ? const SizedBox.shrink()
                              : Text(
                                  _saveMessage!,
                                  style: TextStyle(
                                    color: _saveError
                                        ? Theme.of(context).colorScheme.error
                                        : salesPrimary,
                                  ),
                                ),
                        ),
                        TabletAction(
                          _saving ? '正在保存…' : '保存 PNG',
                          primary: true,
                          onPressed: _saving
                              ? null
                              : () => _save(order, style, pages),
                          icon: Icons.save_alt,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '工艺单预览 · ${widget.order.code}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              TabletCloseButton(
                onPressed: _saving ? null : () => Navigator.pop(context),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<OrderRead>(
            future: _order,
            builder: (context, state) {
              if (state.connectionState != ConnectionState.done) {
                return const Center(
                  child: CircularProgressIndicator(semanticsLabel: '正在读取订单'),
                );
              }
              if (state.hasError) {
                return _ExportError(
                  message: requestFailure(state.error!, '无法读取订单，请重试。'),
                  retry: () => setState(() => _order = _loadOrder()),
                );
              }
              return _openOrder(state.requireData);
            },
          ),
        ),
      ],
    ),
  );
}

class _ExportError extends StatelessWidget {
  const _ExportError({required this.message, required this.retry});

  final String message;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(message, textAlign: TextAlign.center),
        TabletAction('重试', onPressed: retry),
      ],
    ),
  );
}
