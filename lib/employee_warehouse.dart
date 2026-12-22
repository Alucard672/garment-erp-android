import 'package:flutter/material.dart';

import 'api.dart';
import 'generated/api_schema.dart';
import 'list_filter_fields.dart';

class EmployeeWarehouseField extends StatelessWidget {
  const EmployeeWarehouseField({
    super.key,
    required this.api,
    required this.token,
    required this.warehouse,
    required this.onSelected,
  });

  final ErpApi api;
  final String token;
  final WarehouseRead? warehouse;
  final ValueChanged<WarehouseRead?> onSelected;

  @override
  Widget build(BuildContext context) => ListFilterLookup<WarehouseRead>(
    label: '默认发货仓库',
    allLabel: '选择启用的仓库',
    value: warehouse,
    name: (item) => item.active == false ? '${item.name}（停用）' : item.name,
    code: (item) => item.code,
    selectionOnly: true,
    onSelected: onSelected,
    load: (query, page) async {
      final result = await api.list(
        token: token,
        path: ApiPath.warehousesList,
        decode: WarehouseRead.fromJson,
        search: query,
        page: page,
      );
      return (items: result.items, hasNext: result.hasNext);
    },
  );
}
