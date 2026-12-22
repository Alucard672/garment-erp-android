import 'tablet_access.dart';
import 'package:flutter/material.dart';
import 'sales_theme.dart';
import 'record_pages.dart';
import 'tablet_filter_panel.dart';

class BasicSettingsTable extends StatelessWidget {
  const BasicSettingsTable({
    super.key,
    required this.tab,
    required this.onSelect,
    required this.body,
    this.onAdd,
  });

  final int tab;
  final ValueChanged<int> onSelect;
  final Widget body;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    const labels = ['特殊货品', '定标要求'];
    return Align(
      alignment: Alignment.topCenter,
      child: SalesPanel(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                children: [
                  SegmentedButton<int>(
                    segments: [
                      for (final (i, label) in labels.indexed)
                        if (TabletAccess.of(
                              context,
                            )?.permits(TabletAccess.products[i + 3]) !=
                            false)
                          ButtonSegment(value: i, label: Text(label)),
                    ],
                    selected: {tab},
                    showSelectedIcon: false,
                    onSelectionChanged: (value) => onSelect(value.single),
                    style: salesQuerySegmentStyle,
                  ),
                  if (onAdd != null)
                    TabletAction(
                      '新增${labels[tab]}',
                      primary: true,
                      icon: Icons.add,
                      onPressed: onAdd,
                    ),
                ],
              ),
            ),
            const Divider(),
            Flexible(child: body),
          ],
        ),
      ),
    );
  }
}

class SettingsDataTable extends StatelessWidget {
  const SettingsDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.alignEnd = const {},
  });

  final List<RecordColumn> columns;
  final List<List<Widget>> rows;
  final Set<int> alignEnd;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: SalesGrid(
      compact: true,
      minRowHeight: TabletUi.rowHeight,
      columns: columns,
      rows: rows,
      alignEnd: alignEnd,
    ),
  );
}

class SettingBadge extends StatelessWidget {
  const SettingBadge(this.text, {super.key, bool warm = false})
    : background = warm ? salesOutgoingSurface : salesIncomingSurface,
      foreground = warm ? salesOutgoingInk : salesIncomingInk;

  const SettingBadge.active(bool active, {super.key})
    : text = active ? '启用' : '停用',
      background = active ? salesIncomingSurface : salesCanvas,
      foreground = active ? salesIncomingInk : salesMuted;

  const SettingBadge.colors(
    this.text, {
    super.key,
    required this.background,
    required this.foreground,
  });

  final String text;
  final Color background, foreground;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(salesControlRadius),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: Text(
        text,
        style: salesTableCellStyle.copyWith(
          color: foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}
