import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api.dart';
import 'document_share.dart';
import 'document_share_data.dart';
import 'document_share_photos.dart';
import 'document_share_renderer.dart';
import 'generated/api_schema.dart';
import 'sales_theme.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

export 'document_share_data.dart';
export 'document_share_renderer.dart';

class DocumentShareButton extends StatefulWidget {
  const DocumentShareButton({
    super.key,
    required this.api,
    required this.token,
    required this.document,
    this.onShared,
  });
  final ErpApi api;
  final String token;
  final Object document;
  final VoidCallback? onShared;

  @override
  State<DocumentShareButton> createState() => _DocumentShareButtonState();
}

class _DocumentShareButtonState extends State<DocumentShareButton> {
  bool busy = false;

  Future<void> open({bool printing = false}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final source = widget.document;
      final document = source is OrderRead
          ? await widget.api.order(widget.token, source.id)
          : source;
      final sheet = ShareSheet.fromDocument(document, printing: printing);
      final photos = SharePhotoLoader(widget.api, widget.token);
      final List<Uint8List> pages;
      try {
        pages = await sheet.render(loadPhotos: photos.loadPage);
      } finally {
        photos.dispose();
      }
      if (!mounted) return;
      if (printing) {
        await const MethodChannel(
          'garment_erp/document_print',
        ).invokeMethod<void>('print', {'code': sheet.code, 'pages': pages});
        return;
      }
      final accepted = await showTabletPageDialog<bool>(
        context,
        width: 800,
        height: 670,
        builder: (_) => _SharePreview(pages: pages, code: sheet.code),
      );
      if (!mounted || accepted != true) return;
      final shared = await shareDocumentToWechat(
        context,
        api: widget.api,
        token: widget.token,
        documentPath: sheet.path,
        code: sheet.code,
        pages: pages,
      );
      if (mounted && shared) widget.onShared?.call();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              requestFailure(
                error,
                printing ? '未能打开打印，请重试。' : '未能生成或发送单据图片，请重试。',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 4,
    children: [
      if (documentCustomerCode(widget.document)?.isNotEmpty == true)
        OutlinedButton.icon(
          onPressed: busy ? null : () => open(printing: true),
          icon: const Icon(Icons.print_outlined, size: 17),
          label: const Text('打印'),
        ),
      if (widget.document is! OrderRead)
        OutlinedButton.icon(
          onPressed: busy ? null : open,
          icon: const Icon(Icons.share_outlined, size: 17),
          label: Text(busy ? '处理中…' : '微信分享'),
        ),
    ],
  );
}

class _SharePreview extends StatefulWidget {
  const _SharePreview({required this.pages, required this.code});
  final List<Uint8List> pages;
  final String code;
  @override
  State<_SharePreview> createState() => _SharePreviewState();
}

class _SharePreviewState extends State<_SharePreview> {
  int page = 0;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '分享预览 · ${widget.code}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            TabletCloseButton(onPressed: () => Navigator.pop(context, false)),
          ],
        ),
      ),
      Expanded(
        child: ColoredBox(
          color: salesCanvas,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: InteractiveViewer(
                key: ValueKey(page),
                maxScale: 5,
                child: Image.memory(
                  widget.pages[page],
                  fit: BoxFit.contain,
                  semanticLabel:
                      '单据图片，第 ${page + 1} 页，共 ${widget.pages.length} 页',
                ),
              ),
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Row(
          children: [
            if (widget.pages.length > 1)
              IconButton(
                tooltip: '上一页',
                icon: const Icon(Icons.chevron_left),
                onPressed: page > 0 ? () => setState(() => page--) : null,
              ),
            Text('${page + 1} / ${widget.pages.length}'),
            if (widget.pages.length > 1)
              IconButton(
                tooltip: '下一页',
                icon: const Icon(Icons.chevron_right),
                onPressed: page < widget.pages.length - 1
                    ? () => setState(() => page++)
                    : null,
              ),
            const Spacer(),
            TabletAction(
              '发送到微信',
              primary: true,
              onPressed: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    ],
  );
}
