import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'api.dart';
import 'generated/api_schema.dart';
import 'sales_theme.dart';

bool canPreview(ReportRead file) =>
    file.mime == 'application/pdf' || file.mime.startsWith('image/');

class ReportPreview extends StatefulWidget {
  const ReportPreview({super.key, required this.file, required this.load});
  final ReportRead file;
  final Future<Uint8List> Function() load;
  @override
  State<ReportPreview> createState() => _ReportPreviewState();
}

class _ReportPreviewState extends State<ReportPreview> {
  static const channel = MethodChannel('garment_erp/report_preview');
  final id = newRequestKey();
  int page = 0;
  int count = 0;
  bool fitPage = false;
  bool busy = false;
  String? error;
  Uint8List? image;
  bool get pdf => widget.file.mime == 'application/pdf';

  @override
  void initState() {
    super.initState();
    render(0);
  }

  Future<void> render(int index) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
      page = index;
      image = null;
    });
    try {
      Uint8List? bytes;
      if (count == 0) {
        bytes = await widget.load();
        if (!mounted) return;
        if (pdf) {
          count =
              await channel.invokeMethod<int>('open', {
                'id': id,
                'data': bytes,
              }) ??
              0;
          if (!mounted) return;
          if (count < 1) throw const FormatException();
        }
      }
      if (pdf) {
        bytes = await channel.invokeMethod<Uint8List>('page', {
          'id': id,
          'page': index,
        });
      }
      if (bytes == null || bytes.isEmpty) throw const FormatException();
      if (mounted) setState(() => image = bytes);
    } catch (e) {
      if (mounted) setState(() => error = requestFailure(e, '附件无法预览，请重试。'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    if (pdf) channel.invokeMethod<void>('close', {'id': id}).ignore();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (pdf && count > 0)
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: '上一页',
              onPressed: busy || page == 0 ? null : () => render(page - 1),
              icon: const Icon(Icons.chevron_left),
            ),
            Text('${page + 1} / $count'),
            IconButton(
              tooltip: '下一页',
              onPressed: busy || page + 1 >= count
                  ? null
                  : () => render(page + 1),
              icon: const Icon(Icons.chevron_right),
            ),
            const SizedBox(width: 12),
            TextButton.icon(
              onPressed: () => setState(() => fitPage = !fitPage),
              icon: const Icon(Icons.fit_screen),
              label: Text(fitPage ? '适合宽度' : '整页显示'),
            ),
          ],
        ),
      Expanded(
        child: Center(
          child: busy
              ? const CircularProgressIndicator()
              : error != null
              ? TextButton(
                  onPressed: () => render(page),
                  child: Text(
                    '$error 点击重试',
                    style: const TextStyle(color: salesErrorInk),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, box) {
                    final full = fitPage || !pdf;
                    return InteractiveViewer(
                      key: ValueKey((page, full)),
                      constrained: full,
                      maxScale: 6,
                      child: Image.memory(
                        image!,
                        width: box.maxWidth,
                        height: full ? box.maxHeight : null,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                        errorBuilder: (_, error, stack) =>
                            const Center(child: Text('图片无法读取。')),
                      ),
                    );
                  },
                ),
        ),
      ),
    ],
  );
}
