import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';

DateTimeRange todayRange() {
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day);
  final end =
      start.add(const Duration(days: 1)).subtract(const Duration(milliseconds: 1));
  return DateTimeRange(start: start, end: end);
}

DateTimeRange thisWeekRange() {
  final now = DateTime.now();
  final startOfToday = DateTime(now.year, now.month, now.day);
  final start = startOfToday.subtract(Duration(days: now.weekday - 1));
  final end =
      start.add(const Duration(days: 7)).subtract(const Duration(milliseconds: 1));
  return DateTimeRange(start: start, end: end);
}

DateTimeRange thisMonthRange() {
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, 1);
  final end = DateTime(now.year, now.month + 1, 1)
      .subtract(const Duration(milliseconds: 1));
  return DateTimeRange(start: start, end: end);
}

/// Reusable quick-select date range filter (Today / This Week / This Month /
/// Custom) used across report tabs.
class DateRangeFilter extends StatelessWidget {
  final DateTimeRange range;
  final ValueChanged<DateTimeRange> onChanged;
  const DateRangeFilter({super.key, required this.range, required this.onChanged});

  bool _sameRange(DateTimeRange a, DateTimeRange b) =>
      a.start == b.start && a.end == b.end;

  @override
  Widget build(BuildContext context) {
    final today = todayRange();
    final week = thisWeekRange();
    final month = thisMonthRange();
    final isToday = _sameRange(range, today);
    final isWeek = _sameRange(range, week);
    final isMonth = _sameRange(range, month);
    final isCustom = !isToday && !isWeek && !isMonth;
    final fmt = DateFormat('dd MMM');

    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: FilterChip(
              label: const Text('Today'),
              selected: isToday,
              onSelected: (_) => onChanged(today),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: FilterChip(
              label: const Text('This Week'),
              selected: isWeek,
              onSelected: (_) => onChanged(week),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: FilterChip(
              label: const Text('This Month'),
              selected: isMonth,
              onSelected: (_) => onChanged(month),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: FilterChip(
              backgroundColor: AppTheme.surfaceVariant,
              label: Text(isCustom
                  ? '${fmt.format(range.start)} – ${fmt.format(range.end)}'
                  : 'Custom…'),
              selected: isCustom,
              onSelected: (_) async {
                final picked = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 1)),
                  initialDateRange: range,
                );
                if (picked != null) {
                  onChanged(DateTimeRange(
                    start: DateTime(
                        picked.start.year, picked.start.month, picked.start.day),
                    end: DateTime(picked.end.year, picked.end.month,
                        picked.end.day, 23, 59, 59, 999),
                  ));
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
