import 'package:flutter/material.dart';

import 'generated/api_schema.dart';
import 'sales_theme.dart';
import 'wheel_date.dart';

class DispatchDueDate extends StatelessWidget {
  const DispatchDueDate(
    this.value, {
    super.key,
    required this.now,
    this.orderType,
  });

  final String? value;
  final DateTime now;
  final OrderType? orderType;

  @override
  Widget build(BuildContext context) {
    final date = parseBusinessDate(value ?? '');
    if (date == null) {
      return const SizedBox.shrink();
    }
    final chinaTime = now.toUtc().add(const Duration(hours: 8));
    final today = DateTime.utc(chinaTime.year, chinaTime.month, chinaTime.day);
    final days = DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).difference(today).inDays;
    final regular = orderType == OrderType.regular;
    final color = regular
        ? DispatchDueColors.regularInk
        : switch (days) {
            < 0 => DispatchDueColors.overdue,
            <= 3 => DispatchDueColors.withinThreeDays,
            <= 6 => DispatchDueColors.fourToSixDays,
            <= 9 => DispatchDueColors.sevenToNineDays,
            _ => DispatchDueColors.tenDaysOrMore,
          };
    final urgency = days < 0
        ? '已逾期 ${-days} 天'
        : days == 0
        ? '今天到期'
        : '距交期 $days 天';
    final description = '交期 $value，$urgency';
    final label = Tooltip(
      message: description,
      excludeFromSemantics: true,
      child: Text(
        value!,
        semanticsLabel: description,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: TabletUi.tableText,
          color: color,
          fontWeight: !regular && days >= 7 && days <= 9
              ? FontWeight.w600
              : null,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
    if (!regular) return label;
    return Align(
      alignment: Alignment.centerLeft,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: DispatchDueColors.regularSurface,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: label,
        ),
      ),
    );
  }
}
