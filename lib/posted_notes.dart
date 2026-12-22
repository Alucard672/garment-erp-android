import 'package:flutter/material.dart';

import 'tablet_filter_panel.dart';
import 'tablet_dialog.dart';

import 'api.dart';
import 'record_pages.dart';

Future<bool> editPostedNotes(
  BuildContext context, {
  required ErpApi api,
  required String token,
  required String path,
  required String code,
  required String previousNotes,
}) async {
  return await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _NotesDialog(
          api: api,
          token: token,
          path: path,
          code: code,
          previous: previousNotes,
        ),
      ) ??
      false;
}

class _NotesDialog extends StatefulWidget {
  const _NotesDialog({
    required this.api,
    required this.token,
    required this.path,
    required this.code,
    required this.previous,
  });
  final ErpApi api;
  final String token, path, code, previous;
  @override
  State<_NotesDialog> createState() => _NotesDialogState();
}

class _NotesDialogState extends State<_NotesDialog> {
  late final _controller = TextEditingController(text: widget.previous);
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.api.documentRequest(
        widget.token,
        '${widget.path}notes/',
        method: 'PATCH',
        body: {'previous_notes': widget.previous, 'notes': _controller.text},
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = requestFailure(error, '备注保存失败，请重试。');
          _saving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => TabletFormExitGuard(
    dirty: _controller.text != widget.previous,
    saving: _saving,
    child: TabletDialog(
      title: Text('修改备注 · ${widget.code}'),
      content: SizedBox(
        width: 420,
        child: TextField(
          controller: _controller,
          enabled: !_saving,
          onChanged: (_) => setState(() {}),
          maxLines: 3,
          maxLength: 1000,
          decoration: InputDecoration(
            labelText: '整单备注',
            errorText: _error,
            errorMaxLines: 3,
          ),
        ),
      ),
      actions: [
        TabletAction(
          '取消',
          onPressed: _saving ? null : () => Navigator.maybePop(context, false),
        ),
        TabletAction(
          _saving ? '保存中' : '保存',
          primary: true,
          onPressed: _saving ? null : _save,
        ),
      ],
    ),
  );
}

class PostedDocumentActions extends StatelessWidget {
  const PostedDocumentActions({
    super.key,
    required this.api,
    required this.token,
    required this.path,
    required this.code,
    required this.previousNotes,
    required this.canEdit,
    required this.onPressed,
  });
  final ErpApi api;
  final String token, path, code;
  final String? previousNotes;
  final bool? canEdit;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    if (canEdit != true) {
      return SalesRecordAction(label: '详情', onPressed: onPressed);
    }
    return PopupMenuButton<String>(
      tooltip: '单据操作',
      child: const Padding(
        padding: EdgeInsets.symmetric(vertical: 6),
        child: Text('操作 ▾'),
      ),
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'detail', child: Text('详情')),
        PopupMenuItem(value: 'notes', child: Text('修改备注')),
      ],
      onSelected: (choice) async {
        if (choice == 'detail') {
          onPressed();
          return;
        }
        final saved = await editPostedNotes(
          context,
          api: api,
          token: token,
          path: path,
          code: code,
          previousNotes: previousNotes ?? '',
        );
        if (context.mounted && saved) RecordList.refreshAt(context);
      },
    );
  }
}
