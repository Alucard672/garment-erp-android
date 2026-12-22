import 'package:flutter/material.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart' as td;
import 'tablet_dialog.dart';

import 'api.dart';
import 'list_filter_fields.dart';
import 'sales_theme.dart';
import 'tablet_filter_panel.dart';

class SearchPicker<T> extends StatefulWidget {
  const SearchPicker({
    super.key,
    required this.title,
    required this.hint,
    required this.load,
    required this.label,
    required this.code,
    this.empty,
    this.thumbnail,
    this.autofocus = false,
  });

  final String title;
  final String hint;
  final Future<({List<T> items, bool hasNext})> Function(String, int) load;
  final String Function(T) label;
  final String Function(T) code;
  final String? empty;
  final Widget Function(T)? thumbnail;
  final bool autofocus;

  @override
  State<SearchPicker<T>> createState() => _SearchPickerState<T>();
}

class _SearchPickerState<T> extends State<SearchPicker<T>> {
  final _input = TextEditingController();
  late Future<({List<T> items, bool hasNext})> _results;
  String _query = '';
  int _page = 1;

  @override
  void initState() {
    super.initState();
    _results = widget.load(_query, _page);
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _load(String query, int page) => setState(() {
    _query = query;
    _page = page;
    _results = widget.load(query, page);
  });

  void _submit() {
    FocusScope.of(context).unfocus();
    _load(_input.text.trim(), 1);
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final available =
        media.size.height - media.viewInsets.vertical - media.padding.vertical;
    // The title and fixed footer share the usable area with the search results.
    final maxHeight = (available - 154).clamp(118.0, 330.0);
    return TabletDialog(
      width: widget.thumbnail == null ? 540 : 740,
      title: Text(widget.title),
      content: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TabletFilterPanel(
              fields: [
                ListFilterLabel(
                  '关键词',
                  child: TextField(
                    controller: _input,
                    autofocus: widget.autofocus,
                    decoration: InputDecoration(
                      hintText: widget.hint,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 7),
                    ),
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _submit(),
                  ),
                ),
              ],
              actions: [
                TabletAction('查询', primary: true, onPressed: _submit),
                TabletAction(
                  '清除',
                  onPressed: () {
                    _input.clear();
                    _submit();
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Flexible(
              child: FutureBuilder(
                future: _results,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const SizedBox(
                      height: 48,
                      child: Center(child: td.TLoading()),
                    );
                  }
                  if (snapshot.hasError) {
                    return SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(requestFailure(snapshot.error!, '连接失败，请检查网络。')),
                          const SizedBox(height: 6),
                          TabletAction(
                            '重试',
                            onPressed: () => _load(_query, _page),
                          ),
                        ],
                      ),
                    );
                  }
                  final result = snapshot.requireData;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: result.items.isEmpty
                            ? Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                child: Text(
                                  (_query.isEmpty ? widget.empty : null) ??
                                      '没有符合条件的资料',
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(color: salesMuted),
                                ),
                              )
                            : _choices(result.items),
                      ),
                      if (_page > 1 || result.hasNext)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '第 $_page 页',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            td.TButton(
                              style: tabletButtonStyle,
                              variant: td.TButtonVariant.text,
                              size: td.TButtonSize.small,
                              onPressed: _page > 1
                                  ? () => _load(_query, _page - 1)
                                  : null,
                              child: const Text('上一页'),
                            ),
                            td.TButton(
                              style: tabletButtonStyle,
                              variant: td.TButtonVariant.text,
                              size: td.TButtonSize.small,
                              onPressed: result.hasNext
                                  ? () => _load(_query, _page + 1)
                                  : null,
                              child: const Text('下一页'),
                            ),
                          ],
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [TabletAction('取消', onPressed: () => Navigator.pop(context))],
    );
  }

  Widget _choices(List<T> items) {
    final thumbnail = widget.thumbnail;
    if (thumbnail == null) {
      return ListView.separated(
        key: ValueKey((_query, _page)),
        shrinkWrap: true,
        itemCount: items.length,
        separatorBuilder: (_, _) => const Divider(height: 1, color: salesLine),
        itemBuilder: (context, index) {
          final item = items[index];
          final label = widget.label(item);
          final code = widget.code(item);
          return ListTile(
            dense: true,
            minTileHeight: TabletUi.rowHeight,
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            titleTextStyle: Theme.of(context).textTheme.bodyMedium,
            subtitleTextStyle: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: salesMuted),
            title: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: code.isEmpty || code == label
                ? null
                : Text(code, maxLines: 1, overflow: TextOverflow.ellipsis),
            onTap: () => Navigator.pop(context, item),
          );
        },
      );
    }
    return LayoutBuilder(
      builder: (context, bounds) => GridView.builder(
        key: ValueKey((_query, _page)),
        shrinkWrap: true,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: (bounds.maxWidth / 212).floor().clamp(1, 3),
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
          mainAxisExtent: 22 + MediaQuery.textScalerOf(context).scale(48),
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          final label = widget.label(item);
          final code = widget.code(item);
          return Material(
            color: salesPaper,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(salesPanelRadius),
              side: const BorderSide(color: salesLine),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.pop(context, item),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    thumbnail(item),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          if (code.isNotEmpty && code != label)
                            Text(
                              code,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: salesMuted),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
