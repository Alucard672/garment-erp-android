import 'tablet_access.dart';
import 'package:flutter/material.dart';

import 'api.dart';
import 'generated/api_schema.dart';
import 'list_filter_fields.dart';
import 'purchase_style_fields.dart';
import 'sales_theme.dart';
import 'tablet_filter_panel.dart';
import 'wheel_date.dart';

enum DocumentListKind {
  purchase,
  receipt,
  order,
  sale,
  salesReturn;

  Map<String, String> get defaultCriteria =>
      this == salesReturn ? const {} : const {'is_void': 'false'};
}

typedef _Lookup = ({int id, String name, String code});

class DocumentListFilters extends StatefulWidget {
  const DocumentListFilters({
    super.key,
    required this.kind,
    required this.detail,
    required this.api,
    required this.token,
    required this.initialSearch,
    this.searchHint,
    required this.onApply,
  });

  final DocumentListKind kind;
  final bool detail;
  final ErpApi api;
  final String token;
  final String initialSearch;
  final String? searchHint;
  final ValueChanged<Map<String, String>> onApply;

  @override
  State<DocumentListFilters> createState() => _DocumentListFiltersState();
}

class _DocumentListFiltersState extends State<DocumentListFilters> {
  final _inputs = <String, TextEditingController>{};
  final _choices = <String, String>{};
  final _lookups = <String, _Lookup>{};
  Style? _garmentStyle;
  String? _error;
  bool _expanded = false;

  // List and detail are separate RecordViews, each with its own applied
  // selection. Cancelling restores display names as well as submitted IDs.
  late Map<String, String> _applied;
  Map<String, String> _savedChoices = {};
  Map<String, _Lookup> _savedLookups = {};

  @override
  void initState() {
    super.initState();
    _choices.addAll(widget.kind.defaultCriteria);
    _inputs['search'] = TextEditingController(text: widget.initialSearch);
    _savedChoices = Map.of(_choices);
    _applied = {..._choices, 'search': widget.initialSearch};
  }

  @override
  void dispose() {
    for (final input in _inputs.values) {
      input.dispose();
    }
    super.dispose();
  }

  void _apply() {
    final values = {
      for (final entry in _inputs.entries)
        if (entry.value.text.trim().isNotEmpty)
          entry.key: entry.value.text.trim(),
      ..._choices,
      if (_garmentStyle != null)
        'garment_style_id': _garmentStyle!.id.toString(),
      for (final entry in _lookups.entries)
        entry.key: entry.value.id.toString(),
    };
    final from = parseBusinessDate(values['date_from'] ?? '');
    final to = parseBusinessDate(values['date_to'] ?? '');
    final firstCode = values['code_from'];
    final lastCode = values['code_to'];
    // The pending flag includes partially shipped orders. The status
    // value "pending" alone is the narrower, wholly unshipped group.
    if (values['status'] == 'outstanding') {
      values.remove('status');
      values['pending'] = 'true';
    }
    final error = switch ((from, to)) {
      (null, _) when values.containsKey('date_from') => '请输入有效的开始日期',
      (_, null) when values.containsKey('date_to') => '请输入有效的结束日期',
      (final first?, final last?) when first.isAfter(last) => '截止日期不能早于起始日期',
      _
          when firstCode != null &&
              lastCode != null &&
              firstCode.compareTo(lastCode) > 0 =>
        '结束批次不能小于起始批次',
      _ => null,
    };
    if (error != null) {
      setState(() {
        _error = error;
        _expanded = true;
      });
      return;
    }
    if (from != null) {
      values['date_from'] = from.toIso8601String().split('T').first;
    }
    if (to != null) values['date_to'] = to.toIso8601String().split('T').first;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _error = null;
      _expanded = false;
      _applied = values;
      _savedLookups = Map.of(_lookups);
      _savedChoices = Map.of(_choices);
    });
    widget.onApply(values);
  }

  void _toggle() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      if (_expanded) {
        for (final entry in _inputs.entries) {
          entry.value.text = _applied[entry.key] ?? '';
        }
        _choices
          ..clear()
          ..addAll(_savedChoices);
        _lookups
          ..clear()
          ..addAll(_savedLookups);
        _error = null;
      }
      _expanded = !_expanded;
    });
  }

  void _clear() {
    for (final input in _inputs.values) {
      input.clear();
    }
    _choices
      ..clear()
      ..addAll(widget.kind.defaultCriteria);
    _lookups.clear();
    _garmentStyle = null;
    _apply();
  }

  TextEditingController _input(String field) =>
      _inputs.putIfAbsent(field, TextEditingController.new);

  Widget _text(String field, String label, {int? limit}) => ListFilterLabel(
    label,
    key: ValueKey(field),
    child: TextField(
      key: ValueKey(field == 'search' ? 'list-keyword' : 'document-$field'),
      controller: _input(field),
      maxLength: limit,
      textInputAction: TextInputAction.search,
      decoration: listFilterDecoration.copyWith(
        counterText: '',
        hintText: field == 'search' ? widget.searchHint : null,
      ),
      onSubmitted: (_) => _apply(),
    ),
  );

  Widget _date(String field, String label) => WheelDateInput(
    showFilterLabel: true,
    key: ValueKey(label),
    label: label,
    controller: _input(field),
    decoration: listFilterDecoration.copyWith(hintText: '年-月-日'),
    onChanged: (_) {},
    onSubmitted: (_) => _apply(),
  );

  Widget _choice(String field, String label, Map<String, String> options) =>
      ListFilterSelect<String>(
        key: ValueKey(field),
        label: label,
        value: _choices[field],
        valueText: options[_choices[field]] ?? '全部',
        options: {'': '全部', ...options},
        onSelected: (value) {
          setState(() {
            if (value.isEmpty) {
              _choices.remove(field);
            } else {
              _choices[field] = value;
            }
          });
          if (field == 'is_void' && !_expanded) _apply();
        },
      );

  Widget _lookup(
    String field,
    String label,
    String path, {
    bool archived = false,
  }) => ListFilterLookup<_Lookup>(
    key: field == 'process_receipt_id'
        ? ValueKey((field, _lookups['production_order_id']?.id))
        : ValueKey(field),
    label: label,
    allLabel: label.length > 3 ? '全部' : '全部$label',
    value: _lookups[field],
    sameSelection: (a, b) => a.id == b.id,
    name: (item) => item.name,
    code: (item) => item.code,
    load: (search, page) async {
      final source = path == ApiPath.receiptsProductionSourcesList;
      final production = field == 'production_order_id';
      final results = await widget.api.list<_Lookup>(
        token: widget.token,
        path: path,
        search: search,
        page: page,
        query: {
          if (archived) 'include_inactive': 'true',
          // A receipt search must include fully received production batches.
          if (source) 'include_complete': 'true',
          if (source && !production)
            'production_order_id': ?_lookups['production_order_id']?.id
                .toString(),
        },
        decode: (json) => source
            ? (
                id: json[production ? 'production_order_id' : 'id'] as int,
                name:
                    json[production ? 'production_order_code' : 'code']
                        as String,
                code: production
                    ? ''
                    : '${json['production_order_code']} · ${json['style_code']}',
              )
            : (
                id: json['id'] as int,
                name:
                    ((json['name'] as String?)?.isNotEmpty == true
                            ? json['name']
                            : json['username'])
                        as String,
                code: (json['code'] ?? json['username']) as String,
              ),
      );
      final seen = <int>{};
      return (
        items: results.items.where((row) => seen.add(row.id)).toList(),
        hasNext: results.hasNext,
      );
    },
    onSelected: (item) => setState(() {
      if (field == 'production_order_id' && _lookups[field]?.id != item?.id) {
        _lookups.remove('process_receipt_id');
      }
      if (item == null) {
        _lookups.remove(field);
      } else {
        _lookups[field] = item;
      }
    }),
  );

  Widget _purchaseFilters(Widget status) => TabletFilterPanel(
    inlineActions: true,
    fields: [
      _lookup('supplier_id', '供应商', ApiPath.suppliersList, archived: true),
      _lookup('store_id', '订货门店', ApiPath.storesList, archived: true),
      _date('date_from', '日期从'),
      _date('date_to', '日期至'),
      _text('code_from', '批次从', limit: 80),
      _text('code_to', '批次至', limit: 80),
      if (!widget.detail) _text('notes', '整单备注', limit: 500),
      if (widget.detail) ...[
        purchaseStyleField(
          api: widget.api,
          token: widget.token,
          value: _garmentStyle,
          filter: true,
          onChanged: (style) => setState(() {
            if (_garmentStyle?.id != style?.id) {
              _choices.remove('garment_color');
            }
            _garmentStyle = style;
          }),
        ),
        purchaseColorField(
          api: widget.api,
          token: widget.token,
          styleId: _garmentStyle?.id,
          value: _choices['garment_color'],
          filter: true,
          onChanged: (color) => setState(() {
            if (color == null) {
              _choices.remove('garment_color');
            } else {
              _choices['garment_color'] = color;
            }
          }),
        ),
        _text('line_notes', '明细备注', limit: 500),
      ],
      _choice('receipt_status', '入库状态', {
        'pending': '待入库',
        'partial': '部分入库',
        'received': '已入库',
      }),
      status,
      _text('search', '关键词'),
    ],
    actions: [
      TabletAction('查询', primary: true, onPressed: _apply),
      TabletAction('清除', onPressed: _clear),
    ],
    error: _error,
  );

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final receipt = kind == DocumentListKind.receipt;
    final order = kind == DocumentListKind.order;
    final sale = kind == DocumentListKind.sale;
    final detail = widget.detail;
    final customer = _lookup('customer_id', '客户', ApiPath.customersList);
    final warehouse = _lookup(
      'warehouse_id',
      receipt ? '入库仓库' : '发货仓库',
      ApiPath.warehousesList,
      archived: true,
    );
    final clerk = _lookup(
      receipt ? 'operator_id' : 'clerk_id',
      receipt
          ? '操作人'
          : kind == DocumentListKind.salesReturn
          ? '经手人'
          : '店员',
      ApiPath.staffClerksList,
    );
    final returning = kind == DocumentListKind.salesReturn;
    final date = returning ? '退货日期' : '日期';
    final status = _choice('is_void', '单据状态', const {
      'false': '正常',
      'true': '已停用',
    });
    if (kind == DocumentListKind.purchase) return _purchaseFilters(status);
    final shipping = _choice('status', '发货状态', {
      'outstanding': '待发（含部分）',
      'pending': '待发货',
      'partial': '部分发货',
      'fulfilled': '已发齐',
    });
    final quick = [
      _text('search', '关键词'),
      if (receipt) warehouse else customer,
      if (detail && !returning)
        _text('style_code', '款号', limit: 48)
      else if (order)
        shipping
      else if (sale)
        warehouse
      else if (receipt)
        _text('source_ref', '来源单号', limit: 80),
      if (!returning) status,
      if (!returning) ...[
        _date('date_from', '$date从'),
        _date('date_to', '$date至'),
      ],
    ];
    final more = [
      if (returning) ...[
        _date('date_from', '$date从'),
        _date('date_to', '$date至'),
      ],
      clerk,
      if (sale && detail) warehouse,
      if (receipt)
        _lookup('supplier_id', '厂家', ApiPath.suppliersList, archived: true),
      if (receipt && detail) _text('source_ref', '来源单号', limit: 80),
      if (order && detail) shipping,
      if (order)
        _choice('order_type', '订单类型', {
          for (final type in OrderType.values) type.code: type.label,
        }),
      if (sale) _choice('unsettled', '是否未结', {'true': '未结', 'false': '已结'}),
      if (!returning) ...[
        _text('code_from', '批次从', limit: 80),
        _text('code_to', '批次至', limit: 80),
        _text('notes', '整单备注', limit: 500),
        if (!detail) _text('style_code', '款号', limit: 48),
        _text('style_name', '款号名称', limit: 120),
        _text('color', '颜色', limit: 48),
        _text('size', '尺码', limit: 48),
        _text('line_notes', '明细备注', limit: 500),
      ],
      if (receipt && TabletAccess.of(context)?.production == true) ...[
        _lookup(
          'production_order_id',
          '生产单',
          ApiPath.receiptsProductionSourcesList,
        ),
        _lookup(
          'process_receipt_id',
          '工序收回单',
          ApiPath.receiptsProductionSourcesList,
        ),
      ],
    ];

    final defaults = widget.kind.defaultCriteria;
    final count = {
      ..._applied.keys,
      ...defaults.keys,
    }.where((key) => key != 'search' && _applied[key] != defaults[key]).length;
    final buttons = SaleToolbarScope(
      compact: false,
      paddedTargets: true,
      child: Wrap(
        spacing: 6,
        children: [
          Semantics(
            expanded: _expanded,
            child: TabletAction(
              _expanded
                  ? '取消'
                  : count > 0
                  ? '筛选 ($count)'
                  : '筛选',
              icon: _expanded ? Icons.expand_less : Icons.tune,
              onPressed: _toggle,
            ),
          ),
          TabletAction('查询', primary: true, onPressed: _apply),
          TabletAction('清除', onPressed: _clear),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, bounds) {
        final scale = MediaQuery.textScalerOf(context).scale(TabletUi.body);
        final minField = 132 + (scale - TabletUi.body).clamp(0, 36) * 8;
        final controls = 158 + scale * 7;
        final available = bounds.maxWidth - 20;
        final slots = ((available - controls) / minField).floor();
        // Keep date ranges together, including when the tablet is resized.
        final visible = (slots == 5 ? 4 : slots).clamp(1, quick.length);
        final fields = Row(
          spacing: 6,
          children: [
            for (final (i, field) in quick.take(visible).indexed)
              Expanded(
                flex: i == 0 ? 3 : 2,
                child: CompactFilterBox(child: field),
              ),
          ],
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: slots < 1
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [fields, buttons],
                    )
                  : Row(
                      spacing: 8,
                      children: [
                        Expanded(child: fields),
                        buttons,
                      ],
                    ),
            ),
            if (_expanded) ...[
              if (_error case final message?)
                Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      message,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ),
              TabletFilterPanel(
                fields: [...quick.skip(visible), ...more],
                inlineActions: true,
                actions: const [],
              ),
              if (!returning && !detail)
                const Padding(
                  padding: EdgeInsets.fromLTRB(10, 0, 10, 6),
                  child: Text(
                    '明细条件须在同一行匹配，批次按整单汇总。',
                    style: salesTableCellStyle,
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}
