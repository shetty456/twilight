import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ui/ui.dart';

import '../domain/calendar_month.dart';
import 'calendar_frame.dart';
import 'month_grid.dart';

class YearCalendarPage extends StatefulWidget {
  const YearCalendarPage({
    super.key,
    required this.initialMonth,
    required this.today,
  });

  final CalendarMonth initialMonth;
  final DateTime today;

  @override
  State<YearCalendarPage> createState() => _YearCalendarPageState();
}

class _YearCalendarPageState extends State<YearCalendarPage> {
  late final _pages = PageController(initialPage: widget.initialMonth.year - 1);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _chooseYear(int year) async {
    final chosen = await showDialog<DateTime>(
      context: context,
      builder: (context) => Dialog(
        child: SizedBox(
          width: 320,
          height: 320,
          child: YearPicker(
            firstDate: DateTime(1),
            lastDate: DateTime(CalendarMonth.lastYear, 12, 31),
            selectedDate: DateTime(year),
            onChanged: Navigator.of(context).pop,
          ),
        ),
      ),
    );
    if (mounted && chosen != null) _pages.jumpToPage(chosen.year - 1);
  }

  @override
  Widget build(BuildContext context) {
    final dates = MaterialLocalizations.of(context);
    return CalendarFrame(
      today: widget.today,
      onToday: () =>
          Navigator.of(context).pop(CalendarMonth.fromDate(widget.today)),
      child: PageView.builder(
        controller: _pages,
        itemCount: CalendarMonth.lastYear,
        itemBuilder: (context, index) {
          final year = index + 1;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: CalendarHeading(
                      label: dates.formatYear(DateTime(year)),
                      onPressed: () => _chooseYear(year),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  AppIconButton(
                    icon: Icons.close,
                    size: 48,
                    tooltip: dates.closeButtonTooltip,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final scale =
                        MediaQuery.textScalerOf(context).scale(12) / 12;
                    final columns =
                        constraints.maxWidth >= 340 * scale.clamp(1, 1.25)
                        ? 4
                        : 3;
                    final rows = CalendarMonth.monthsPerYear ~/ columns;
                    const gap = AppSpacing.sm;
                    return GridView.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: gap,
                        crossAxisSpacing: gap,
                        mainAxisExtent: math.max(
                          96 + 14 * scale,
                          (constraints.maxHeight - (rows - 1) * gap) / rows,
                        ),
                      ),
                      itemCount: CalendarMonth.monthsPerYear,
                      itemBuilder: (context, index) =>
                          _monthTile(CalendarMonth(year, index + 1)),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _monthTile(CalendarMonth month) {
    final dates = MaterialLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    final selected = month.index == widget.initialMonth.index;
    void openMonth() => Navigator.of(context).pop(month);

    return Semantics(
      label: dates.formatMonthYear(month.date(1)),
      button: true,
      selected: selected,
      onTap: openMonth,
      excludeSemantics: true,
      child: AppCard(
        onTap: openMonth,
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ColoredBox(
              color: selected
                  ? theme.colorScheme.primaryContainer
                  : theme.colorScheme.surfaceContainerLow,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xs),
                child: Text(
                  DateFormat.MMM(locale).format(month.date(1)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: selected
                        ? theme.colorScheme.onPrimaryContainer
                        : theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            Expanded(
              child: MonthPreview(month: month, today: widget.today),
            ),
          ],
        ),
      ),
    );
  }
}
