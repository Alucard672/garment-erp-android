import 'package:flutter/material.dart';

import 'api.dart';
import 'generated/api_schema.dart';
import 'list_filter_fields.dart';
import 'record_pages.dart';
import 'product_assortment.dart';
import 'sales_theme.dart';
import 'style_details.dart';
import 'style_sales.dart';
import 'sales_amount.dart';
import 'tablet_filter_panel.dart';
import 'wheel_date.dart';

class GoodsCatalog extends StatefulWidget {
  const GoodsCatalog({
    super.key,
    required this.api,
    required this.token,
    required this.active,
    required this.pictures,
    this.initialQuery = '',
    this.showFiltersInitially = false,
    this.refreshRevision = 0,
  });

  final ErpApi api;
  final bool showFiltersInitially;
  final int refreshRevision;
  final String token;
  final bool active;
  final bool pictures;
  final String initialQuery;

  @override
  State<GoodsCatalog> createState() => _GoodsCatalogState();
}

class _GoodsCatalogState extends State<GoodsCatalog> {
  static const _attributes = {
    'color': '颜色',
    'category': '类别',
    'season': '季节',
    'brand': '品牌',
  };
  static const _statuses = {'active': '启用', 'disabled': '停用', 'all': '全部'};
  static const _images = {'': '全部', 'true': '有图', 'false': '无图'};
  final _inputs = {
    for (final key in ['operator', 'launch_from', 'launch_to'])
      key: TextEditingController(),
  };
  final _selected = <String, DictionaryEntry?>{};
  late bool _expanded = widget.showFiltersInitially;
  int _reset = 0;
  Map<String, DictionaryEntry?> _savedChoices = {};
  String _status = 'active';
  String _hasImage = '';
  StyleSaleState? _saleState;
  String _hasPromotion = '';
  static const _promotions = {'': '全部', 'true': '有特价', 'false': '未设特价'};
  String? _error;
  Map<String, String> _applied = const {'status': 'active'};
  int _revision = 0;
  final _selectedStyles = <int, StyleCatalogRead>{};
  bool _batch = false;
  bool _sharing = false;
  int get _missingPromotions => _selectedStyles.values
      .where(
        (style) =>
            (salesCents(style.promotionPrice) ?? BigInt.zero) <= BigInt.zero,
      )
      .length;

  void _selectStyles(Iterable<StyleCatalogRead> styles, bool selected) {
    if (_sharing) return;
    setState(() {
      for (final style in styles) {
        if (selected) {
          _selectedStyles[style.id] = style;
        } else {
          _selectedStyles.remove(style.id);
        }
      }
    });
  }

  void _open(StyleCatalogRead item) {
    if (_batch) {
      _selectStyles([item], !_selectedStyles.containsKey(item.id));
    } else {
      _details(item);
    }
  }

  Future<void> _shareAssortment() async {
    if (_sharing || _selectedStyles.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _sharing = true);
    try {
      final cover = _selectedStyles.values.toList().indexWhere(
        (style) => style.hasStyleImage,
      );
      final card = await prepareAssortmentShare(
        context,
        api: widget.api,
        token: widget.token,
        styleIds: _selectedStyles.keys.toList(),
        title: '分享货盘 · 共 ${_selectedStyles.length} 款',
        missingPromotions: _missingPromotions,
      );
      if (!mounted || !widget.active || card == null) return;
      await showAssortmentShare(
        context,
        card,
        loadThumbnail: cover < 0
            ? null
            : () => widget.api.assortmentThumbnail(card.url, cover),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Widget _batchActions(List<StyleCatalogRead> items) {
    final pageSelected =
        items.isNotEmpty &&
        items.every((item) => _selectedStyles.containsKey(item.id));
    final canShare = _selectedStyles.isNotEmpty && !_sharing;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 3, 8, 6),
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          TabletAction(
            pageSelected ? '取消本页全选' : '本页全选',
            onPressed: items.isEmpty || _sharing
                ? null
                : () => _selectStyles(items, !pageSelected),
          ),
          Semantics(
            liveRegion: true,
            child: Text('已选 ${_selectedStyles.length} 款'),
          ),
          TabletAction(
            '清空已选',
            onPressed: canShare
                ? () => setState(() {
                    _selectedStyles.clear();
                  })
                : null,
          ),
          TabletAction(
            '退出批量',
            onPressed: _sharing
                ? null
                : () => setState(() {
                    _batch = false;
                    _selectedStyles.clear();
                  }),
          ),
          TabletAction(
            '分享货盘',
            icon: Icons.share_outlined,
            primary: true,
            onPressed: canShare ? _shareAssortment : null,
          ),
        ],
      ),
    );
  }

  Widget _selection(StyleCatalogRead item) => Checkbox(
    key: ValueKey(('assortment-style', item.id)),
    semanticLabel: '选择款号 ${item.code}',
    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    value: _selectedStyles.containsKey(item.id),
    onChanged: _sharing
        ? null
        : (selected) => _selectStyles([item], selected == true),
  );

  @override
  void dispose() {
    for (final input in _inputs.values) {
      input.dispose();
    }
    super.dispose();
  }

  void _apply() {
    final params = <String, String>{
      'status': _status,
      if (_hasImage.isNotEmpty) 'has_image': _hasImage,
      ...?_saleState?.filters,
      if (_hasPromotion.isNotEmpty) 'has_promotion_price': _hasPromotion,
      for (final e in _selected.entries) e.key: ?e.value?.label,
      if (_inputs['operator']!.text.trim().isNotEmpty)
        'operator': _inputs['operator']!.text.trim(),
    };
    for (final key in ['launch_from', 'launch_to']) {
      final value = _inputs[key]!.text.trim();
      if (value.isEmpty) continue;
      final date = parseBusinessDate(value);
      if (date == null) {
        setState(() => _error = '请输入有效的上架日期（YYYY-MM-DD）');
        return;
      }
      params[key] = displayDate(date.toIso8601String());
    }
    final from = params['launch_from'];
    final to = params['launch_to'];
    if (from != null && to != null && from.compareTo(to) > 0) {
      setState(() => _error = '截止日期不能早于起始日期');
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _applied = params;
      _savedChoices = Map.of(_selected);
      _expanded = false;
      _error = null;
      _revision++;
    });
  }

  void _clear() {
    for (final input in _inputs.values) {
      input.clear();
    }
    _selected.clear();
    _status = 'all';
    _reset++;
    _hasImage = '';
    _saleState = null;
    _hasPromotion = '';
    _apply();
  }

  Widget _input(String key, String label, String hint) => ListFilterLabel(
    label,
    child: TextField(
      key: ValueKey(key),
      controller: _inputs[key],
      textInputAction: TextInputAction.search,
      decoration: listFilterDecoration.copyWith(hintText: hint),
      onSubmitted: (_) => _apply(),
    ),
  );

  Widget _date(String key, String label) => WheelDateInput(
    showFilterLabel: true,
    key: ValueKey(key),
    controller: _inputs[key]!,
    label: label,
    decoration: listFilterDecoration.copyWith(hintText: '年-月-日'),
    onChanged: (_) {},
    onSubmitted: (_) => _apply(),
  );

  void _toggleFilters() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      if (_expanded) {
        for (final entry in _inputs.entries) {
          entry.value.text = _applied[entry.key] ?? '';
        }
        _selected
          ..clear()
          ..addAll(_savedChoices);
        _hasImage = _applied['has_image'] ?? '';
        _saleState = _appliedSaleState;
        _hasPromotion = _applied['has_promotion_price'] ?? '';
        _error = null;
      }
      _expanded = !_expanded;
    });
  }

  Widget _attribute(String kind) => styleDictionaryFilter(
    api: widget.api,
    token: widget.token,
    kind: kind,
    label: _attributes[kind]!,
    value: _selected[kind],
    onSelected: (item) => setState(() => _selected[kind] = item),
  );

  StyleSaleState? get _appliedSaleState => StyleSaleState.read(
    SaleStatus.fromCode(_applied['sale_status']),
    _applied['is_new'] == 'true',
  );

  Widget _filters(Widget keyword) => CatalogQueryBar(
    keyword: keyword,
    quickFilter: ListFilterSelect<String>(
      label: '商品状态',
      value: _status,
      valueText: '${_statuses[_status]}商品',
      options: _statuses,
      onSelected: (value) => setState(() {
        _status = value;
        _applied = {..._applied, 'status': value};
        _revision++;
      }),
    ),
    applied: {
      for (final e in _applied.entries)
        if (e.key != 'status' && e.key != 'is_new')
          e.key: switch (e.key) {
            'launch_from' => '上架从 ${e.value}',
            'launch_to' => '上架至 ${e.value}',
            'operator' => '经办人 ${e.value}',
            'has_image' => _images[e.value]!,
            'sale_status' => _appliedSaleState!.label,
            'has_promotion_price' => _promotions[e.value]!,
            _ => '${_attributes[e.key]} ${e.value}',
          },
    },
    onRemove: (key) {
      _inputs[key]?.clear();
      _selected.remove(key);
      if (key == 'has_image') _hasImage = '';
      if (key == 'sale_status') _saleState = null;
      if (key == 'has_promotion_price') _hasPromotion = '';
      _apply();
    },
    onToggle: _toggleFilters,
    actions: [
      TabletAction('查询', primary: true, onPressed: _apply),
      TabletAction('清除', onPressed: _clear),
      if (!_batch)
        TabletAction(
          '批量选款',
          icon: Icons.checklist_outlined,
          onPressed: () => setState(() => _batch = true),
        ),
    ],
    panel: !_expanded
        ? null
        : TabletFilterPanel(
            inlineActions: true,
            compactFields: true,
            error: _error,
            fields: [
              ListFilterSelect<String>(
                label: '销售状态',
                value: _saleState?.name ?? '',
                valueText: _saleState?.label ?? '全部',
                options: {
                  '': '全部',
                  for (final state in StyleSaleState.values)
                    state.name: state.label,
                },
                onSelected: (value) => setState(
                  () => _saleState = value.isEmpty
                      ? null
                      : StyleSaleState.values.byName(value),
                ),
              ),
              ListFilterSelect<String>(
                label: '特价筛选',
                value: _hasPromotion,
                valueText: _promotions[_hasPromotion]!,
                options: _promotions,
                onSelected: (value) => setState(() => _hasPromotion = value),
              ),
              _date('launch_from', '上架日期从'),
              _date('launch_to', '上架日期至'),
              _attribute('color'),
              ListFilterSelect<String>(
                label: '是否有图',
                value: _hasImage,
                valueText: _images[_hasImage]!,
                options: _images,
                onSelected: (s) => setState(() => _hasImage = s),
              ),
              _input('operator', '经办人', '姓名 / 账号'),
              _attribute('brand'),
              _attribute('category'),
              _attribute('season'),
            ],
            actions: const [],
          ),
  );

  Widget _photo(StyleCatalogRead item, {double size = 48}) => StylePhoto(
    key: ValueKey(item.id),
    api: widget.api,
    token: widget.token,
    id: item.id,
    label: '${item.code} 款式图',
    available: item.hasStyleImage,
    size: size,
    thumbnail: true,
    expandable: !_batch,
  );

  void _details(StyleCatalogRead item) => showStyleDetails(
    context,
    widget.api,
    widget.token,
    id: item.id,
    code: item.code,
    hasImage: item.hasStyleImage,
    onUpdated: (updated) {
      if (!mounted) return;
      setState(() {
        _revision++;
        if (_selectedStyles.containsKey(updated.id)) {
          _selectedStyles[updated.id] = StyleCatalogRead.fromJson({
            ...item.toJson(),
            ...updated.toJson(),
            'active': updated.active ?? item.active,
            'has_style_image': updated.hasStyleImage ?? item.hasStyleImage,
          });
        }
      });
    },
  );

  String _price(StyleCatalogRead item) =>
      formatSaleMoney(salesCents(item.salePrice));

  Widget _gallery(List<StyleCatalogRead> items) => SliverPadding(
    padding: const EdgeInsets.all(8),
    sliver: SliverGrid.builder(
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 222,
        mainAxisExtent:
            148 + MediaQuery.textScalerOf(context).scale(TabletUi.body) * 9,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return SalesPanel(
          child: InkWell(
            onTap: () => _open(item),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _photo(item, size: 180),
                      if (_batch)
                        Positioned(
                          top: 2,
                          left: 2,
                          child: Material(
                            color: salesPaper,
                            borderRadius: BorderRadius.circular(5),
                            child: _selection(item),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        [
                          item.code,
                          ?StyleSaleState.read(
                            item.saleStatus,
                            item.isNew,
                          )?.label,
                          if (!item.active) '停用',
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: TabletUi.tableText,
                          color: salesMuted,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 8,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            _price(item),
                            semanticsLabel: '售价 ${_price(item)}',
                            style: const TextStyle(
                              fontSize: TabletUi.body,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (item.promotionPrice case final promo?)
                            Text(
                              '特价 ${formatSaleMoney(salesCents(promo))}',
                              style: const TextStyle(
                                color: salesPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          Text(
                            '总库存 ${item.totalStock ?? '—'}',
                            style: const TextStyle(
                              fontSize: TabletUi.tableText,
                              color: salesRailText,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '上架 ${item.launchDate ?? '—'}',
                        style: const TextStyle(
                          fontSize: TabletUi.tableText,
                          color: salesMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );

  @override
  Widget build(BuildContext context) => RecordList<StyleCatalogRead>(
    key: ValueKey(_reset),
    initialQuery: _reset == 0 ? widget.initialQuery : '',
    active: widget.active,
    title: '货品查询',
    showSequence: !_batch,
    compact: true,
    alignEnd: _batch ? const {5, 6, 7} : const {4, 5, 6},
    onOpen: _open,
    inlineCount: true,
    hint: '搜索款号或商品名称',
    empty: '没有匹配的货品',
    filterRevision: Object.hash(_revision, widget.refreshRevision),
    queryToolbar: _filters,
    pageActions: _batch ? _batchActions : null,
    load: (search, page) => widget.api.list(
      token: widget.token,
      path: ApiPath.stylesCatalogList,
      decode: StyleCatalogRead.fromJson,
      query: {..._applied, 'sales_only': 'true'},
      search: search,
      page: page,
    ),
    resultsSliver: widget.pictures ? _gallery : null,
    columns: [
      if (_batch) (title: '选择', width: 52),
      (title: '类别', width: 62),
      (title: '图', width: 46),
      (title: '款号', width: 91),
      (title: '名称', width: _batch ? 101 : 130),
      (title: '售价', width: 78),
      (title: '特价', width: 78),
      (title: '总库存', width: 60),
      (title: '销售状态', width: 68),
      (title: '上架日期', width: 88),
      (title: '启用状态', width: 64),
    ],
    cells: (item) => [
      if (_batch) _selection(item),
      SalesRecordText(item.category),
      _photo(item, size: 36),
      SalesRecordText(item.code, emphasized: true),
      SalesRecordText(item.name),
      Text(_price(item), style: const TextStyle(fontWeight: FontWeight.w600)),
      Text(
        formatSaleMoney(salesCents(item.promotionPrice)),
        style: const TextStyle(
          color: salesPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
      SalesRecordText(item.totalStock?.toString()),
      SalesRecordText(StyleSaleState.read(item.saleStatus, item.isNew)?.label),
      SalesRecordText(item.launchDate),
      SalesRecordText(item.active ? '启用' : '停用'),
    ],
  );
}
