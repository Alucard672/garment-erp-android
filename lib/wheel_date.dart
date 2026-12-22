import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'sales_theme.dart';
import 'list_filter_fields.dart';
import 'tablet_filter_panel.dart';

DateTime? parseBusinessDate(String text) {
  final normalized = text.trim().replaceAll('/', '-');
  final date = DateTime.tryParse(normalized);
  return date != null &&
          date.year >= 1900 &&
          date.year <= 2200 &&
          date.toIso8601String().split('T').first == normalized
      ? date
      : null;
}

Future<DateTime?> showWheelDatePicker(
  BuildContext anchor, {
  DateTime? initial,
  required DateTime firstDate,
  required DateTime lastDate,
  VoidCallback? onManualInput,
}) async {
  final box = anchor.findRenderObject()! as RenderBox;
  final bounds = box.localToGlobal(Offset.zero) & box.size;
  final today = DateUtils.dateOnly(initial ?? DateTime.now());
  final selected = today.isBefore(firstDate)
      ? firstDate
      : today.isAfter(lastDate)
      ? lastDate
      : today;
  var manual = false;
  FocusManager.instance.primaryFocus?.unfocus();
  final date = await showGeneralDialog<DateTime>(
    context: anchor,
    barrierDismissible: true,
    barrierColor: Colors.transparent,
    barrierLabel: '收起日期选择器',
    transitionDuration: const Duration(milliseconds: 100),
    pageBuilder: (context, _, _) => SafeArea(
      minimum: const EdgeInsets.all(4),
      child: LayoutBuilder(
        builder: (context, area) {
          final origin = (context.findRenderObject()! as RenderBox)
              .localToGlobal(Offset.zero);
          final field = bounds.shift(-origin);
          final width = math.min(340.0, area.maxWidth);
          final height = math.min(350.0, area.maxHeight);
          final below = area.maxHeight - field.bottom;
          final above = below < height && field.top > below;
          final top = (above ? field.top - height : field.bottom).clamp(
            0.0,
            area.maxHeight - height,
          );
          final left = (field.center.dx - width / 2).clamp(
            0.0,
            area.maxWidth - width,
          );
          final arrow = (field.center.dx - left - 6).clamp(8.0, width - 20);
          final pointer = SizedBox(
            height: 8,
            child: Stack(
              children: [
                Positioned(
                  left: arrow,
                  top: above ? -6 : 3,
                  child: Transform.rotate(
                    angle: math.pi / 4,
                    child: const ColoredBox(
                      color: Colors.white,
                      child: SizedBox.square(dimension: 12),
                    ),
                  ),
                ),
              ],
            ),
          );
          return Stack(
            children: [
              Positioned(
                left: left,
                top: top,
                width: width,
                height: height,
                child: Column(
                  children: [
                    if (!above) pointer,
                    Expanded(
                      child: Material(
                        color: Colors.white,
                        elevation: 7,
                        borderRadius: BorderRadius.circular(12),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: SizedBox(
                                  width: 320,
                                  height: 296,
                                  child: Localizations.override(
                                    context: context,
                                    locale: const Locale('zh', 'CN'),
                                    delegates: const [
                                      GlobalMaterialLocalizations.delegate,
                                      GlobalWidgetsLocalizations.delegate,
                                    ],
                                    child: BusinessCalendar(
                                      initialDate: selected,
                                      firstDate: firstDate,
                                      lastDate: lastDate,
                                      onDateChanged: (day) =>
                                          Navigator.pop(context, day),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const Divider(height: 1),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (onManualInput != null)
                                  TextButton(
                                    onPressed: () {
                                      manual = true;
                                      Navigator.pop(context);
                                    },
                                    child: const Text('键盘输入'),
                                  ),
                                TextButton(
                                  onPressed:
                                      DateUtils.dateOnly(
                                            DateTime.now(),
                                          ).isBefore(firstDate) ||
                                          DateUtils.dateOnly(
                                            DateTime.now(),
                                          ).isAfter(lastDate)
                                      ? null
                                      : () => Navigator.pop(
                                          context,
                                          DateUtils.dateOnly(DateTime.now()),
                                        ),
                                  child: const Text('今天'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (above) pointer,
                  ],
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
  if (manual && anchor.mounted) onManualInput?.call();
  return date;
}

class BusinessCalendar extends StatefulWidget {
  const BusinessCalendar({
    super.key,
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.onDateChanged,
  });

  final DateTime initialDate, firstDate, lastDate;
  final ValueChanged<DateTime> onDateChanged;

  @override
  State<BusinessCalendar> createState() => _BusinessCalendarState();
}

enum _CalendarPage { days, years, months }

class _BusinessCalendarState extends State<BusinessCalendar> {
  late DateTime month = DateTime(
    widget.initialDate.year,
    widget.initialDate.month,
  );
  _CalendarPage page = _CalendarPage.days;

  bool availableMonth(DateTime value) =>
      !value.isAfter(widget.lastDate) &&
      !DateTime(value.year, value.month + 1, 0).isBefore(widget.firstDate);

  void showMonth(int year, int number) {
    final candidate = DateTime(year, number);
    setState(() {
      month = candidate.clampToMonth(widget.firstDate, widget.lastDate);
      page = _CalendarPage.days;
    });
  }

  @override
  Widget build(BuildContext context) {
    final previous = DateTime(month.year, month.month - 1);
    final next = DateTime(month.year, month.month + 1);
    return Column(
      children: [
        Row(
          children: [
            TextButton.icon(
              onPressed: () => setState(
                () => page = page == _CalendarPage.years
                    ? _CalendarPage.days
                    : _CalendarPage.years,
              ),
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.arrow_drop_down, size: 18),
              label: Text('${month.year}年'),
            ),
            TextButton.icon(
              onPressed: () => setState(
                () => page = page == _CalendarPage.months
                    ? _CalendarPage.days
                    : _CalendarPage.months,
              ),
              iconAlignment: IconAlignment.end,
              icon: const Icon(Icons.arrow_drop_down, size: 18),
              label: Text('${month.month}月'),
            ),
            const Spacer(),
            IconButton(
              tooltip: '上个月',
              onPressed: availableMonth(previous)
                  ? () => showMonth(previous.year, previous.month)
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            IconButton(
              tooltip: '下个月',
              onPressed: availableMonth(next)
                  ? () => showMonth(next.year, next.month)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Expanded(
          child: switch (page) {
            _CalendarPage.years => YearPicker(
              firstDate: widget.firstDate,
              lastDate: widget.lastDate,
              selectedDate: month,
              onChanged: (date) => showMonth(date.year, month.month),
            ),
            _CalendarPage.months => GridView.count(
              crossAxisCount: 4,
              childAspectRatio: 1.6,
              padding: EdgeInsets.zero,
              children: [
                for (var number = 1; number <= 12; number++)
                  TextButton(
                    onPressed: availableMonth(DateTime(month.year, number))
                        ? () => showMonth(month.year, number)
                        : null,
                    child: Text('$number月'),
                  ),
              ],
            ),
            _CalendarPage.days => _days(),
          },
        ),
      ],
    );
  }

  Widget _days() {
    final start = month.weekday % 7;
    final count = DateUtils.getDaysInMonth(month.year, month.month);
    Widget dayCell(int number) {
      if (number < 1 || number > count) return const SizedBox.shrink();
      final date = DateTime(month.year, month.month, number);
      final selected = DateUtils.isSameDay(date, widget.initialDate);
      final enabled =
          !date.isBefore(widget.firstDate) && !date.isAfter(widget.lastDate);
      return Semantics(
        selected: selected,
        label: '${month.year}年${month.month}月$number日',
        child: TextButton(
          style: TextButton.styleFrom(
            padding: EdgeInsets.zero,
            backgroundColor: selected ? salesPrimary : null,
            foregroundColor: selected ? Colors.white : salesInk,
            shape: const CircleBorder(),
          ),
          onPressed: enabled ? () => widget.onDateChanged(date) : null,
          child: Text('$number'),
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            for (final day in const ['日', '一', '二', '三', '四', '五', '六'])
              Expanded(
                child: Center(
                  child: Text(day, style: const TextStyle(color: salesMuted)),
                ),
              ),
          ],
        ),
        for (var week = 0; week < 6; week++)
          Expanded(
            child: Row(
              children: [
                for (var weekday = 0; weekday < 7; weekday++)
                  Expanded(child: dayCell(week * 7 + weekday - start + 1)),
              ],
            ),
          ),
      ],
    );
  }
}

extension on DateTime {
  DateTime clampToMonth(DateTime first, DateTime last) {
    final lower = DateTime(first.year, first.month);
    final upper = DateTime(last.year, last.month);
    return isBefore(lower)
        ? lower
        : isAfter(upper)
        ? upper
        : this;
  }
}

class WheelDateInput extends StatefulWidget {
  const WheelDateInput({
    super.key,
    required this.label,
    required this.controller,
    required this.decoration,
    required this.onChanged,
    this.onSubmitted,
    this.validator,
    this.showFilterLabel = false,
  });
  final String label;
  final TextEditingController controller;
  final InputDecoration decoration;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  final FormFieldValidator<String>? validator;
  final bool showFilterLabel;

  @override
  State<WheelDateInput> createState() => _WheelDateInputState();
}

class _WheelDateInputState extends State<WheelDateInput> {
  final _focus = FocusNode();
  bool _manual = false;

  Future<void> _pick() async {
    final date = await showWheelDatePicker(
      context,
      initial: parseBusinessDate(widget.controller.text),
      firstDate: DateTime(1900),
      lastDate: DateTime(2200, 12, 31),
      onManualInput: () {
        setState(() => _manual = true);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _focus.requestFocus();
        });
      },
    );
    if (!mounted || date == null) return;
    widget.controller.text = date.toIso8601String().split('T').first;
    widget.onChanged(widget.controller.text);
  }

  @override
  void initState() {
    super.initState();
    _focus.addListener(_endTyping);
  }

  void _endTyping() {
    if (mounted && !_focus.hasFocus && _manual) setState(() => _manual = false);
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final framed = CompactFilterBox.contains(context);
    final field = ValueListenableBuilder<TextEditingValue>(
      valueListenable: widget.controller,
      builder: (_, value, _) => TextFormField(
        controller: widget.controller,
        focusNode: _focus,
        textAlignVertical: TextAlignVertical.center,
        readOnly: !_manual,
        keyboardType: TextInputType.datetime,
        style: Theme.of(context).textTheme.bodyMedium,
        onTap: _manual ? null : _pick,
        validator: widget.validator,
        onChanged: widget.onChanged,
        onFieldSubmitted: widget.onSubmitted,
        decoration: widget.decoration.copyWith(
          isDense: true,
          contentPadding: EdgeInsets.symmetric(horizontal: framed ? 7 : 5),
          suffixIconConstraints: const BoxConstraints.tightFor(width: 24),
          suffixIcon: IconButton(
            tooltip: value.text.isEmpty
                ? '选择${widget.label}'
                : '清空${widget.label}',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 24, height: 28),
            icon: Icon(
              value.text.isEmpty
                  ? Icons.calendar_today_outlined
                  : Icons.cancel_outlined,
              size: 16,
              color: salesMuted,
            ),
            onPressed: value.text.isEmpty
                ? _pick
                : () {
                    widget.controller.clear();
                    widget.onChanged('');
                  },
          ),
        ),
      ),
    );
    if (!widget.showFilterLabel) return field;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: _pick,
      child: ListFilterLabel(widget.label, child: field),
    );
  }
}
