import 'dart:async';

import 'package:flutter/material.dart';

import 'api.dart';
import 'generated/api_schema.dart';
import 'sales_theme.dart';
import 'tablet_filter_panel.dart';

const listFilterDecoration = InputDecoration(
  suffixIconConstraints: BoxConstraints.tightFor(width: 24),
);

class ListFilterLabel extends StatelessWidget {
  const ListFilterLabel(
    this.label, {
    super.key,
    required this.child,
    this.showLabel = true,
  });
  final String label;
  final Widget child;
  final bool showLabel;
  @override
  Widget build(BuildContext context) {
    if (!showLabel) return Semantics(label: label, child: child);
    final compact = CompactFilterBox.contains(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.only(left: compact ? 7 : 0),
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: salesMuted,
              fontSize: TabletUi.caption,
              height: compact ? 13 / TabletUi.caption : null,
              fontWeight: FontWeight.w400,
            ),
          ),
        ),
        SizedBox(height: compact ? 0 : 4),
        child,
      ],
    );
  }
}

/// An anchored choice field for a fixed set of list filters.
class ListFilterSelect<V> extends StatelessWidget {
  const ListFilterSelect({
    super.key,
    required this.label,
    required this.valueText,
    required this.options,
    required this.onSelected,
    this.value,
    this.showLabel = true,
  });

  final String label;
  final String valueText;
  final V? value;
  final bool showLabel;
  final Map<V, String> options;
  final ValueChanged<V> onSelected;

  @override
  Widget build(BuildContext context) {
    final constraints = InputDecorationTheme.of(context).constraints;
    final compact = CompactFilterBox.contains(context);
    return PopupMenuButton<V>(
      tooltip: label,
      initialValue: value,
      position: PopupMenuPosition.under,
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final entry in options.entries)
          PopupMenuItem(
            value: entry.key,
            child: _ChoiceRow(
              name: entry.value,
              selected: value == null
                  ? entry.value == valueText
                  : value == entry.key,
            ),
          ),
      ],
      child: ListFilterLabel(
        label,
        showLabel: showLabel,
        child: InputDecorator(
          decoration: listFilterDecoration.copyWith(
            isDense: compact || constraints?.hasTightHeight != true,
            contentPadding: compact
                ? const EdgeInsets.symmetric(horizontal: 7)
                : listFilterDecoration.contentPadding,
            suffixIcon: const Icon(Icons.expand_more_rounded, size: 18),
          ),
          child: Text(
            valueText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ),
    );
  }
}

/// Keeps typed lookup text separate from the selected server-side record.
class ListFilterLookup<T extends Object> extends StatefulWidget {
  const ListFilterLookup({
    super.key,
    required this.label,
    required this.allLabel,
    required this.value,
    required this.name,
    required this.code,
    required this.load,
    this.embedded = false,
    this.allowEmpty = true,
    this.selectionOnly = false,
    this.sameSelection,
    this.showLabel = true,
    required this.onSelected,
  });

  final String label;
  final String allLabel;
  final bool embedded, allowEmpty;
  final bool selectionOnly;
  final bool Function(T, T)? sameSelection;
  final bool showLabel;
  final T? value;
  final String Function(T) name;
  final String Function(T) code;
  final Future<({List<T> items, bool hasNext})> Function(String, int) load;
  final ValueChanged<T?> onSelected;

  @override
  State<ListFilterLookup<T>> createState() => _ListFilterLookupState<T>();
}

class _ListFilterLookupState<T extends Object>
    extends State<ListFilterLookup<T>> {
  final _menu = MenuController();
  final _focus = FocusNode();
  final _input = TextEditingController();
  Timer? _debounce;
  int _revision = 0;
  int _page = 1;
  String _query = '';
  String? _error;
  List<T> _items = [];
  bool _loading = false;
  bool _hasNext = false;

  @override
  void initState() {
    super.initState();
    _restoreSelection();
  }

  @override
  void didUpdateWidget(covariant ListFilterLookup<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) _restoreSelection();
  }

  void _restoreSelection() {
    final value = widget.value;
    _input.text = value == null ? '' : widget.name(value);
  }

  void _search(String query, int page, {bool debounce = false}) {
    _debounce?.cancel();
    final revision = ++_revision;
    setState(() {
      _query = query;
      _page = page;
      _loading = true;
      _error = null;
      _items = [];
      _hasNext = false;
    });
    Future<void> fetch() async {
      try {
        final result = await widget.load(query, page);
        if (!mounted || revision != _revision) return;
        setState(() {
          _loading = false;
          _items = result.items;
          _hasNext = result.hasNext;
        });
      } catch (e) {
        if (!mounted || revision != _revision) return;
        setState(() {
          _loading = false;
          _error = requestFailure(e, '加载失败，请重试');
        });
      }
    }

    if (debounce) {
      _debounce = Timer(const Duration(milliseconds: 250), fetch);
    } else {
      fetch();
    }
  }

  void _open() {
    if (_menu.isOpen) return;
    _search('', 1);
    _menu.open();
    _input.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _input.text.length,
    );
  }

  void _choose(T? value) {
    _menu.close();
    widget.onSelected(value);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _focus.dispose();
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MenuAnchor(
    controller: _menu,
    childFocusNode: _focus,
    onClose: () {
      _debounce?.cancel();
      _revision++;
      _restoreSelection();
      _focus.unfocus();
    },
    style: const MenuStyle(
      backgroundColor: WidgetStatePropertyAll(Colors.white),
      surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
      elevation: WidgetStatePropertyAll(2),
      side: WidgetStatePropertyAll(BorderSide(color: salesLine)),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(6)),
        ),
      ),
      padding: WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: 4)),
      minimumSize: WidgetStatePropertyAll(Size(180, 0)),
      maximumSize: WidgetStatePropertyAll(Size(300, 250)),
    ),
    menuChildren: [
      if (widget.allowEmpty && (!widget.embedded || widget.value != null))
        MenuItemButton(
          onPressed: () => _choose(null),
          child: _ChoiceRow(
            name: widget.embedded ? '清除${widget.label}' : widget.allLabel,
            selected: widget.value == null,
          ),
        ),
      if (_loading) const LinearProgressIndicator(minHeight: 2),
      if (_error != null)
        MenuItemButton(
          closeOnActivate: false,
          onPressed: () => _search(_query, _page),
          child: Text('$_error · 重试'),
        ),
      if (!_loading && _error == null && _items.isEmpty)
        const Padding(padding: EdgeInsets.all(8), child: Text('没有匹配记录')),
      for (final item in _items)
        MenuItemButton(
          onPressed: () => _choose(item),
          child: _ChoiceRow(
            name: widget.name(item),
            code: widget.code(item),
            selected:
                widget.value != null &&
                (widget.sameSelection?.call(item, widget.value!) ??
                    (item == widget.value ||
                        (widget.code(item).isNotEmpty &&
                            widget.code(item) == widget.code(widget.value!)))),
          ),
        ),
      if (_page > 1)
        MenuItemButton(
          closeOnActivate: false,
          onPressed: () => _search(_query, _page - 1),
          child: const Text('上一页'),
        ),
      if (_hasNext)
        MenuItemButton(
          closeOnActivate: false,
          onPressed: () => _search(_query, _page + 1),
          child: const Text('下一页'),
        ),
    ],
    builder: (context, menu, _) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: _open,
      child: ListFilterLabel(
        widget.label,
        showLabel: widget.showLabel,
        child: TextField(
          readOnly: widget.selectionOnly,
          showCursor: !widget.selectionOnly,
          controller: _input,
          focusNode: _focus,
          textAlignVertical: TextAlignVertical.center,
          style: Theme.of(context).textTheme.bodyMedium,
          decoration: listFilterDecoration.copyWith(
            isDense:
                CompactFilterBox.contains(context) ||
                InputDecorationTheme.of(context).constraints?.hasTightHeight !=
                    true,
            border: widget.embedded ? InputBorder.none : null,
            enabledBorder: widget.embedded ? InputBorder.none : null,
            focusedBorder: widget.embedded ? InputBorder.none : null,
            contentPadding: widget.embedded
                ? EdgeInsets.zero
                : listFilterDecoration.contentPadding,
            hintText: widget.allLabel,
            suffixIcon: IconButton(
              tooltip: '${menu.isOpen ? '收起' : '展开'}${widget.label}',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 24, height: 28),
              icon: Icon(
                menu.isOpen
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
                size: 18,
              ),
              onPressed: () => menu.isOpen ? menu.close() : _open(),
            ),
          ),
          textInputAction: TextInputAction.search,
          onSubmitted: widget.selectionOnly
              ? null
              : (value) {
                  if (!menu.isOpen) menu.open();
                  _search(value.trim(), 1);
                },
          onTap: _open,
          onChanged: (value) {
            if (!menu.isOpen) menu.open();
            _search(value.trim(), 1, debounce: true);
          },
        ),
      ),
    ),
  );
}

class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({required this.name, this.code, required this.selected});

  final String name;
  final String? code;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      selected: selected,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium?.copyWith(
                    color: selected ? salesPrimary : salesInk,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
                if (code != null && code!.isNotEmpty && code != name)
                  Text(
                    code!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: salesMuted),
                  ),
              ],
            ),
          ),
          if (selected) ...[
            const SizedBox(width: 8),
            const Icon(Icons.check_rounded, size: 18, color: salesPrimary),
          ],
        ],
      ),
    );
  }
}

Widget styleDictionaryFilter({
  required ErpApi api,
  required String token,
  required String kind,
  required String label,
  required DictionaryEntry? value,
  required ValueChanged<DictionaryEntry?> onSelected,
}) => ListFilterLookup<DictionaryEntry>(
  key: ValueKey(kind),
  label: label,
  allLabel: '全部$label',
  value: value,
  name: (item) => item.label,
  code: (item) => item.label,
  selectionOnly: true,
  onSelected: onSelected,
  load: (search, page) async {
    final result = await api.list(
      token: token,
      path: ApiPath.styleDictionaryList,
      decode: DictionaryEntry.fromJson,
      query: {'kind': kind},
      search: search,
      page: page,
    );
    return (items: result.items, hasNext: result.hasNext);
  },
);
