import 'package:flutter/material.dart';

import 'api.dart';
import 'customer_pricing.dart';
import 'generated/api_schema.dart';
import 'list_filter_fields.dart';
import 'record_pages.dart' show SalesListPagination;
import 'sales_amount.dart';
import 'sales_theme.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

/// Without an archive this shows shared customer types. With an archive it
/// shows the same agreements, indexed by either style or customer.
Future<void> openCustomerPrices(
  BuildContext context,
  ErpApi api,
  String token, {
  Customer? customer,
  StyleDetail? style,
  VoidCallback? onChanged,
}) => showDialog<void>(
  context: context,
  builder: (_) => _Directory(api, token, customer, style, onChanged),
);

class _Directory extends StatefulWidget {
  const _Directory(
    this.api,
    this.token,
    this.customer,
    this.style,
    this.onChanged,
  );
  final ErpApi api;
  final String token;
  final Customer? customer;
  final StyleDetail? style;
  final VoidCallback? onChanged;

  @override
  State<_Directory> createState() => _DirectoryState();
}

class _DirectoryState extends State<_Directory> {
  final _search = TextEditingController();
  bool get _types => widget.customer == null && widget.style == null;
  bool _loading = true, _create = false, _change = false, _hasNext = false;
  String? _error;
  List<CustomerPricingTagRead> _tags = const [];
  List<CustomerStylePriceRead> _prices = const [];
  int _page = 1;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load(1);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load(int page) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_types) {
        final response = await widget.api.customerPricingTags(
          widget.token,
          _query,
          page,
          includeInactive: true,
        );
        _tags = response.page.results;
        _create = response.canCreate;
        _change = response.canChange;
        _hasNext = response.page.next != null;
      } else {
        final response = await widget.api.customerStylePrices(
          widget.token,
          customerId: widget.customer?.id,
          styleId: widget.style?.id,
          page: page,
          search: _query,
        );
        _prices = response.results;
        _change = response.canManage;
        _create =
            _change &&
            widget.customer?.active != false &&
            widget.style?.active != false;
        _hasNext = response.next != null;
      }
      _page = page;
    } catch (e) {
      _error = requestFailure(e, '价格读取失败，请重试。');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _find() {
    if (_loading) return;
    _query = _search.text.trim();
    _load(1);
  }

  Future<void> _edit({
    CustomerPricingTagRead? tag,
    CustomerStylePriceRead? price,
  }) async {
    FocusScope.of(context).unfocus();
    final saved = await showDialog<Object>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _types
          ? CustomerPriceRuleDialog(
              api: widget.api,
              token: widget.token,
              rule: tag,
            )
          : _AgreementEditor(widget, price),
    );
    if (!mounted || saved == null) return;
    widget.onChanged?.call();
    // Newly saved entries may not match the previous search or page.
    if (tag == null && price == null) {
      _search.text = switch (saved) {
        CustomerPricingTagRead t => t.name,
        CustomerStylePriceRead p =>
          widget.style == null ? p.styleCode : p.customerCode,
        _ => '',
      };
      _find();
    } else {
      await _load(_page);
    }
  }

  Future<void> _toggle(CustomerPricingTagRead tag) async {
    final active = tag.active != true;
    final action = active ? '启用' : '停用';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => TabletDialog(
        title: Text('$action「${tag.name}」？'),
        content: Text(
          '将影响绑定此类型的所有客户。新单${active ? "恢复" : "停止"}每件调价 ${customerPriceRuleAmount(tag.adjustmentAmount)}，已保存单据不变。',
        ),
        actions: [
          TabletAction('取消', onPressed: () => Navigator.pop(dialog, false)),
          TabletAction(
            '确认$action',
            primary: true,
            destructive: !active,
            onPressed: () => Navigator.pop(dialog, true),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    setState(() => _loading = true);
    try {
      await widget.api.setCustomerPricingTagActive(
        widget.token,
        tag.id,
        active,
      );
      widget.onChanged?.call();
      if (mounted) await _load(_page);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = requestFailure(e, '操作失败，请重试。');
          _loading = false;
        });
      }
    }
  }

  Widget _item(int index) {
    final tag = _types ? _tags[index] : null;
    final price = _types ? null : _prices[index];
    final label =
        tag?.name ??
        (widget.style == null
            ? '${price!.styleCode}  ${price.styleName}'
            : '${price!.customerCode}  ${price.customerName}');
    final active = tag?.active ?? price?.active ?? true;
    final subtitle = price == null
        ? ''
        : [
            if (price.salePrice case final base?)
              '商品价 ¥${displayOrderUnitPrice(base)}',
            if (price.notes.isNotEmpty) price.notes,
          ].join('  ·  ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  active ? label : '$label（已停用）',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: active ? salesInk : salesMuted,
                  ),
                ),
                if (subtitle.isNotEmpty)
                  Text(subtitle, style: const TextStyle(color: salesMuted)),
              ],
            ),
          ),
          Text(
            tag != null
                ? customerPriceRuleAmount(tag.adjustmentAmount)
                : '¥${displayOrderUnitPrice(price!.unitPrice)} / 件',
            style: TextStyle(
              color: active ? salesPrimary : salesMuted,
              fontWeight: FontWeight.w600,
            ),
          ),
          if (_change)
            TabletAction(
              '修改',
              onPressed: () => _edit(tag: tag, price: price),
            ),
          if (_change && tag != null)
            TabletAction(
              active ? '停用' : '启用',
              destructive: active,
              onPressed: () => _toggle(tag),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final customer = widget.customer;
    final style = widget.style;
    final count = _types ? _tags.length : _prices.length;
    return TabletDialog(
      width: 720,
      title: Text(
        _types
            ? '管理客户类型'
            : '客户约定价 · ${customer?.code ?? style?.code} ${customer?.name ?? style?.name}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Text(
              _types
                  ? '客户档案选择类型并保存后，订货和开单自动按件加减价。'
                  : '同款所有颜色和尺码共用约定价，正常价不再叠加客户类型调价。',
              style: const TextStyle(color: salesMuted),
            ),
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _find(),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      hintText: _types
                          ? '搜索类型'
                          : style == null
                          ? '搜索款号或名称'
                          : '搜索客户编号或名称',
                    ),
                  ),
                ),
                TabletAction('查询', onPressed: _loading ? null : _find),
                if (_create && _error == null)
                  TabletAction(
                    _types ? '新建类型' : '新增约定价',
                    primary: true,
                    onPressed: _loading ? null : () => _edit(),
                  ),
              ],
            ),
            if (_loading)
              const LinearProgressIndicator()
            else if (_error != null) ...[
              Text(_error!, style: const TextStyle(color: salesErrorInk)),
              Center(child: TabletAction('重新加载', onPressed: () => _load(1))),
            ] else if (count == 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Text(
                    _query.isNotEmpty
                        ? '未找到匹配结果'
                        : _types
                        ? '暂无客户类型'
                        : '暂无约定价，按客户类型调价。',
                  ),
                ),
              )
            else
              for (var i = 0; i < count; i++) ...[
                const Divider(height: 1),
                _item(i),
              ],
          ],
        ),
      ),
      actions: [
        if (_page > 1 || _hasNext)
          SalesListPagination(
            page: _page,
            hasNext: _hasNext,
            onPage: _loading ? null : _load,
          ),
        TabletAction('关闭', onPressed: () => Navigator.pop(context)),
      ],
    );
  }
}

class _AgreementEditor extends StatefulWidget {
  const _AgreementEditor(this.source, this.price);
  final _Directory source;
  final CustomerStylePriceRead? price;
  @override
  State<_AgreementEditor> createState() => _AgreementEditorState();
}

class _AgreementEditorState extends State<_AgreementEditor> {
  _Directory get source => widget.source;
  CustomerStylePriceRead? get original => widget.price;
  Customer? customer;
  Style? style;
  late String amount = original?.unitPrice ?? '', notes = original?.notes ?? '';
  late bool active = original?.active ?? true;
  String? error;
  bool saving = false;

  Future<void> _save() async {
    if (saving) return;
    final customerId =
        source.customer?.id ?? customer?.id ?? original?.customerId;
    final styleId = source.style?.id ?? style?.id ?? original?.styleId;
    final cents = salesCents(amount.trim());
    if (customerId == null || styleId == null) {
      setState(() => error = customerId == null ? '请选择客户' : '请选择款号');
      return;
    }
    if (cents == null || cents.toString().length > 10) {
      setState(() => error = '请输入有效单价，最多两位小数');
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final result = await source.api.saveCustomerStylePrice(
        source.token,
        CustomerStylePriceWrite(
          customerId: customerId,
          styleId: styleId,
          unitPrice: salesCentsText(cents),
          notes: notes.trim(),
          active: active,
          expectedVersion: original?.version ?? 0,
        ),
      );
      if (mounted) Navigator.pop(context, result);
    } catch (e) {
      if (mounted) {
        setState(() {
          saving = false;
          error = requestFailure(e, '保存失败，请重试。');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final base =
        original?.salePrice ?? source.style?.salePrice ?? style?.salePrice;
    return TabletFormExitGuard(
      saving: saving,
      dirty:
          customer != null ||
          style != null ||
          amount != (original?.unitPrice ?? '') ||
          notes != (original?.notes ?? '') ||
          active != (original?.active ?? true),
      child: TabletDialog(
        title: Text(original == null ? '新增约定价' : '修改约定价'),
        content: SingleChildScrollView(
          child: IgnorePointer(
            ignoring: saving,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                if (original case final row?)
                  Text(
                    '${row.customerCode} ${row.customerName} · ${row.styleCode} ${row.styleName}',
                  )
                else if (source.style != null) ...[
                  Text('${source.style!.code} ${source.style!.name}'),
                  ListFilterLookup<Customer>(
                    label: '客户',
                    allLabel: '搜索客户编号或名称',
                    value: customer,
                    allowEmpty: false,
                    name: (v) => v.name,
                    code: (v) => v.code,
                    load: (q, page) async {
                      final result = await source.api.customers(
                        source.token,
                        q,
                        page,
                      );
                      return (
                        items: result.results,
                        hasNext: result.next != null,
                      );
                    },
                    onSelected: (v) => setState(() => customer = v),
                  ),
                ] else ...[
                  Text('${source.customer!.code} ${source.customer!.name}'),
                  ListFilterLookup<Style>(
                    label: '款号',
                    allLabel: '搜索款号或名称',
                    value: style,
                    allowEmpty: false,
                    name: (v) => v.name,
                    code: (v) => v.code,
                    load: (q, page) async {
                      final result = await source.api.styles(
                        source.token,
                        q,
                        page,
                      );
                      return (
                        items: result.results,
                        hasNext: result.next != null,
                      );
                    },
                    onSelected: (v) => setState(() => style = v),
                  ),
                ],
                if (base != null)
                  Text(
                    '商品价 ¥${displayOrderUnitPrice(base)}',
                    style: const TextStyle(color: salesMuted),
                  ),
                TextFormField(
                  initialValue: amount,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: '约定单价',
                    prefixText: '¥ ',
                    suffixText: '元/件',
                  ),
                  onChanged: (v) => setState(() => amount = v),
                ),
                TextFormField(
                  initialValue: notes,
                  decoration: const InputDecoration(labelText: '备注'),
                  maxLength: 200,
                  onChanged: (v) => setState(() => notes = v),
                ),
                if (original != null)
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('启用约定价'),
                    value: active,
                    onChanged: (v) => setState(() => active = v),
                  ),
                Text(
                  active
                      ? '新单使用约定价，主动选特价仍按特价和客户类型计算。'
                      : '停用后新单恢复按客户类型调价，已保存单据不变。',
                  style: const TextStyle(color: salesMuted),
                ),
                if (error != null)
                  Text(error!, style: const TextStyle(color: salesErrorInk)),
              ],
            ),
          ),
        ),
        actions: [
          TabletAction(
            '取消',
            onPressed: saving ? null : () => Navigator.maybePop(context),
          ),
          TabletAction(
            saving ? '保存中…' : '保存约定价',
            primary: true,
            onPressed: saving ? null : _save,
          ),
        ],
      ),
    );
  }
}
