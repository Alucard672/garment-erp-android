import 'basic_settings_table.dart';
import 'package:flutter/material.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';
import 'record_pages.dart';
import 'list_filter_fields.dart';

import 'api.dart';
import 'generated/api_schema.dart';
import 'sales_amount.dart';

Future<OrderItemWrite?> openSpecialGoods(
  BuildContext context,
  ErpApi api,
  String token, [
  OrderItemWrite? line,
  bool positiveOnly = false,
]) => showDialog<OrderItemWrite>(
  context: context,
  builder: (_) => _SpecialGoods(api, token, line, positiveOnly),
);

class _SpecialGoods extends StatefulWidget {
  const _SpecialGoods(this.api, this.token, this.line, this.positiveOnly);
  final ErpApi api;
  final String token;
  final bool positiveOnly;
  final OrderItemWrite? line;

  @override
  State<_SpecialGoods> createState() => _SpecialGoodsState();
}

class _SpecialGoodsState extends State<_SpecialGoods> {
  final _form = GlobalKey<FormState>();
  late Future<void> _initialSelection = _restoreSelection();
  SpecialGoodData? _selected;

  Future<void> _restoreSelection() async {
    final code = widget.line?.specialCode;
    if (code == null || code.isEmpty) return;
    // Older servers ignore exact-code filters; only an existing edit needs this lookup.
    for (var page = 1; mounted; page++) {
      final result = await _goodsPage(
        widget.api,
        widget.token,
        page,
        code: code,
        positiveOnly: widget.positiveOnly,
      );
      if (!mounted) return;
      final item = result.items.where((good) => good.code == code).firstOrNull;
      if (item != null) {
        _selected = item;
        return;
      }
      if (!result.hasNext) return;
    }
  }

  late final _initialPrice =
      widget.line?.unitPrice?.replaceFirst('-', '') ?? '';
  late var _price = _initialPrice;
  late var _notes = widget.line?.notes ?? '';
  late var _quantity = '${widget.line?.quantity ?? 1}';

  @override
  Widget build(BuildContext context) => TabletFormExitGuard(
    dirty:
        (_selected?.code ?? widget.line?.specialCode) !=
            widget.line?.specialCode ||
        _price.trim() != _initialPrice ||
        int.tryParse(_quantity.trim()) != (widget.line?.quantity ?? 1) ||
        _notes.trim() != (widget.line?.notes ?? ''),
    saving: false,
    child: TabletDialog(
      title: const Text('特殊货品'),
      content: SizedBox(
        width: 400,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FutureBuilder<void>(
                  future: _initialSelection,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return TextButton(
                        onPressed: () => setState(
                          () => _initialSelection = _restoreSelection(),
                        ),
                        child: Text(
                          requestFailure(snapshot.error!, '特殊货品加载失败，点击重试'),
                        ),
                      );
                    }
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const LinearProgressIndicator();
                    }
                    return FormField<SpecialGoodData>(
                      initialValue: _selected,
                      validator: (item) => item == null ? '请选择特殊货品' : null,
                      builder: (field) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ListFilterLookup<SpecialGoodData>(
                            label: '特殊货品',
                            allLabel: '选择编号 / 名称',
                            allowEmpty: false,
                            value: field.value,
                            name: (good) => good.name,
                            code: (good) =>
                                '${good.code} · ${good.deduct == true ? "负数" : "正数"}',
                            sameSelection: (a, b) => a.id == b.id,
                            load: (query, page) async {
                              final result = await _goodsPage(
                                widget.api,
                                widget.token,
                                page,
                                search: query,
                                positiveOnly: widget.positiveOnly,
                              );
                              return (
                                items: result.items,
                                hasNext: result.hasNext,
                              );
                            },
                            onSelected: (item) {
                              field.didChange(item);
                              setState(() => _selected = item);
                            },
                          ),
                          if (field.errorText case final message?)
                            Text(
                              message,
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 10),
                TextFormField(
                  initialValue: _price,
                  decoration: const InputDecoration(labelText: '金额（元）'),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (value) => setState(() => _price = value),
                  validator: (value) =>
                      salesCents(value!.trim()) == null ? '请输入单价，最多两位小数' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  initialValue: _quantity,
                  decoration: const InputDecoration(labelText: '数量'),
                  keyboardType: TextInputType.number,
                  onChanged: (value) => setState(() => _quantity = value),
                  validator: (value) => (int.tryParse(value!.trim()) ?? 0) <= 0
                      ? '请输入大于 0 的整数'
                      : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  initialValue: _notes,
                  maxLength: 500,
                  decoration: const InputDecoration(labelText: '明细备注'),
                  onChanged: (value) => setState(() => _notes = value),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TabletAction('取消', onPressed: () => Navigator.maybePop(context)),
        TabletAction(
          widget.line == null ? '添加' : '完成',
          primary: true,
          onPressed: () {
            if (!_form.currentState!.validate()) return;
            _form.currentState!.save();
            final item = _selected;
            if (item == null) return;
            Navigator.pop(
              context,
              OrderItemWrite(
                specialCode: item.code,
                specialName: item.name,
                unitPrice: salesCentsText(
                  salesCents(_price.trim())! *
                      BigInt.from(item.deduct == true ? -1 : 1),
                ),
                quantity: int.parse(_quantity.trim()),
                notes: _notes.trim().isEmpty ? null : _notes.trim(),
              ),
            );
          },
        ),
      ],
    ),
  );
}

Future<RecordPageData<SpecialGoodData>> _goodsPage(
  ErpApi api,
  String token,
  int page, {
  String search = '',
  String? code,
  bool positiveOnly = false,
}) async {
  final result = await api.list(
    token: token,
    path: ApiPath.specialGoodsList,
    decode: SpecialGoodData.fromJson,
    page: page,
    search: search,
    query: {if (positiveOnly) 'deduct': 'false', 'code': ?code},
  );
  // Existing installations can ignore lookup filters. Never offer deductions on a return.
  final needle = search.toLowerCase();
  return (
    items: result.items
        .where(
          (item) =>
              (!positiveOnly || item.deduct != true) &&
              (item.code.toLowerCase().contains(needle) ||
                  item.name.toLowerCase().contains(needle)),
        )
        .toList(growable: false),
    count: result.count,
    hasNext: result.hasNext,
  );
}

class SpecialGoodsSettings extends StatefulWidget {
  const SpecialGoodsSettings({
    super.key,
    required this.api,
    required this.token,
    required this.onSelect,
  });
  final ErpApi api;
  final String token;
  final ValueChanged<int> onSelect;
  @override
  State<SpecialGoodsSettings> createState() => _SpecialGoodsSettingsState();
}

class _SpecialGoodsSettingsState extends State<SpecialGoodsSettings> {
  int _page = 1;
  late var options = _goodsPage(widget.api, widget.token, _page);
  void reload([int? page]) => setState(() {
    _page = page ?? _page;
    options = _goodsPage(widget.api, widget.token, _page);
  });

  Future<void> edit([SpecialGoodData? item]) async {
    var code = item?.code ?? '';
    var name = item?.name ?? '';
    var deduct = item?.deduct ?? false;
    var saving = false;
    String? error;
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => StatefulBuilder(
        builder: (context, update) => TabletFormExitGuard(
          dirty:
              code != (item?.code ?? '') ||
              name != (item?.name ?? '') ||
              deduct != (item?.deduct ?? false),
          saving: saving,
          child: TabletDialog(
            title: Text(item == null ? '新增特殊货品' : '编辑特殊货品'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    initialValue: code,
                    textInputAction: TextInputAction.next,
                    enabled: item == null && !saving,
                    maxLength: 48,
                    decoration: const InputDecoration(labelText: '编号'),
                    onChanged: (v) => update(() => code = v.trim()),
                  ),
                  TextFormField(
                    initialValue: name,
                    enabled: !saving,
                    maxLength: 120,
                    decoration: const InputDecoration(labelText: '名称'),
                    onChanged: (v) => update(() => name = v.trim()),
                  ),
                  DropdownButtonFormField<bool>(
                    initialValue: deduct,
                    decoration: const InputDecoration(labelText: '扣款方式'),
                    items: const [
                      DropdownMenuItem(value: false, child: Text('正数 · 加收')),
                      DropdownMenuItem(value: true, child: Text('负数 · 抵扣')),
                    ],
                    onChanged: saving ? null : (v) => update(() => deduct = v!),
                  ),
                  if (error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          error!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            actions: [
              TabletAction(
                '取消',
                onPressed: saving ? null : () => Navigator.maybePop(dialog),
              ),
              TabletAction(
                saving ? '保存中…' : '保存',
                primary: true,
                onPressed: saving
                    ? null
                    : () async {
                        if (code.isEmpty || name.isEmpty) {
                          update(() => error = '请填写编号和名称');
                          return;
                        }
                        update(() {
                          saving = true;
                          error = null;
                        });
                        try {
                          await widget.api.documentRequest(
                            widget.token,
                            item == null
                                ? ApiPath.specialGoodsCreate
                                : ApiPath.specialGoodsPartialUpdate(item.id),
                            method: item == null ? 'POST' : 'PATCH',
                            body: {
                              'code': code,
                              'name': name,
                              'deduct': deduct,
                            },
                          );
                          if (dialog.mounted) Navigator.pop(dialog, true);
                        } catch (e) {
                          if (dialog.mounted) {
                            update(() {
                              saving = false;
                              error = requestFailure(e, '保存失败，请重试。');
                            });
                          }
                        }
                      },
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted && saved == true) reload();
  }

  @override
  Widget build(BuildContext context) => BasicSettingsTable(
    tab: 0,
    onSelect: widget.onSelect,
    onAdd: edit,
    body: FutureBuilder<RecordPageData<SpecialGoodData>>(
      future: options,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: reload,
              child: Text(requestFailure(snapshot.error!, '加载失败，点击重试')),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final result = snapshot.requireData;
        if (result.items.isEmpty && _page == 1) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('暂无特殊货品')),
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SettingsDataTable(
                columns: const [
                  (title: '编号', width: 120),
                  (title: '名称', width: 180),
                  (title: '扣款方式', width: 108),
                  (title: '操作', width: 64),
                ],
                rows: [
                  for (final item in result.items)
                    [
                      Tooltip(
                        message: item.code,
                        child: SalesRecordText(item.code),
                      ),
                      Tooltip(
                        message: item.name,
                        child: SalesRecordText(item.name, emphasized: true),
                      ),
                      SettingBadge(
                        item.deduct == true ? '负数 · 抵扣' : '正数 · 加收',
                        warm: item.deduct == true,
                      ),
                      SalesRecordAction(
                        label: '编辑',
                        onPressed: () => edit(item),
                      ),
                    ],
                ],
              ),
            ),
            if (_page > 1 || result.hasNext)
              SalesListPagination(
                page: _page,
                hasNext: result.hasNext,
                onPage: reload,
              ),
          ],
        );
      },
    ),
  );
}
