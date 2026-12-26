import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'document_share_data.dart' show customerDocumentLabel;
import 'api.dart';
import 'design_system/templates/sale_entry_toolbar.dart';
import 'generated/api_schema.dart';
import 'line_note.dart';
import 'record_pages.dart';
import 'display_decimal.dart';
import 'sales_amount.dart';
import 'order_deposit.dart';
import 'sales_theme.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

class OrderShipmentEdit extends StatefulWidget {
  static Future<ShipmentRead?> open(
    BuildContext context, {
    required ErpApi api,
    required String token,
    required ShipmentRead sale,
    required OrderRead order,
  }) {
    final editor = GlobalKey<_OrderShipmentEditState>();
    Widget page([ValueChanged<ShipmentRead?>? close]) => OrderShipmentEdit(
      key: editor,
      api: api,
      token: token,
      sale: sale,
      order: order,
      onClose: close,
    );

    final workspace = WorkspaceDetails.maybeOf(context);
    if (workspace != null) {
      return workspace.openEditor<ShipmentRead>(
        (close) => TabletEscapeScope(
          onEscape: () => editor.currentState?._back(),
          child: page(close),
        ),
        confirmExit: () async => await editor.currentState?._canLeave() ?? true,
      );
    }

    return Navigator.of(
      context,
    ).push<ShipmentRead>(MaterialPageRoute(builder: (_) => page()));
  }

  const OrderShipmentEdit({
    super.key,
    required this.api,
    required this.token,
    required this.sale,
    required this.order,
    this.onClose,
  });
  final ValueChanged<ShipmentRead?>? onClose;
  final ErpApi api;
  final String token;
  final ShipmentRead sale;
  final OrderRead order;

  @override
  State<OrderShipmentEdit> createState() => _OrderShipmentEditState();
}

class _OrderShipmentEditState extends State<OrderShipmentEdit> {
  late final _original = {
    for (final line in widget.sale.lines) line.orderLineId!: line,
  };
  late final _lines = widget.order.lines
      .where((line) => _max(line) > 0 || _original.containsKey(line.id))
      .toList();
  late final _quantities = {
    for (final line in _lines) line.id: _original[line.id]?.quantity ?? 0,
  };
  late final _remarks = {
    for (final line in _lines) line.id: _original[line.id]?.notes ?? '',
  };
  String _initialPrice(OrderLineRead line) =>
      _original[line.id]?.unitPrice ?? line.unitPrice;
  late final _prices = {
    for (final line in _lines) line.id: _initialPrice(line),
  };
  BigInt? _priceCents(OrderLineRead line) {
    final cents = signedSalesCents(_prices[line.id]);
    if (cents == null || cents.abs().toString().length > 10) return null;
    if (cents.isNegative && (line.skuId != null || line.styleCode.isEmpty)) {
      return null;
    }
    return cents;
  }

  late String _notes = widget.sale.notes ?? '';
  String? _error;
  OrderShipmentRevision? _pending;
  bool _saving = false;
  bool get _editable => !_saving && _pending == null;

  int _max(OrderLineRead line) =>
      line.quantity - line.sent + (_original[line.id]?.quantity ?? 0);

  bool get _dirty =>
      _notes != (widget.sale.notes ?? '') ||
      _lines.any((line) {
        final original = _original[line.id];
        return _quantities[line.id] != (original?.quantity ?? 0) ||
            ((_quantities[line.id] ?? 0) > 0 &&
                (_remarks[line.id] != (original?.notes ?? '') ||
                    _priceCents(line) !=
                        signedSalesCents(_initialPrice(line))));
      });

  bool _confirmingExit = false;

  Future<bool> _canLeave() async {
    if (_saving || _confirmingExit) return false;
    if (!_dirty) return true;
    _confirmingExit = true;
    try {
      return await confirmDiscardChanges(context);
    } finally {
      _confirmingExit = false;
    }
  }

  void _close([ShipmentRead? result]) {
    final close = widget.onClose;
    if (close != null) {
      close(result);
    } else {
      Navigator.pop(context, result);
    }
  }

  Future<void> _back() async {
    if (await _canLeave() && mounted) _close();
  }

  String? get _merchandise => formatSalesDocumentAmount(
    _lines
        .where((line) => _quantities[line.id]! > 0)
        .map(
          (line) => (
            unitPrice: _priceCents(line) == null ? null : _prices[line.id],
            quantity: _quantities[line.id]!,
          ),
        ),
  );

  Future<void> _save() async {
    if (_saving) return;
    final selected = _lines.where((line) => _quantities[line.id]! > 0).toList();
    if (selected.isEmpty) {
      setState(() => _error = '至少保留一条有发货数量的明细。');
      return;
    }
    for (final line in selected) {
      if (_priceCents(line) == null) {
        setState(
          () => _error =
              '${line.styleCode} ${line.color} ${line.size} 成交单价无效，请填写最多八位整数、两位小数的金额。',
        );
        return;
      }
      if (_quantities[line.id]! > _max(line)) {
        setState(
          () => _error =
              '${line.styleCode} ${line.color} ${line.size} 本单最多可发 ${_max(line)} 件。',
        );
        return;
      }
    }
    final request =
        _pending ??
        OrderShipmentRevision(
          expectedDepositAppliedAmount:
              hasRecordedDeposit(widget.order) &&
                  salesCents(_merchandise) != null
              ? salesCentsText(
                  revisedDepositOffset(
                    widget.order,
                    widget.sale,
                    _merchandise,
                  )!,
                )
              : null,
          requestKey: newRequestKey(),
          previousNotes: widget.sale.notes ?? '',
          notes: _notes,
          lines: [
            for (final line in selected)
              PricedShipmentItemWrite(
                orderLineId: line.id,
                quantity: _quantities[line.id]!,
                unitPrice:
                    _priceCents(line) == signedSalesCents(_initialPrice(line))
                    ? null
                    : salesCentsText(_priceCents(line)!),
                notes: _remarks[line.id],
              ),
          ],
        );
    setState(() {
      _saving = true;
      _pending = request;
      _error = null;
    });
    try {
      final result = ShipmentRead.fromJson(
        await widget.api.documentRequest(
          widget.token,
          ApiPath.shipmentsReviseOrderLinesCreate(widget.sale.id),
          method: 'POST',
          body: request.toJson(),
        ),
      );
      if (mounted) _close(result);
    } catch (error) {
      if (!mounted) return;
      final rejected =
          error is ApiFailure &&
          error.status >= 400 &&
          error.status < 500 &&
          error.status != 401;
      setState(() {
        if (rejected) _pending = null;
        _saving = false;
        _error = requestFailure(
          error,
          '保存结果未确认，请重试保存。',
          linePositions: [for (final line in selected) _lines.indexOf(line)],
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final amount = _merchandise;
    final deposit = revisedDepositOffset(widget.order, widget.sale, amount);
    final pending = _pending != null && !_saving;
    return PopScope(
      canPop: widget.onClose != null || (!_dirty && !_saving),
      onPopInvokedWithResult: (popped, _) {
        if (!popped && widget.onClose == null) _back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              SaleEntryToolbar(
                title: '编辑销售单 · ${widget.sale.code}',
                editing: true,
                pending: pending,
                back: TabletAction('返回', onPressed: _saving ? null : _back),
                save: TabletAction.documentSave(
                  pending ? '重试保存' : '保存',
                  onPressed: !_saving && _dirty ? _save : null,
                ),
              ),
              Expanded(
                child: ListView(
                  padding: pageInsets,
                  children: [
                    facts([
                      ('原订货单', widget.order.code),
                      (
                        '客户',
                        customerDocumentLabel(
                          widget.sale.customerCode,
                          widget.sale.customer,
                        ),
                      ),
                      ('发货仓库', widget.sale.warehouseName),
                      ('本单货款', '¥${displayDecimal(amount ?? '—')}'),
                      if (deposit != null) ...[
                        ('定金抵扣', formatSaleMoney(deposit)),
                        (
                          '本单应收',
                          formatSaleMoney(salesCents(amount)! - deposit),
                        ),
                      ],
                    ]),
                    const DetailSectionTitle('发货明细'),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text('本次数量填 0 可移出该行。'),
                    ),
                    SalesPanel(
                      child: SalesGrid(
                        compact: true,
                        columns: const [
                          (title: '款号 / 货品', width: 180),
                          (title: '颜色 / 尺码', width: 115),
                          (title: '成交单价', width: 124),
                          (title: '订货数', width: 70),
                          (title: '本单可发', width: 80),
                          (title: '本次数量', width: 112),
                          (title: '备注', width: 70),
                        ],
                        alignEnd: const {2, 3, 4},
                        rows: [
                          for (final line in _lines)
                            [
                              RecordIdentity(
                                line.styleCode,
                                line.specialName?.isNotEmpty == true
                                    ? line.specialName!
                                    : line.styleName,
                              ),
                              SalesRecordText(
                                [
                                  line.color,
                                  line.size,
                                ].where((v) => v.isNotEmpty).join(' / '),
                              ),
                              if (widget.sale.canEditOrderLinePrices == true)
                                TextFormField(
                                  key: ValueKey('revision-price-${line.id}'),
                                  initialValue: _prices[line.id],
                                  enabled: _editable,
                                  textAlign: TextAlign.end,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                        signed: true,
                                      ),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    prefixText: '¥ ',
                                  ),
                                  onChanged: (value) => setState(() {
                                    _prices[line.id] = value;
                                    _error = null;
                                  }),
                                )
                              else
                                SalesRecordText.currency(_initialPrice(line)),
                              SalesRecordText('${line.quantity}'),
                              SalesRecordText('${_max(line)}'),
                              TextFormField(
                                key: ValueKey('revision-qty-${line.id}'),
                                enabled: _editable,
                                initialValue: '${_quantities[line.id]}',
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(8),
                                ],
                                decoration: const InputDecoration(
                                  isDense: true,
                                ),
                                onChanged: (v) => setState(() {
                                  _quantities[line.id] = int.tryParse(v) ?? 0;
                                  _error = null;
                                }),
                              ),
                              LineNoteButton(
                                item:
                                    '${line.styleCode} ${line.color} ${line.size}',
                                notes: _remarks[line.id]!,
                                onChanged: _editable
                                    ? (value) => setState(
                                        () => _remarks[line.id] = value,
                                      )
                                    : null,
                              ),
                            ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: _notes,
                      enabled: _editable,
                      maxLength: 1000,
                      decoration: const InputDecoration(labelText: '整单备注'),
                      onChanged: (v) => setState(() => _notes = v),
                    ),
                    if (_saving) const LinearProgressIndicator(),
                    if (_error case final message?)
                      Text(
                        message,
                        style: const TextStyle(color: salesErrorInk),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
