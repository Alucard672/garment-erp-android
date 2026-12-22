import 'package:flutter/material.dart';

import 'api.dart';
import 'generated/api_schema.dart';
import 'list_filter_fields.dart';
import 'record_pages.dart';
import 'sales_theme.dart';
import 'wheel_date.dart';
import 'tablet_filter_panel.dart';
import 'tablet_dialog.dart';
import 'style_details.dart';

class StockList extends StatefulWidget {
  const StockList({
    super.key,
    required this.api,
    required this.token,
    this.active = true,
    this.showFiltersInitially = false,
  });
  final bool active;
  final ErpApi api;
  final bool showFiltersInitially;
  final String token;
  @override
  State<StockList> createState() => _StockListState();
}

class _StockListState extends State<StockList> {
  static const fields = {'style_code': '款号', 'style_name': '款号名称'};
  static const dictionary = {
    'color': '颜色',
    'size': '尺码',
    'season': '季节',
    'brand': '品牌',
    'category': '类别',
  };
  final _text = {
    for (final key in [...fields.keys, 'launch_from', 'launch_to'])
      key: TextEditingController(),
  };
  final _chosen = <String, DictionaryEntry>{};
  Map<String, DictionaryEntry> _savedChoices = {};
  late bool _expanded = widget.showFiltersInitially;
  String _status = 'active';
  WarehouseRead? _warehouse;
  Map<String, String> _applied = {'status': 'active'};
  String _ordering = 'style_code';
  int _revision = 0;
  int _reset = 0;
  String? _error;

  void _apply() {
    final filters = <String, String>{
      for (final key in fields.keys)
        if (_text[key]!.text.trim().isNotEmpty) key: _text[key]!.text.trim(),
      for (final e in _chosen.entries) e.key: e.value.label,
      if (_status.isNotEmpty) 'status': _status,
      if (_warehouse != null) 'warehouse_id': _warehouse!.id.toString(),
    };
    for (final key in ['launch_from', 'launch_to']) {
      final raw = _text[key]!.text.trim();
      if (raw.isEmpty) continue;
      final date = parseBusinessDate(raw);
      if (date == null) {
        setState(() => _error = '请输入有效的上架日期（YYYY-MM-DD）');
        return;
      }
      filters[key] = displayDate(date.toIso8601String());
    }
    if (filters.containsKey('launch_from') &&
        filters.containsKey('launch_to') &&
        filters['launch_from']!.compareTo(filters['launch_to']!) > 0) {
      setState(() => _error = '截止日期不能早于起始日期');
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _applied = filters;
      _savedChoices = Map.of(_chosen);
      _expanded = false;
      _error = null;
      _revision++;
    });
  }

  void _clear() {
    FocusManager.instance.primaryFocus?.unfocus();
    for (final controller in _text.values) {
      controller.clear();
    }
    setState(() {
      _chosen.clear();
      _savedChoices.clear();
      _expanded = false;
      _warehouse = null;
      _status = '';
      _applied = {};
      _error = null;
      _reset++;
    });
  }

  @override
  void dispose() {
    for (final controller in _text.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _date(String key, String label) => WheelDateInput(
    showFilterLabel: true,
    label: label,
    controller: _text[key]!,
    decoration: listFilterDecoration.copyWith(hintText: '年-月-日'),
    onChanged: (_) {},
    onSubmitted: (_) => _apply(),
  );

  Widget _dictionary(String kind, String label) => styleDictionaryFilter(
    api: widget.api,
    token: widget.token,
    kind: kind,
    label: label,
    value: _chosen[kind],
    onSelected: (item) => setState(() {
      if (item == null) {
        _chosen.remove(kind);
      } else {
        _chosen[kind] = item;
      }
    }),
  );

  void _toggleFilters() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      if (_expanded) {
        for (final entry in _text.entries) {
          entry.value.text = _applied[entry.key] ?? '';
        }
        _chosen
          ..clear()
          ..addAll(_savedChoices);
        _status = _applied['status'] ?? '';
        _error = null;
      }
      _expanded = !_expanded;
    });
  }

  Widget _sortHeader(String title, String field) => SortableTableHeader(
    title,
    ascending: _ordering == field
        ? true
        : _ordering == '-$field'
        ? false
        : null,
    onPressed: () => setState(() {
      _ordering = _ordering == field ? '-$field' : field;
      _revision++;
    }),
  );

  Future<void> _showStyleStock(StockStyleRead style) {
    final warehouse = _warehouse;
    return showTabletPageDialog<void>(
      context,
      width: 940,
      height: 560,
      builder: (dialog) => Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text('库存明细 · ${style.styleCode} · ${style.styleName}'),
          actions: [TabletCloseButton(onPressed: () => Navigator.pop(dialog))],
        ),
        body: RecordList<StockRead>(
          title: '库存明细',
          pageActions: (_) => Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
            child: Text(
              '${warehouse?.name ?? '全部仓库'} · 本款全部色码',
              style: salesTableHeadingStyle,
            ),
          ),
          hint: '搜索仓库或颜色',
          empty: '暂无色码库存。',
          showSequence: true,
          inlineCount: true,
          compact: true,
          onOpen: _showMovements,
          load: (search, page) => widget.api.list(
            token: widget.token,
            path: ApiPath.stockList,
            decode: StockRead.fromJson,
            search: search,
            page: page,
            query: {
              'sales_only': 'true',
              'style_id': '${style.styleId}',
              if (warehouse != null) 'warehouse_id': '${warehouse.id}',
            },
          ),
          columns: const [
            (title: '仓库 / 门店', width: 144),
            (title: '颜色', width: 100),
            (title: '尺码', width: 88),
            (title: '在库件数', width: 100),
            (title: '操作', width: 92),
          ],
          alignEnd: const {3},
          cells: (item) => [
            SalesRecordText(item.warehouse),
            SalesRecordText(item.color),
            SalesRecordText(item.size),
            _stockQuantity(item.quantity),
            SalesRecordAction(
              label: '库存流水',
              onPressed: () => _showMovements(item),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stockQuantity(int quantity, {bool total = false}) => Text(
    '$quantity',
    style: salesTableCellStyle.copyWith(
      fontSize: total ? TabletUi.title : TabletUi.tableText,
      color: quantity < 0 ? salesWarning : salesInk,
      fontWeight: FontWeight.w600,
    ),
  );

  void _showMovements(StockRead item) => showSkuMovements(
    context,
    api: widget.api,
    token: widget.token,
    title: '${item.styleCode} · ${item.color} / ${item.size}',
    skuId: item.skuId,
    warehouseName: item.warehouse,
    warehouseId: item.warehouseId,
  );

  Widget _warehouseFilter() => ListFilterLookup<WarehouseRead>(
    label: '门店 / 仓库',
    allLabel: '全部仓库',
    value: _warehouse,
    name: (w) => w.name,
    code: (w) => w.code,
    onSelected: (w) => setState(() {
      _warehouse = w;
      _applied = {..._applied}..remove('warehouse_id');
      if (w != null) _applied['warehouse_id'] = w.id.toString();
      _revision++;
    }),
    load: (query, page) async {
      final result = await widget.api.list(
        token: widget.token,
        path: ApiPath.warehousesList,
        decode: WarehouseRead.fromJson,
        search: query,
        page: page,
        query: const {'include_inactive': 'true'},
      );
      return (items: result.items, hasNext: result.hasNext);
    },
  );

  void _removeFilter(String key) {
    // Changing an applied chip must not submit a pending colour choice.
    setState(() {
      _text[key]?.clear();
      _chosen.remove(key);
      _savedChoices.remove(key);
      if (key == 'status') _status = '';
      if (key == 'warehouse_id') _warehouse = null;
      _applied = {..._applied}..remove(key);
      _revision++;
    });
  }

  Widget _legend() {
    final pendingColor = _chosen['color']?.label != _applied['color'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      primary: false,
      child: Row(
        spacing: 8,
        children: [
          if (pendingColor)
            Text(
              '颜色待查询',
              style: salesTableHeadingStyle.copyWith(color: salesWarning),
            ),
          Text(
            '${_warehouse?.name ?? '全部仓库'} · ${_applied['color'] ?? '全部颜色'}',
            style: salesTableHeadingStyle,
          ),
          if (_applied['status'] case final status?)
            Text(
              status == 'active' ? '启用商品' : '停用商品',
              style: salesTableCellStyle,
            ),
          const Text('负数和零均为库存记录', style: salesTableCellStyle),
        ],
      ),
    );
  }

  Widget _filters(Widget keyword) => CatalogQueryBar(
    keyword: keyword,
    quickFilter: _warehouseFilter(),
    extraFilter: _dictionary('color', dictionary['color']!),
    applied: {
      for (final e in _applied.entries)
        if (e.key != 'status' || e.value != 'active')
          e.key: switch (e.key) {
            'warehouse_id' => '仓库 ${_warehouse!.name}',
            'status' => '停用商品',
            'launch_from' => '上架从 ${e.value}',
            'launch_to' => '上架至 ${e.value}',
            _ => '${fields[e.key] ?? dictionary[e.key]} ${e.value}',
          },
    },
    onToggle: _toggleFilters,
    onRemove: _removeFilter,
    actions: [
      TabletAction('查询', primary: true, onPressed: _apply),
      TabletAction('清除', onPressed: _clear),
    ],
    panel: !_expanded
        ? null
        : TabletFilterPanel(
            error: _error,
            inlineActions: true,
            actions: const [],
            fields: [
              _date('launch_from', '上架日期从'),
              _date('launch_to', '上架日期至'),
              for (final e in fields.entries)
                ListFilterLabel(
                  e.value,
                  child: TextField(
                    key: ValueKey(e.key),
                    controller: _text[e.key],
                    textInputAction: TextInputAction.search,
                    decoration: listFilterDecoration.copyWith(
                      hintText: '输入${e.value}',
                    ),
                    onSubmitted: (_) => _apply(),
                  ),
                ),
              _dictionary('size', dictionary['size']!),
              _dictionary('season', dictionary['season']!),
              ListFilterSelect<String>(
                label: '是否停用',
                value: _status,
                valueText: const {
                  'active': '否',
                  'disabled': '是',
                  '': '全部',
                }[_status]!,
                options: const {'': '全部', 'active': '否', 'disabled': '是'},
                onSelected: (s) => setState(() => _status = s),
              ),
              _dictionary('brand', dictionary['brand']!),
              _dictionary('category', dictionary['category']!),
            ],
          ),
  );

  @override
  Widget build(BuildContext context) => RecordList<StockStyleRead>(
    key: ValueKey(_reset),
    active: widget.active,
    filterRevision: _revision,
    title: '当前库存',
    compact: true,
    alignEnd: const {3, 4},
    onOpen: _showStyleStock,
    columnHeaders: {
      '款号': _sortHeader('款号', 'style_code'),
      '商品名称': _sortHeader('商品名称', 'style_name'),
      '筛选后在库（件）': IntrinsicWidth(child: _sortHeader('筛选后在库（件）', 'quantity')),
    },
    inlineCount: true,
    hint: '搜索款号、名称或颜色',
    empty: _applied.keys.any((k) => k != 'status') ? '没有匹配记录' : '暂无符合条件的库存。',
    queryToolbar: _filters,
    legend: _legend(),
    load: (query, page) => widget.api.list(
      token: widget.token,
      path: ApiPath.stockStylesList,
      decode: StockStyleRead.fromJson,
      search: query,
      page: page,
      query: {..._applied, 'ordering': _ordering, 'sales_only': 'true'},
    ),
    columns: const [
      (title: '款图', width: 66),
      (title: '款号', width: 86),
      (title: '商品名称', width: 121),
      (title: '筛选后在库（件）', width: 128),
      (title: '操作', width: 94),
    ],
    cells: (item) => [
      Padding(
        padding: const EdgeInsets.all(6),
        child: StylePhoto(
          api: widget.api,
          token: widget.token,
          id: item.styleId,
          label: '${item.styleCode} 款式图',
          size: 48,
        ),
      ),
      SalesRecordText(item.styleCode, emphasized: true),
      SalesRecordText(item.styleName),
      _stockQuantity(item.quantity, total: true),
      SalesRecordAction(label: '库存明细', onPressed: () => _showStyleStock(item)),
    ],
  );
}

String _movementTime(String value) {
  final instant = DateTime.tryParse(value);
  if (instant == null || !value.contains('T')) return value;
  final businessTime = instant.toUtc().add(const Duration(hours: 8));
  return businessTime.toIso8601String().substring(0, 16).replaceFirst('T', ' ');
}

Future<void> showSkuMovements(
  BuildContext context, {
  required ErpApi api,
  required String token,
  required String title,
  required int? skuId,
  String? warehouseName,
  int? warehouseId,
}) => showTabletPageDialog<void>(
  context,
  width: 900,
  height: 540,
  builder: (context) => Scaffold(
    appBar: AppBar(
      automaticallyImplyLeading: false,
      title: Text(title),
      actions: [TabletCloseButton(onPressed: () => Navigator.pop(context))],
    ),
    body: skuId == null || (warehouseName != null && warehouseId == null)
        ? const Center(child: Text('当前服务版本暂不支持查询指定库存的流水。'))
        : StockMovementList(
            api: api,
            token: token,
            skuId: skuId,
            warehouseId: warehouseId,
            warehouseName: warehouseName,
          ),
  ),
);

class StockMovementList extends StatelessWidget {
  const StockMovementList({
    super.key,
    required this.api,
    required this.token,
    this.active = true,
    this.skuId,
    this.warehouseId,
    this.warehouseName,
    this.keywordAction,
  });

  final ErpApi api;
  final String token;
  final bool active;
  final int? skuId;
  final int? warehouseId;
  final String? warehouseName;
  final Widget Function(ValueChanged<String>)? keywordAction;

  @override
  Widget build(BuildContext context) {
    return RecordList<StockMovementRead>(
      title: warehouseName == null ? '库存流水' : '$warehouseName · 库存流水',
      active: active,
      keywordAction: keywordAction,
      inlineCount: skuId == null,
      hint: skuId == null ? '来源单据 / 仓库 / 款号 / 颜色' : '搜索此规格的来源单据',
      empty: '暂无库存流水。',
      alignEnd: const {3},
      load: (query, page) => api.list(
        token: token,
        path: ApiPath.stockMovementsList,
        decode: StockMovementRead.fromJson,
        search: query,
        page: page,
        query: {
          if (warehouseId case final id?) 'warehouse_id': '$id',
          if (skuId case final id?) 'sku_id': '$id',
        },
      ),
      columns: const [
        (title: '款号 / 色码', width: 150),
        (title: '仓库 / 变动类型', width: 135),
        (title: '来源单据 / 时间', width: 160),
        (title: '数量变动', width: 100),
      ],
      cells: (item) => [
        RecordIdentity(item.styleCode, '${item.color} / ${item.size}'),
        RecordIdentity(
          item.warehouseName,
          item.movementType,
          emphasized: false,
        ),
        RecordIdentity(
          item.sourceDocumentCode?.isNotEmpty == true
              ? item.sourceDocumentCode!
              : item.sourceRef,
          _movementTime(item.recordedAt),
          emphasized: false,
        ),
        StockMovementQuantity(item.quantity),
      ],
    );
  }
}

class StockMovementQuantity extends StatelessWidget {
  const StockMovementQuantity(this.quantity, {super.key});
  final int quantity;

  @override
  Widget build(BuildContext context) {
    final (ink, surface) = switch (quantity.sign) {
      1 => (salesIncomingInk, salesIncomingSurface),
      -1 => (salesOutgoingInk, salesOutgoingSurface),
      _ => (salesMuted, salesCanvas),
    };
    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(6),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      child: Text(
        '${quantity > 0 ? '+' : ''}$quantity 件',
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: ink,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
