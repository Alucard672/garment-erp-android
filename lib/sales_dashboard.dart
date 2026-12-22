import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'api.dart';
import 'generated/api_schema.dart';
import 'sales_theme.dart';
import 'tablet_dialog.dart';
import 'tablet_filter_panel.dart';

enum HomeList {
  orders('今日订货'),
  shipments('今日发货'),
  overdue('已逾期待发'),
  today('今日到期待发'),
  tomorrow('明日到期待发');

  const HomeList(this.title);
  final String title;
  bool get isDue => this != orders && this != shipments;
}

class SalesBoard extends StatefulWidget {
  const SalesBoard({
    super.key,
    required this.data,
    required this.resume,
    required this.onList,
    required this.onDue,
    required this.onStyle,
    required this.photo,
  });
  final SalesDashboard data;
  final Widget? resume;
  final ValueChanged<HomeList> onList;
  final ValueChanged<HomeRecord> onDue;
  final ValueChanged<HomeStyle> onStyle;
  final Widget Function(HomeStyle) photo;

  @override
  State<SalesBoard> createState() => _SalesBoardState();
}

class _SalesBoardState extends State<SalesBoard> {
  HomeList? _filter;
  SalesDashboard get data => widget.data;

  @override
  Widget build(BuildContext context) {
    final last = data.days.last;
    final metrics = [
      (HomeList.orders, last.orders, last.ordered, salesPrimary),
      (HomeList.shipments, last.shipments, last.sent, salesPrimary),
      (HomeList.today, data.today.orders, data.today.quantity, salesWarning),
      (
        HomeList.overdue,
        data.overdue.orders,
        data.overdue.quantity,
        salesErrorInk,
      ),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final scale = MediaQuery.textScalerOf(context).scale;
        final wide = box.maxWidth >= scale(745);
        final count = wide
            ? 4
            : box.maxWidth >= scale(324)
            ? 2
            : 1;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            SalesPanel(
              child: LayoutBuilder(
                builder: (context, bounds) => Wrap(
                  children: [
                    for (final (kind, docs, units, color) in metrics)
                      SizedBox(
                        width: bounds.maxWidth / count,
                        child: Material(
                          color: salesPaper,
                          child: InkWell(
                            onTap: () => widget.onList(kind),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8,
                                horizontal: 12,
                              ),
                              decoration: const BoxDecoration(
                                border: Border(
                                  right: BorderSide(color: salesLine),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${kind.title} · $docs 单',
                                    style: salesTableCellStyle,
                                  ),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text: '$units',
                                            style: TextStyle(
                                              color: color,
                                              fontSize: 24,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const TextSpan(text: ' 件'),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (wide && data.canViewStyles)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  Expanded(flex: 8, child: _due()),
                  Expanded(flex: 5, child: _styles()),
                ],
              )
            else ...[
              _due(),
              if (data.canViewStyles) _styles(),
            ],
            ?widget.resume,
            _Trend(data.days),
          ],
        );
      },
    );
  }

  Widget _due() {
    final rows = switch (_filter) {
      HomeList.today => data.today.rows,
      HomeList.tomorrow => data.tomorrow.rows,
      HomeList.overdue => data.overdue.rows,
      _ => [
        ...data.overdue.rows,
        ...data.today.rows,
        ...data.tomorrow.rows,
      ].take(3),
    };
    return SalesPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(
            '交期提醒',
            Wrap(
              children: [
                for (final (key, label) in const [
                  (null, '优先处理'),
                  (HomeList.overdue, '已逾期'),
                  (HomeList.today, '今天'),
                  (HomeList.tomorrow, '明天'),
                ])
                  _tab(
                    label,
                    _filter == key,
                    () => setState(() => _filter = key),
                  ),
              ],
            ),
          ),
          if (rows.isEmpty)
            _empty(_filter == null ? '暂无逾期或今明两天待发的订货' : '该时段没有待发订货'),
          for (final item in rows) _dueRow(item),
          if (_filter != null && rows.length >= 3)
            TextButton(
              onPressed: () => widget.onList(_filter!),
              child: Text('查看全部${_filter!.title}'),
            ),
        ],
      ),
    );
  }

  Widget _dueRow(HomeRecord row) {
    final lateDays = DateTime.parse(
      '${data.days.last.date}T00:00:00Z',
    ).difference(DateTime.parse('${row.date}T00:00:00Z')).inDays;
    final status = lateDays > 0
        ? '逾期 $lateDays 天'
        : lateDays == 0
        ? '今天到期'
        : '明天到期';
    return _tile(() => widget.onDue(row), [
      Expanded(child: _label(row.customer, row.code)),
      DecoratedBox(
        decoration: BoxDecoration(
          color: lateDays > 0
              ? const Color(0xfffceee9)
              : lateDays == 0
              ? salesWarningSurface
              : salesCanvas,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          child: Text(
            status,
            style: TextStyle(
              fontSize: 12,
              color: lateDays > 0
                  ? salesErrorInk
                  : lateDays == 0
                  ? salesWarning
                  : salesMuted,
            ),
          ),
        ),
      ),
      Text('待发 ${row.quantity} 件'),
      Text(
        data.canShip ? '配货 ›' : '详情 ›',
        style: const TextStyle(
          color: salesPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
    ]);
  }

  Widget _styles() => SalesPanel(
    child: Column(
      children: [
        _header('近 7 天热销款', const Text('按发货件数', style: salesTableCellStyle)),
        if (data.styles.isEmpty) _empty('近 7 天暂无可展示的发货款式'),
        for (final style in data.styles)
          _tile(() => widget.onStyle(style), [
            widget.photo(style),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _label(style.name, style.code),
                  const SizedBox(height: 3),
                  LinearProgressIndicator(
                    value: style.quantity / data.styles.first.quantity,
                    color: const Color(0xff57987b),
                    backgroundColor: salesTint,
                    minHeight: 3,
                  ),
                ],
              ),
            ),
            Text(
              '${style.quantity} 件',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ]),
      ],
    ),
  );
}

Widget _empty(String text) => SizedBox(
  height: 144,
  child: Center(child: Text(text, style: salesTableCellStyle)),
);
Widget _label(String name, String code) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    Text(
      name,
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
      style: const TextStyle(fontWeight: FontWeight.w600),
    ),
    Text(
      code,
      overflow: TextOverflow.ellipsis,
      maxLines: 1,
      style: salesTableCellStyle,
    ),
  ],
);
Widget _tile(VoidCallback tap, List<Widget> children) => Material(
  color: salesPaper,
  child: InkWell(
    onTap: tap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 50),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: salesLine)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      child: Row(spacing: 10, children: children),
    ),
  ),
);
Widget _header(String title, Widget trailing) => Container(
  constraints: const BoxConstraints(minHeight: 42),
  width: double.infinity,
  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
  child: Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(
        title,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
      ),
      trailing,
    ],
  ),
);
Widget _tab(String text, bool selected, VoidCallback tap) => Semantics(
  selected: selected,
  child: Material(
    color: selected ? salesTint : Colors.transparent,
    borderRadius: BorderRadius.circular(6),
    child: InkWell(
      onTap: tap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
        child: Text(
          text,
          style: TextStyle(
            color: selected ? salesPrimary : salesMuted,
            fontWeight: selected ? FontWeight.bold : null,
          ),
        ),
      ),
    ),
  ),
);

class _Trend extends StatefulWidget {
  const _Trend(this.days);
  final List<HomeDay> days;
  @override
  State<_Trend> createState() => _TrendState();
}

class _TrendState extends State<_Trend> {
  int period = 7;
  int? selected;
  static const green = Color(0xff30765e), gold = Color(0xffd6a65b);
  @override
  Widget build(BuildContext context) {
    final days = widget.days
        .skip(math.max(0, widget.days.length - period))
        .toList();
    final day = days[selected ?? days.length - 1];
    final peak = days.fold(
      0,
      (max, d) => math.max(max, math.max(d.ordered, d.sent)),
    );
    final top = math.max(2, (peak / 2).ceil() * 2);
    return SalesPanel(
      child: Column(
        children: [
          _header(
            '订货与发货趋势',
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              children: [
                Text(day.date.substring(5), style: salesTableCellStyle),
                const Icon(Icons.square_rounded, size: 11, color: green),
                Text('订货 ${day.ordered} 件'),
                const Icon(Icons.square_rounded, size: 11, color: gold),
                Text('发货 ${day.sent} 件'),
                for (final n in [7, 14])
                  _tab(
                    '近 $n 天',
                    period == n,
                    () => setState(() {
                      period = n;
                      selected = null;
                    }),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: LayoutBuilder(
              builder: (context, box) {
                final width = math.max(
                  box.maxWidth,
                  MediaQuery.textScalerOf(
                    context,
                  ).scale(days.length * 43.0 + 46),
                );
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  child: SizedBox(
                    width: width,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          height: 96,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              for (final tick in [top, top ~/ 2, 0])
                                Text('$tick', style: salesTableCellStyle),
                            ],
                          ),
                        ),
                        for (final (index, d) in days.indexed)
                          Expanded(
                            child: Semantics(
                              label:
                                  '${d.date} 订货 ${d.ordered} 件 发货 ${d.sent} 件',
                              button: true,
                              child: Material(
                                color: selected == index
                                    ? salesTint
                                    : salesPaper,
                                child: InkWell(
                                  onTap: () => setState(() => selected = index),
                                  child: Column(
                                    children: [
                                      SizedBox(
                                        height: 88,
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.end,
                                          spacing: 3,
                                          children: [
                                            for (final (v, c) in [
                                              (d.ordered, green),
                                              (d.sent, gold),
                                            ])
                                              Container(
                                                width: math.min(
                                                  21,
                                                  width / days.length * .24,
                                                ),
                                                height: 80 * v / top,
                                                decoration: BoxDecoration(
                                                  color: c,
                                                  borderRadius:
                                                      const BorderRadius.vertical(
                                                        top: Radius.circular(3),
                                                      ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                      const Divider(height: 1),
                                      Text(
                                        d.date
                                            .substring(5)
                                            .replaceAll('-', '/'),
                                        style: salesTableCellStyle,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

Future<HomeRecord?> chooseHomeRecord(
  BuildContext context,
  ErpApi api,
  String token,
  HomeList kind,
) {
  var page = 1;
  Future<RecordPageData<HomeRecord>> load() => api.list(
    token: token,
    path: ApiPath.salesHomeRecordsList,
    decode: HomeRecord.fromJson,
    page: page,
    query: {'kind': kind.name},
  );
  var request = load();
  return showTabletPageDialog<HomeRecord>(
    context,
    width: 650,
    height: 490,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        void go(int number) => setState(() {
          page = number;
          request = load();
        });
        return Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      kind.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: '关闭',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Expanded(
                child: FutureBuilder(
                  future: request,
                  builder: (context, state) {
                    if (state.connectionState != ConnectionState.done) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (state.hasError) {
                      return Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(requestFailure(state.error!, '单据读取失败')),
                            TabletAction('重试', onPressed: () => go(page)),
                          ],
                        ),
                      );
                    }
                    final data = state.requireData;
                    if (data.items.isEmpty) return _empty('暂无单据');
                    return Column(
                      children: [
                        Expanded(
                          child: ListView(
                            children: [
                              for (final r in data.items)
                                _tile(() => Navigator.pop(context, r), [
                                  Expanded(child: _label(r.customer, r.code)),
                                  Text(r.date),
                                  Text('${r.quantity} 件'),
                                  const Icon(Icons.chevron_right),
                                ]),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          spacing: 10,
                          children: [
                            Text('共 ${data.count} 条 · 第 $page 页'),
                            TabletAction(
                              '上一页',
                              onPressed: page > 1 ? () => go(page - 1) : null,
                            ),
                            TabletAction(
                              '下一页',
                              onPressed: data.hasNext
                                  ? () => go(page + 1)
                                  : null,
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
        );
      },
    ),
  );
}
