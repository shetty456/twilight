import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../panchanga/panchanga_samples.dart';
import '../domain/calendar_month.dart';
import 'calendar_frame.dart';
import 'month_grid.dart';
import 'year_calendar_page.dart';

class MonthlyCalendarPage extends StatefulWidget {
  const MonthlyCalendarPage({
    super.key,
    required this.today,
    required this.onOpenDate,
  });

  final DateTime today;
  final ValueChanged<DateTime> onOpenDate;

  @override
  State<MonthlyCalendarPage> createState() => _MonthlyCalendarPageState();
}

class _MonthlyCalendarPageState extends State<MonthlyCalendarPage> {
  late final _pages = PageController(
    initialPage: CalendarMonth.fromDate(widget.today).index,
  );

  Future<void> _openYear(CalendarMonth month) async {
    final selected = await Navigator.of(context).push<CalendarMonth>(
      MaterialPageRoute(
        builder: (context) =>
            YearCalendarPage(initialMonth: month, today: widget.today),
      ),
    );
    if (mounted && selected != null) _pages.jumpToPage(selected.index);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final panchanga = PanchangaSamples(AppLocalizations.of(context)!);
    return CalendarFrame(
      today: widget.today,
      onToday: () =>
          _pages.jumpToPage(CalendarMonth.fromDate(widget.today).index),
      child: PageView.builder(
        controller: _pages,
        itemCount: CalendarMonth.count,
        itemBuilder: (context, index) {
          final month = CalendarMonth.fromIndex(index);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _MonthHeader(date: month.date(1), onTap: () => _openYear(month)),
              Expanded(
                child: MonthGrid(
                  key: ValueKey(month.index),
                  month: month,
                  today: widget.today,
                  panchanga: panchanga,
                  onOpenDate: widget.onOpenDate,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({required this.date, required this.onTap});

  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final monthLabel = MaterialLocalizations.of(context).formatMonthYear(date);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              strings.appTitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: CalendarHeading(
              label: '${date.year}/${date.month.toString().padLeft(2, '0')}',
              semanticLabel: monthLabel,
              onPressed: onTap,
            ),
          ),
        ],
      ),
    );
  }
}
