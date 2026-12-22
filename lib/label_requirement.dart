import 'package:flutter/material.dart';

import 'api.dart';
import 'generated/api_schema.dart';
import 'record_pages.dart';
import 'sales_fields.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

const defaultLabelRequirement = '不踩标';

typedef LabelPageLoader =
    Future<RecordPageData<LabelCategory>> Function(int page);

String labelPageFailure(Object error, int page) {
  if (page == 1 && error is ApiFailure && error.status == 404) {
    return '服务尚未提供定标分页，请升级服务后重试';
  }
  return '${requestFailure(error, '定标类别加载失败')}，点击重试';
}

Future<String?> chooseLabelRequirement(
  BuildContext context, {
  required ErpApi api,
  required String token,
  required String selected,
}) => chooseLabelPage(
  context,
  selected: selected,
  load: (page) => api.labelRequirements(token, page),
);

Future<String?> chooseLabelPage(
  BuildContext context, {
  required String selected,
  required LabelPageLoader load,
  bool requireLabel = false,
}) => showDialog<String>(
  context: context,
  builder: (_) => _LabelRequirementDialog(
    selected: selected,
    load: load,
    requireLabel: requireLabel,
  ),
);

class _LabelRequirementDialog extends StatefulWidget {
  const _LabelRequirementDialog({
    required this.selected,
    required this.load,
    required this.requireLabel,
  });
  final String selected;
  final LabelPageLoader load;
  final bool requireLabel;
  @override
  State<_LabelRequirementDialog> createState() =>
      _LabelRequirementDialogState();
}

class _LabelRequirementDialogState extends State<_LabelRequirementDialog> {
  int _page = 1;
  Future<RecordPageData<LabelCategory>>? _choices;

  void _load(int page) => setState(() {
    _page = page;
    _choices = null;
  });

  @override
  Widget build(BuildContext context) => TabletDialog(
    title: Text(widget.requireLabel ? '本款定标要求' : '定标要求'),
    content: SizedBox(
      height: 256,
      child: FutureBuilder<RecordPageData<LabelCategory>>(
        future: _choices ??= widget.load(_page),
        builder: (context, state) {
          final ready = state.connectionState == ConnectionState.done;
          final result = ready ? state.data : null;
          final choices = [
            for (final item in result?.items ?? const <LabelCategory>[])
              if (!widget.requireLabel || item.name != defaultLabelRequirement)
                item,
          ];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.selected.isNotEmpty &&
                  widget.selected != defaultLabelRequirement &&
                  !choices.any((item) => item.name == widget.selected))
                Text('当前选值　${widget.selected}'),
              if (!ready)
                const Expanded(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (state.hasError)
                Expanded(
                  child: Center(
                    child: TextButton(
                      onPressed: () => _load(_page),
                      child: Text(labelPageFailure(state.error!, _page)),
                    ),
                  ),
                )
              else if (result != null) ...[
                if (result.count == 1 && result.items.firstOrNull?.id == 0)
                  const Text('暂无启用的定标类别，请在「货品管理 → 基本设置」添加。'),
                Expanded(
                  child: ListView.builder(
                    key: ValueKey(_page),
                    itemCount: choices.length,
                    itemBuilder: (_, index) {
                      final choice = choices[index].name;
                      return ListTile(
                        selected: choice == widget.selected,
                        title: Text(choice),
                        trailing: choice == widget.selected
                            ? const Icon(Icons.check)
                            : null,
                        onTap: () => Navigator.pop(context, choice),
                      );
                    },
                  ),
                ),
                if (_page > 1 || result.hasNext)
                  SalesListPagination(
                    page: _page,
                    hasNext: result.hasNext,
                    onPage: _load,
                  ),
              ],
            ],
          );
        },
      ),
    ),
    actions: [TabletAction('取消', onPressed: () => Navigator.of(context).pop())],
  );
}

class LabelRequirementField extends StatelessWidget {
  const LabelRequirementField({
    super.key,
    required this.value,
    required this.onTap,
    this.compact = false,
  });

  final String value;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) => SalesChoiceField(
    label: '定标要求',
    value: value,
    selected: true,
    icon: Icons.expand_more,
    onTap: onTap,
    compact: compact,
  );
}
