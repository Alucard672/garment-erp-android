import 'package:flutter/material.dart';

import 'api.dart';
import 'generated/api_schema.dart';
import 'list_filter_fields.dart';
import 'sales_amount.dart';
import 'sales_theme.dart';
import 'style_sales.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

Future<StyleDetail?> editStyleSales(
  BuildContext context,
  ErpApi api,
  String token,
  StyleDetail style,
) => showDialog<StyleDetail>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _SalesEditor(api, token, style),
);

class _SalesEditor extends StatefulWidget {
  const _SalesEditor(this.api, this.token, this.style);
  final ErpApi api;
  final String token;
  final StyleDetail style;

  @override
  State<_SalesEditor> createState() => _SalesEditorState();
}

class _SalesEditorState extends State<_SalesEditor> {
  final _form = GlobalKey<FormState>();
  late final _sale = TextEditingController(text: widget.style.salePrice);
  late final _promotion = TextEditingController(
    text: widget.style.promotionPrice,
  );
  late final _initial = StyleSaleState.read(
    widget.style.saleStatus,
    widget.style.isNew,
  );
  late StyleSaleState? _state = _initial;
  bool _busy = false, _conflict = false;
  String? _error;
  Map<String, dynamic>? _retry;

  @override
  void dispose() {
    _sale.dispose();
    _promotion.dispose();
    super.dispose();
  }

  Widget _amount(
    String label,
    TextEditingController input, {
    bool positive = false,
  }) => TextFormField(
    controller: input,
    decoration: InputDecoration(labelText: label, hintText: '未设置'),
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    validator: (value) {
      final text = value?.trim() ?? '';
      if (text.isEmpty) return null;
      final cents = salesCents(text);
      if (cents == null || text.split('.').first.length > 8) {
        return '金额最多 8 位整数、2 位小数';
      }
      return positive && cents == BigInt.zero ? '特价须大于零' : null;
    },
  );

  Map<String, dynamic>? _changes() {
    final style = widget.style;
    final statusChanged = _state != _initial;
    final sale = salesCents(_sale.text.trim());
    final promo = salesCents(_promotion.text.trim());
    final saleChanged = sale != salesCents(style.salePrice);
    final promoChanged = promo != salesCents(style.promotionPrice);
    if (!statusChanged && !saleChanged && !promoChanged) return null;
    return {
      ...PatchedStyleSalesWrite(
        requestKey: newRequestKey(),
        expectedSalesVersion: style.salesVersion!,
        expectedRevision: style.specification?.revision ?? 0,
        saleStatus: statusChanged ? _state?.status : null,
        isNew: statusChanged ? _state == StyleSaleState.fresh : null,
        salePrice: saleChanged && sale != null ? salesCentsText(sale) : null,
        promotionPrice: promoChanged && promo != null
            ? salesCentsText(promo)
            : null,
      ).toJson(),
      // Omission keeps the existing field. Only an explicit clear sends null.
      if (saleChanged && sale == null) 'sale_price': null,
      if (promoChanged && promo == null) 'promotion_price': null,
    };
  }

  Future<void> _submit() async {
    if (_busy || (!_conflict && !_form.currentState!.validate())) return;
    final body = _retry ?? _changes();
    if (body == null && !_conflict) {
      Navigator.pop(context);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      final result = _conflict
          ? await widget.api.style(widget.token, widget.style.id)
          : StyleDetail.fromJson(
              await widget.api.documentRequest(
                widget.token,
                ApiPath.stylesSalesSettingsPartialUpdate(widget.style.id),
                method: 'PATCH',
                body: body,
              ),
            );
      if (mounted) Navigator.pop(context, result);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (error is ApiFailure && error.status == 409) _conflict = true;
        final uncertain =
            error is! ApiFailure ||
            error.status == 0 ||
            error.status == 401 ||
            error.status >= 500;
        _retry = uncertain && !_conflict ? body : null;
        _error = _conflict
            ? '商品资料已变更。请重新读取后再修改。'
            : requestFailure(error, '保存结果待确认，请重试同一次请求。');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final locked = _busy || _conflict || _retry != null;
    return PopScope(
      canPop: !_busy,
      child: TabletDialog(
        title: Text('销售设置 · ${widget.style.code}'),
        content: AbsorbPointer(
          absorbing: locked,
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                ListFilterSelect<StyleSaleState>(
                  label: '销售状态',
                  valueText: _state?.label ?? '未设置',
                  value: _state,
                  options: {
                    for (final state in StyleSaleState.values)
                      if (state != StyleSaleState.fresh ||
                          widget.style.canMarkNew == true)
                        state: state.label,
                  },
                  onSelected: (value) => setState(() => _state = value),
                ),
                if (widget.style.canMarkNew == true)
                  const Text(
                    '新款自创建起满 15 天后自动转为正常。',
                    style: TextStyle(color: salesMuted),
                  ),
                _amount('销售价（元）', _sale),
                _amount('特价（元）', _promotion, positive: true),
                const Text(
                  '清空价格后保存可取消该项价格。',
                  style: TextStyle(color: salesMuted),
                ),
                if (_error case final error?)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error,
                      style: const TextStyle(color: salesErrorInk),
                    ),
                  ),
                if (_busy) const LinearProgressIndicator(),
              ],
            ),
          ),
        ),
        actions: [
          TabletAction(
            '取消',
            onPressed: _busy ? null : () => Navigator.pop(context),
          ),
          TabletAction(
            _conflict
                ? '重新读取'
                : _retry != null
                ? '重试保存'
                : '保存',
            primary: true,
            onPressed: _busy ? null : _submit,
          ),
        ],
      ),
    );
  }
}
