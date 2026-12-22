import 'package:flutter/material.dart';

import 'api.dart';
import 'generated/api_schema.dart';
import 'list_filter_fields.dart';

Widget purchaseStyleField({
  required ErpApi api,
  required String token,
  required Style? value,
  required ValueChanged<Style?> onChanged,
  bool filter = false,
}) => ListFilterLookup<Style>(
  label: '款号',
  allLabel: filter ? '全部款号' : '选择款号',
  value: value,
  embedded: !filter,
  showLabel: filter,
  name: (style) => style.code,
  code: (style) => style.name,
  sameSelection: (a, b) => a.id == b.id,
  load: (query, page) async {
    final result = await api.styles(token, query, page);
    return (items: result.results, hasNext: result.next != null);
  },
  onSelected: onChanged,
);

Widget purchaseColorField({
  required ErpApi api,
  required String token,
  required int? styleId,
  required String? value,
  required ValueChanged<String?> onChanged,
  bool filter = false,
}) {
  if (styleId == null) {
    return ListFilterLabel(
      '成衣颜色',
      showLabel: filter,
      child: InputDecorator(
        decoration: listFilterDecoration.copyWith(
          enabled: false,
          hintText: '先选款号',
        ),
        isEmpty: true,
        child: const SizedBox.shrink(),
      ),
    );
  }
  return ListFilterLookup<String>(
    key: ValueKey(styleId),
    label: '成衣颜色',
    allLabel: filter ? '全部颜色' : '选颜色',
    value: value,
    embedded: !filter,
    showLabel: filter,
    selectionOnly: true,
    name: (color) => color,
    code: (_) => '',
    load: (_, _) async {
      final detail = await api.style(token, styleId);
      return (
        items: detail.skus.map((sku) => sku.color).toSet().toList(),
        hasNext: false,
      );
    },
    onSelected: onChanged,
  );
}
