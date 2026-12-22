import 'package:flutter/material.dart';

import '../foundation/sales_theme.dart';

/// Keeps live document counts on the left and the relevant totals on the right.
/// Each document supplies its own formatted values and units.
class DocumentTotalsBar extends StatelessWidget {
  const DocumentTotalsBar({
    super.key,
    required this.counts,
    required this.figures,
    this.compact = false,
  });

  final List<(int, String)> counts;
  final List<(String, String, Color)> figures;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    const labelStyle = TextStyle(
      color: salesMuted,
      fontSize: TabletUi.tableText,
    );
    const valueStyle = TextStyle(
      fontSize: TabletUi.workbenchTitle,
      fontFeatures: [FontFeature.tabularFigures()],
      fontWeight: FontWeight.w600,
    );
    final quantities = Wrap(
      spacing: 18,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final (value, unit) in counts)
          Text.rich(
            TextSpan(
              style: labelStyle,
              children: [
                TextSpan(
                  text: '$value',
                  style: valueStyle.copyWith(color: salesInk),
                ),
                TextSpan(text: '  $unit'),
              ],
            ),
          ),
      ],
    );
    return Container(
      constraints: BoxConstraints(minHeight: compact ? 48 : 56),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: const BoxDecoration(
        color: salesPaper,
        border: Border(top: BorderSide(color: salesLine)),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final scale =
              MediaQuery.textScalerOf(context).scale(TabletUi.body) /
              TabletUi.body;
          final narrow =
              box.maxWidth < (figures.length == 1 ? 425 : 635) * scale;
          final single = figures.length > 1 && box.maxWidth < 395 * scale;
          Widget amount(String title, String value, Color color) => Container(
            padding: EdgeInsets.only(left: single ? 0 : 10),
            decoration: single
                ? null
                : const BoxDecoration(
                    border: Border(left: BorderSide(color: salesLine)),
                  ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text(title, style: labelStyle),
                const SizedBox(width: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      value,
                      style: valueStyle.copyWith(color: color),
                    ),
                  ),
                ),
              ],
            ),
          );
          final amounts = [
            for (final (title, value, color) in figures)
              amount(title, value, color),
          ];
          if (single) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [quantities, ...amounts],
            );
          }
          final totals = Row(
            spacing: 12,
            children: [for (final field in amounts) Expanded(child: field)],
          );
          if (narrow) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [quantities, totals],
            );
          }
          return Row(
            children: [
              Expanded(flex: figures.length == 1 ? 3 : 2, child: quantities),
              Expanded(flex: figures.length == 1 ? 2 : 3, child: totals),
            ],
          );
        },
      ),
    );
  }
}
