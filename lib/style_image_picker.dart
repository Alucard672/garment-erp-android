import 'package:flutter/material.dart';

import 'api.dart';
import 'generated/api_schema.dart';
import 'search_picker.dart';
import 'style_details.dart';

Future<Style?> pickStyleImage(BuildContext context, ErpApi api, String token) =>
    showDialog<Style>(
      context: context,
      builder: (_) => SearchPicker<Style>(
        title: '图片选款',
        hint: '搜索款号或款式名称',
        label: (item) => item.name,
        code: (item) => item.code,
        thumbnail: (item) => StylePhoto(
          key: ValueKey(item.id),
          api: api,
          token: token,
          id: item.id,
          available: item.hasStyleImage,
          label: '${item.code} 款式图',
          expandable: false,
        ),
        load: (query, page) async {
          final list = await api.styles(token, query, page);
          return (items: list.results, hasNext: list.next != null);
        },
      ),
    );
