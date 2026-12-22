import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart' as td;

import '../../api.dart';
import '../../document_list_filters.dart';
import '../../generated/api_schema.dart' show ApiPath;
import '../../list_filter_fields.dart';
import '../../record_pages.dart';
import '../../tablet_filter_panel.dart';
import '../foundation/sales_theme.dart';
import '../layouts/tablet_dialog.dart';

void _feedback(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class GalleryControls extends StatefulWidget {
  const GalleryControls({super.key});

  @override
  State<GalleryControls> createState() => _GalleryControlsState();
}

class _GalleryControlsState extends State<GalleryControls> {
  final _customer = TextEditingController();
  final _quantity = TextEditingController(text: '0');
  final _customerFocus = FocusNode();
  bool _loading = false;
  String _mode = '批次';

  @override
  void dispose() {
    _customer.dispose();
    _quantity.dispose();
    _customerFocus.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 850));
    if (!mounted) return;
    setState(() => _loading = false);
    _feedback(context, '示例加载完成');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('操作按钮', style: Theme.of(context).textTheme.titleSmall),
        SaleToolbarScope(
          compact: false,
          paddedTargets: true,
          child: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              TabletAction(
                '保存示例',
                primary: true,
                onPressed: () => _feedback(context, '示例已保存'),
              ),
              TabletAction('定位输入框', onPressed: _customerFocus.requestFocus),
              const TabletAction('已禁用', onPressed: null),
              TabletAction(
                _loading ? '加载中' : '模拟加载',
                onPressed: _loading ? null : _load,
              ),
              if (_loading)
                Semantics(
                  label: '正在加载',
                  liveRegion: true,
                  child: const td.TLoading(),
                ),
            ],
          ),
        ),
        Text(
          '按住按钮查看按下效果，按 Tab 切换焦点。',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 16),
        Text('输入与校验', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 170,
              child: ListFilterLabel(
                '客户',
                child: TextField(
                  controller: _customer,
                  focusNode: _customerFocus,
                  decoration: const InputDecoration(hintText: '输入客户名称'),
                ),
              ),
            ),
            SizedBox(
              width: 146,
              child: ListFilterLabel(
                '数量',
                child: TextFormField(
                  controller: _quantity,
                  keyboardType: TextInputType.number,
                  autovalidateMode: AutovalidateMode.always,
                  validator: (value) =>
                      (int.tryParse(value ?? '') ?? 0) > 0 ? null : '请输入正整数',
                ),
              ),
            ),
            const SizedBox(
              width: 146,
              child: ListFilterLabel(
                '单号',
                child: TextField(
                  enabled: false,
                  decoration: InputDecoration(hintText: '保存后生成'),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('查询方式', style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 6),
        SegmentedButton<String>(
          style: salesQuerySegmentStyle,
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: '批次', label: Text('批次查询')),
            ButtonSegment(value: '明细', label: Text('明细查询')),
          ],
          selected: {_mode},
          onSelectionChanged: (value) => setState(() => _mode = value.single),
        ),
      ],
    );
  }
}

const _records = [
  (
    code: 'XS-001',
    customer: '春禾服饰',
    quantity: 8,
    amount: '384.00',
    status: '已保存',
  ),
  (
    code: 'XS-002',
    customer: '云棉商行',
    quantity: 2,
    amount: '96.00',
    status: '已停用',
  ),
  (
    code: 'XS-003',
    customer: '春禾服饰',
    quantity: 5,
    amount: '240.00',
    status: '已修改',
  ),
];

class GalleryTable extends StatefulWidget {
  const GalleryTable({super.key});

  @override
  State<GalleryTable> createState() => _GalleryTableState();
}

class _GalleryTableState extends State<GalleryTable> {
  static const _pageSize = 2;
  int _page = 1;
  final _search = TextEditingController();
  String _query = '', _status = '全部', _appliedStatus = '全部';
  String _customer = '全部';
  bool _expanded = false;
  bool? _ascending;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _apply() => setState(() {
    _query = _search.text.trim().toLowerCase();
    _appliedStatus = _status;
    _expanded = false;
    _page = 1;
  });

  void _clear() {
    _search.clear();
    setState(() {
      _query = '';
      _customer = _status = _appliedStatus = '全部';
      _expanded = false;
      _ascending = null;
      _page = 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final rows = _records
        .where(
          (row) =>
              (_customer == '全部' || row.customer == _customer) &&
              (_appliedStatus == '全部' || row.status == _appliedStatus) &&
              (row.code.toLowerCase().contains(_query) ||
                  row.customer.contains(_query)),
        )
        .toList();
    if (_ascending != null) {
      rows.sort(
        (a, b) => _ascending!
            ? a.quantity.compareTo(b.quantity)
            : b.quantity.compareTo(a.quantity),
      );
    }
    final visibleRows = rows
        .skip((_page - 1) * _pageSize)
        .take(_pageSize)
        .toList();
    const options = {'全部': '全部', '已保存': '已保存', '已修改': '已修改', '已停用': '已停用'};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CatalogQueryBar(
          keyword: ListFilterLabel(
            '客户 / 批次',
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: listFilterDecoration,
              onSubmitted: (_) => _apply(),
            ),
          ),
          quickFilter: ListFilterSelect<String>(
            label: '客户名称',
            value: _customer,
            valueText: _customer,
            options: {
              '全部': '全部',
              for (final row in _records) row.customer: row.customer,
            },
            onSelected: (customer) => setState(() {
              _customer = customer;
              _page = 1;
            }),
          ),
          applied: {if (_appliedStatus != '全部') 'status': _appliedStatus},
          onToggle: () => setState(() {
            _status = _appliedStatus;
            _expanded = !_expanded;
          }),
          onRemove: (_) => setState(() {
            _status = _appliedStatus = '全部';
            _page = 1;
          }),
          panel: !_expanded
              ? null
              : TabletFilterPanel(
                  fields: [
                    ListFilterSelect<String>(
                      label: '单据状态',
                      value: _status,
                      valueText: _status,
                      options: options,
                      onSelected: (value) => setState(() => _status = value),
                    ),
                  ],
                  actions: const [],
                ),
          actions: [
            TabletAction('查询', primary: true, onPressed: _apply),
            TabletAction('清除', onPressed: _clear),
          ],
        ),
        SalesGrid(
          columns: const [
            (title: '批次', width: 90),
            (title: '客户', width: 96),
            (title: '数量', width: 66),
            (title: '金额', width: 76),
            (title: '状态', width: 76),
          ],
          alignEnd: const {2, 3},
          minRowHeight: TabletUi.rowHeight,
          headerWidgets: {
            2: SortableTableHeader(
              '数量',
              ascending: _ascending,
              onPressed: () => setState(() {
                _ascending = _ascending != true;
                _page = 1;
              }),
            ),
          },
          rowColors: [
            for (final (i, row) in visibleRows.indexed)
              row.status == '已停用'
                  ? salesDisabledRow
                  : i.isOdd
                  ? salesTableAlternate
                  : salesPaper,
          ],
          rows: [
            for (final row in visibleRows)
              [
                SalesRecordText(row.code, emphasized: true),
                SalesRecordText(row.customer),
                SalesRecordText(row.quantity.toString()),
                SalesRecordText.currency(row.amount),
                DocumentStatusTag(row.status),
              ],
          ],
        ),
        if (rows.isEmpty)
          SalesListFeedback(
            icon: Icons.search_off,
            message: '没有符合条件的示例单据',
            retryLabel: '清空筛选',
            onRetry: _clear,
          ),
        const SizedBox(height: 8),
        SalesListFooter(
          countLabel: '共 ${rows.length} 条示例单据',
          pagination: SalesListPagination(
            page: _page,
            pageLabel:
                '第 $_page / ${rows.isEmpty ? 1 : (rows.length / _pageSize).ceil()} 页',
            hasNext: _page * _pageSize < rows.length,
            onPage: (page) => setState(() => _page = page),
          ),
        ),
        const ExpansionTile(
          title: Text('销售订货筛选示例'),
          children: [_OrderFilterPreview()],
        ),
      ],
    );
  }
}

class _OrderFilterPreview extends StatefulWidget {
  const _OrderFilterPreview();

  @override
  State<_OrderFilterPreview> createState() => _OrderFilterPreviewState();
}

class _OrderFilterPreviewState extends State<_OrderFilterPreview> {
  // Exercise the same selector and criteria logic without a live ERP account.
  final _api = ErpApi(
    baseUrl: 'https://gallery.invalid',
    client: MockClient((request) async {
      final keyword = request.url.queryParameters['search'] ?? '';
      final names = request.url.path == ApiPath.customersList
          ? _records.map((row) => row.customer).toSet().toList()
          : ['门店一组', '门店二组'];
      final results = [
        for (final (index, name) in names.indexed)
          if (name.contains(keyword))
            {'id': index + 1, 'name': name, 'code': 'DEMO-${index + 1}'},
      ];
      return http.Response.bytes(
        utf8.encode(jsonEncode({'count': results.length, 'results': results})),
        200,
        headers: {'content-type': 'application/json'},
      );
    }),
  );

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DocumentListFilters(
    kind: DocumentListKind.order,
    detail: false,
    api: _api,
    token: '',
    initialSearch: '',
    searchHint: '单号、客户或款号',
    onApply: (_) => _feedback(context, '已应用示例条件，仅本地演示。'),
  );
}

class GalleryOverlays extends StatefulWidget {
  const GalleryOverlays({super.key});

  @override
  State<GalleryOverlays> createState() => _GalleryOverlaysState();
}

class _GalleryOverlaysState extends State<GalleryOverlays> {
  static const _states = ['就绪', '加载', '空数据', '错误'];
  int _state = 0;
  int _revision = 0;

  void _select(int state) => setState(() {
    _revision++;
    _state = state;
  });

  Future<void> _retry() async {
    _select(1);
    final revision = _revision;
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted || revision != _revision) return;
    _select(0);
    _feedback(context, '已重新加载示例');
  }

  Future<void> _showConfirmation() async {
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialog) => TabletDialog(
        title: const Text('保存示例'),
        content: const Text('确认保存当前展示的设置？'),
        actions: [
          TabletAction('取消', onPressed: () => Navigator.pop(dialog, false)),
          TabletAction(
            '确认',
            primary: true,
            onPressed: () => Navigator.pop(dialog, true),
          ),
        ],
      ),
    );
    if (mounted && accepted == true) _feedback(context, '示例设置已保存');
  }

  Future<void> _editNote() {
    var note = '';
    return showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, update) => TabletFormExitGuard(
          dirty: note.isNotEmpty,
          saving: false,
          child: TabletDialog(
            title: const Text('编辑示例备注'),
            content: TextField(
              decoration: const InputDecoration(labelText: '备注'),
              onChanged: (value) => update(() => note = value),
            ),
            actions: [
              TabletAction('取消', onPressed: () => Navigator.maybePop(dialog)),
              TabletAction(
                '保存',
                primary: true,
                onPressed: () => Navigator.pop(dialog),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openDrawer() async {
    final selected = await showGeneralDialog<int>(
      context: context,
      barrierDismissible: true,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      transitionDuration: const Duration(milliseconds: 200),
      transitionBuilder: (context, animation, secondary, child) =>
          SlideTransition(
            position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
                .animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  ),
                ),
            child: child,
          ),
      pageBuilder: (dialog, _, _) => Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Drawer(
          width: 320,
          child: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '预览状态',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    TabletCloseButton(onPressed: () => Navigator.pop(dialog)),
                  ],
                ),
                for (var i = 0; i < _states.length; i++)
                  ListTile(
                    title: Text(_states[i]),
                    selected: _state == i,
                    trailing: _state == i ? const Icon(Icons.check) : null,
                    onTap: () => Navigator.pop(dialog, i),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (mounted && selected != null) _select(selected);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          TabletAction('确认弹窗', onPressed: _showConfirmation),
          TabletAction('编辑备注', onPressed: _editNote),
          TabletAction('打开抽屉', onPressed: _openDrawer),
          TabletAction('消息提示', onPressed: () => _feedback(context, '示例操作已完成')),
        ],
      ),
      const SizedBox(height: 12),
      SalesTabs(labels: _states, selected: _state, onSelect: _select),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: switch (_state) {
          1 => Center(
            child: Semantics(
              liveRegion: true,
              label: '正在加载',
              child: const td.TLoading(),
            ),
          ),
          2 => const SalesListFeedback(
            icon: Icons.inbox_outlined,
            message: '暂无单据',
          ),
          3 => SalesListFeedback(
            icon: Icons.error_outline,
            message: '示例加载失败',
            description: '点击重试可重新载入。',
            onRetry: _retry,
          ),
          _ => const SalesListFeedback(
            icon: Icons.check_circle_outline,
            message: '示例已就绪',
          ),
        },
      ),
    ],
  );
}
