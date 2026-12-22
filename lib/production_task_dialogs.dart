import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api.dart';
import 'generated/api_schema.dart';
import 'record_pages.dart';
import 'sales_theme.dart';
import 'search_picker.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';
import 'wheel_date.dart';

Future<bool> showCreateProductionTask(
  BuildContext context, {
  required ErpApi api,
  required String token,
}) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _CreateTask(api: api, token: token),
    ) ??
    false;

class _CreateTask extends StatefulWidget {
  const _CreateTask({required this.api, required this.token});

  final ErpApi api;
  final String token;

  @override
  State<_CreateTask> createState() => _CreateTaskState();
}

class _CreateTaskState extends State<_CreateTask> {
  final _notes = TextEditingController();
  OrderRead? _order;
  FollowUpWrite? _pending;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _chooseOrder() async {
    final order = await showDialog<OrderRead>(
      context: context,
      builder: (_) => SearchPicker<OrderRead>(
        title: '选择已确认订货单',
        hint: '订货单号 / 客户 / 款号',
        label: (order) => order.code,
        code: (order) => order.customerName,
        load: (search, page) async {
          final data = await widget.api.documentSummaries(
            token: widget.token,
            path: ApiPath.ordersList,
            decode: OrderRead.fromJson,
            search: search,
            page: page,
            query: const {'is_void': 'false'},
          );
          return (items: data.items, hasNext: data.hasNext);
        },
      ),
    );
    if (!mounted || order == null) return;
    setState(() {
      _order = order;
      _error = null;
    });
  }

  Future<void> _save() async {
    final order = _order;
    if (_busy || order == null) return;
    final payload =
        _pending ??
        FollowUpWrite(
          requestKey: newRequestKey(),
          orderId: order.id,
          notes: _notes.text.trim(),
        );
    setState(() {
      _busy = true;
      _error = null;
      _pending = payload;
    });
    try {
      await widget.api.documentRequest(
        widget.token,
        ApiPath.productionFollowUpsCreate,
        method: 'POST',
        body: payload.toJson(),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = requestFailure(error, '任务提交结果未确认，请重试。');
        if (error is ApiFailure &&
            error.status >= 400 &&
            error.status < 500 &&
            error.status != 401) {
          _pending = null;
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: TabletDialog(
      title: const Text('新增跟单任务'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          TabletAction(
            _order == null
                ? '选择订货单'
                : '${_order!.code} · ${_order!.customerName}',
            onPressed: _pending == null ? _chooseOrder : null,
          ),
          TextField(
            controller: _notes,
            readOnly: _pending != null,
            maxLength: 500,
            maxLines: 2,
            decoration: const InputDecoration(labelText: '跟单要求（选填）'),
          ),
          if (_error case final message?)
            Text(message, style: const TextStyle(color: salesErrorInk)),
        ],
      ),
      actions: [
        TabletAction(
          '取消',
          onPressed: _busy ? null : () => Navigator.pop(context),
        ),
        TabletAction(
          _pending == null ? '创建任务' : '重试创建',
          primary: true,
          onPressed: _busy || _order == null ? null : _save,
        ),
      ],
    ),
  );
}

Future<bool> showProductionTask(
  BuildContext context, {
  required ErpApi api,
  required String token,
  required FollowUpDetail detail,
  required bool canComplete,
}) async =>
    await showTabletPageDialog<bool>(
      context,
      width: 760,
      height: 540,
      barrierDismissible: false,
      builder: (_) => _TaskDetail(
        api: api,
        token: token,
        detail: detail,
        canComplete: canComplete,
      ),
    ) ??
    false;

class _ResultInput {
  FollowUpVariant? variant;
  final date = TextEditingController();
  final quantity = TextEditingController();

  void dispose() {
    date.dispose();
    quantity.dispose();
  }
}

class _TaskDetail extends StatefulWidget {
  const _TaskDetail({
    required this.api,
    required this.token,
    required this.detail,
    required this.canComplete,
  });

  final ErpApi api;
  final String token;
  final FollowUpDetail detail;
  final bool canComplete;

  @override
  State<_TaskDetail> createState() => _TaskDetailState();
}

class _TaskDetailState extends State<_TaskDetail> {
  late final _rows = <_ResultInput>[_newRow()];
  FollowUpComplete? _pending;
  bool _busy = false;
  String? _error;

  _ResultInput _newRow() => _ResultInput()
    ..variant = widget.detail.variants.length == 1
        ? widget.detail.variants.single
        : null;

  @override
  void dispose() {
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  void _edited() {
    if (_error != null) setState(() => _error = null);
  }

  void _remove(_ResultInput row) {
    setState(() {
      _rows.remove(row);
      _error = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => row.dispose());
  }

  Future<void> _complete() async {
    if (_busy) return;
    final results = <FollowUpResultData>[];
    if (_pending == null) {
      for (final (index, row) in _rows.indexed) {
        final date = parseBusinessDate(row.date.text.trim());
        final quantity = int.tryParse(row.quantity.text);
        final variant = row.variant;
        if (date == null ||
            quantity == null ||
            quantity <= 0 ||
            variant == null) {
          setState(() => _error = '第 ${index + 1} 行需要选择款号和颜色、填写日期和正整数数量。');
          return;
        }
        results.add(
          FollowUpResultData(
            styleCode: variant.styleCode,
            color: variant.color,
            expectedOn: date.toIso8601String().split('T').first,
            quantity: quantity,
          ),
        );
      }
    }
    final payload = _pending ?? FollowUpComplete(results: results);
    setState(() {
      _busy = true;
      _error = null;
      _pending = payload;
    });
    try {
      await widget.api.documentRequest(
        widget.token,
        ApiPath.productionFollowUpsCompleteCreate(widget.detail.id),
        method: 'POST',
        body: payload.toJson(),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = requestFailure(error, '回填结果尚未确认，请重试。');
        if (error is ApiFailure &&
            error.status >= 400 &&
            error.status < 500 &&
            error.status != 401) {
          _pending = null;
        }
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _inputRow(int index, _ResultInput row) => KeyedSubtree(
    key: ObjectKey(row),
    child: Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SalesPanel(
        padding: const EdgeInsets.all(8),
        child: LayoutBuilder(
          builder: (context, bounds) {
            final narrow = bounds.maxWidth < 540;
            final width = narrow
                ? bounds.maxWidth
                : (bounds.maxWidth - 44 - 24) / 3;
            final editable = _pending == null;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: width,
                  child: DropdownButtonFormField<FollowUpVariant>(
                    initialValue: row.variant,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: '第 ${index + 1} 行 · 款号 / 颜色',
                    ),
                    items: [
                      for (final variant in widget.detail.variants)
                        DropdownMenuItem(
                          value: variant,
                          child: Text(
                            '${variant.styleCode} / ${variant.color.isEmpty ? '—' : variant.color}',
                          ),
                        ),
                    ],
                    onChanged: editable
                        ? (value) => setState(() {
                            row.variant = value;
                            _error = null;
                          })
                        : null,
                  ),
                ),
                SizedBox(
                  width: width,
                  child: IgnorePointer(
                    ignoring: !editable,
                    child: WheelDateInput(
                      controller: row.date,
                      label: '预计出货日期',
                      decoration: const InputDecoration(labelText: '预计出货日期'),
                      onChanged: (_) => _edited(),
                    ),
                  ),
                ),
                SizedBox(
                  width: width,
                  child: TextField(
                    controller: row.quantity,
                    readOnly: !editable,
                    onChanged: (_) => _edited(),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(labelText: '预计出货数量'),
                  ),
                ),
                IconButton(
                  tooltip: '删除第 ${index + 1} 行',
                  onPressed: !editable || _rows.length == 1
                      ? null
                      : () => _remove(row),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );

  String _businessTime(String value) {
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return value;
    return parsed
        .toUtc()
        .add(const Duration(hours: 8))
        .toIso8601String()
        .replaceFirst('T', ' ')
        .substring(0, 16);
  }

  @override
  Widget build(BuildContext context) {
    final detail = widget.detail;
    final complete = detail.completedAt != null;
    final editing =
        !complete && widget.canComplete && detail.variants.isNotEmpty;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text('${detail.orderCode} · ${detail.customerName}'),
          actions: [
            TabletCloseButton(
              onPressed: _busy ? null : () => Navigator.pop(context),
            ),
          ],
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Text(
                    complete
                        ? '已完成 · 回填人 ${detail.completedByName ?? '—'}'
                        : '待回填 · 发起人 ${detail.createdByName}',
                  ),
                  if (detail.completedAt case final completedAt?)
                    Text(
                      '完成于 ${_businessTime(completedAt)}',
                      style: const TextStyle(color: salesMuted),
                    ),
                  if (detail.notes case final notes? when notes.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(notes),
                    ),
                  const SizedBox(height: 12),
                  if (complete)
                    SalesGrid(
                      compact: true,
                      columns: const [
                        (title: '预计出货日期', width: 124),
                        (title: '款号', width: 128),
                        (title: '颜色', width: 108),
                        (title: '预计出货数量', width: 125),
                      ],
                      alignEnd: const {3},
                      rows: [
                        for (final result in detail.results)
                          [
                            SalesRecordText(result.expectedOn),
                            SalesRecordText(result.styleCode),
                            SalesRecordText(result.color),
                            SalesRecordText('${result.quantity} 件'),
                          ],
                      ],
                    )
                  else if (editing) ...[
                    for (final (index, row) in _rows.indexed)
                      _inputRow(index, row),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TabletAction(
                        '增加出货明细',
                        icon: Icons.add,
                        onPressed: _pending != null || _rows.length >= 250
                            ? null
                            : () => setState(() {
                                _rows.add(_newRow());
                                _error = null;
                              }),
                      ),
                    ),
                  ] else
                    Text(
                      detail.variants.isEmpty
                          ? '原订货单已作废或没有可回填的色款。'
                          : '等待生产回填预计出货结果。',
                    ),
                ],
              ),
            ),
            if (_error case final message?)
              Padding(
                padding: const EdgeInsets.all(10),
                child: Text(
                  message,
                  style: const TextStyle(color: salesErrorInk),
                ),
              ),
            if (editing)
              Padding(
                padding: const EdgeInsets.all(10),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TabletAction(
                    _pending == null ? '提交并完成' : '重试提交',
                    primary: true,
                    onPressed: _busy ? null : _complete,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
