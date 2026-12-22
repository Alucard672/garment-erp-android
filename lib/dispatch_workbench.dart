import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api.dart';
import 'tablet_dialog.dart';
import 'dispatch_basket.dart';
import 'dispatch_basket_page.dart';
import 'dispatch_due_date.dart';
import 'dispatch_quantity_pad.dart';
import 'dispatch_share_data.dart';
import 'dispatch_share_preview.dart';
import 'generated/api_schema.dart';
import 'list_filter_fields.dart';
import 'record_pages.dart';
import 'sales_amount.dart';
import 'sales_theme.dart';
import 'style_details.dart';
import 'tablet_filter_panel.dart';
import 'wheel_date.dart';

enum _Dimension {
  batch('批次'),
  customer('客户'),
  style('款号');

  const _Dimension(this.label);
  final String label;
}

class DispatchWorkbench extends StatefulWidget {
  const DispatchWorkbench({
    super.key,
    required this.api,
    required this.employee,
    required this.checkout,
    this.customerCheckout,
    this.onShipped,
    this.active = true,
    this.embedded = false,
  });
  final ErpApi api;
  final LoginResult employee;
  final DispatchCheckout checkout;
  final DispatchCustomerCheckout? customerCheckout;
  final VoidCallback? onShipped;
  final bool active, embedded;

  @override
  State<DispatchWorkbench> createState() => DispatchWorkbenchState();
}

class DispatchWorkbenchState extends State<DispatchWorkbench>
    with WidgetsBindingObserver {
  Timer? _midnight;

  void _scheduleDateRefresh() {
    _midnight?.cancel();
    final now = DateTime.now().toUtc().add(const Duration(hours: 8));
    final tomorrow = DateTime.utc(now.year, now.month, now.day + 1);
    _midnight = Timer(tomorrow.difference(now), () {
      setState(() {});
      _scheduleDateRefresh();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _scheduleDateRefresh();
      setState(() {});
    }
  }

  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final _from = TextEditingController();
  final _to = TextEditingController();
  final _selected = <int, DispatchSelection>{};
  late final _basket = DispatchBasket.forEmployee(widget.api, widget.employee);
  var _dimension = _Dimension.batch;
  var _filters = <String, String>{};
  var _keyword = '';
  DispatchGroup? _group;
  RecordPageData<DispatchGroup>? _groups;
  PaginatedDispatchLineList? _lines;
  DateTime? _linesLoadedAt;
  var _color = '';
  bool _earliestDueFirst = true;
  var _groupPage = 1, _linePage = 1;
  var _groupRevision = 0, _lineRevision = 0, _inputRevision = 0;
  String? _groupError, _lineError, _filterError;
  bool _busy = false, _smallDetail = false, _openingShare = false;
  bool _basketReady = false;
  bool _basketUpdated = false;
  bool _narrow = false;
  bool _padFits = false;
  int? _editingLineId;
  final _activeField = GlobalKey();
  final _entry = TextEditingController();
  final _entryFocus = FocusNode();

  void _editLine(DispatchLine line) {
    if (!_padFits || _editingLineId == line.orderLineId) return;
    _syncEntry(line);
    setState(() => _editingLineId = line.orderLineId);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _editingLineId != line.orderLineId) return;
      final field = _activeField.currentContext;
      if (field == null) return;
      _entryFocus.requestFocus();
      _entry.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _entry.text.length,
      );
      Scrollable.ensureVisible(
        field,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  void _closePad() {
    _entryFocus.unfocus();
    setState(() => _editingLineId = null);
  }

  bool backToGroups() {
    if (widget.active && _editingLineId != null) {
      _closePad();
      return true;
    }
    if (!_narrow || !widget.active || !_smallDetail) return false;
    setState(() => _smallDetail = false);
    return true;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleDateRefresh();
    _basket.addListener(_basketChanged);
    _loadCart();
    _loadGroups();
  }

  Future<void> _loadCart() async {
    try {
      await _basket.refresh();
      if (mounted) setState(() => _basketReady = true);
    } catch (_) {
      if (mounted) _notice('配货列表读取失败，可打开列表重试。');
    }
  }

  void _basketChanged() {
    if (mounted) setState(() => _basketReady = true);
  }

  @override
  void dispose() {
    _midnight?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _basket.removeListener(_basketChanged);
    _entry.dispose();
    _entryFocus.dispose();
    _search.dispose();
    _searchFocus.dispose();
    _from.dispose();
    _to.dispose();
    super.dispose();
  }

  void _query() {
    final from = parseBusinessDate(_from.text);
    final to = parseBusinessDate(_to.text);
    if ((_from.text.isNotEmpty && from == null) ||
        (_to.text.isNotEmpty && to == null)) {
      setState(() => _filterError = '请输入有效的订货日期');
      return;
    }
    if (from != null && to != null && to.isBefore(from)) {
      setState(() => _filterError = '截止日期不能早于起始日期');
      return;
    }
    _filterError = null;
    _filters = {
      if (from != null) 'date_from': from.toIso8601String().split('T').first,
      if (to != null) 'date_to': to.toIso8601String().split('T').first,
    };
    _keyword = _search.text.trim();
    FocusManager.instance.primaryFocus?.unfocus();
    _loadGroups();
  }

  Future<void> _loadGroups({int page = 1, String? preferKey}) async {
    final revision = ++_groupRevision;
    ++_lineRevision;
    setState(() {
      _groupPage = page;
      _editingLineId = null;
      _groups = null;
      _group = null;
      _groupError = null;
      _lines = null;
      _lineError = null;
    });
    try {
      final result = await widget.api.list(
        token: widget.employee.token,
        path: ApiPath.dispatchGroupsList,
        decode: DispatchGroup.fromJson,
        page: page,
        search: _keyword,
        query: {'dimension': _dimension.name, ..._filters},
      );
      if (!mounted || revision != _groupRevision) return;
      setState(() => _groups = result);
      if (result.items.isNotEmpty) {
        _chooseGroup(
          result.items.where((g) => g.key == preferKey).firstOrNull ??
              result.items.first,
        );
      }
    } catch (e) {
      if (mounted && revision == _groupRevision) {
        setState(() => _groupError = requestFailure(e, '待发汇总读取失败。'));
      }
    }
  }

  void _chooseGroup(DispatchGroup group, {bool open = false}) {
    _group = group;
    _color = '';
    if (open) {
      _smallDetail = true;
    }
    _loadLines();
  }

  Future<void> _loadLines({int page = 1}) async {
    final group = _group;
    if (group == null) return;
    final revision = ++_lineRevision;
    setState(() {
      _linePage = page;
      _editingLineId = null;
      _lines = null;
      _lineError = null;
      _inputRevision++;
    });
    try {
      final result = await widget.api.dispatchLines(
        widget.employee.token,
        page: page,
        query: {
          'dimension': _dimension.name,
          'key': group.key,
          ..._filters,
          'ordering': _earliestDueFirst ? 'due_date' : '-due_date',
          if (_color.isNotEmpty) 'color': _color,
          if (widget.employee.defaultWarehouse case final w?)
            'warehouse_id': '${w.id}',
        },
      );
      if (mounted && revision == _lineRevision) {
        setState(() {
          _lines = result;
          _linesLoadedAt = DateTime.now();
          for (final line in result.results) {
            final pick = _selected[line.orderLineId];
            if (pick != null && pick.line.pickId != line.pickId) {
              _selected.remove(line.orderLineId);
              _notice('${line.orderCode} 配货记录已更新，请重新勾选。');
            } else if (pick != null) {
              _selected[line.orderLineId] = (
                line: line,
                quantity: pick.quantity,
              );
            }
          }
        });
      }
    } catch (e) {
      if (mounted && revision == _lineRevision) {
        setState(() => _lineError = requestFailure(e, '待发明细读取失败。'));
      }
    }
  }

  void _notice(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  void _toggle(DispatchLine line, bool selected) {
    _basketUpdated = false;
    if (selected && line.pending > 0) {
      _selected.putIfAbsent(
        line.orderLineId,
        () => (
          line: line,
          quantity:
              (line.pickedQuantity ??
                      (line.canManagePicks == null
                          ? _basket.items[line.orderLineId]?.quantity
                          : null) ??
                      line.pending)
                  .clamp(1, line.pending),
        ),
      );
    } else {
      _selected.remove(line.orderLineId);
    }
    if (_editingLineId == line.orderLineId) _syncEntry(line);
  }

  void _syncEntry(DispatchLine line) {
    final text = _selected[line.orderLineId]?.quantity.toString() ?? '';
    _entry.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _changeQuantity(DispatchLine line, int quantity, {bool typed = false}) {
    setState(() {
      _basketUpdated = false;
      if (quantity == 0) {
        _selected.remove(line.orderLineId);
      } else {
        _selected[line.orderLineId] = (line: line, quantity: quantity);
      }
      if (!typed) {
        if (_editingLineId == line.orderLineId) {
          _syncEntry(line);
        } else {
          _inputRevision++;
        }
      }
    });
  }

  bool get _validSelection =>
      _basket.canManage != false &&
      !_basket.awaitingResult &&
      _selected.values.every((pick) => pick.line.canManagePicks != false) &&
      _selected.isNotEmpty &&
      _selected.values.every(
        (pick) => pick.quantity > 0 && pick.quantity <= pick.line.pending,
      );

  Future<void> _basketAction(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) _notice(requestFailure(e, '配货未完成，请重试。'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _addSelection() {
    if (!_validSelection) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = {..._selected};
    _basketAction(() async {
      final others = picked.values
          .where(
            (p) =>
                p.line.pickerId != null &&
                p.line.pickerId != widget.employee.employeeId &&
                p.line.pickedQuantity != p.quantity,
          )
          .toList();
      if (others.any((p) => p.quantity > (p.line.pickedQuantity ?? 0))) {
        throw const ApiFailure(400, '追加件数请由原配货人确认。');
      }
      if (others.isNotEmpty) {
        final ok = await showDialog<bool>(
          context: context,
          builder: (dialog) => TabletDialog(
            title: const Text('调整已有配货'),
            content: Text(
              '其中 ${others.length} 行属于 ${others.map((p) => p.line.pickerName ?? '其他员工').toSet().join('、')}，调整件数后仍归原配货人。',
            ),
            actions: [
              TabletAction('取消', onPressed: () => Navigator.pop(dialog, false)),
              TabletAction(
                '确认调整',
                primary: true,
                onPressed: () => Navigator.pop(dialog, true),
              ),
            ],
          ),
        );
        if (!mounted || ok != true) return;
      }
      await _basket.update(
        (items) => items.addAll(picked),
        fromSelection: true,
      );
      if (!mounted) return;
      setState(() {
        _selected.clear();
        _editingLineId = null;
        _inputRevision++;
        _basketUpdated = true;
      });
      if (_basket.online) await _loadLines(page: _linePage);
    });
  }

  Future<void> _openShare() async {
    final group = _group;
    final queriedAt = _linesLoadedAt;
    if (_openingShare ||
        _dimension != _Dimension.customer ||
        group == null ||
        queriedAt == null) {
      return;
    }
    setState(() => _openingShare = true);
    try {
      await _basket.load();
      if (!mounted ||
          _dimension != _Dimension.customer ||
          _group != group ||
          _linesLoadedAt != queriedAt) {
        return;
      }
      final lines = DispatchShareData.selectedPage(
        _lines?.results ?? const [],
        _selected.keys,
        group.key,
      ).toList();
      if (lines.isEmpty) return;
      FocusManager.instance.primaryFocus?.unfocus();
      await showDispatchSharePreview(
        context,
        data: DispatchShareData.fromBasket(
          customer: group.title,
          queriedAt: queriedAt,
          lines: lines,
          items: _basket.items,
        ),
        api: widget.api,
        token: widget.employee.token,
      );
    } catch (error) {
      if (mounted) _notice(requestFailure(error, '配货列表读取失败，请重试。'));
    } finally {
      if (mounted) setState(() => _openingShare = false);
    }
  }

  Future<void> _openBasket() async {
    if (_busy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _editingLineId = null;
      _basketUpdated = false;
    });
    var shipped = false;
    try {
      await showDispatchBasket(
        context,
        basket: _basket,
        api: widget.api,
        employee: widget.employee,
        checkout: widget.checkout,
        customerCheckout: widget.customerCheckout,
        onShipped: () {
          shipped = true;
          widget.onShipped?.call();
        },
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        if (shipped) _loadGroups(preferKey: _group?.key);
      }
    }
  }

  Widget _retry(String text, VoidCallback retry) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(text, textAlign: TextAlign.center),
        TextButton(onPressed: retry, child: const Text('重试')),
      ],
    ),
  );

  Widget _date(String label, TextEditingController controller) =>
      WheelDateInput(
        label: label,
        controller: controller,
        decoration: listFilterDecoration.copyWith(hintText: '年-月-日'),
        showFilterLabel: true,
        onChanged: (_) {},
        onSubmitted: (_) => _query(),
      );

  Widget _groupFilters() => TabletFilterPanel(
    fields: [
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: _searchFocus.requestFocus,
        child: ListFilterLabel(
          _dimension.label,
          child: TextField(
            key: const ValueKey('dispatch-keyword'),
            controller: _search,
            focusNode: _searchFocus,
            textInputAction: TextInputAction.search,
            decoration: listFilterDecoration.copyWith(
              hintText: '搜索${_dimension.label}',
            ),
            onSubmitted: (_) => _query(),
          ),
        ),
      ),
      _date('日期从', _from),
      _date('日期至', _to),
    ],
    actions: [
      TabletAction('查询', primary: true, onPressed: _query),
      TabletAction(
        '清除',
        onPressed: () {
          _search.clear();
          _from.clear();
          _to.clear();
          _query();
        },
      ),
    ],
    error: _filterError,
  );

  String _counts(Map<int, DispatchSelection> picks) {
    final quantity = picks.values.fold<int>(
      0,
      (sum, pick) => sum + pick.quantity,
    );
    return '${picks.length} 行 · $quantity 件';
  }

  Widget _basketButton() => TabletAction(
    '配货列表',
    key: const ValueKey('dispatch-open-basket'),
    icon: Icons.inventory_2_outlined,
    onPressed: _busy ? null : _openBasket,
  );

  Widget _filterBar(bool narrow) {
    final selector = SegmentedButton<_Dimension>(
      segments: [
        for (final dimension in _Dimension.values)
          ButtonSegment(
            value: dimension,
            label: Text(
              '按${dimension.label}',
              key: ValueKey('dispatch-${dimension.name}'),
            ),
          ),
      ],
      showSelectedIcon: false,
      style: salesQuerySegmentStyle,
      selected: {_dimension},
      onSelectionChanged: (values) {
        if (values.single == _dimension) return;
        _dimension = values.single;
        _search.clear();
        _keyword = '';
        _loadGroups();
      },
    );
    return narrow
        ? Column(children: [selector, _groupFilters()])
        : Row(
            children: [
              const SizedBox(width: 8),
              selector,
              Expanded(child: _groupFilters()),
            ],
          );
  }

  Widget _pickerIdentity() {
    final username = widget.employee.username;
    return Tooltip(
      message: '当前登录账号 $username。新增配货记在此账号下，非本人请退出登录后切换账号。',
      child: Container(
        key: const ValueKey('dispatch-picker'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: salesTint,
          borderRadius: BorderRadius.circular(salesControlRadius),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.badge_outlined, size: 18, color: salesPrimary),
            const SizedBox(width: 6),
            const Text(
              '配货员',
              style: TextStyle(fontSize: TabletUi.body, color: salesPrimary),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                username,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: salesPrimary,
                  fontSize: TabletUi.title,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _groupsPanel(bool narrow) {
    final groups = _groups;
    return SalesPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _dimension.label,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (narrow) ...[
                    Flexible(flex: 2, child: _pickerIdentity()),
                    const SizedBox(width: 12),
                  ],
                  if (groups != null)
                    Text(
                      '共 ${groups.count} 组',
                      style: salesTableCellStyle.copyWith(color: salesMuted),
                    ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _groupError != null
                ? _retry(_groupError!, () => _loadGroups(page: _groupPage))
                : groups == null
                ? const Center(child: CircularProgressIndicator())
                : groups.items.isEmpty
                ? const Center(child: Text('没有符合条件的待发订货'))
                : ListView.builder(
                    key: PageStorageKey(
                      'dispatch-groups-${_dimension.name}-$_groupPage',
                    ),
                    itemCount: groups.items.length,
                    itemBuilder: (context, i) {
                      final g = groups.items[i];
                      return Material(
                        color: g.key == _group?.key ? salesTint : salesPaper,
                        child: InkWell(
                          onTap: () => _chooseGroup(g, open: narrow),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 68),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              border: Border(
                                left: BorderSide(
                                  width: 3,
                                  color: g.key == _group?.key
                                      ? salesPrimary
                                      : Colors.transparent,
                                ),
                                bottom: const BorderSide(color: salesLine),
                              ),
                            ),
                            child: Row(
                              children: [
                                if (g.styleId case final id?) ...[
                                  StylePhoto(
                                    api: widget.api,
                                    token: widget.employee.token,
                                    id: id,
                                    size: 32,
                                    label: g.title,
                                  ),
                                  const SizedBox(width: 8),
                                ],
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Tooltip(
                                        message: [g.title, g.subtitle]
                                            .where((s) => s.isNotEmpty)
                                            .join(' · '),
                                        child: Text(
                                          g.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      if (g.subtitle.isNotEmpty)
                                        Text(
                                          g.subtitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: TabletUi.tableText,
                                            color: salesMuted,
                                          ),
                                        ),
                                      Text(
                                        '订货 ${g.ordered}  ·  未发 ${g.pending}',
                                        style: const TextStyle(
                                          fontSize: TabletUi.tableText,
                                          color: salesPrimary,
                                        ),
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
          ),
          if (groups != null && (_groupPage > 1 || groups.hasNext))
            SalesListPagination(
              page: _groupPage,
              hasNext: groups.hasNext,
              onPage: (page) => _loadGroups(page: page),
            ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [_basketSummary(), _basketButton()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _basketSummary() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Text(
      _basketReady ? '列表已有  ${_counts(_basket.items)}' : '列表数量待确认',
      style: salesTableCellStyle.copyWith(
        color: salesPrimary,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _dispatchQuantity(DispatchLine line) {
    final selected = _selected[line.orderLineId];
    final value = selected?.quantity ?? 0;
    final invalid = selected != null && (value < 1 || value > line.pending);

    final active = line.orderLineId == _editingLineId;
    final padOpen = _editingLineId != null;
    final border = OutlineInputBorder(
      borderRadius: padOpen
          ? BorderRadius.circular(salesControlRadius)
          : BorderRadius.zero,
      borderSide: BorderSide(
        color: invalid
            ? salesErrorInk
            : active
            ? salesPrimary
            : salesLineStrong,
        width: active ? 2 : 1,
      ),
    );
    final field = Semantics(
      key: active ? _activeField : null,
      label:
          '${line.orderCode} ${line.styleCode} ${line.color} ${line.size} 本次配货数',
      child: TextFormField(
        key: ValueKey('qty-$_inputRevision-${line.orderLineId}'),
        controller: active ? _entry : null,
        focusNode: active ? _entryFocus : null,
        initialValue: active ? null : selected?.quantity.toString() ?? '',
        expands: true,
        minLines: null,
        maxLines: null,
        textInputAction: TextInputAction.done,
        keyboardType: _padFits ? TextInputType.none : TextInputType.number,
        // The pad replaces the selected value. Android selection handles would
        // otherwise cover the next row's touch target.
        enableInteractiveSelection: !_padFits,
        onTap: _padFits ? () => _editLine(line) : null,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(8),
        ],
        textAlign: TextAlign.center,
        textAlignVertical: TextAlignVertical.center,
        style: salesTableCellStyle.copyWith(
          fontSize: padOpen ? TabletUi.title : TabletUi.tableText,
          color: invalid ? salesErrorInk : salesInk,
          fontWeight: FontWeight.w600,
        ),
        decoration: InputDecoration(
          hintText: '0',
          isDense: true,
          enabledBorder: border,
          focusedBorder: border.copyWith(
            borderSide: BorderSide(
              color: invalid ? salesErrorInk : salesPrimary,
              width: 2,
            ),
          ),
          constraints: const BoxConstraints.tightFor(height: 48),
          filled: padOpen,
          fillColor: salesPaper,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 3,
            vertical: 4,
          ),
        ),
        onChanged: (text) =>
            _changeQuantity(line, int.tryParse(text) ?? 0, typed: true),
      ),
    );
    if (padOpen) return field;
    void step(int change) {
      FocusManager.instance.primaryFocus?.unfocus();
      _changeQuantity(line, (value + change).clamp(0, line.pending));
    }

    Widget button(
      IconData icon,
      String key,
      String tooltip,
      VoidCallback? press,
    ) => IconButton(
      key: ValueKey('dispatch-qty-$key-${line.orderLineId}'),
      tooltip: tooltip,
      onPressed: press,
      padding: EdgeInsets.zero,
      iconSize: 18,
      constraints: const BoxConstraints.tightFor(width: 48, height: 48),
      style: IconButton.styleFrom(
        minimumSize: const Size.square(48),
        visualDensity: VisualDensity.standard,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        foregroundColor: salesPrimary,
      ),
      icon: Icon(icon),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: salesPaper,
            border: Border.all(
              color: invalid ? salesErrorInk : salesLineStrong,
            ),
            borderRadius: BorderRadius.circular(salesControlRadius),
          ),
          child: Row(
            children: [
              button(
                Icons.remove,
                'minus',
                '减少配货数',
                value > 0 ? () => step(-1) : null,
              ),
              Expanded(child: field),
              button(
                Icons.add,
                'plus',
                '增加配货数',
                value < line.pending ? () => step(1) : null,
              ),
            ],
          ),
        ),
        if (invalid)
          Text(
            '最多 ${line.pending} 件',
            style: salesTableCellStyle.copyWith(color: salesErrorInk),
          ),
      ],
    );
  }

  Widget _specification(String value, {int maxLines = 2}) => Text(
    value,
    maxLines: maxLines,
    overflow: TextOverflow.ellipsis,
    style: salesTableCellStyle.copyWith(
      color: salesPrimary,
      fontWeight: FontWeight.w700,
      fontSize: TabletUi.body,
    ),
  );

  Widget _style(DispatchLine line, bool condensed, bool compactSource) {
    final label = line.styleCode.isEmpty ? line.styleName : line.styleCode;
    final spec = [line.color, line.size]
        .where((s) => s.isNotEmpty)
        .join(compactSource && line.styleId != null ? '\n' : ' / ');
    return Row(
      spacing: 4,
      children: [
        if (line.styleId case final id?)
          StylePhoto(
            api: widget.api,
            token: widget.employee.token,
            id: id,
            size: 32,
            label: '$label 款式图',
          ),
        Expanded(
          child: Tooltip(
            message: [
              label,
              line.color,
              line.size,
              line.customerName,
              line.orderCode,
            ].where((s) => s.isNotEmpty).join(' · '),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SalesRecordText(label, emphasized: true),
                if (condensed && spec.isNotEmpty)
                  _specification(spec, maxLines: compactSource ? 3 : 2),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _stockPair(
    String left,
    String right,
    TextStyle style, [
    TextStyle? production,
  ]) => Row(
    children: [
      Expanded(
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(left, style: style),
          ),
        ),
      ),
      const Text('|', style: TextStyle(color: salesMuted)),
      Expanded(
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(right, style: production ?? style),
          ),
        ),
      ),
    ],
  );

  Widget _stock(DispatchLine line, bool showProduction) {
    final available = line.available;
    final production = line.inProductionQuantity;
    final style = salesTableCellStyle.copyWith(
      color: (available ?? 0) < 0 ? salesWarning : salesInk,
    );
    if (!showProduction) {
      return Text(available?.toString() ?? '—', style: style);
    }
    final description =
        '在库 ${available == null ? '未知' : '$available 件'}，在产 ${production == null ? '未知' : '$production 件'}';
    return Tooltip(
      message: description,
      excludeFromSemantics: true,
      child: Semantics(
        label: description,
        excludeSemantics: true,
        child: _stockPair(
          '${available ?? '—'}',
          '${production ?? '—'}',
          style,
          salesTableCellStyle.copyWith(
            color: salesPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _pending(DispatchLine line) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Text(
        '${line.pending}',
        style: salesTableCellStyle.copyWith(
          fontSize: TabletUi.body,
          fontWeight: FontWeight.w700,
        ),
      ),
      if (_basket.items[line.orderLineId] case final pick?)
        Text(
          '已入列 ${pick.quantity}',
          textAlign: TextAlign.right,
          style: salesTableCellStyle.copyWith(
            fontSize: TabletUi.caption,
            color: salesPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
    ],
  );

  Widget _lineGrid(List<DispatchLine> rows, double width, DateTime now) {
    final padOpen = _editingLineId != null;
    final scale =
        (MediaQuery.textScalerOf(context).scale(TabletUi.tableText) /
                TabletUi.tableText)
            .clamp(1.0, double.infinity);
    // The group list already identifies a customer or a batch. Keep the
    // source column when multiple customers are mixed or the name is hidden.
    final showSource =
        _dimension == _Dimension.style ||
        (_dimension == _Dimension.batch &&
            (_narrow || _group?.subtitle.isNotEmpty != true));
    final showProduction = rows.any(
      (line) => line.inProductionQuantity != null,
    );
    final today = now
        .toUtc()
        .add(const Duration(hours: 8))
        .toIso8601String()
        .split('T')
        .first;
    Widget delivery(DispatchLine line) => Tooltip(
      message: '原约定交期 ${line.dueDate ?? '未指定'} · 按原约定交期排序',
      child: InkWell(
        key: ValueKey('dispatch-delivery-${line.orderLineId}'),
        onTap: () => showDialog<void>(
          context: context,
          builder: (dialog) => TabletDialog(
            title: Text('${line.orderCode} · ${line.customerName}'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 8,
              children: [
                Text(
                  '${line.styleCode} ${line.styleName} · ${line.color} ${line.size}',
                ),
                Text(
                  '单价  ${formatSaleMoney(signedSalesCents(line.unitPrice))}',
                ),
                Text('订货日期  ${line.orderDate}'),
                Row(
                  children: [
                    const Text('原约定交期  '),
                    if (line.dueDate?.isNotEmpty == true)
                      Expanded(
                        child: DispatchDueDate(
                          line.dueDate,
                          now: now,
                          orderType: line.orderType,
                        ),
                      )
                    else
                      const Text('未指定'),
                  ],
                ),
              ],
            ),
            actions: [
              TabletAction('关闭', onPressed: () => Navigator.pop(dialog)),
            ],
          ),
        ),
        child: Container(
          alignment: Alignment.centerLeft,
          constraints: const BoxConstraints(minHeight: 32),
          child: Text(
            today,
            semanticsLabel: '交货日期 $today，点按核对原单和单价',
            style: salesTableCellStyle.copyWith(
              color: salesPrimary,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ),
    );
    final stockTitle = showProduction ? '在库｜在产' : '库存';
    final wideColumns = <RecordColumn>[
      (title: '选择', width: 56),
      (title: '款号', width: 126),
      (title: '颜色', width: 84),
      (title: '尺码', width: 76),
      if (showSource) ...[(title: '客户', width: 94), (title: '批次', width: 106)],
      (title: '订货日期', width: 98),
      (title: '交货日期', width: 98),
      (title: stockTitle, width: 96),
      (title: '订货', width: 52),
      (title: '已发', width: 52),
      (title: '未发', width: 80),
      (title: '本次配货', width: 164),
    ];
    final condensed =
        padOpen || width < wideColumns.fold(0.0, (w, c) => w + c.width) * scale;
    // 650dp remains beside the groups on a 960dp tablet. Stack the two
    // reference quantities only when the source column also needs to fit.
    final compactSource = !padOpen && showSource && width < 728 * scale;
    final columns = padOpen
        ? <RecordColumn>[
            (title: '选择', width: 56),
            (title: '款号 / 色码', width: 142),
            (title: '原单 / 交期', width: 102),
            (title: stockTitle, width: 74),
            (title: '订货', width: 36),
            (title: '已发', width: 36),
            (title: '未发', width: 54),
            (title: '本次配货', width: 72),
          ]
        : condensed
        ? <RecordColumn>[
            (title: '选择', width: 56),
            (title: '款号 / 色码', width: compactSource ? 114 : 152),
            if (showSource) (title: '客户 / 批次', width: 78),
            (title: '交货日期', width: 94),
            (title: stockTitle, width: compactSource ? 74 : 76),
            (title: compactSource ? '订货 / 已发' : '订货', width: 34),
            if (!compactSource) (title: '已发', width: 34),
            (title: '未发', width: compactSource ? 46 : 50),
            (title: '本次配货', width: 154),
          ]
        : wideColumns;
    final dueColumn = padOpen
        ? 2
        : columns.indexWhere((c) => c.title == '交货日期');
    final dueHeader = SortableTableHeader(
      columns[dueColumn].title,
      key: const ValueKey('dispatch-sort-due'),
      ascending: _earliestDueFirst,
      onPressed: () {
        FocusManager.instance.primaryFocus?.unfocus();
        _earliestDueFirst = !_earliestDueFirst;
        _loadLines();
      },
    );
    return SalesGrid(
      compact: true,
      // Keep the selected style visible while swiping to quantity at large type.
      frozenColumns: 2,
      minRowHeight: (compactSource ? 72 : 66) * scale,
      minHeadingHeight: !padOpen && condensed && width < 650 * scale
          ? 32 + 16 * scale
          : null,
      columns: [
        for (final col in columns) (title: col.title, width: col.width * scale),
      ],
      alignEnd: {for (var i = dueColumn + 1; i < columns.length - 1; i++) i},
      headerWidgets: {
        if (showProduction)
          dueColumn + 1: _stockPair('在库', '在产', salesTableHeadingStyle),
        if (compactSource)
          dueColumn + 2: const Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 4,
            children: [
              Text('订货', style: salesTableHeadingStyle),
              Text('已发', style: salesTableHeadingStyle),
            ],
          ),
        dueColumn: !padOpen && condensed
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('订货日期', style: salesTableHeadingStyle),
                  dueHeader,
                ],
              )
            : dueHeader,
        columns.length - 1: const Center(
          child: Text('本次配货', style: salesTableHeadingStyle),
        ),
      },
      rowColors: [
        for (final line in rows)
          _editingLineId == line.orderLineId
              ? salesTint
              : !padOpen && _selected.containsKey(line.orderLineId)
              ? salesSummarySurface
              : salesPaper,
      ],
      rows: [
        for (final line in rows)
          [
            Checkbox(
              key: ValueKey('pick-${line.orderLineId}'),
              semanticLabel:
                  '选择 ${line.orderCode} ${line.styleCode} ${line.color} ${line.size}',
              visualDensity: VisualDensity.standard,
              materialTapTargetSize: MaterialTapTargetSize.padded,
              value: _selected.containsKey(line.orderLineId),
              onChanged: (v) => setState(() {
                _toggle(line, v == true);
                _inputRevision++;
              }),
            ),
            _style(line, condensed, compactSource),
            if (condensed) ...[
              if (!padOpen && showSource)
                _DispatchIdentity(line.customerName, line.orderCode),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                spacing: 4,
                children: [
                  if (padOpen)
                    Tooltip(
                      message:
                          '${line.customerName} · ${line.orderCode} · ${line.orderDate}',
                      child: SalesRecordText(line.orderCode),
                    )
                  else
                    SalesRecordText(line.orderDate),
                  delivery(line),
                ],
              ),
            ] else ...[
              _specification(line.color),
              _specification(line.size),
              if (showSource) ...[
                SalesRecordText(line.customerName),
                SalesRecordText(line.orderCode),
              ],
              SalesRecordText(line.orderDate),
              delivery(line),
            ],
            _stock(line, showProduction),
            if (compactSource)
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 4,
                children: [
                  Text('${line.quantity}'),
                  Text(
                    '${line.sent}',
                    style: salesTableCellStyle.copyWith(color: salesMuted),
                  ),
                ],
              ),
            if (!compactSource) ...[
              Text('${line.quantity}'),
              Text('${line.sent}'),
            ],
            _pending(line),
            _dispatchQuantity(line),
          ],
      ],
    );
  }

  Widget _colorFilters(List<String> colors) {
    final values = ['', ...colors.where((c) => c.isNotEmpty)];
    String label(String value) => value.isEmpty ? '全部颜色' : value;
    void select(String value) {
      if (_color != value) {
        _color = value;
        _loadLines();
      }
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: LayoutBuilder(
        builder: (context, box) {
          final scaler = MediaQuery.textScalerOf(context);
          final space = values.fold(
            0.0,
            (sum, value) =>
                sum +
                label(value).runes.length * scaler.scale(TabletUi.tableText) +
                58,
          );
          if (space > box.maxWidth) {
            return Align(
              alignment: Alignment.centerLeft,
              child: PopupMenuButton<String>(
                tooltip: '筛选颜色',
                initialValue: _color,
                onSelected: select,
                itemBuilder: (_) => [
                  for (final value in values)
                    CheckedPopupMenuItem(
                      value: value,
                      checked: value == _color,
                      child: Text(label(value)),
                    ),
                ],
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: TabletUi.fieldHeight,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.filter_list,
                        size: 16,
                        color: salesMuted,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          label(_color),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Icon(Icons.arrow_drop_down, size: 18),
                    ],
                  ),
                ),
              ),
            );
          }
          return Wrap(
            spacing: 4,
            children: [
              for (final value in values)
                ChoiceChip(
                  label: Text(label(value)),
                  labelStyle: const TextStyle(fontSize: TabletUi.tableText),
                  selected: value == _color,
                  visualDensity: VisualDensity.compact,
                  onSelected: (_) => select(value),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _selectPage(List<DispatchLine> rows) {
    final all =
        rows.isNotEmpty &&
        rows.every((l) => _selected.containsKey(l.orderLineId));
    return TextButton(
      key: const ValueKey('dispatch-select-page'),
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      onPressed: rows.isEmpty
          ? null
          : () => setState(() {
              for (final line in rows) {
                _toggle(line, !all);
              }
              _inputRevision++;
            }),
      child: Text(all ? '取消本页全选' : '本页全选'),
    );
  }

  Widget _selectionSummary() => Semantics(
    liveRegion: true,
    child: Text(
      _basket.awaitingResult
          ? '请到配货列表核对上次请求'
          : _basket.canManage == false ||
                _selected.values.any((p) => p.line.canManagePicks == false)
          ? '当前账号只可查看配货'
          : _selected.isNotEmpty && !_validSelection
          ? '配货数须在 1 至未发数之间'
          : '本次勾选  ${_counts(_selected)}',
      style: salesTableCellStyle.copyWith(
        color: _selected.isNotEmpty && !_validSelection
            ? salesErrorInk
            : salesInk,
        fontWeight: FontWeight.w600,
        fontSize: TabletUi.body,
      ),
    ),
  );

  Widget _afterPicking() {
    // Adding a line again replaces that source line, even from a different group.
    final picks = {..._basket.items, ..._selected}.values;
    final orders = picks.map((item) => item.line.orderId).toSet();
    final total = picks.fold<int>(0, (sum, item) => sum + item.quantity);
    return Text(
      '加入后  ${orders.length} 单 · $total 件',
      style: salesTableCellStyle.copyWith(
        color: salesPrimary,
        fontWeight: FontWeight.w600,
        fontSize: TabletUi.body,
      ),
    );
  }

  Widget _selectionFooter(bool narrow) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    child: Row(
      spacing: 6,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 20,
                runSpacing: 2,
                children: [
                  _selectionSummary(),
                  if (_basketReady && _validSelection) _afterPicking(),
                ],
              ),
              if (_basketUpdated)
                Text(
                  '列表已更新，尚未发货',
                  style: salesTableCellStyle.copyWith(color: salesPrimary),
                ),
              if (narrow) _basketSummary(),
            ],
          ),
        ),
        if (_selected.isNotEmpty)
          IconButton(
            tooltip: '清空选择',
            icon: const Icon(Icons.clear_all),
            constraints: const BoxConstraints.tightFor(width: 48, height: 48),
            onPressed: () => setState(() {
              _selected.clear();
              _entry.clear();
              _basketUpdated = false;
              _inputRevision++;
            }),
          ),
        if (narrow || _editingLineId != null) _basketButton(),
        TabletAction.documentSave(
          _selected.keys.any(_basket.items.containsKey) ? '更新配货列表' : '加入配货列表',
          onPressed: !_busy && _validSelection ? _addSelection : null,
        ),
      ],
    ),
  );

  Widget _pageTotals(List<DispatchLine> rows) {
    final ordered = rows.fold<int>(0, (sum, row) => sum + row.quantity);
    final sent = rows.fold<int>(0, (sum, row) => sum + row.sent);
    final pending = rows.fold<int>(0, (sum, row) => sum + row.pending);
    final picked = rows.fold<int>(
      0,
      (sum, row) => sum + (_selected[row.orderLineId]?.quantity ?? 0),
    );
    return Wrap(
      spacing: 12,
      children: [
        const Text('本页合计', style: salesTableHeadingStyle),
        Text('订货 $ordered'),
        Text('已发 $sent'),
        Text('待发 $pending'),
        Text('本次 $picked 件', style: salesTableHeadingStyle),
      ],
    );
  }

  Widget _detailsPanel(bool narrow) {
    final padOpen = _editingLineId != null;
    final data = _lines;
    final rows = data?.results ?? const <DispatchLine>[];
    final group = _group;
    final now = DateTime.now();
    return SalesPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                if (narrow) TabletBackButton(onPressed: backToGroups),
                if (padOpen)
                  IconButton(
                    tooltip: '展开筛选与分组',
                    onPressed: _closePad,
                    icon: const Icon(Icons.filter_alt_outlined),
                    constraints: const BoxConstraints.tightFor(
                      width: 48,
                      height: 48,
                    ),
                  ),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(child: _pickerIdentity()),
                      if ((narrow || padOpen) && group != null) ...[
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            padOpen
                                ? '按${_dimension.label} · ${group.title}'
                                : group.title,
                            style: const TextStyle(
                              fontSize: TabletUi.title,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (data != null)
                  Text(
                    '${data.count} 行待发',
                    style: const TextStyle(
                      fontSize: TabletUi.tableText,
                      color: salesMuted,
                    ),
                  ),
                const SizedBox(width: 6),
                _selectPage(rows),
                if (_dimension == _Dimension.customer && group != null) ...[
                  const SizedBox(width: 8),
                  TabletAction(
                    '分享欠单',
                    onPressed:
                        !_openingShare &&
                            !_busy &&
                            DispatchShareData.selectedPage(
                              rows,
                              _selected.keys,
                              group.key,
                            ).isNotEmpty
                        ? _openShare
                        : null,
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          if (!padOpen && data != null && data.colors.isNotEmpty)
            _colorFilters(data.colors),
          Expanded(
            child: _lineError != null
                ? _retry(_lineError!, () => _loadLines(page: _linePage))
                : group == null
                ? const Center(child: Text('选择待发分组'))
                : data == null
                ? const Center(child: CircularProgressIndicator())
                : rows.isEmpty
                ? const Center(child: Text('没有待发明细'))
                : LayoutBuilder(
                    builder: (context, constraints) => SingleChildScrollView(
                      key: PageStorageKey(
                        'dispatch-lines-${_dimension.name}-${group.key}-$_linePage-$_color',
                      ),
                      child: _lineGrid(rows, constraints.maxWidth, now),
                    ),
                  ),
          ),
          if (padOpen) const Divider(height: 1),
          if (data != null)
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 10,
                vertical: padOpen ? 10 : 3,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: padOpen
                        ? _pageTotals(rows)
                        : Text(
                            rows.any(
                                  (line) => line.inProductionQuantity != null,
                                )
                                ? '在产为已派工未入库件数 · 配货上限取未发数'
                                : '单位为件 · 配货上限取未发数',
                            style: salesTableCellStyle.copyWith(
                              color: salesMuted,
                              fontSize: TabletUi.caption,
                            ),
                          ),
                  ),
                  if (_linePage > 1 || data.next != null)
                    SalesListPagination(
                      page: _linePage,
                      hasNext: data.next != null,
                      onPage: (page) => _loadLines(page: page),
                    )
                  else if (!padOpen)
                    Text(
                      '共 ${data.count} 行 · 第 1 / 1 页',
                      style: salesTableCellStyle,
                    ),
                ],
              ),
            ),
          if (!padOpen) ...[const Divider(height: 1), _selectionFooter(narrow)],
        ],
      ),
    );
  }

  Widget _workspace(bool narrow, double leftWidth) => LayoutBuilder(
    builder: (context, size) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(maxHeight: size.maxHeight * .4),
          child: SingleChildScrollView(
            primary: false,
            child: _filterBar(narrow),
          ),
        ),
        Expanded(
          child: narrow
              ? _groupsPanel(true)
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: leftWidth, child: _groupsPanel(false)),
                    const SizedBox(width: 6),
                    Expanded(child: _detailsPanel(false)),
                  ],
                ),
        ),
      ],
    ),
  );

  Widget _entryWorkspace(double scale) {
    final rows = _lines!.results;
    final index = rows.indexWhere((row) => row.orderLineId == _editingLineId);
    final line = rows[index];
    final spec = [line.color, line.size].where((s) => s.isNotEmpty).join(' / ');
    final style = line.styleCode.isNotEmpty ? line.styleCode : line.styleName;
    return Column(
      spacing: 8,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Row(
            spacing: 8,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _detailsPanel(false)),
              SizedBox(
                width: 260 * scale,
                child: DispatchQuantityPad(
                  key: ValueKey(line.orderLineId),
                  title: spec.isEmpty ? style : '$style · $spec',
                  subtitle: line.orderCode,
                  details: line.inProductionQuantity == null
                      ? '在库 ${line.available ?? '—'}'
                      : '在库 ${line.available ?? '—'} ｜ 在产 ${line.inProductionQuantity}',
                  label: '本次配货',
                  pendingLimit: true,
                  maximum: line.pending,
                  quantity: _selected[line.orderLineId]?.quantity ?? 0,
                  onChanged: (value) => _changeQuantity(line, value),
                  onClose: _closePad,
                  onNext: index + 1 < rows.length
                      ? () => _editLine(rows[index + 1])
                      : null,
                ),
              ),
            ],
          ),
        ),
        SalesPanel(child: _selectionFooter(false)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scale =
          (MediaQuery.textScalerOf(context).scale(TabletUi.tableText) /
                  TabletUi.tableText)
              .clamp(1.0, double.infinity);
      _narrow = box.maxWidth < 842 * scale;
      _padFits =
          !_narrow &&
          box.maxHeight >= 482 * scale &&
          box.maxWidth > box.maxHeight;
      if (!_padFits || !widget.active) _editingLineId = null;
      final leftWidth = (box.maxWidth - 650 * scale - 8).clamp(
        0.0,
        260 * scale,
      );
      if (_narrow || _editingLineId != null) {
        return PopScope(
          canPop:
              widget.embedded ||
              !widget.active ||
              (!_smallDetail && _editingLineId == null),
          onPopInvokedWithResult: (popped, _) {
            if (!popped && !widget.embedded) backToGroups();
          },
          child: AbsorbPointer(
            absorbing: _busy,
            child: _editingLineId != null
                ? _entryWorkspace(scale)
                : IndexedStack(
                    index: _smallDetail ? 1 : 0,
                    sizing: StackFit.expand,
                    children: [
                      _workspace(true, 0),
                      if (_smallDetail) _detailsPanel(true),
                    ],
                  ),
          ),
        );
      }
      return AbsorbPointer(
        absorbing: _busy,
        child: _workspace(false, leftWidth),
      );
    },
  );
}

class _DispatchIdentity extends StatelessWidget {
  const _DispatchIdentity(this.title, this.subtitle);
  final String title, subtitle;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: [title, subtitle].where((value) => value.isNotEmpty).join(' · '),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SalesRecordText(title),
        if (subtitle.isNotEmpty)
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: salesTableCellStyle.copyWith(
              fontSize: TabletUi.caption,
              color: salesMuted,
            ),
          ),
      ],
    ),
  );
}
