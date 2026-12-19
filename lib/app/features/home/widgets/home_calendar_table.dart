import 'package:bokrah_retailer/app/config/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// A compact month calendar rendered as a seven-column table.
class HomeCalendarTable extends StatefulWidget {
  final DateTime? selectedDate;
  final ValueChanged<DateTime>? onDateSelected;
  final Set<String> markedDateKeys;

  const HomeCalendarTable({
    super.key,
    this.selectedDate,
    this.onDateSelected,
    this.markedDateKeys = const {},
  });

  @override
  State<HomeCalendarTable> createState() => _HomeCalendarTableState();
}

class _HomeCalendarTableState extends State<HomeCalendarTable> {
  DateTime _visibleMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selectedDate = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );

  void _changeMonth(int offset) {
    final newMonth = DateTime(_visibleMonth.year, _visibleMonth.month + offset);
    setState(() {
      _visibleMonth = newMonth;
      _selectedDate = newMonth;
    });
    widget.onDateSelected?.call(newMonth);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final locale = Localizations.localeOf(context).languageCode;
    final selectedDate = widget.selectedDate ?? _selectedDate;
    final firstWeekday = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final dayCount = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + 1,
      0,
    ).day;
    final leadingEmptyCells = firstWeekday.weekday - 1;
    final dates = List<DateTime?>.generate(42, (index) {
      final day = index - leadingEmptyCells + 1;
      if (day < 1 || day > dayCount) return null;
      return DateTime(_visibleMonth.year, _visibleMonth.month, day);
    });
    final weekdayLabels = List<String>.generate(7, (index) {
      final monday = DateTime(2024, 1, 1 + index);
      return DateFormat.E(locale).format(monday);
    });

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.calendar_month_outlined, color: colors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l10n.homeCalendarTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l10n.homeCalendarPreviousMonth,
                  onPressed: () => _changeMonth(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                Text(
                  DateFormat.yMMMM(locale).format(_visibleMonth),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                IconButton(
                  tooltip: l10n.homeCalendarNextMonth,
                  onPressed: () => _changeMonth(1),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Table(
              border: TableBorder.all(
                color: colors.outlineVariant,
                borderRadius: BorderRadius.circular(8),
              ),
              defaultVerticalAlignment: TableCellVerticalAlignment.middle,
              children: [
                TableRow(
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest,
                  ),
                  children: weekdayLabels
                      .map(
                        (label) => SizedBox(
                          height: 40,
                          child: Center(
                            child: Text(
                              label,
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                for (var week = 0; week < 6; week++)
                  TableRow(
                    children: [
                      for (var weekday = 0; weekday < 7; weekday++)
                        _buildDayCell(
                          date: dates[week * 7 + weekday],
                          selectedDate: selectedDate,
                          colors: colors,
                          theme: theme,
                        ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              DateFormat.yMMMMEEEEd(locale).format(selectedDate),
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayCell({
    required DateTime? date,
    required DateTime selectedDate,
    required ColorScheme colors,
    required ThemeData theme,
  }) {
    if (date == null) return const SizedBox(height: 44);

    final isSelected =
        date.year == selectedDate.year &&
        date.month == selectedDate.month &&
        date.day == selectedDate.day;
    final isMarked = widget.markedDateKeys.contains(_dateKey(date));
    final today = DateTime.now();
    final isToday =
        date.year == today.year &&
        date.month == today.month &&
        date.day == today.day;

    return SizedBox(
      height: 44,
      child: Center(
        child: Material(
          color: isSelected
              ? colors.primary
              : isToday
              ? colors.primaryContainer
              : Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              final onDateSelected = widget.onDateSelected;
              if (onDateSelected != null) {
                onDateSelected(date);
              } else {
                setState(() => _selectedDate = date);
              }
            },
            child: SizedBox(
              width: 36,
              height: 36,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${date.day}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isSelected
                          ? colors.onPrimary
                          : isToday
                          ? colors.onPrimaryContainer
                          : colors.onSurface,
                      fontWeight: isSelected || isToday
                          ? FontWeight.w700
                          : FontWeight.normal,
                    ),
                  ),
                  if (isMarked)
                    Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isSelected ? colors.onPrimary : colors.tertiary,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
