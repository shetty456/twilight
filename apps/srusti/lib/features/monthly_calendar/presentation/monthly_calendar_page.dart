import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:ui/ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../events/event_providers.dart';
import '../domain/calendar_month.dart';
import 'calendar_paper.dart';
import 'month_grid.dart';
import 'month_picker.dart';

class MonthlyCalendarPage extends ConsumerStatefulWidget {
  const MonthlyCalendarPage({
    super.key,
    required this.today,
    required this.onOpenDate,
  });

  final DateTime today;
  final ValueChanged<DateTime> onOpenDate;

  @override
  ConsumerState<MonthlyCalendarPage> createState() =>
      _MonthlyCalendarPageState();
}

class _MonthlyCalendarPageState extends ConsumerState<MonthlyCalendarPage> {
  late final _pages = PageController(
    initialPage: CalendarMonth.fromDate(widget.today).index,
  );

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _showMonth(int index) {
    if (!_pages.hasClients) return;
    final current = _pages.page ?? _pages.initialPage.toDouble();
    if ((current - index).abs() > 1.5) {
      _pages.jumpToPage(index);
    } else {
      _pages.animateToPage(
        index,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _chooseMonth(BuildContext context, CalendarMonth current) async {
    final month = await AppBottomSheet.show<CalendarMonth>(
      context,
      builder: (context) => MonthPicker(selected: current),
    );
    if (mounted && month != null) _showMonth(month.index);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final events = ref.watch(personalEventsProvider).valueOrNull ?? const [];
    final scrollBehavior = ScrollConfiguration.of(context);

    return Scaffold(
      backgroundColor: CalendarPaper.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 780),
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
                  return ListView(
                    key: PageStorageKey(index),
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: CalendarPaper.sheet,
                          border: Border.all(color: CalendarPaper.rule),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            CalendarMasthead(title: strings.appTitle),
                            _MonthHeading(
                              month: month,
                              onPick: () => _chooseMonth(context, month),
                              onPrevious: index > 0
                                  ? () => _showMonth(index - 1)
                                  : null,
                              onNext: index < CalendarMonth.count - 1
                                  ? () => _showMonth(index + 1)
                                  : null,
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                children: [
                                  if (month.hasSamplePanchanga)
                                    Text(
                                      strings.panchangaSampleNotice,
                                      style: const TextStyle(
                                        color: CalendarPaper.maroon,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        height: 1.4,
                                      ),
                                    ),
                                  AppButton(
                                    label: strings.today,
                                    variant: AppButtonVariant.ghost,
                                    size: AppButtonSize.medium,
                                    onPressed: () => _showMonth(
                                      CalendarMonth.fromDate(
                                        widget.today,
                                      ).index,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            MonthGrid(
                              month: month,
                              today: widget.today,
                              events: events,
                              onOpenDate: widget.onOpenDate,
                            ),
                            _MonthLegend(showSample: month.hasSamplePanchanga),
                          ],
                        ),
                      ),
                    ],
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

class _MonthHeading extends StatelessWidget {
  const _MonthHeading({
    required this.month,
    required this.onPick,
    required this.onPrevious,
    required this.onNext,
  });

  final CalendarMonth month;
  final VoidCallback onPick;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final dates = MaterialLocalizations.of(context);
    final date = month.date(1);
    final monthName = DateFormat.LLLL(
      Localizations.localeOf(context).toString(),
    ).format(date);

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: CalendarPaper.background,
        border: Border(bottom: BorderSide(color: CalendarPaper.rule)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        child: Row(
          children: [
            AppIconButton(
              icon: Icons.chevron_left,
              tooltip: strings.previousMonth,
              onPressed: onPrevious,
              size: 48,
            ),
            Expanded(
              child: Semantics(
                container: true,
                header: true,
                button: true,
                label: dates.formatMonthYear(date),
                hint: strings.chooseMonth,
                onTap: onPick,
                excludeSemantics: true,
                child: Material(
                  type: MaterialType.transparency,
                  // The printed two-line month heading doubles as the picker.
                  child: InkWell(
                    onTap: onPick,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          monthName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: CalendarPaper.maroon,
                            fontSize: 32,
                            height: 1.3,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              dates.formatYear(date),
                              style: const TextStyle(
                                color: CalendarPaper.maroon,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Icon(
                              Icons.arrow_drop_down,
                              size: 20,
                              color: CalendarPaper.maroon,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            AppIconButton(
              icon: Icons.chevron_right,
              tooltip: strings.nextMonth,
              onPressed: onNext,
              size: 48,
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthLegend extends StatelessWidget {
  const _MonthLegend({required this.showSample});

  final bool showSample;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final marks = [
      if (showSample) ...[
        (CalendarMarkKind.amavasya, strings.amavasya),
        (CalendarMarkKind.purnima, strings.purnima),
      ],
      (CalendarMarkKind.event, strings.personalEvent),
    ];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 14,
        runSpacing: 4,
        children: [
          for (final (kind, label) in marks)
            Text.rich(
              TextSpan(
                children: [
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: CalendarMark(kind: kind),
                  ),
                  TextSpan(text: '  $label'),
                ],
              ),
              style: const TextStyle(
                color: CalendarPaper.secondaryInk,
                fontSize: 11,
                height: 1.45,
              ),
            ),
        ],
      ),
    );
  }
}
