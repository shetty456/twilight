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
  final _todayCell = GlobalKey();
  late final _pages = PageController(
    initialPage: CalendarMonth.fromDate(widget.today).index,
  );

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _returnToToday() async {
    if (!_pages.hasClients) return;
    final today = CalendarMonth.fromDate(widget.today).index;
    final current = _pages.page ?? _pages.initialPage.toDouble();
    if ((current - today).abs() > 1.5) {
      _pages.jumpToPage(today);
    } else if (current != today) {
      await _pages.animateToPage(
        today,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
    if (!mounted) return;
    await WidgetsBinding.instance.endOfFrame;
    final cell = _todayCell.currentContext;
    if (cell == null || !cell.mounted) return;
    final scroll = Scrollable.maybeOf(cell, axis: Axis.vertical);
    final renderObject = cell.findRenderObject();
    if (scroll == null || renderObject == null) return;

    await scroll.position.ensureVisible(
      renderObject,
      alignment: 0.7,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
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
                        _MonthHeader(
                          date: month.date(1),
                          narrow: narrow,
                          onToday: _returnToToday,
                        ),
                        Expanded(
                          child: MonthGrid(
                            key: ValueKey(month.index),
                            month: month,
                            today: widget.today,
                            todayCellKey: _todayCell,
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
  const _MonthHeader({
    required this.date,
    required this.narrow,
    required this.onToday,
  });

  final DateTime date;
  final bool narrow;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final monthLabel = MaterialLocalizations.of(context).formatMonthYear(date);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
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
          ),
          const SizedBox(width: AppSpacing.sm),
          AppButton(
            label: strings.today,
            size: AppButtonSize.medium,
            variant: AppButtonVariant.secondary,
            onPressed: onToday,
          ),
        ],
      ),
    );
  }
}
