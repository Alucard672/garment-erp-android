import 'package:flutter/material.dart';

import 'api.dart' show RecordLoader;
import 'basic_settings_table.dart';
import 'generated/api_schema.dart';
import 'record_pages.dart';
import 'sales_amount.dart';
import 'sales_theme.dart';
import 'tablet_filter_panel.dart';

class CustomerBalanceList extends StatelessWidget {
  const CustomerBalanceList({
    super.key,
    required this.load,
    required this.revision,
    required this.onOpen,
    required this.onRefresh,
    this.chooseCustomer,
  });

  final RecordLoader<CustomerReceivable> load;
  final int revision;
  final ValueChanged<CustomerReceivable> onOpen;
  final VoidCallback onRefresh;
  final Widget Function(ValueChanged<String>)? chooseCustomer;

  @override
  Widget build(BuildContext context) => RecordList<CustomerReceivable>(
    title: '客户账款',
    inlineCount: true,
    filterRevision: revision,
    searchLabel: '客户搜索',
    hint: '名称、编号或电话',
    keywordAction: chooseCustomer,
    action: TabletAction('刷新', icon: Icons.refresh, onPressed: onRefresh),
    empty: '暂无客户欠款或退货结余。',
    load: load,
    onOpen: onOpen,
    pageActions: _customerTotals,
    columns: const [
      (title: '客户 / 编号', width: 134),
      (title: '款项性质', width: 85),
      (title: '金额（元）', width: 112),
      (title: '操作', width: 72),
    ],
    alignEnd: const {2},
    cells: (item) {
      final amount = signedSalesCents(item.receivableAmount);
      final due = amount != null && amount > BigInt.zero;
      final credit = amount != null && amount.isNegative;
      return [
        RecordIdentity(item.name, item.code),
        if (due)
          const SettingBadge.colors(
            '待收款',
            background: salesWarningSurface,
            foreground: salesWarning,
          )
        else if (credit)
          const SettingBadge('客户结余')
        else
          Text(amount == null ? '—' : '已结清'),
        AccountMoney(
          amount?.abs(),
          color: due ? salesWarning : salesIncomingInk,
        ),
        SalesRecordAction(
          label: due ? '核销' : '查看',
          onPressed: () => onOpen(item),
        ),
      ];
    },
  );

  Widget _customerTotals(List<CustomerReceivable> rows) {
    if (rows.isEmpty) return const SizedBox.shrink();
    var due = BigInt.zero, credit = BigInt.zero;
    for (final row in rows) {
      final net = signedSalesCents(row.receivableAmount);
      if (net == null) return const SizedBox.shrink();
      if (net.isNegative) {
        credit -= net;
      } else {
        due += net;
      }
    }
    return _PageTotals([
      ('待收款', due, salesWarning),
      ('客户结余', credit, salesIncomingInk),
    ]);
  }
}

class SupplierBalanceList extends StatelessWidget {
  const SupplierBalanceList({
    super.key,
    required this.load,
    required this.revision,
    required this.onOpen,
    required this.onRefresh,
    this.onAllReceipts,
  });

  final RecordLoader<SupplierBalanceRead> load;
  final int revision;
  final ValueChanged<SupplierBalanceRead> onOpen;
  final VoidCallback onRefresh;
  final VoidCallback? onAllReceipts;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final stacked =
          bounds.maxWidth < MediaQuery.textScalerOf(context).scale(678);
      return RecordList<SupplierBalanceRead>(
        title: '供应商账款',
        inlineCount: true,
        filterRevision: revision,
        searchLabel: '供应商搜索',
        hint: '名称或编号',
        empty: '暂无成衣采购账款。',
        load: load,
        onOpen: onOpen,
        action: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            if (onAllReceipts != null)
              TabletAction(
                '全部入库单',
                icon: Icons.history,
                onPressed: onAllReceipts,
              ),
            TabletAction('刷新', icon: Icons.refresh, onPressed: onRefresh),
          ],
        ),
        pageActions: _supplierTotals,
        columns: [
          (title: '供应商 / 编号', width: stacked ? 112 : 180),
          if (stacked)
            (title: '应付 / 已付', width: 102)
          else ...const [
            (title: '入库单数', width: 77),
            (title: '应付（元）', width: 110),
            (title: '已付（元）', width: 110),
          ],
          (title: '未付（元）', width: stacked ? 102 : 112),
          (title: '操作', width: stacked ? 84 : 89),
        ],
        alignEnd: stacked ? const {1, 2} : const {1, 2, 3, 4},
        cells: (item) => [
          RecordIdentity(
            item.supplierName,
            stacked
                ? '${item.supplierCode} · ${item.receiptCount} 单'
                : item.supplierCode,
          ),
          if (!stacked) SalesRecordText('${item.receiptCount}'),
          ...payableAmounts(
            item.totalAmount,
            item.paidAmount,
            item.outstandingAmount,
            stacked: stacked,
          ),
          SalesRecordAction(label: '查看明细', onPressed: () => onOpen(item)),
        ],
      );
    },
  );

  Widget _supplierTotals(List<SupplierBalanceRead> rows) {
    if (rows.isEmpty) return const SizedBox.shrink();
    var total = BigInt.zero, paid = BigInt.zero, outstanding = BigInt.zero;
    for (final row in rows) {
      final bill = salesCents(row.totalAmount);
      final settled = salesCents(row.paidAmount);
      final balance = salesCents(row.outstandingAmount);
      if (bill == null || settled == null || balance == null) {
        return const SizedBox.shrink();
      }
      total += bill;
      paid += settled;
      outstanding += balance;
    }
    return _PageTotals([
      ('应付', total, salesInk),
      ('已付', paid, salesIncomingInk),
      ('未付', outstanding, salesWarning),
    ]);
  }
}

// Each figure is summed from its own server field, for the displayed page only.
class _PageTotals extends StatelessWidget {
  const _PageTotals(this.totals);
  final List<(String, BigInt, Color)> totals;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
    child: Wrap(
      spacing: 24,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text('本页合计', style: salesTableHeadingStyle),
        for (final (label, amount, ink) in totals)
          Text.rich(
            TextSpan(
              text: '$label  ',
              children: [
                TextSpan(
                  text: formatSaleMoney(amount),
                  style: TextStyle(
                    color: ink,
                    fontWeight: FontWeight.w700,
                    fontSize: TabletUi.title,
                  ),
                ),
              ],
            ),
            style: salesTableCellStyle.copyWith(color: salesMuted),
          ),
      ],
    ),
  );
}

List<Widget> payableAmounts(
  String? total,
  String? paid,
  String? outstanding, {
  required bool stacked,
}) {
  final amounts = [
    AccountMoney(salesCents(total)),
    AccountMoney(salesCents(paid)),
  ];
  final balance = salesCents(outstanding);
  return [
    if (stacked)
      Column(crossAxisAlignment: CrossAxisAlignment.end, children: amounts)
    else
      ...amounts,
    AccountMoney(
      balance,
      color: balance == BigInt.zero ? salesMuted : salesWarning,
    ),
  ];
}

class AccountMoney extends StatelessWidget {
  const AccountMoney(this.cents, {super.key, this.color});
  final BigInt? cents;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final text = formatSaleMoney(cents);
    return Tooltip(
      message: text,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerRight,
        child: Text(
          text,
          style: salesTableCellStyle.copyWith(
            color: color ?? salesInk,
            fontWeight: color == null ? FontWeight.w400 : FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
