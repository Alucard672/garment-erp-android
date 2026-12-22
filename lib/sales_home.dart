import 'package:flutter/material.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart' as td;

import 'api.dart';
import 'generated/api_schema.dart';
import 'sales_theme.dart';
import 'tablet_access.dart';

/// An entry into an existing workspace. No draft or payment data is copied.
class ResumeTask extends StatelessWidget {
  const ResumeTask({
    super.key,
    required this.name,
    required this.kind,
    required this.state,
    required this.quantity,
    required this.action,
    required this.onOpen,
    required this.icon,
    this.warning = false,
    this.thumbnail,
  });

  final String name, kind, state, quantity, action;
  final VoidCallback onOpen;
  final IconData icon;
  final bool warning;
  final Widget? thumbnail;

  @override
  Widget build(BuildContext context) {
    final tag = DecoratedBox(
      decoration: BoxDecoration(
        color: warning ? salesWarningSurface : salesTableHeader,
        borderRadius: BorderRadius.circular(salesControlRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Text(
          state,
          style: salesTableCellStyle.copyWith(
            color: warning ? salesWarning : salesPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
    return Material(
      color: salesPaper,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              thumbnail ?? _ActionIcon(icon),
              const SizedBox(width: 12),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final title = Tooltip(
                      message: name,
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    );
                    if (box.maxWidth <
                        MediaQuery.textScalerOf(context).scale(460)) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          title,
                          const SizedBox(height: 5),
                          Wrap(
                            spacing: 10,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [Text(kind), tag, Text(quantity)],
                          ),
                        ],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(flex: 4, child: title),
                        Expanded(flex: 3, child: Text(kind)),
                        Expanded(
                          flex: 3,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: tag,
                          ),
                        ),
                        Expanded(flex: 3, child: Text(quantity)),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(width: 8),
              Text(
                action,
                style: const TextStyle(
                  color: salesPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Icon(Icons.chevron_right, size: 18, color: salesPrimary),
            ],
          ),
        ),
      ),
    );
  }
}

class SalesHome extends StatefulWidget {
  const SalesHome({
    super.key,
    required this.loadSummary,
    required this.onOrder,
    required this.onDispatch,
    required this.onSale,
    required this.onStock,
    required this.tasks,
    this.restoring = false,
    this.board,
  });
  final Future<SalesSummary> Function() loadSummary;
  final VoidCallback onOrder, onDispatch;
  final VoidCallback? onSale, onStock;
  final List<ResumeTask> tasks;
  final bool restoring;
  final Widget Function(SalesDashboard, Widget?)? board;

  @override
  State<SalesHome> createState() => _SalesHomeState();
}

class _SalesHomeState extends State<SalesHome> {
  late Future<SalesSummary> _summary = _loadSummary();
  String? _updated;
  bool _expanded = false;

  Future<SalesSummary> _loadSummary() async {
    final summary = await widget.loadSummary();
    final now = DateTime.now().toUtc().add(const Duration(hours: 8));
    String two(int value) => value.toString().padLeft(2, '0');
    _updated =
        '${two(now.month)}-${two(now.day)} ${two(now.hour)}:${two(now.minute)}';
    return summary;
  }

  @override
  Widget build(BuildContext context) {
    final access = TabletAccess.of(context);
    final actions = [
      if (access?.allows('orders') != false)
        _Shortcut(
          '新增客户订货',
          '按款录入需求',
          Icons.assignment_outlined,
          widget.onOrder,
          primary: true,
        ),
      if (widget.onSale case final sale?
          when access?.allows('fulfillment') != false)
        _Shortcut('现货开单', '开单与收款', Icons.receipt_long_outlined, sale),
      if (access?.allows('fulfillment') != false)
        _Shortcut(
          '订货发货',
          '按原单配货',
          Icons.local_shipping_outlined,
          widget.onDispatch,
        ),
      if (widget.onStock case final stock?
          when access?.permits('stock') != false)
        _Shortcut('查库存', '查色码与流水', Icons.inventory_2_outlined, stock),
    ];
    final title = Theme.of(context).textTheme.titleMedium;
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              final scale = MediaQuery.textScalerOf(context);
              if (box.maxWidth < scale.scale(700)) {
                final width = box.maxWidth < scale.scale(330)
                    ? box.maxWidth
                    : (box.maxWidth - 10) / 2;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final item in actions)
                      SizedBox(width: width, child: item),
                  ],
                );
              }
              return Row(
                spacing: 10,
                children: [
                  for (final item in actions)
                    Expanded(flex: item.primary ? 14 : 10, child: item),
                ],
              );
            },
          ),
          if (TabletAccess.of(context)?.salesSummary == false)
            _resume(context, compact: false)
          else
            FutureBuilder<SalesSummary>(
              future: _summary,
              builder: (context, state) {
                final data = state.data;
                final dashboard = data?.dashboard;
                final rich =
                    dashboard != null &&
                    dashboard.days.isNotEmpty &&
                    widget.board != null;
                final resume = _resume(context, compact: rich);
                final waiting =
                    state.connectionState == ConnectionState.waiting;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 6,
                  children: [
                    if (!rich) resume,
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Wrap(
                          spacing: 12,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text('经营情况', style: title),
                            Text(
                              rich
                                  ? '${dashboard.days.last.date} · 不含停用单据'
                                  : '累计 · 不含停用单据',
                              style: salesTableCellStyle,
                            ),
                          ],
                        ),
                        TextButton.icon(
                          onPressed: waiting
                              ? null
                              : () => setState(() {
                                  _summary = _loadSummary();
                                }),
                          icon: const Icon(Icons.refresh, size: 17),
                          label: Text(
                            waiting
                                ? '读取中…'
                                : data != null
                                ? '读取于 $_updated · 刷新'
                                : '重试',
                          ),
                        ),
                      ],
                    ),
                    if (state.hasError)
                      Text(requestFailure(state.error!, '暂时无法加载统计。'))
                    else if (data == null)
                      const Center(child: td.TLoading())
                    else if (rich)
                      widget.board!(
                        dashboard,
                        widget.tasks.isEmpty && !widget.restoring
                            ? null
                            : resume,
                      )
                    else
                      _totals(context, data),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _resume(BuildContext context, {required bool compact}) {
    final title = Theme.of(context).textTheme.titleMedium;
    if (compact && !widget.restoring) {
      return SalesPanel(
        color: salesTint,
        child: Column(
          children: [
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  child: Row(
                    spacing: 10,
                    children: [
                      Text('继续办理', style: title),
                      Text('${widget.tasks.length}'),
                      Expanded(
                        child: Text(
                          widget.tasks
                              .map((t) => '${t.name} · ${t.state}')
                              .join('　　'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(_expanded ? Icons.expand_less : Icons.expand_more),
                    ],
                  ),
                ),
              ),
            ),
            if (_expanded) ...widget.tasks,
          ],
        ),
      );
    }
    return SalesPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Expanded(child: Text('继续办理', style: title)),
                const Text('本机 · 当前工号', style: salesTableCellStyle),
              ],
            ),
          ),
          if (widget.tasks.isEmpty || widget.restoring) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  widget.restoring ? '正在读取本机单据…' : '暂无待继续的草稿、挂单或配货',
                  style: const TextStyle(color: salesMuted),
                ),
              ),
            ),
          ],
          for (final task in widget.tasks) ...[const Divider(height: 1), task],
        ],
      ),
    );
  }

  Widget _totals(BuildContext context, SalesSummary data) {
    final orders = _Metric('确认订货单', data.orderCount, '订货件数', data.ordered);
    final sales = _Metric('已保存销售单', data.shipmentCount, '已发件数', data.sent);
    return SalesPanel(
      color: salesTint,
      child: LayoutBuilder(
        builder: (context, box) =>
            box.maxWidth >= MediaQuery.textScalerOf(context).scale(590)
            ? Row(
                children: [
                  Expanded(child: orders),
                  const SizedBox(
                    height: 48,
                    child: VerticalDivider(width: 1, color: salesLineStrong),
                  ),
                  Expanded(child: sales),
                ],
              )
            : Column(children: [orders, const Divider(height: 1), sales]),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.title, this.count, this.units, this.quantity);
  final String title, units;
  final int count, quantity;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 8,
      spacing: 12,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: salesMuted)),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$count',
                    style: const TextStyle(
                      fontSize: TabletUi.metric,
                      color: salesPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const TextSpan(text: ' 单'),
                ],
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(units, style: const TextStyle(color: salesMuted)),
            Text('$quantity 件', style: Theme.of(context).textTheme.titleMedium),
          ],
        ),
      ],
    ),
  );
}

class _ActionIcon extends StatelessWidget {
  const _ActionIcon(this.icon);
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(
      color: salesTableHeader,
      borderRadius: BorderRadius.circular(salesPanelRadius),
    ),
    child: Icon(icon, size: 22, color: salesPrimary),
  );
}

class _Shortcut extends StatelessWidget {
  const _Shortcut(
    this.label,
    this.caption,
    this.icon,
    this.open, {
    this.primary = false,
  });
  final String label, caption;
  final IconData icon;
  final VoidCallback open;
  final bool primary;

  @override
  Widget build(BuildContext context) => Material(
    color: primary ? salesPrimary : salesPaper,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(salesPanelRadius),
      side: BorderSide(color: primary ? salesPrimary : salesLine),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: open,
      child: Tooltip(
        message: caption,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 46),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [
                Icon(
                  icon,
                  color: primary ? salesPaper : salesPrimary,
                  size: 20,
                ),
                Flexible(
                  child: Text(
                    label,
                    style: TextStyle(
                      color: primary ? salesPaper : salesPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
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
