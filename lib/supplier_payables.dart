import 'package:flutter/material.dart';

import 'api.dart';
import 'basic_settings_table.dart';
import 'garment_payment.dart';
import 'generated/api_schema.dart';
import 'partner_accounts.dart';
import 'record_pages.dart';
import 'sales_amount.dart';
import 'sales_theme.dart';

class SupplierPayables extends StatelessWidget {
  const SupplierPayables({
    super.key,
    required this.api,
    required this.employee,
    required this.refreshRevision,
    required this.onChanged,
  });

  final ErpApi api;
  final LoginResult employee;
  final int refreshRevision;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    void open(SupplierBalanceRead? item) => showRecordDetail(
      context,
      maxWidth: 860,
      expandInWorkspace: true,
      scrollBody: false,
      title: item == null
          ? '全部供应商 · 成衣采购入库'
          : '${item.supplierName} · ${item.supplierCode}',
      child: _SupplierLedger(
        api: api,
        employee: employee,
        supplier: item,
        onChanged: onChanged,
      ),
    );
    return SupplierBalanceList(
      revision: refreshRevision,
      onOpen: open,
      // Suppliers whose receipts are all voided may not appear in balances.
      onAllReceipts: () => open(null),
      onRefresh: onChanged,
      load: (query, page) => api.list(
        token: employee.token,
        path: ApiPath.supplierBalancesList,
        decode: SupplierBalanceRead.fromJson,
        search: query,
        page: page,
      ),
    );
  }
}

class _SupplierLedger extends StatefulWidget {
  const _SupplierLedger({
    required this.api,
    required this.employee,
    required this.supplier,
    required this.onChanged,
  });

  final ErpApi api;
  final LoginResult employee;
  final SupplierBalanceRead? supplier;
  final VoidCallback onChanged;

  @override
  State<_SupplierLedger> createState() => _SupplierLedgerState();
}

enum _LedgerFilter { all, outstanding, voided }

class _SupplierLedgerState extends State<_SupplierLedger> {
  var _filter = _LedgerFilter.all;
  var _revision = 0;

  void _refresh() {
    if (!mounted) return;
    setState(() => _revision++);
    widget.onChanged();
  }

  void _open(GarmentPayableRead item) => showGarmentPayments(
    context,
    api: widget.api,
    employee: widget.employee,
    receipt: item,
    onChanged: _refresh,
  );

  Widget _toolbar(BuildContext context, Widget keyword) {
    final scale = MediaQuery.textScalerOf(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        runSpacing: 4,
        spacing: 8,
        children: [
          SizedBox(width: scale.scale(320), child: keyword),
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              SegmentedButton<_LedgerFilter>(
                showSelectedIcon: false,
                style: salesQuerySegmentStyle,
                segments: const [
                  ButtonSegment(value: _LedgerFilter.all, label: Text('全部')),
                  ButtonSegment(
                    value: _LedgerFilter.outstanding,
                    label: Text('仅未付'),
                  ),
                  ButtonSegment(
                    value: _LedgerFilter.voided,
                    label: Text('已停用'),
                  ),
                ],
                selected: {_filter},
                onSelectionChanged: (value) => setState(() {
                  _filter = value.single;
                  _revision++;
                }),
              ),
              IconButton(
                tooltip: '刷新账款',
                onPressed: _refresh,
                icon: const Icon(Icons.refresh, size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _status(GarmentPayableRead item) {
    if (item.isVoid) return const DocumentStatusTag('已停用');
    if (salesCents(item.outstandingAmount) == BigInt.zero) {
      return const SettingBadge('已结清');
    }
    if (salesCents(item.paidAmount) == BigInt.zero) {
      return const SettingBadge('未付款', warm: true);
    }
    return const SettingBadge.colors(
      '部分付款',
      background: salesInfoSurface,
      foreground: salesInfoInk,
    );
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: pageInsets,
    child: LayoutBuilder(
      builder: (context, bounds) {
        final all = widget.supplier == null;
        final stacked =
            bounds.maxWidth <
            MediaQuery.textScalerOf(context).scale(all ? 832 : 712);
        return RecordList<GarmentPayableRead>(
          title: '成衣采购账款',
          inlineCount: true,
          filterRevision: _revision,
          searchLabel: '入库单搜索',
          hint: widget.supplier == null
              ? '供应商、入库单号、来源单号或付款单号'
              : '入库单号、来源单号或付款单号',
          empty: switch (_filter) {
            _LedgerFilter.all => '暂无采购入库单。',
            _LedgerFilter.outstanding => '没有未付的采购入库单。',
            _LedgerFilter.voided => '没有已停用的采购入库单。',
          },
          queryToolbar: (keyword) => _toolbar(context, keyword),
          load: (query, page) => widget.api.list(
            token: widget.employee.token,
            path: ApiPath.garmentPayablesList,
            decode: GarmentPayableRead.fromJson,
            search: query,
            page: page,
            query: {
              if (widget.supplier case final supplier?)
                'supplier_id': '${supplier.supplierId}',
              if (_filter == _LedgerFilter.outstanding) 'outstanding': 'true',
              if (_filter == _LedgerFilter.voided) 'is_void': 'true',
            },
          ),
          columns: stacked
              ? const [
                  (title: '入库单 / 来源', width: 124),
                  (title: '入库额 / 已付', width: 96),
                  (title: '未付 / 状态', width: 96),
                  (title: '操作', width: 84),
                ]
              : [
                  (title: '入库单 / 来源', width: 128),
                  if (all) (title: '供应商 / 编号', width: 120),
                  (title: '入库日期', width: 88),
                  (title: '入库金额（元）', width: 108),
                  (title: '已付（元）', width: 106),
                  (title: '未付（元）', width: 106),
                  (title: '状态', width: 84),
                  (title: '操作', width: 92),
                ],
          alignEnd: stacked
              ? const {1, 2}
              : all
              ? const {3, 4, 5}
              : const {2, 3, 4},
          rowColor: (item) => item.isVoid ? salesDisabledRow : salesPaper,
          cells: (item) {
            final amounts = payableAmounts(
              item.totalAmount,
              item.paidAmount,
              item.outstandingAmount,
              stacked: stacked,
            );
            return [
              if (stacked) ...[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    RecordIdentity(item.code, item.sourceRef),
                    if (all)
                      RecordIdentity(
                        item.supplierName,
                        item.supplierCode,
                        emphasized: false,
                      ),
                    SalesRecordText(item.businessDate),
                  ],
                ),
                amounts.first,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: 4,
                  children: [amounts.last, _status(item)],
                ),
              ] else ...[
                RecordIdentity(item.code, item.sourceRef),
                if (all) RecordIdentity(item.supplierName, item.supplierCode),
                SalesRecordText(item.businessDate),
                ...amounts,
                _status(item),
              ],
              SalesRecordAction(label: '付款明细', onPressed: () => _open(item)),
            ];
          },
          onOpen: _open,
        );
      },
    ),
  );
}
