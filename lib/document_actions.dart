import 'package:flutter/material.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart' as td;
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

import 'api.dart';
import 'document_share_image.dart';
import 'main.dart' show openSalesDocumentEdit, openSalesCopy;
import 'sale_revision.dart';
import 'document_entry.dart';
import 'document_origin.dart';
import 'generated/api_schema.dart';
import 'record_pages.dart';
import 'posted_notes.dart';
import 'sales_theme.dart';

Widget documentNumber(DocumentOrigin source) {
  final changedOrder = source.record is OrderRead && source.isModified;
  final status = [
    if (source.isVoid) '已停用',
    if (source.isModified && !(changedOrder && source.isVoid)) '已修改',
  ];
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (changedOrder)
        Text(
          source.code,
          semanticsLabel: '${source.code}，已修改',
          style: salesTableCellStyle.copyWith(
            color: source.isVoid ? salesErrorInk : salesPrimary,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        )
      else
        SalesRecordText(source.code, emphasized: true),
      if (status.isNotEmpty) DocumentStatusTag(status.join(' · ')),
    ],
  );
}

class DocumentDetailActions extends StatelessWidget {
  const DocumentDetailActions({
    super.key,
    this.destructive,
    required this.children,
  });

  final TabletAction? destructive;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (destructive case final action?) ...[
        action,
        const SizedBox(width: 16),
      ],
      Expanded(
        child: Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 4,
          children: children,
        ),
      ),
    ],
  );
}

class DocumentActions extends StatefulWidget {
  const DocumentActions({
    super.key,
    required this.api,
    required this.employee,
    required this.source,
    required this.primaryAction,
    this.inDetail = false,
    this.extraDetailAction,
    this.onChanged,
  });
  final ErpApi api;
  final LoginResult employee;
  final DocumentOrigin source;
  final bool inDetail;
  final Widget? extraDetailAction;
  final VoidCallback? onChanged;
  final SalesRecordAction primaryAction;

  @override
  State<DocumentActions> createState() => _DocumentActionsState();
}

enum _Action { primary, edit, cancel, copy, notes }

class _DocumentActionsState extends State<DocumentActions> {
  bool _busy = false;
  void _saved() {
    if (widget.inDetail) {
      widget.onChanged?.call();
      Navigator.of(context).maybePop();
    } else {
      RecordList.refreshAt(context);
    }
  }

  Future<DocumentOrigin> _editingSource(
    DocumentOrigin source,
    _Action action,
  ) async {
    if (widget.inDetail ||
        source.record is ReturnRequestRead ||
        (source.record is OrderRead && action == _Action.copy)) {
      return source;
    }
    final data = await widget.api.documentRequest(
      widget.employee.token,
      source.updatePath,
    );
    final complete = switch (source.record) {
      OrderRead() => DocumentOrigin.order(OrderRead.fromJson(data)),
      PurchaseOrderRead() => DocumentOrigin.purchase(
        PurchaseOrderRead.fromJson(data),
      ),
      ReceiptRead() => DocumentOrigin.receipt(ReceiptRead.fromJson(data)),
      _ => throw StateError('Unknown document'),
    };
    if (action == _Action.edit &&
        source.revision != null &&
        complete.revision != source.revision) {
      throw const ApiFailure(409, '单据已变更，请刷新列表后重新打开。');
    }
    return complete;
  }

  Future<void> _act(_Action action) async {
    if (_busy) return;
    if (action == _Action.primary) {
      widget.primaryAction.onPressed();
      return;
    }
    final source = widget.source;
    setState(() => _busy = true);
    try {
      if (action == _Action.notes) {
        final saved = await editPostedNotes(
          context,
          api: widget.api,
          token: widget.employee.token,
          path: source.updatePath,
          code: source.code,
          previousNotes: source.record.notes ?? '',
        );
        if (mounted && saved) _saved();
        return;
      }
      if (action == _Action.cancel) {
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialog) => TabletDialog(
            title: Text('停用${source.label}'),
            content: Text('确认停用 ${source.code}？单据将保留在列表中。'),
            actions: [
              td.TButton(
                style: tabletButtonStyle,
                variant: td.TButtonVariant.text,
                colorPreset: td.TButtonColorPreset.primary,
                size: td.TButtonSize.small,
                onPressed: () => Navigator.pop(dialog),
                child: const Text('取消'),
              ),
              td.TButton(
                style: tabletButtonStyle,
                colorPreset: td.TButtonColorPreset.danger,
                size: td.TButtonSize.small,
                onPressed: () => Navigator.pop(dialog, true),
                child: const Text('确认停用'),
              ),
            ],
          ),
        );
        if (confirmed != true || !mounted) return;
        await widget.api.documentRequest(
          widget.employee.token,
          source.voidPath,
          method: 'POST',
          body: {'revision': ?source.revision},
        );
      } else {
        final editing = await _editingSource(source, action);
        if (!mounted) return;
        final kind = switch (editing.record) {
          OrderRead() => DocumentKind.order,
          ReceiptRead() => DocumentKind.receipt,
          PurchaseOrderRead() => DocumentKind.purchase,
          ReturnRequestRead() => DocumentKind.returnRequest,
          _ => throw StateError('Unknown document'),
        };
        final Future<bool?> result;
        if (editing.record case final OrderRead order) {
          result = action == _Action.copy
              ? openSalesCopy(
                  context,
                  widget.api,
                  widget.employee,
                  source: order,
                )
              : openSalesDocumentEdit<bool>(
                  context,
                  widget.api,
                  widget.employee,
                  SalesDocumentEdit.order(order),
                );
        } else {
          result = openDocumentEntry(
            context,
            kind: kind,
            api: widget.api,
            employee: widget.employee,
            source: editing,
            copy: action == _Action.copy,
          );
        }
        if (await result != true) return;
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(switch (action) {
              _Action.cancel => '已停用 ${source.code}',
              _Action.copy => '新${source.label}已保存',
              _ => '已保存 ${source.code}',
            }),
          ),
        );
        _saved();
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(requestFailure(error, '操作结果暂未确认，请刷新后重试。'))),
        );
        RecordList.refreshAt(context);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final source = widget.source;
    if (widget.inDetail) {
      return DocumentDetailActions(
        destructive: source.canVoid
            ? TabletAction(
                '停用',
                destructive: true,
                onPressed: _busy ? null : () => _act(_Action.cancel),
              )
            : null,
        children: [
          ?widget.extraDetailAction,
          DocumentShareButton(
            api: widget.api,
            token: widget.employee.token,
            document: source.record,
            onShared: widget.onChanged,
          ),
          if (source.canCopy && source.record is OrderRead)
            TabletAction(
              '复制',
              onPressed: _busy ? null : () => _act(_Action.copy),
            ),
          if (source.canEditNotes)
            TabletAction(
              '修改备注',
              primary: !source.canEdit,
              onPressed: _busy ? null : () => _act(_Action.notes),
            ),
          if (source.canEdit)
            TabletAction(
              '编辑',
              primary: true,
              onPressed: _busy ? null : () => _act(_Action.edit),
            ),
        ],
      );
    }
    if (!source.canEdit &&
        !source.canVoid &&
        !source.canCopy &&
        !source.canEditNotes) {
      return widget.primaryAction;
    }
    return PopupMenuButton<_Action>(
      enabled: !_busy,
      tooltip: '${source.code} 单据操作',
      onSelected: _act,
      itemBuilder: (_) => [
        PopupMenuItem(
          value: _Action.primary,
          child: Text(widget.primaryAction.label),
        ),
        if (source.canEditNotes)
          const PopupMenuItem(value: _Action.notes, child: Text('修改备注')),
        if (source.canEdit)
          const PopupMenuItem(value: _Action.edit, child: Text('修改')),
        if (source.canVoid)
          const PopupMenuItem(value: _Action.cancel, child: Text('停用')),
        if (source.canCopy)
          const PopupMenuItem(value: _Action.copy, child: Text('复制开新单')),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          _busy ? '处理中…' : '操作 ▾',
          style: const TextStyle(
            fontSize: TabletUi.tableText,
            color: salesPrimary,
          ),
        ),
      ),
    );
  }
}
