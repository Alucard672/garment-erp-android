import 'package:flutter/material.dart';

import 'draft.dart';
import 'design_system/components/document_totals_bar.dart';
import 'generated/api_schema.dart';
import 'display_decimal.dart';
import 'sales_amount.dart';
import 'sales_theme.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

BigInt? shipmentPaidCents(String input, String? total, PaymentMethod? method) =>
    input.trim().isNotEmpty
    ? salesCents(input.trim())
    : method == null || method == PaymentMethod.unpaid
    ? BigInt.zero
    : salesCents(total);

String? shipmentPaymentError(
  String input,
  String? total,
  PaymentMethod? method,
) {
  final cents = shipmentPaidCents(input, total, method);
  if (cents == null) return '请输入有效金额，最多两位小数。';
  if (cents > (salesCents(total) ?? BigInt.zero)) return '实收不能超过本单应收。';
  if (cents > BigInt.zero &&
      (method == null || method == PaymentMethod.unpaid)) {
    return '请为本次实收选择付款方式。';
  }
  return null;
}

Widget _paymentAction(
  String label,
  VoidCallback? onPressed,
  double minHeight,
) => TextButton(
  onPressed: onPressed,
  style: TextButton.styleFrom(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    minimumSize: Size(0, minHeight),
    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    textStyle: tabletButtonStyle.textStyle!
        .resolve({})!
        .copyWith(fontSize: TabletUi.tableText, fontWeight: FontWeight.w600),
  ),
  child: Text(label),
);

void _showPaymentReview(
  BuildContext context,
  List<(String, String)> amounts, {
  required int methodCount,
  String? error,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  showDialog<void>(
    context: context,
    builder: (context) => TabletDialog(
      title: const Text('收款明细'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (index, item) in amounts.indexed) ...[
              if (index == methodCount) const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Text(item.$1),
                    const SizedBox(width: 12),
                    Expanded(child: Text(item.$2, textAlign: TextAlign.end)),
                  ],
                ),
              ),
            ],
            if (error != null)
              Text(error, style: const TextStyle(color: salesErrorInk)),
          ],
        ),
      ),
      actions: [TabletAction('关闭', onPressed: () => Navigator.pop(context))],
    ),
  );
}

List<Widget> shipmentBalanceFigures(BigInt? gross, BigInt? actual) {
  final remainder = gross != null && actual != null ? gross - actual : null;
  final remainingLabel = remainder?.isNegative == true ? '超收' : '欠款';
  return [
    Text('合计实收  ${formatSaleMoney(actual)}'),
    Text(
      '本单$remainingLabel  ${formatSaleMoney(remainder?.abs())}',
      style: TextStyle(
        fontWeight: FontWeight.w600,
        color: remainder == null || remainder == BigInt.zero
            ? salesInk
            : remainder.isNegative
            ? salesErrorInk
            : salesWarning,
      ),
    ),
  ];
}

class ShipmentSettlement extends StatefulWidget {
  const ShipmentSettlement({
    super.key,
    required this.total,
    required this.paid,
    required this.method,
    this.onPaidChanged,
    this.onMethodChanged,
    this.onWriteOff,
    this.customerBalance,
    this.sidePanel = false,
    this.depositApplied,
  });

  final String? total;
  final String paid;
  final PaymentMethod? method;
  final ValueChanged<String>? onPaidChanged;
  final ValueChanged<PaymentMethod?>? onMethodChanged;
  final VoidCallback? onWriteOff;
  final Widget? customerBalance;
  final bool sidePanel;
  final BigInt? depositApplied;

  @override
  State<ShipmentSettlement> createState() => _ShipmentSettlementState();
}

class _ShipmentSettlementState extends State<ShipmentSettlement> {
  int _fillRevision = 0;

  @override
  Widget build(BuildContext context) {
    final total = widget.total;
    final paid = widget.paid;
    final method = widget.method;
    final onPaidChanged = widget.onPaidChanged;
    final gross = salesCents(total);
    final offset = widget.depositApplied ?? BigInt.zero;
    final hasOffset = offset > BigInt.zero && gross != null;
    final credit = hasOffset
        ? Text(
            '货款 ${formatSaleMoney(gross + offset)}  ·  定金抵扣 ${formatSaleMoney(offset)}',
            style: const TextStyle(
              color: salesPrimary,
              fontSize: TabletUi.caption,
            ),
          )
        : null;
    final actual = shipmentPaidCents(paid, total, method);
    final remainder = gross != null && actual != null ? gross - actual : null;
    final remainingLabel = remainder?.isNegative == true ? '超收' : '欠款';
    final canFill =
        onPaidChanged != null &&
        method != null &&
        method != PaymentMethod.unpaid &&
        remainder != null &&
        remainder > BigInt.zero;
    final error = shipmentPaymentError(paid, total, method);
    final paidField = TextFormField(
      key: ValueKey(_fillRevision),
      initialValue: paid,
      textAlign: TextAlign.end,
      enabled: onPaidChanged != null,
      onChanged: onPaidChanged,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: '实收（元）',
        hintText: actual == null ? null : salesCentsText(actual),
        isDense: true,
      ),
    );

    final fill = _paymentAction(
      '收齐余款',
      canFill
          ? () {
              FocusManager.instance.primaryFocus?.unfocus();
              onPaidChanged(salesCentsText(gross!));
              setState(() => _fillRevision++);
            }
          : null,
      kMinInteractiveDimension,
    );
    final balance = shipmentBalanceFigures(gross, actual);
    final reviews = <Widget>[
      _paymentAction(
        '收款明细',
        () => _showPaymentReview(
          context,
          [
            ('付款方式', method?.label ?? '未指定'),
            if (hasOffset) ...[
              ('实发货款', formatSaleMoney(gross + offset)),
              ('定金抵扣', formatSaleMoney(offset)),
            ],
            ('应收', formatSaleMoney(gross)),
            ('实收', formatSaleMoney(actual)),
            (remainingLabel, formatSaleMoney(remainder?.abs())),
          ],
          methodCount: 1,
          error: error,
        ),
        kMinInteractiveDimension,
      ),
      if (widget.onWriteOff != null)
        TabletAction('核销客户账款', onPressed: widget.onWriteOff),
    ];
    final issues = <Widget>[
      if (error != null && paid.isNotEmpty)
        Text(
          error,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
    ];
    if (widget.sidePanel) {
      const options = [PaymentMethod.unpaid, ...directSalePaymentMethods];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          SalesPanel(
            color: salesTint,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                ?credit,
                const Text(
                  '本单应收',
                  style: TextStyle(
                    color: salesPrimary,
                    fontSize: TabletUi.title,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    formatSaleMoney(gross),
                    style: const TextStyle(
                      color: salesPrimaryPressed,
                      fontWeight: FontWeight.w600,
                      fontSize: TabletUi.metric,
                    ),
                  ),
                ),
                ...balance,
              ],
            ),
          ),
          SalesPanel(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                if (widget.onMethodChanged == null)
                  Text('付款方式  ${method?.label ?? '未指定'}')
                else ...[
                  const Text(
                    '付款方式',
                    style: TextStyle(
                      fontSize: TabletUi.title,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  for (final methods in [options.take(3), options.skip(3)])
                    Row(
                      spacing: 6,
                      children: [
                        for (final item in methods)
                          Expanded(
                            child: Semantics(
                              selected: method == item,
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(
                                    0,
                                    kMinInteractiveDimension,
                                  ),
                                  backgroundColor: method == item
                                      ? salesTint
                                      : salesPaper,
                                  side: BorderSide(
                                    color: method == item
                                        ? salesPrimary
                                        : salesLineStrong,
                                  ),
                                  padding: EdgeInsets.zero,
                                ),
                                onPressed: () => widget.onMethodChanged!(item),
                                child: Text(item.label),
                              ),
                            ),
                          ),
                      ],
                    ),
                ],
                ?widget.customerBalance,
                Row(
                  spacing: 6,
                  children: [
                    Expanded(child: paidField),
                    fill,
                  ],
                ),
                ...issues,
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: reviews,
                ),
              ],
            ),
          ),
        ],
      );
    }
    return SalesPanel(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Wrap(
        spacing: 16,
        runSpacing: 5,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (widget.onMethodChanged != null)
            SizedBox(
              width: 125,
              child: DropdownButtonFormField<PaymentMethod>(
                initialValue: method,
                isExpanded: true,
                decoration: const InputDecoration(
                  isDense: true,
                  labelText: '付款方式',
                ),
                items: [
                  for (final item in PaymentMethod.values)
                    DropdownMenuItem(value: item, child: Text(item.label)),
                ],
                onChanged: widget.onMethodChanged,
              ),
            )
          else
            Text('付款方式  ${method?.label ?? '未指定'}'),
          ?widget.customerBalance,
          SizedBox(width: 140, child: paidField),
          fill,
          ?credit,
          Text(
            '本单应收  ${formatSaleMoney(gross)}',
            style: const TextStyle(
              color: salesPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          ...balance,
          ...reviews,
          ...issues,
        ],
      ),
    );
  }
}

const directSalePaymentMethods = [
  PaymentMethod.cash,
  PaymentMethod.wechat,
  PaymentMethod.alipay,
  PaymentMethod.card,
  PaymentMethod.bankTransfer,
];

extension PaymentBreakdownAmounts on PaymentBreakdown {
  String? amountFor(PaymentMethod method) => switch (method) {
    PaymentMethod.cash => cash,
    PaymentMethod.wechat => wechat,
    PaymentMethod.alipay => alipay,
    PaymentMethod.card => card,
    PaymentMethod.bankTransfer => bankTransfer,
    PaymentMethod.unpaid => null,
  };
}

/// Always uses the same amounts as saving the sale, including previous write-offs.
class DirectSaleTotals extends StatelessWidget {
  const DirectSaleTotals({
    super.key,
    required this.draft,
    this.compact = false,
  });

  final OrderDraft draft;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final outstanding = draft.saleOutstanding;
    final styles = draft.selectedLines.map((line) => line.style.id).toSet();
    final counts = [
      (styles.length, '款'),
      (draft.saleLineCount, '行'),
      (draft.total, '件'),
    ];
    final figures = [
      ('应收', draft.saleDue, salesPrimary),
      ('实收', draft.salePaid, salesInk),
      (
        outstanding != null && outstanding.isNegative ? '超收' : '欠款',
        outstanding?.abs(),
        outstanding == null || outstanding == BigInt.zero
            ? salesInk
            : outstanding.isNegative
            ? salesErrorInk
            : salesWarning,
      ),
    ];
    return DocumentTotalsBar(
      counts: counts,
      compact: compact,
      figures: [
        for (final (label, amount, color) in figures)
          (label, formatSaleMoney(amount), color),
      ],
    );
  }
}

/// Display the full amount due even before a payment method is used.
class SaleDueLabel extends StatelessWidget {
  const SaleDueLabel(this.due, {super.key});

  final BigInt? due;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        '合计应收  ${formatSaleMoney(due)}',
        style: salesTableCellStyle.copyWith(
          color: salesPrimary,
          fontWeight: FontWeight.w600,
          fontSize: TabletUi.body,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ),
  );
}

class DirectSaleSettlement extends StatefulWidget {
  const DirectSaleSettlement({
    super.key,
    required this.draft,
    this.onPaymentChanged,
    this.onWriteOff,
    this.customerBalance,
    this.showTotals = true,
    this.compact = false,
  });

  final OrderDraft draft;
  final void Function(PaymentMethod, String)? onPaymentChanged;
  final VoidCallback? onWriteOff;
  final Widget? customerBalance;
  final bool showTotals, compact;

  @override
  State<DirectSaleSettlement> createState() => _DirectSaleSettlementState();
}

class _DirectSaleSettlementState extends State<DirectSaleSettlement> {
  int _fillRevision = 0;
  late PaymentMethod _method =
      directSalePaymentMethods.where((method) {
        final amount = salesCents(widget.draft.salePayments[method]?.trim());
        return amount != null && amount > BigInt.zero;
      }).firstOrNull ??
      PaymentMethod.cash;

  bool get _editable =>
      !widget.draft.hasPending && widget.onPaymentChanged != null;

  String _amount(PaymentMethod option) {
    final input = widget.draft.salePayments[option]?.trim() ?? '';
    if (input.isEmpty) return '—';
    final cents = salesCents(input);
    if (cents == null || cents.toString().length > 24) return '格式有误';
    return formatSaleMoney(cents);
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final remaining = draft.saleOutstanding;
    final method = _method;
    final scale =
        MediaQuery.textScalerOf(context).scale(TabletUi.body) / TabletUi.body;
    final height = widget.compact ? 32.0 : 36.0;
    final input = TextFormField(
      key: ValueKey(('sale-payment', method)),
      initialValue: draft.salePayments[method] ?? '',
      textAlign: TextAlign.end,
      style: salesTableCellStyle.copyWith(
        fontSize: TabletUi.body,
        fontWeight: FontWeight.w600,
      ),
      textAlignVertical: TextAlignVertical.center,
      enabled: _editable,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      maxLength: 25,
      decoration: const InputDecoration(
        hintText: '0.00',
        counterText: '',
        prefixText: '¥ ',
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      ),
      onChanged: _editable
          ? (text) => setState(() => widget.onPaymentChanged!(method, text))
          : null,
    );
    final account = Tooltip(
      message: widget.onWriteOff == null ? '' : '核销客户账款',
      child: InkWell(
        onTap: widget.onWriteOff,
        child: Row(
          children: [
            const Icon(
              Icons.account_balance_wallet_outlined,
              size: 15,
              color: salesMuted,
            ),
            const SizedBox(width: 5),
            Expanded(
              child: DefaultTextStyle.merge(
                style: salesTableCellStyle.copyWith(color: salesMuted),
                child: widget.customerBalance ?? const Text('客户账款 —'),
              ),
            ),
            if (widget.onWriteOff != null) ...[
              const Text(
                '核销',
                style: TextStyle(
                  color: salesPrimary,
                  fontSize: TabletUi.tableText,
                ),
              ),
              const Icon(Icons.chevron_right, size: 15, color: salesPrimary),
            ],
          ],
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, bounds) {
        final width = bounds.maxWidth / scale;
        final count = (width / 62).floor().clamp(
          1,
          directSalePaymentMethods.length,
        );
        final methodWidth = (bounds.maxWidth - (count - 1) * 5) / count;
        final field = KeyedSubtree(
          key: ValueKey((_fillRevision, draft.customer?.id)),
          child: Semantics(label: '${method.label}收款金额（元）', child: input),
        );
        final due = SaleDueLabel(draft.saleDue);
        final paymentLabel = Text(
          '${method.label}收款',
          style: salesTableCellStyle,
        );
        final fill = _paymentAction(
          '收齐余款',
          _editable && remaining != null && remaining > BigInt.zero
              ? _collectRemaining
              : null,
          height,
        );
        final details = _paymentAction(
          '收款明细',
          _showBreakdown,
          widget.compact ? 26 : 32,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: 2,
          children: [
            Wrap(
              spacing: 5,
              runSpacing: 4,
              children: [
                for (final option in directSalePaymentMethods)
                  SizedBox(width: methodWidth, child: _methodButton(option)),
              ],
            ),
            if (width < 310) Align(alignment: Alignment.centerLeft, child: due),
            if (width >= 255)
              Row(
                spacing: 6,
                children: [
                  if (width >= 310) Expanded(child: due),
                  paymentLabel,
                  if (width >= 310)
                    SizedBox(width: bounds.maxWidth * .28, child: field)
                  else
                    Expanded(child: field),
                  fill,
                ],
              )
            else ...[
              paymentLabel,
              Row(
                spacing: 6,
                children: [
                  Expanded(child: field),
                  fill,
                ],
              ),
            ],
            if (width >= 255)
              Row(
                children: [
                  Expanded(child: account),
                  details,
                ],
              )
            else ...[
              account,
              Align(alignment: Alignment.centerRight, child: details),
            ],
            if (draft.recordedSettlement > BigInt.zero)
              Text('已核销或转出 ${formatSaleMoney(draft.recordedSettlement)}'),
            if (draft.transferred > BigInt.zero)
              Text('含核销账款 ${formatSaleMoney(draft.transferred)}'),
            if (widget.showTotals) ...[
              if (draft.salePaymentError case final error?)
                Text(error, style: const TextStyle(color: salesErrorInk)),
              DirectSaleTotals(draft: draft, compact: widget.compact),
            ],
          ],
        );
      },
    );
  }

  Widget _methodButton(PaymentMethod option) {
    final amount = _amount(option);
    final selected = _method == option;
    final recorded =
        (salesCents(widget.draft.salePayments[option]?.trim()) ?? BigInt.zero) >
        BigInt.zero;
    final ink = selected
        ? salesPaper
        : recorded
        ? salesPrimary
        : salesInk;
    return Semantics(
      button: true,
      selected: selected,
      child: Tooltip(
        message: '${option.label} · ${amount == '—' ? '尚未收款' : amount}',
        excludeFromSemantics: true,
        child: Material(
          color: selected
              ? salesPrimary
              : recorded
              ? salesTint
              : salesTableAlternate,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(salesControlRadius),
            side: BorderSide(color: selected ? salesPrimary : salesLine),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => _selectMethod(option),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
              constraints: BoxConstraints(minHeight: widget.compact ? 48 : 50),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    option.label,
                    style: TextStyle(
                      fontSize: TabletUi.body,
                      fontWeight: selected || recorded
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: ink,
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      amount,
                      style: salesTableCellStyle.copyWith(
                        fontSize: TabletUi.caption,
                        color: ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showBreakdown() {
    final draft = widget.draft;
    final remaining = draft.saleOutstanding;
    final amounts = [
      for (final method in directSalePaymentMethods)
        (method.label, _amount(method)),
      ('本单货款', formatSaleMoney(signedSalesCents(draft.estimatedAmount))),
      ('含核销账款', formatSaleMoney(draft.transferred)),
      if (draft.recordedSettlement > BigInt.zero)
        ('已核销或转出', formatSaleMoney(draft.recordedSettlement)),
      ('应收', formatSaleMoney(draft.saleDue)),
      ('实收', formatSaleMoney(draft.salePaid)),
      (
        remaining?.isNegative == true ? '超收' : '欠款',
        formatSaleMoney(remaining?.abs()),
      ),
    ];
    _showPaymentReview(
      context,
      amounts,
      methodCount: directSalePaymentMethods.length,
      error: draft.salePaymentError,
    );
  }

  void _collectRemaining() {
    final remaining = widget.draft.saleOutstanding;
    if (!_editable || remaining == null || remaining <= BigInt.zero) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final current =
        salesCents(widget.draft.salePayments[_method]?.trim()) ?? BigInt.zero;
    widget.onPaymentChanged!(_method, salesCentsText(current + remaining));
    setState(() => _fillRevision++);
  }

  void _selectMethod(PaymentMethod option) {
    FocusManager.instance.primaryFocus?.unfocus();
    final draft = widget.draft;
    final remainder = draft.saleOutstanding;
    if (_editable && remainder != null && remainder > BigInt.zero) {
      final current =
          salesCents(draft.salePayments[option]?.trim()) ?? BigInt.zero;
      if (current == BigInt.zero) {
        widget.onPaymentChanged!(option, salesCentsText(remainder));
        _fillRevision++;
      }
    }
    setState(() => _method = option);
  }
}

class ShipmentCustomerBalance extends StatefulWidget {
  const ShipmentCustomerBalance({super.key, required this.load});

  final Future<CustomerReceivableDetail> Function() load;

  @override
  State<ShipmentCustomerBalance> createState() =>
      _ShipmentCustomerBalanceState();
}

class _ShipmentCustomerBalanceState extends State<ShipmentCustomerBalance> {
  late final _account = widget.load();

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _account,
    builder: (context, state) {
      final amount = state.data?.receivableAmount;
      if (amount == null) return Text(state.hasError ? '客户账款 —' : '客户账款读取中');
      return Text(
        amount.startsWith('-')
            ? '客户结余 ¥${displayDecimal(amount.substring(1))}'
            : '客户欠款 ¥${displayDecimal(amount)}',
      );
    },
  );
}
