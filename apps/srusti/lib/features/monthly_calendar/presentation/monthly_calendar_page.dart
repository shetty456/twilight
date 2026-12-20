import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../panchanga/panchanga_samples.dart';
import '../domain/calendar_month.dart';
import 'month_grid.dart';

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

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final panchanga = PanchangaSamples(AppLocalizations.of(context)!);
    final scrollBehavior = ScrollConfiguration.of(context);
    final narrow = MediaQuery.sizeOf(context).width < 360;
    final inset = narrow ? AppSpacing.sm : AppSpacing.md;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640, maxHeight: 840),
            child: ScrollConfiguration(
              behavior: scrollBehavior.copyWith(
                dragDevices: {
                  ...scrollBehavior.dragDevices,
                  PointerDeviceKind.mouse,
                },
              ),
              child: PageView.builder(
                controller: _pages,
                itemCount: CalendarMonth.count,
                itemBuilder: (context, index) {
                  final month = CalendarMonth.fromIndex(index);
                  return Padding(
                    padding: EdgeInsets.fromLTRB(inset, 0, inset, inset),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _MonthHeader(date: month.date(1), narrow: narrow),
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
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({required this.date, required this.narrow});

  final DateTime date;
  final bool narrow;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final monthLabel = MaterialLocalizations.of(context).formatMonthYear(date);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.sm,
        narrow ? AppSpacing.sm : AppSpacing.md,
        AppSpacing.xs,
        narrow ? AppSpacing.sm : AppSpacing.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strings.appTitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          Semantics(
            container: true,
            header: true,
            label: monthLabel,
            excludeSemantics: true,
            child: Text(
              monthLabel,
              style: theme.textTheme.displayLarge?.copyWith(
                fontSize: narrow ? 25 : 32,
                fontWeight: FontWeight.w800,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
