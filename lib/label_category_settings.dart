import 'basic_settings_table.dart';
import 'package:flutter/material.dart';
import 'api.dart';
import 'generated/api_schema.dart';
import 'label_requirement.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';
import 'record_pages.dart';

typedef _LabelSettingsPage = ({
  RecordPageData<LabelCategory> page,
  bool canAdd,
  bool canChange,
});

class LabelCategoryPanel extends StatefulWidget {
  const LabelCategoryPanel({
    super.key,
    required this.api,
    required this.token,
    required this.onSelect,
  });
  final ErpApi api;
  final String token;
  final ValueChanged<int> onSelect;
  @override
  State<LabelCategoryPanel> createState() => _LabelCategoryPanelState();
}

class _LabelCategoryPanelState extends State<LabelCategoryPanel> {
  int _page = 1;
  Future<_LabelSettingsPage>? settings;

  Future<_LabelSettingsPage> _load(int page) async {
    var allowCreate = false, allowEdit = false;
    final records = await widget.api.list(
      token: widget.token,
      path: ApiPath.labelCategoriesPagesList,
      page: page,
      decode: LabelCategory.fromJson,
      onCapabilities: ({required canCreate, required canChange}) {
        allowCreate = canCreate;
        allowEdit = canChange;
      },
    );
    return (page: records, canAdd: allowCreate, canChange: allowEdit);
  }

  void _reload(int page) => setState(() {
    _page = page;
    settings = null;
  });

  Future<void> edit([LabelCategory? item]) async {
    var name = item?.name ?? '';
    var sort = (item?.sortOrder ?? 0).toString();
    var active = item?.active ?? true;
    var saving = false;
    String? error;
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => StatefulBuilder(
        builder: (context, update) => TabletFormExitGuard(
          dirty:
              name != (item?.name ?? '') ||
              int.tryParse(sort) != (item?.sortOrder ?? 0) ||
              active != (item?.active ?? true),
          saving: saving,
          child: TabletDialog(
            title: Text(item == null ? '新增定标要求' : '编辑定标要求'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    initialValue: name,
                    textInputAction: TextInputAction.next,
                    maxLength: 80,
                    enabled: !saving,
                    decoration: const InputDecoration(labelText: '名称'),
                    onChanged: (v) => update(() => name = v.trim()),
                  ),
                  TextFormField(
                    initialValue: sort,
                    enabled: !saving,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: '排序'),
                    onChanged: (v) => update(() => sort = v.trim()),
                  ),
                  SwitchListTile(
                    title: const Text('启用'),
                    value: active,
                    onChanged: saving ? null : (v) => update(() => active = v),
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
                        final order = int.tryParse(sort);
                        if (name.isEmpty ||
                            order == null ||
                            order < 0 ||
                            order > 2147483647) {
                          update(() => error = '请填写名称，排序应为有效的非负整数。');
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
                                ? ApiPath.labelCategoriesCreate
                                : ApiPath.labelCategoriesPartialUpdate(item.id),
                            method: item == null ? 'POST' : 'PATCH',
                            body: {
                              'name': name,
                              'sort_order': order,
                              'active': active,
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
    if (mounted && saved == true) _reload(_page);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: settings ??= _load(_page),
    builder: (context, snap) {
      final data = snap.connectionState == ConnectionState.done
          ? snap.data
          : null;
      return BasicSettingsTable(
        tab: 1,
        onSelect: widget.onSelect,
        onAdd: data?.canAdd == true ? edit : null,
        body: snap.hasError
            ? Center(
                child: TextButton(
                  onPressed: () => _reload(_page),
                  child: Text(labelPageFailure(snap.error!, _page)),
                ),
              )
            : data == null
            ? const Center(child: CircularProgressIndicator())
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: SettingsDataTable(
                      alignEnd: const {1},
                      columns: const [
                        (title: '名称', width: 184),
                        (title: '排序', width: 64),
                        (title: '状态', width: 100),
                        (title: '操作', width: 64),
                      ],
                      rows: [
                        for (final item in data.page.items)
                          if (item.id == 0)
                            [
                              SalesRecordText(item.name),
                              const SalesRecordText(null),
                              const SalesRecordText('系统默认'),
                              const SalesRecordText(null),
                            ]
                          else
                            [
                              Tooltip(
                                message: item.name,
                                child: SalesRecordText(
                                  item.name,
                                  emphasized: true,
                                ),
                              ),
                              SalesRecordText('${item.sortOrder ?? 0}'),
                              if (item.active case final active?)
                                SettingBadge.active(active)
                              else
                                const SalesRecordText(null),
                              if (data.canChange)
                                SalesRecordAction(
                                  label: '编辑',
                                  onPressed: () => edit(item),
                                )
                              else
                                const SalesRecordText(null),
                            ],
                      ],
                    ),
                  ),
                  if (_page > 1 || data.page.hasNext)
                    SalesListPagination(
                      page: _page,
                      hasNext: data.page.hasNext,
                      onPage: _reload,
                    ),
                ],
              ),
      );
    },
  );
}
