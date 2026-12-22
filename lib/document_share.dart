import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

const _shareChannel = MethodChannel('garment_erp/document_share');

/// Opens WeChat, then lets the employee confirm what they sent on returning.
Future<bool> shareDocumentToWechat(
  BuildContext context, {
  required ErpApi api,
  required String token,
  required String documentPath,
  required String code,
  required List<Uint8List> pages,
}) async {
  try {
    await _shareChannel.invokeMethod<void>('sendImages', {'pages': pages});
  } on PlatformException catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message ?? '无法打开微信，请稍后重试。')));
    }
    return false;
  }
  if (!context.mounted) return false;
  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _ConfirmShare(
          code: code,
          save: () => api.documentRequest(
            token,
            Uri.parse(documentPath).resolve('confirm-share/').path,
            method: 'POST',
          ),
        ),
      ) ??
      false;
}

class _ConfirmShare extends StatefulWidget {
  const _ConfirmShare({required this.code, required this.save});

  final String code;
  final Future<void> Function() save;

  @override
  State<_ConfirmShare> createState() => _ConfirmShareState();
}

class _ConfirmShareState extends State<_ConfirmShare> {
  bool busy = false;
  String? errorMessage;

  Future<void> _confirm() async {
    if (busy) return;
    setState(() {
      busy = true;
      errorMessage = null;
    });
    try {
      await widget.save();
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        busy = false;
        errorMessage = requestFailure(error, '分享状态保存失败，请重试。');
      });
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy,
    child: TabletDialog(
      title: const Text('确认微信分享'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('已在微信发送单据 ${widget.code} 的图片吗？'),
          if (errorMessage case final message?)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                message,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
      actions: [
        TabletAction(
          '未发送',
          onPressed: busy ? null : () => Navigator.pop(context, false),
        ),
        TabletAction(
          busy ? '正在保存' : '已发送',
          primary: true,
          onPressed: busy ? null : _confirm,
        ),
      ],
    ),
  );
}
