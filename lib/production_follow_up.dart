import 'tablet_access.dart';
import 'package:flutter/material.dart';

import 'api.dart';
import 'generated/api_schema.dart';
import 'production_task_dialogs.dart';
import 'record_pages.dart';
import 'sales_theme.dart';
import 'tablet_filter_panel.dart';

class ProductionFollowUp extends StatefulWidget {
  const ProductionFollowUp({
    super.key,
    required this.api,
    required this.token,
    required this.records,
  });

  final ErpApi api;
  final String token;

  final WidgetBuilder records;

  @override
  State<ProductionFollowUp> createState() => _ProductionFollowUpState();
}

class _ProductionFollowUpState extends State<ProductionFollowUp> {
  int _tab = 0;
  bool _showRecords = false;
  int _revision = 0;
  late Future<FollowUpOptions> _options = _loadOptions();

  Future<FollowUpOptions> _loadOptions() async => FollowUpOptions.fromJson(
    await widget.api.documentRequest(
      widget.token,
      ApiPath.productionFollowUpsCapabilitiesRetrieve,
    ),
  );

  void _refresh() => setState(() {
    _options = _loadOptions();
    _revision++;
  });

  Future<void> _openTask(FollowUpRead task) async {
    try {
      final options = await _options;
      final detail = FollowUpDetail.fromJson(
        await widget.api.documentRequest(
          widget.token,
          ApiPath.productionFollowUpsRetrieve(task.id),
        ),
      );
      if (!mounted) return;
      final changed = await showProductionTask(
        context,
        api: widget.api,
        token: widget.token,
        detail: detail,
        canComplete: options.canComplete,
      );
      if (mounted && changed) _refresh();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(requestFailure(error, '跟单任务读取失败，请重试。'))),
        );
      }
    }
  }

  Widget _tasks() => RecordList<FollowUpRead>(
    title: '生产跟单任务',
    hint: '搜索订货单号、客户或跟单要求',
    empty: '暂无生产跟单任务。',
    filterRevision: _revision,
    showSequence: true,
    inlineCount: true,
    compact: true,
    onOpen: _openTask,
    load: (search, page) => widget.api.list(
      token: widget.token,
      path: ApiPath.productionFollowUpsList,
      decode: FollowUpRead.fromJson,
      search: search,
      page: page,
    ),
    columns: const [
      (title: '订货单 / 客户', width: 148),
      (title: '跟单要求', width: 142),
      (title: '发起人', width: 84),
      (title: '任务状态', width: 82),
      (title: '回填结果', width: 158),
      (title: '操作', width: 76),
    ],
    cells: (task) => [
      RecordIdentity(task.orderCode, task.customerName),
      SalesRecordText(task.notes),
      SalesRecordText(task.createdByName),
      SalesRecordText(
        task.completedAt == null ? '待回填' : '已完成',
        emphasized: task.completedAt != null,
      ),
      SalesRecordText(
        task.results.isEmpty
            ? '—'
            : '${task.results.length} 条 · ${task.results.fold(0, (total, row) => total + row.quantity)} 件',
      ),
      SalesRecordAction(label: '查看', onPressed: () => _openTask(task)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final access = TabletAccess.of(context);
    const keys = ['progress', 'collaboration', 'tracking', 'notes'];
    const labels = ['生产进度', '协同分析', '跟单分析', '跟单记录'];
    final scoped = access?.menus != null;
    final tabs = scoped
        ? [
            for (final (i, key) in keys.indexed)
              if (access!.permits(key)) i,
          ]
        : [0, 1, 2];
    if (tabs.isEmpty) return const Center(child: Text('当前账号无权访问生产跟单。'));
    if (!tabs.contains(_tab)) _tab = tabs.first;
    if (scoped) widget.api.androidMenu = keys[_tab];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SalesTabs(
          labels: [for (final i in tabs) labels[i]],
          selected: tabs.indexOf(_tab),
          onSelect: (value) => setState(() => _tab = tabs[value]),
          action: _tab != 0
              ? null
              : Wrap(
                  spacing: 6,
                  children: [
                    if (!scoped && access?.notes == true)
                      TabletAction(
                        _showRecords ? '返回任务' : '跟单记录',
                        onPressed: () =>
                            setState(() => _showRecords = !_showRecords),
                      ),
                    if (!_showRecords) ...[
                      TabletAction('刷新', onPressed: _refresh),
                      FutureBuilder<FollowUpOptions>(
                        future: _options,
                        builder: (context, snapshot) =>
                            snapshot.data?.canCreate != true
                            ? const SizedBox.shrink()
                            : TabletAction(
                                '新增跟单任务',
                                primary: true,
                                icon: Icons.add,
                                onPressed: () async {
                                  final created =
                                      await showCreateProductionTask(
                                        context,
                                        api: widget.api,
                                        token: widget.token,
                                      );
                                  if (mounted && created) _refresh();
                                },
                              ),
                      ),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: 5),
        Expanded(
          child: switch (_tab) {
            3 => widget.records(context),
            0 when _showRecords => widget.records(context),
            0 => _tasks(),
            1 => const _PreviewTable(
              columns: [
                (title: '款号 / 颜色', width: 180),
                (title: '订货需求', width: 105),
                (title: '预计出货日期', width: 132),
                (title: '预计出货数量', width: 128),
                (title: '销售 / 跟单人', width: 135),
              ],
              message: '协同分析将按款号和颜色汇总订货需求与预计出货。',
            ),
            _ => const _PreviewTable(
              columns: [
                (title: '跟单人', width: 135),
                (title: '任务数', width: 100),
                (title: '已完成', width: 100),
                (title: '待完成', width: 100),
                (title: '逾期任务', width: 110),
              ],
              message: '跟单分析将在任务有记录后显示完成与逾期情况。',
            ),
          },
        ),
      ],
    );
  }
}

class _PreviewTable extends StatelessWidget {
  const _PreviewTable({required this.columns, required this.message});

  final List<RecordColumn> columns;
  final String message;

  @override
  Widget build(BuildContext context) => SalesPanel(
    child: Column(
      children: [
        SalesGrid(columns: columns, rows: const [], compact: true),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: salesMuted),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
