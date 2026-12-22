import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api.dart';
import 'generated/api_schema.dart';
import 'sales_amount.dart';
import 'sales_theme.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

String _refundKey(ErpApi api, LoginResult employee, int orderId) =>
    'erp.deposit.refund.${api.storageServerKey}.${employee.employeeId}.$orderId';

/// A successful refund may be visible on the server before its response
/// reaches this tablet. Keep recovery accessible even when the balance is zero.
Future<bool> hasPendingOrderDepositRefund(
  ErpApi api,
  LoginResult employee,
  int orderId,
) async {
  try {
    return await SharedPreferencesAsync().containsKey(
      _refundKey(api, employee, orderId),
    );
  } catch (_) {
    // Do not enable another refund or cancellation on an unreadable journal.
    return true;
  }
}

Future<bool> showOrderDepositRefund(
  BuildContext context, {
  required ErpApi api,
  required LoginResult employee,
  required OrderRead order,
}) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _RefundDialog(api, employee, order),
    ) ??
    false;

class _RefundDialog extends StatefulWidget {
  const _RefundDialog(this.api, this.employee, this.order);

  final ErpApi api;
  final LoginResult employee;
  final OrderRead order;

  @override
  State<_RefundDialog> createState() => _RefundDialogState();
}

class _RefundDialogState extends State<_RefundDialog> {
  final _storage = SharedPreferencesAsync();
  final _reason = TextEditingController();
  late final _key = _refundKey(widget.api, widget.employee, widget.order.id);
  OrderDepositRefundWrite? _pending;
  PaymentMethod? _method;
  bool _loading = true;
  bool _saving = false;
  bool _blocked = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _restore();
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    try {
      final stored = await _storage.getString(_key);
      if (!mounted) return;
      if (stored != null) {
        _pending = OrderDepositRefundWrite.fromJson(
          jsonDecode(stored) as Map<String, dynamic>,
        );
        _method = PaymentMethod.fromCode(_pending!.paymentMethod);
        _reason.text = _pending!.reason;
      } else if (widget.order.canRefundDeposit != true ||
          (salesCents(widget.order.depositRemainingAmount) ?? BigInt.zero) <=
              BigInt.zero) {
        _blocked = true;
        _error = '当前订货单没有可退余额或无登记权限，请刷新后核对。';
      }
    } catch (_) {
      _blocked = true;
      _error = '无法读取本机退定金记录，请检查存储后重新打开。';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submit() async {
    if (_saving || _loading || _blocked) return;
    final previous = _pending;
    final reason = _reason.text.trim();
    if (_method == null || _method == PaymentMethod.unpaid) {
      setState(() => _error = '请选择实际退还方式。');
      return;
    }
    if (reason.isEmpty || reason.runes.length > 500) {
      setState(() => _error = '请填写退款原因，最多 500 字。');
      return;
    }
    final request =
        previous ??
        OrderDepositRefundWrite(
          requestKey: newRequestKey(),
          expectedAmount: salesCentsText(
            salesCents(widget.order.depositRemainingAmount)!,
          ),
          paymentMethod: _method!.code,
          reason: reason,
        );
    FocusScope.of(context).unfocus();
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (previous == null) {
        final agreed = await showDialog<bool>(
          context: context,
          builder: (dialog) => TabletDialog(
            title: const Text('确认已退还定金？'),
            content: Text(
              '${widget.order.customerName} · ${widget.order.code}\n'
              '${_method!.label}  ${formatSaleMoney(salesCents(request.expectedAmount))}\n'
              '退款原因  $reason\n\n仅登记已完成的退款，不会转账或自动取消订货单。',
            ),
            actions: [
              TabletAction(
                '返回修改',
                onPressed: () => Navigator.pop(dialog, false),
              ),
              TabletAction(
                '确认登记',
                primary: true,
                onPressed: () => Navigator.pop(dialog, true),
              ),
            ],
          ),
        );
        if (!mounted || agreed != true) return;
        // Write before sending. A closed app must replay the exact request.
        await _storage.setString(_key, jsonEncode(request.toJson()));
        _pending = request;
      }
      final result = OrderRead.fromJson(
        await widget.api.documentRequest(
          widget.employee.token,
          ApiPath.ordersRefundDepositCreate(widget.order.id),
          method: 'POST',
          body: request.toJson(),
        ),
      );
      if (result.id != widget.order.id) throw const FormatException();
      await _storage.remove(_key);
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (error is ApiFailure &&
          (error.status == 400 ||
              error.status == 409 ||
              (previous == null && [403, 404].contains(error.status)))) {
        // A permission failure on replay says nothing about the first POST.
        try {
          await _storage.remove(_key);
          _pending = null;
          _blocked = error.status != 400;
        } catch (_) {
          _error = '本机退定金记录清除失败，请重新打开核对原请求。';
          return;
        }
      }
      _error = requestFailure(
        error,
        _pending == null ? '无法保存本机退定金记录，未发送退款登记。' : '退款登记结果暂未确认，请重试原请求。',
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final pending = _pending;
    final amount = pending?.expectedAmount ?? order.depositRemainingAmount;
    final editing = pending == null && !_blocked;
    return TabletFormExitGuard(
      dirty: editing && (_method != null || _reason.text.isNotEmpty),
      saving: _saving,
      child: TabletDialog(
        width: 500,
        title: Text(pending == null ? '登记退还定金' : '核对退定金'),
        content: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  Text(
                    '${order.customerName} · ${order.code}',
                    style: salesWorkbenchTitleStyle,
                  ),
                  Text(
                    '本次全额退还  ${formatSaleMoney(salesCents(amount))}',
                    style: salesWorkbenchTitleStyle.copyWith(
                      color: salesPrimary,
                    ),
                  ),
                  if (pending != null) ...[
                    const Text(
                      '上次登记结果待确认。请重试原请求，不要再次向客户退款。',
                      style: TextStyle(color: salesWarning),
                    ),
                    Text('退还方式  ${_method?.label ?? pending.paymentMethod}'),
                    Text('退款原因  ${pending.reason}'),
                  ] else if (editing) ...[
                    const Text('仅登记已退还的未抵扣余额。登记后，订货单仍须按原规则取消。'),
                    const Text('实际退还方式'),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final method in PaymentMethod.values)
                          if (method != PaymentMethod.unpaid)
                            ChoiceChip(
                              label: Text(method.label),
                              selected: _method == method,
                              onSelected: _saving
                                  ? null
                                  : (_) => setState(() {
                                      _method = method;
                                      _error = null;
                                    }),
                            ),
                      ],
                    ),
                    TextField(
                      controller: _reason,
                      readOnly: _saving,
                      maxLength: 500,
                      minLines: 2,
                      maxLines: 3,
                      decoration: const InputDecoration(labelText: '退款原因（必填）'),
                      onChanged: (_) => setState(() => _error = null),
                    ),
                  ],
                  if (_error case final message?)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        message,
                        style: const TextStyle(color: salesErrorInk),
                      ),
                    ),
                ],
              ),
        actions: [
          TabletAction(
            editing ? '取消' : '关闭',
            onPressed: _saving ? null : () => Navigator.maybePop(context),
          ),
          if (!_loading && !_blocked)
            TabletAction(
              _saving
                  ? '登记中…'
                  : pending == null
                  ? '登记退还'
                  : '重试原请求',
              primary: true,
              onPressed: _saving ? null : _submit,
            ),
        ],
      ),
    );
  }
}
