import 'dart:convert';

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/material.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart' as td;
import 'package:shared_preferences/shared_preferences.dart';

import 'display_decimal.dart';
import 'api.dart';
import 'customer_archive_page.dart';
import 'design_system/components/entry_feedback.dart';
import 'generated/api_schema.dart';
import 'partner_accounts.dart';
import 'record_pages.dart';
import 'sales_amount.dart';
import 'sales_theme.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

Future<bool?> openCustomerReceipt(
  BuildContext context,
  ErpApi api,
  LoginResult employee,
  int customerId, {
  List<ReceiptAllocation>? selected,
  ValueChanged<List<ReceiptAllocation>>? onSelected,
  WorkspaceDetailsState? workspace,
}) {
  // The account tab has its own editor. Order and shipment entry keep their
  // draft visible behind the same form in a modal.
  if (workspace != null) {
    final key = GlobalKey<_CustomerReceiptState>();
    return workspace.openEditor<bool>(
      (close) => _CustomerReceipt(
        api,
        employee,
        customerId,
        selected,
        onSelected,
        key: key,
        close: close,
      ),
      confirmExit: () async => await key.currentState?.confirmExit() ?? true,
    );
  }
  return showTabletPageDialog<bool>(
    context,
    width: 860,
    height: 552,
    barrierDismissible: false,
    builder: (_) =>
        _CustomerReceipt(api, employee, customerId, selected, onSelected),
  );
}

class _CustomerReceipt extends StatefulWidget {
  const _CustomerReceipt(
    this.api,
    this.employee,
    this.customerId,
    this.selected,
    this.onSelected, {
    super.key,
    this.close,
  });
  final ValueChanged<bool?>? close;
  final List<ReceiptAllocation>? selected;
  final ValueChanged<List<ReceiptAllocation>>? onSelected;
  final ErpApi api;
  final LoginResult employee;
  final int customerId;

  @override
  State<_CustomerReceipt> createState() => _CustomerReceiptState();
}

class _CustomerReceiptState extends State<_CustomerReceipt> {
  final _preferences = SharedPreferencesAsync();
  final _actual = TextEditingController();
  final _notes = TextEditingController();
  final _allocations = <int, String>{};
  Map<int, String> _initialAllocations = const {};
  late Future<CustomerReceivableDetail> _detail;
  CustomerReceiptWrite? _pending;
  PaymentMethod? _method;
  bool _sending = false;
  bool _actualEdited = false;
  String? _error;

  String get _key =>
      'erp.receipt.${widget.api.storageServerKey}.${widget.employee.employeeId}.${widget.customerId}';

  @override
  void initState() {
    super.initState();
    _detail = _load();
  }

  Future<CustomerReceivableDetail> _load() async {
    if (widget.selected case final selected?) {
      final data = await widget.api.customerReceivables(
        widget.employee.token,
        widget.customerId,
      );
      if (!mounted) return data;
      final available = data.shipments.map((s) => s.id).toSet();
      _allocations.clear();
      _allocations.addEntries(
        selected
            .where((s) => available.contains(s.shipmentId))
            .map((s) => MapEntry(s.shipmentId, s.amount)),
      );
      _initialAllocations = Map.of(_allocations);
      _syncActual();
      return data;
    }
    final existing = await _preferences.getString(_key);
    if (existing != null && mounted) {
      _pending = CustomerReceiptWrite.fromJson(
        jsonDecode(existing) as Map<String, dynamic>,
      );
      _actual.text = _pending!.amount;
      _notes.text = _pending!.notes ?? '';
      _method = PaymentMethod.fromCode(_pending!.paymentMethod);
    }
    return widget.api.customerReceivables(
      widget.employee.token,
      widget.customerId,
    );
  }

  @override
  void dispose() {
    _actual.dispose();
    _notes.dispose();
    super.dispose();
  }

  BigInt get _allocatedTotal => _allocations.values.fold(
    BigInt.zero,
    (sum, value) => sum + (salesCents(value.trim()) ?? BigInt.zero),
  );

  void _syncActual() {
    if (_actualEdited) return;
    _actual.text = _allocations.isEmpty ? '' : salesCentsText(_allocatedTotal);
  }

  void _selectShipment(
    CustomerReceivableDetail account,
    ShipmentReceivable shipment,
    bool selected,
  ) {
    setState(() {
      _error = null;
      if (selected) {
        final outstanding =
            salesCents(shipment.outstandingAmount) ?? BigInt.zero;
        final net = salesCents(account.receivableAmount) ?? BigInt.zero;
        final available = net - _allocatedTotal;
        final amount = available < outstanding ? available : outstanding;
        if (amount <= BigInt.zero) {
          _error = '已选核销金额达到客户净欠款，请先调整分配。';
          return;
        }
        _allocations[shipment.id] = salesCentsText(amount);
      } else {
        _allocations.remove(shipment.id);
      }
      _syncActual();
    });
  }

  Future<void> _save(CustomerReceivableDetail? data) async {
    if (_sending) return;
    var request = _pending;
    if (request == null) {
      final paid = salesCents(_actual.text.trim());
      final amounts = <ReceiptAllocation>[];
      var total = BigInt.zero;
      String? invalid;
      for (final entry in _allocations.entries) {
        final shipment = data!.shipments.firstWhere(
          (item) => item.id == entry.key,
        );
        final amount = salesCents(entry.value.trim());
        if (amount == null ||
            amount <= BigInt.zero ||
            amount > salesCents(shipment.outstandingAmount)!) {
          invalid = '${shipment.code} 的核销金额须大于零，且不超过待收金额。';
          break;
        }
        total += amount;
        amounts.add(
          ReceiptAllocation(
            shipmentId: entry.key,
            amount: salesCentsText(amount),
          ),
        );
      }
      if (widget.selected != null) {
        if (total > BigInt.zero &&
            total > (salesCents(data?.receivableAmount) ?? BigInt.zero)) {
          invalid = '已选金额超过客户净欠款。';
        }
        if (invalid != null) {
          setState(() => _error = invalid);
          return;
        }
        widget.onSelected!(amounts);
        _finish();
        return;
      }
      invalid ??= switch ((paid, _method)) {
        (null, _) => '请输入有效的实收金额。',
        (_, null) => '请选择收款方式。',
        _ when paid! <= BigInt.zero => '实收金额须大于零。',
        _ when amounts.isEmpty => '请选择要核销的发货单。',
        _
            when data != null &&
                paid > (salesCents(data.receivableAmount) ?? BigInt.zero) =>
          '收款不能超过扣除退货后的净欠款。',
        _ when paid != total => '发货单核销金额合计须等于实际收款。',
        _ => null,
      };
      if (invalid != null) {
        setState(() => _error = invalid);
        return;
      }
      request = CustomerReceiptWrite(
        requestKey: newRequestKey(),
        amount: salesCentsText(paid!),
        paymentMethod: _method!.code,
        notes: _notes.text.trim(),
        allocations: amounts,
      );
    }

    setState(() {
      _sending = true;
      _error = null;
      _pending = request;
    });
    try {
      await _preferences.setString(_key, jsonEncode(request.toJson()));
      final receipt = await widget.api.recordCustomerReceipt(
        widget.employee.token,
        widget.customerId,
        request,
      );
      await _preferences.remove(_key);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('收款单 ${receipt.code} 已核销 ¥${displayDecimal(receipt.amount)}。')),
      );
      _finish();
    } catch (error) {
      if (error is ApiFailure && [400, 403, 404, 409].contains(error.status)) {
        await _preferences.remove(_key);
        if (mounted) {
          setState(() {
            _pending = null;
            _allocations.clear();
            _syncActual();
            _detail = _load();
          });
        }
      }
      if (mounted) {
        setState(() => _error = requestFailure(error, '收款结果暂未确认，请重试同一笔核销。'));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  bool get _dirty =>
      _pending == null &&
      (!mapEquals(_initialAllocations, _allocations) ||
          widget.selected == null &&
              (_actual.text.trim().isNotEmpty ||
                  _method != null ||
                  _notes.text.trim().isNotEmpty));

  bool _confirming = false;
  Future<bool> confirmExit() async {
    if (_sending || _confirming) return false;
    if (!_dirty) return true;
    _confirming = true;
    try {
      return await confirmDiscardChanges(context);
    } finally {
      _confirming = false;
    }
  }

  void _leave() {
    if (_sending) return;
    if (widget.close != null) {
      WorkspaceDetails.maybeOf(context)!.closeEditor();
    } else {
      Navigator.maybePop(context);
    }
  }

  void _finish() {
    if (widget.close case final close?) {
      close(true);
    } else {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = FutureBuilder(future: _detail, builder: _page);
    return widget.close == null
        ? TabletFormExitGuard(dirty: _dirty, saving: _sending, child: page)
        : TabletEscapeScope(onEscape: _leave, child: page);
  }

  Widget _page(
    BuildContext context,
    AsyncSnapshot<CustomerReceivableDetail> snapshot,
  ) {
    final loading = snapshot.connectionState != ConnectionState.done;
    final data = loading ? null : snapshot.data;
    final pending = _pending;
    final net = signedSalesCents(data?.receivableAmount);
    final selectable =
        data != null &&
        data.shipments.isNotEmpty &&
        net != null &&
        net > BigInt.zero;
    final transfer = widget.selected != null;
    final showSubmit =
        pending != null || selectable || (transfer && data != null);
    return DocumentDetailPage(
      title: widget.close == null ? '核销客户账款' : '客户账款明细',
      close: _leave,
      headingActions: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          if (widget.close == null && selectable)
            TabletAction('取消', onPressed: _sending ? null : _leave),
          if (snapshot.hasError && pending == null)
            TabletAction(
              '重新查询',
              icon: Icons.refresh,
              onPressed: () => setState(() => _detail = _load()),
            ),
          if (showSubmit)
            TabletAction(
              transfer
                  ? '加入本单'
                  : pending == null
                  ? '确认核销'
                  : '重试核销',
              primary: true,
              onPressed: _sending ? null : () => _save(data),
            ),
        ],
      ),
      actions: _error == null
          ? null
          : ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 88),
              child: SingleChildScrollView(
                primary: false,
                child: EntryErrorBanner(_error!),
              ),
            ),
      children: [
        if (loading || _sending) const LinearProgressIndicator(minHeight: 2),
        if (snapshot.hasError && pending == null)
          EntryErrorBanner(requestFailure(snapshot.error!, '客户欠款加载失败，请重试。')),
        if (pending != null && !_sending)
          EntryErrorBanner(
            '上次收款 ${formatSaleMoney(salesCents(pending.amount))} 结果待确认，请重试原笔核销。',
          ),
        if (data != null) _account(data, net),
        if (pending != null || (selectable && !transfer)) ...[
          const SizedBox(height: 10),
          _paymentFields(pending == null && !_sending),
        ],
        if (pending == null && data != null) ...[
          const SizedBox(height: 10),
          if (selectable) ...[
            _shipmentHeading(transfer),
            for (final item in data.shipments) _shipment(data, item),
          ] else
            const SalesPanel(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  '该客户暂无待核销的发货单。',
                  style: TextStyle(color: salesMuted),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _account(CustomerReceivableDetail data, BigInt? net) {
    final credit = net?.isNegative == true;
    final settled = net == BigInt.zero;
    final label = settled
        ? '已结清'
        : credit
        ? '客户结余'
        : '客户欠款';
    final returns = salesCents(data.returnAmount);
    return CustomerArchiveSection(
      title: '${data.name} · ${data.code}',
      icon: Icons.person_outline_rounded,
      color: salesSummarySurface,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 18,
          runSpacing: 4,
          children: [
            Text(
              '$label  ${formatSaleMoney(net?.abs())}',
              style: salesWorkbenchTitleStyle.copyWith(
                fontFeatures: salesTableCellStyle.fontFeatures,
                color: settled
                    ? salesMuted
                    : credit
                    ? salesIncomingInk
                    : salesWarning,
              ),
            ),
            if (returns != null && returns != BigInt.zero)
              Text(
                '累计退货 ${formatSaleMoney(returns)}',
                style: salesTableCellStyle,
              ),
          ],
        ),
      ],
    );
  }

  InputDecoration _paymentInput(String label) => InputDecoration(
    labelText: label,
    isDense: false,
    constraints: BoxConstraints.tightFor(
      height: CompactFilterBox.fieldHeight(context) + 6,
    ),
  );

  Widget _paymentFields(bool enabled) => CustomerArchiveSection(
    title: '本次收款',
    icon: Icons.account_balance_wallet_outlined,
    children: [
      Padding(
        padding: const EdgeInsets.only(top: 6),
        child: CustomerArchiveGrid(
          minWidth: 140,
          children: [
            TextField(
              enabled: enabled,
              controller: _actual,
              onChanged: (_) {
                _actualEdited = true;
                setState(() => _error = null);
              },
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: _paymentInput('实收（元）'),
            ),
            DropdownButtonFormField<PaymentMethod>(
              key: ValueKey(_pending?.requestKey),
              initialValue: _method,
              isExpanded: true,
              decoration: _paymentInput('收款方式'),
              items: [
                for (final method in PaymentMethod.values)
                  if (method != PaymentMethod.unpaid)
                    DropdownMenuItem(value: method, child: Text(method.label)),
              ],
              onChanged: enabled
                  ? (value) => setState(() {
                      _method = value;
                      _error = null;
                    })
                  : null,
            ),
            TextField(
              enabled: enabled,
              controller: _notes,
              onChanged: (_) => setState(() => _error = null),
              decoration: _paymentInput('收款备注'),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _shipmentHeading(bool transfer) => ColoredBox(
    color: salesTableHeader,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 14,
        runSpacing: 4,
        children: [
          Text(
            '待核销发货单 · 已选 ${_allocations.length} 张',
            style: salesTableHeadingStyle,
          ),
          Text(
            '${transfer ? '并入本单' : '核销合计'} ${formatSaleMoney(_allocatedTotal)}',
            style: salesTableCellStyle.copyWith(
              fontSize: TabletUi.title,
              color: salesPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _shipment(CustomerReceivableDetail data, ShipmentReceivable item) {
    final selected = _allocations.containsKey(item.id);
    final scale = MediaQuery.textScalerOf(context);
    return Material(
      key: ValueKey('shipment-${item.id}'),
      color: selected ? salesTint : salesPaper,
      child: InkWell(
        onTap: () => _selectShipment(data, item, !selected),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: kMinInteractiveDimension,
          ),
          padding: const EdgeInsets.fromLTRB(6, 8, 14, 8),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: salesLine)),
          ),
          child: Row(
            spacing: 8,
            children: [
              td.TCheckbox(
                showDivider: false,
                value: selected,
                onChanged: (value) =>
                    _selectShipment(data, item, value == true),
              ),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.code,
                      style: salesTableCellStyle.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      [
                        displayDate(item.postedAt),
                        if (item.orderCode.isNotEmpty) item.orderCode,
                      ].join(' · '),
                      style: salesTableCellStyle.copyWith(color: salesMuted),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('待收', style: Theme.of(context).textTheme.bodySmall),
                    AccountMoney(
                      salesCents(item.outstandingAmount),
                      color: salesWarning,
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: scale.scale(126),
                child: selected
                    ? TextFormField(
                        key: ValueKey(item.id),
                        initialValue: _allocations[item.id],
                        textAlign: TextAlign.end,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (value) {
                          _allocations[item.id] = value;
                          _syncActual();
                          setState(() => _error = null);
                        },
                        decoration: const InputDecoration(
                          labelText: '核销（元）',
                          isDense: true,
                        ),
                      )
                    : const Align(
                        alignment: Alignment.centerRight,
                        child: Text(
                          '选择核销',
                          style: TextStyle(color: salesPrimary),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
