import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'customer_archive_page.dart';
import 'design_system/components/entry_feedback.dart';
import 'garment_payment_method.dart';
import 'generated/api_schema.dart';
import 'list_filter_fields.dart';
import 'record_pages.dart';
import 'sales_amount.dart';
import 'sales_theme.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';
import 'wheel_date.dart';

Future<void> showGarmentPayments(
  BuildContext context, {
  required ErpApi api,
  required LoginResult employee,
  required GarmentPayableRead receipt,
  required VoidCallback onChanged,
}) => showTabletPageDialog<void>(
  context,
  barrierDismissible: false,
  builder: (_) => _PaymentDetail(
    api: api,
    employee: employee,
    receipt: receipt,
    onChanged: onChanged,
  ),
);

String _money(String? value) => formatSaleMoney(salesCents(value));
String _method(String value) => garmentPaymentMethods[value] ?? value;
String _today() => DateTime.now()
    .toUtc()
    .add(const Duration(hours: 8))
    .toIso8601String()
    .split('T')
    .first;

String _time(String? value) {
  final time = DateTime.tryParse(value ?? '');
  if (time == null) return '';
  return time
      .toUtc()
      .add(const Duration(hours: 8))
      .toIso8601String()
      .substring(0, 16)
      .replaceFirst('T', ' ');
}

// Persist the exact body before sending. The receipt balance and revision may
// change after the server accepts a request whose response never arrives.
class _Pending {
  const _Pending(this.body, this.summary);
  final Map<String, dynamic> body;
  final String summary;

  bool get reversing => body.containsKey('payment_id');
  String get operation => reversing ? '冲销' : '付款';
  String encode() => jsonEncode({'body': body, 'summary': summary});

  factory _Pending.read(String stored) {
    final saved = jsonDecode(stored) as Map<String, dynamic>;
    return _Pending(
      saved['body'] as Map<String, dynamic>,
      saved['summary'] as String,
    );
  }
}

class _PaymentDetail extends StatefulWidget {
  const _PaymentDetail({
    required this.api,
    required this.employee,
    required this.receipt,
    required this.onChanged,
  });
  final ErpApi api;
  final LoginResult employee;
  final GarmentPayableRead receipt;
  final VoidCallback onChanged;

  @override
  State<_PaymentDetail> createState() => _PaymentDetailState();
}

class _PaymentDetailState extends State<_PaymentDetail> {
  final _storage = SharedPreferencesAsync();
  String get _token => widget.employee.token;
  int get _id => widget.receipt.id;
  String get _key =>
      'erp.garment-payment.${widget.api.storageServerKey}.${widget.employee.employeeId}.$_id';

  GarmentPayableDetail? _data;
  _Pending? _pending;
  bool _canRetry = false;
  bool _loading = true;
  bool _sending = false;
  String? _error;
  String? _notice;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({String? error, String? notice}) async {
    setState(() {
      _loading = true;
      _error = error;
      _notice = notice;
      _data = null;
    });
    try {
      final stored = await _storage.getString(_key);
      final pending = stored == null ? null : _Pending.read(stored);
      final data = GarmentPayableDetail.fromJson(
        await widget.api.documentRequest(
          _token,
          ApiPath.garmentPayablesRetrieve(_id),
        ),
      );
      var canRetry = false;
      if (pending != null) {
        // A successful final instalment disables can_pay on the receipt. Only
        // role permissions govern replay of that already confirmed request.
        final access = GarmentPayableCapabilities.fromJson(
          await widget.api.documentRequest(
            _token,
            ApiPath.garmentPayablesCapabilitiesRetrieve,
          ),
        );
        canRetry =
            access.canView &&
            (pending.reversing ? access.canReverse : access.canPay);
      }
      if (!mounted) return;
      setState(() {
        _pending = pending;
        _canRetry = canRetry;
        _data = data;
      });
    } catch (failure) {
      if (mounted) {
        setState(() => _error = requestFailure(failure, '付款明细读取失败，请重试。'));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit(
    GarmentPayableDetail data, [
    GarmentPaymentRead? reverse,
  ]) async {
    if (_sending || _pending != null) return;
    final request = await showDialog<_Pending>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PaymentForm(data: data, reverse: reverse),
    );
    if (!mounted || request == null) return;
    await _send(request);
  }

  Future<void> _send(_Pending request) async {
    if (_sending || _loading) return;
    final replay = _pending != null;
    setState(() {
      _sending = true;
      _error = null;
      _notice = null;
    });
    try {
      if (!replay) {
        try {
          await _storage.setString(_key, request.encode());
        } catch (_) {
          if (mounted) setState(() => _error = '无法保存待核对记录，本次未提交。请检查本机存储。');
          return;
        }
      }
      _pending = request;
      final path = request.reversing
          ? ApiPath.garmentPayablesReversePaymentCreate(_id)
          : ApiPath.garmentPayablesPaymentsCreate(_id);
      final result = GarmentPayableDetail.fromJson(
        await widget.api.documentRequest(
          _token,
          path,
          method: 'POST',
          body: request.body,
        ),
      );
      await _storage.remove(_key);
      if (!mounted) return;
      final notice = request.reversing ? '付款已冲销。' : '付款已登记。';
      widget.onChanged();
      setState(() {
        _pending = null;
        _notice = notice;
        _data = result;
      });
      if (replay) await _load(notice: notice);
    } catch (failure) {
      final rejected =
          failure is ApiFailure &&
          ([400, 404, 409].contains(failure.status) ||
              (!replay && failure.status == 403));
      if (rejected) {
        try {
          await _storage.remove(_key);
        } catch (_) {
          if (mounted) setState(() => _error = '本机待核对记录未能清除，请重新读取。');
          return;
        }
        if (!mounted) return;
        widget.onChanged();
        await _load(error: failure.message);
      } else if (mounted) {
        setState(() {
          _canRetry = failure is! ApiFailure || failure.status != 403;
          _error = requestFailure(failure, '连接中断，请核对后重试原请求。');
        });
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final pending = _pending;
    final busy = _sending || _loading;
    final editable = data != null && !busy && pending == null && !data.isVoid;
    return PopScope(
      canPop: !_sending,
      child: DocumentDetailPage(
        title: '付款明细 · ${widget.receipt.code}',
        status: data?.isVoid == true ? '已停用' : null,
        close: () {
          if (!_sending) Navigator.pop(context);
        },
        headingActions: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            TabletAction(
              '刷新',
              icon: Icons.refresh,
              onPressed: busy ? null : _load,
            ),
            if (data != null && pending != null && _canRetry)
              TabletAction(
                '重试原${pending.operation}',
                primary: true,
                onPressed: busy ? null : () => _send(pending),
              )
            else if (editable && data.canPay)
              TabletAction(
                '登记付款',
                icon: Icons.add,
                primary: true,
                onPressed: () => _edit(data),
              ),
          ],
        ),
        children: [
          if (busy) const LinearProgressIndicator(minHeight: 2),
          if (_error case final message?) _message(message, error: true),
          if (_notice case final message?) _message(message),
          if (data != null) ...[
            if (pending != null && !_sending)
              _message(
                '上次${pending.operation}结果待核对。\n${pending.summary}\n${_canRetry ? '重试会沿用原请求，请勿另行登记。' : '暂无重试权限，请联系管理员核对。'}',
                error: true,
              ),
            _summary(data),
            const SizedBox(height: 10),
            CustomerArchiveSection(
              title: '付款记录（${data.payments.length}）',
              icon: Icons.receipt_long_outlined,
              children: [
                if (data.payments.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(
                      child: Text(
                        '暂无付款记录',
                        style: TextStyle(color: salesMuted),
                      ),
                    ),
                  ),
                for (final payment in data.payments) ...[
                  const Divider(height: 1),
                  _history(
                    payment,
                    editable && data.canReverse && !payment.isReversed
                        ? () => _edit(data, payment)
                        : null,
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _message(String text, {bool error = false}) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 4, 8, 10),
    child: error
        ? EntryErrorBanner(text)
        : Semantics(
            liveRegion: true,
            child: Text(text, style: const TextStyle(color: salesPrimary)),
          ),
  );

  Widget _summary(GarmentPayableDetail data) => CustomerArchiveSection(
    title: '${data.supplierName} · ${data.supplierCode}',
    icon: Icons.factory_outlined,
    children: [
      Wrap(
        spacing: 18,
        runSpacing: 4,
        children: [
          Text('入库日期 ${data.businessDate}', style: salesTableCellStyle),
          if (data.sourceRef.isNotEmpty)
            Text('来源单号 ${data.sourceRef}', style: salesTableCellStyle),
        ],
      ),
      const SizedBox(height: 10),
      SalesPanel(
        color: salesSummarySurface,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: CustomerArchiveGrid(
          minWidth: 132,
          children: [
            _balance(data.isVoid ? '原单金额' : '应付', data.totalAmount),
            _balance('已付', data.paidAmount),
            _balance('未付', data.outstandingAmount, outstanding: true),
          ],
        ),
      ),
    ],
  );

  Widget _balance(String label, String raw, {bool outstanding = false}) {
    final due = outstanding && (salesCents(raw) ?? BigInt.zero) > BigInt.zero;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(label, style: TextStyle(color: due ? salesWarning : salesMuted)),
        _amount(raw, color: due ? salesWarning : salesInk, emphasized: due),
      ],
    );
  }

  Widget _amount(
    String raw, {
    required Color color,
    bool emphasized = false,
    bool reversed = false,
  }) => FittedBox(
    alignment: Alignment.centerRight,
    fit: BoxFit.scaleDown,
    child: Text(
      _money(raw),
      style: salesWorkbenchTitleStyle.copyWith(
        fontFeatures: salesTableCellStyle.fontFeatures,
        color: color,
        fontWeight: emphasized ? FontWeight.w700 : FontWeight.w600,
        decoration: reversed ? TextDecoration.lineThrough : null,
      ),
    ),
  );

  Widget _history(GarmentPaymentRead p, VoidCallback? reverse) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        Row(
          spacing: 10,
          children: [
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text(
                        p.paymentDate,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(_method(p.paymentMethod)),
                    ],
                  ),
                  Text(
                    '${p.code} · ${p.recordedByName} 登记于 ${_time(p.recordedAt)}',
                    style: salesTableCellStyle.copyWith(color: salesMuted),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _amount(
                p.amount,
                color: p.isReversed ? salesMuted : salesPrimary,
                reversed: p.isReversed,
              ),
            ),
            SizedBox(
              width: MediaQuery.textScalerOf(context).scale(66),
              child: Align(
                alignment: Alignment.centerRight,
                child: switch ((p.isReversed, reverse)) {
                  (true, _) => const DocumentStatusTag('已冲销'),
                  (_, final action?) => SaleToolbarScope(
                    compact: false,
                    paddedTargets: true,
                    child: TabletAction(
                      '冲销',
                      destructive: true,
                      onPressed: action,
                    ),
                  ),
                  _ => null,
                },
              ),
            ),
          ],
        ),
        if (p.supplierId != _data!.supplierId ||
            p.supplierCode != _data!.supplierCode ||
            p.supplierName != _data!.supplierName)
          Text('付款时厂家 ${p.supplierName} · ${p.supplierCode}'),
        if (p.notes.isNotEmpty) Text('备注 ${p.notes}'),
        if (p.isReversed)
          Text(
            '${p.reversedByName} 于 ${_time(p.reversedAt)} 冲销 · ${p.reversalReason}',
            style: const TextStyle(color: salesWarning),
          ),
      ],
    ),
  );
}

class _PaymentForm extends StatefulWidget {
  const _PaymentForm({required this.data, this.reverse});
  final GarmentPayableDetail data;
  final GarmentPaymentRead? reverse;

  @override
  State<_PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends State<_PaymentForm> {
  final _amount = TextEditingController();
  final _notes = TextEditingController();
  final _date = TextEditingController(text: _today());
  String? _selected;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _notes.dispose();
    _date.dispose();
    super.dispose();
  }

  void _changed(String _) => setState(() => _error = null);

  Future<void> _review() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final data = widget.data;
    final reverse = widget.reverse;
    final note = _notes.text.trim();
    final requestKey = newRequestKey();
    final _Pending request;
    final identity = '${data.supplierName} · ${data.code}';
    if (reverse != null) {
      if (note.isEmpty) {
        setState(() => _error = '请填写冲销原因。');
        return;
      }
      request = _Pending(
        GarmentPaymentReverse(
          requestKey: requestKey,
          paymentId: reverse.id,
          reason: note,
        ).toJson(),
        '$identity\n付款单 ${reverse.code} · ${_money(reverse.amount)} · ${_method(reverse.paymentMethod)}\n冲销原因 $note',
      );
    } else {
      final amount = salesCents(_amount.text.trim());
      final limit = salesCents(data.outstandingAmount);
      final day = parseBusinessDate(
        _date.text,
      )?.toIso8601String().split('T').first;
      if (amount == null ||
          limit == null ||
          amount <= BigInt.zero ||
          amount > limit) {
        setState(() => _error = '实付金额须大于零且不超过本单未付金额，最多两位小数。');
        return;
      }
      if (_selected == null) {
        setState(() => _error = '请选择付款方式。');
        return;
      }
      if (day == null || day.compareTo(_today()) > 0) {
        setState(() => _error = '请选择有效的付款日期，不能晚于今天。');
        return;
      }
      request = _Pending(
        GarmentPaymentWrite(
          requestKey: requestKey,
          supplierId: data.supplierId,
          revision: data.revision,
          amount: salesCentsText(amount),
          paymentDate: day,
          paymentMethod: _selected!,
          notes: note,
        ).toJson(),
        '$identity\n${formatSaleMoney(amount)} · ${_method(_selected!)} · $day${note.isEmpty ? '' : '\n备注 $note'}',
      );
    }
    final agreed = await showDialog<bool>(
      context: context,
      builder: (dialog) => TabletDialog(
        title: Text(reverse == null ? '确认登记付款？' : '确认冲销付款？'),
        content: Text(
          '${request.summary}\n\n${reverse == null ? '登记仅更新账款，不会发起转账。' : '冲销后将恢复对应未付金额，原付款记录保留。'}',
          textAlign: TextAlign.start,
        ),
        actions: [
          TabletAction('返回修改', onPressed: () => Navigator.pop(dialog, false)),
          TabletAction(
            reverse == null ? '确认登记' : '确认冲销',
            primary: true,
            destructive: reverse != null,
            onPressed: () => Navigator.pop(dialog, true),
          ),
        ],
      ),
    );
    if (mounted && agreed == true) Navigator.pop(context, request);
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final reverse = widget.reverse;
    final amount = salesCents(_amount.text.trim());
    final limit = salesCents(data.outstandingAmount);
    return TabletFormExitGuard(
      dirty:
          _amount.text.isNotEmpty ||
          _notes.text.isNotEmpty ||
          _selected != null ||
          _date.text != _today(),
      saving: false,
      child: TabletDialog(
        width: 600,
        title: Text(reverse == null ? '登记采购付款' : '冲销采购付款'),
        content: SizedBox(
          width: 560,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DefaultTextStyle.merge(
                textAlign: TextAlign.start,
                child: CustomerArchiveSection(
                  title: '${data.supplierName} · ${data.code}',
                  icon: Icons.factory_outlined,
                  color: reverse == null
                      ? salesSummarySurface
                      : salesWarningSurface,
                  children: [
                    if (reverse != null)
                      Text(
                        '${reverse.code} · ${_money(reverse.amount)} · ${_method(reverse.paymentMethod)}',
                      )
                    else
                      Wrap(
                        spacing: 20,
                        runSpacing: 4,
                        children: [
                          Text(
                            '未付 ${_money(data.outstandingAmount)}',
                            style: const TextStyle(
                              color: salesWarning,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (amount != null &&
                              limit != null &&
                              amount > BigInt.zero &&
                              amount <= limit)
                            Text(
                              '登记后未付 ${formatSaleMoney(limit - amount)}',
                              style: const TextStyle(
                                color: salesPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
              if (reverse == null) ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const ValueKey('garment-payment-amount'),
                        controller: _amount,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textInputAction: TextInputAction.done,
                        textAlign: TextAlign.end,
                        decoration: const InputDecoration(
                          labelText: '本次实付（元）',
                          hintText: '0.00',
                          prefixText: '¥ ',
                          isDense: true,
                        ),
                        onChanged: _changed,
                      ),
                    ),
                    const SizedBox(width: 10),
                    TabletAction(
                      '付清余款',
                      onPressed: () {
                        _amount.text = data.outstandingAmount;
                        _changed(_amount.text);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                LayoutBuilder(
                  builder: (context, bounds) {
                    final fields = [
                      CompactFilterBox(
                        child: ListFilterSelect<String>(
                          key: const ValueKey('garment-payment-method'),
                          label: '付款方式',
                          value: _selected,
                          valueText: garmentPaymentMethods[_selected] ?? '请选择',
                          options: garmentPaymentMethods,
                          onSelected: (value) => setState(() {
                            _selected = value;
                            _error = null;
                          }),
                        ),
                      ),
                      CompactFilterBox(
                        child: WheelDateInput(
                          label: '付款日期',
                          showFilterLabel: true,
                          controller: _date,
                          decoration: listFilterDecoration,
                          onChanged: _changed,
                        ),
                      ),
                    ];
                    return DefaultTextStyle.merge(
                      textAlign: TextAlign.start,
                      child:
                          bounds.maxWidth >=
                              MediaQuery.textScalerOf(context).scale(330)
                          ? Row(
                              spacing: 10,
                              children: [
                                for (final field in fields)
                                  Expanded(child: field),
                              ],
                            )
                          : Column(spacing: 14, children: fields),
                    );
                  },
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                key: const ValueKey('garment-payment-notes'),
                controller: _notes,
                maxLines: 2,
                maxLength: 1000,
                decoration: InputDecoration(
                  labelText: reverse == null ? '付款备注（选填）' : '冲销原因（必填）',
                  isDense: true,
                ),
                onChanged: _changed,
              ),
              if (_error case final message?) EntryErrorBanner(message),
            ],
          ),
        ),
        actions: [
          TabletAction('取消', onPressed: () => Navigator.maybePop(context)),
          TabletAction(
            reverse == null ? '核对付款' : '核对冲销',
            primary: true,
            onPressed: _review,
          ),
        ],
      ),
    );
  }
}
