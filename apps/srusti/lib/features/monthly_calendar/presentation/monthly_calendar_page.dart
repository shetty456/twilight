import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:ui/ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../events/event_providers.dart';
import '../../panchanga/panchanga_providers.dart';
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
  final _todayCell = GlobalKey();
  late final _pages = PageController(
    initialPage: CalendarMonth.fromDate(widget.today).index,
  );

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _showMonth(int index) async {
    if (!_pages.hasClients) return;
    final current = _pages.page ?? _pages.initialPage.toDouble();
    if ((current - index).abs() > 1.5) {
      _pages.jumpToPage(index);
    } else {
      await _pages.animateToPage(
        index,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _returnToToday() async {
    await _showMonth(CalendarMonth.fromDate(widget.today).index);
    if (!mounted) return;
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final cell = _todayCell.currentContext;
    if (cell == null || !cell.mounted) return;
    final renderObject = cell.findRenderObject();
    if (renderObject == null) return;
    await Scrollable.of(cell).position.ensureVisible(
      renderObject,
      alignment: 0.7,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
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
    final panchanga = ref.watch(panchangaRepositoryProvider(strings));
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
                  final showSample = panchanga.hasSamplesInMonth(month.date(1));
                  return CustomScrollView(
                    key: PageStorageKey(index),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                        sliver: SliverToBoxAdapter(
                          child: CalendarMasthead(title: strings.appTitle),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        sliver: PinnedHeaderSliver(
                          child: _MonthControls(
                            month: month,
                            showSample: showSample,
                            onPick: () => _chooseMonth(context, month),
                            onPrevious: index > 0
                                ? () => _showMonth(index - 1)
                                : null,
                            onNext: index < CalendarMonth.count - 1
                                ? () => _showMonth(index + 1)
                                : null,
                            onToday: _returnToToday,
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                        sliver: SliverToBoxAdapter(
                          child: DecoratedBox(
                            decoration: const BoxDecoration(
                              color: CalendarPaper.sheet,
                              border: Border(
                                left: BorderSide(color: CalendarPaper.rule),
                                right: BorderSide(color: CalendarPaper.rule),
                                bottom: BorderSide(color: CalendarPaper.rule),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                MonthGrid(
                                  month: month,
                                  today: widget.today,
                                  todayCellKey: _todayCell,
                                  events: events,
                                  panchanga: panchanga,
                                  onOpenDate: widget.onOpenDate,
                                ),
                                _MonthLegend(showSample: showSample),
                              ],
                            ),
                          ),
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

class _MonthControls extends StatelessWidget {
  const _MonthControls({
    required this.month,
    required this.showSample,
    required this.onPick,
    required this.onPrevious,
    required this.onNext,
    required this.onToday,
  });

  final CalendarMonth month;
  final bool showSample;
  final VoidCallback onPick;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onToday;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: CalendarPaper.sheet,
        border: Border.symmetric(
          vertical: BorderSide(color: CalendarPaper.rule),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MonthHeading(
            month: month,
            onPick: onPick,
            onPrevious: onPrevious,
            onNext: onNext,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Wrap(
              alignment: showSample
                  ? WrapAlignment.spaceBetween
                  : WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                if (showSample)
                  Text(
                    strings.panchangaSampleNotice,
                    style: const TextStyle(
                      color: CalendarPaper.secondaryInk,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                AppButton(
                  label: strings.today,
                  variant: AppButtonVariant.secondary,
                  size: AppButtonSize.medium,
                  onPressed: onToday,
                ),
              ],
            ),
          ),
        ],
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
              child: Tooltip(
                message: strings.chooseMonth,
                excludeFromSemantics: true,
                child: Semantics(
                  container: true,
                  header: true,
                  button: true,
                  label: dates.formatMonthYear(date),
                  hint: strings.chooseMonth,
                  onTap: onPick,
                  excludeSemantics: true,
                  child: Material(
                    color: CalendarPaper.sheet,
                    shape: const RoundedRectangleBorder(
                      side: BorderSide(color: CalendarPaper.rule),
                    ),
                    // The printed two-line month heading doubles as the picker.
                    child: InkWell(
                      onTap: onPick,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 3,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              monthName,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: CalendarPaper.maroon,
                                fontFamily: CalendarPaper.displayFont,
                                fontSize: 34,
                                height: 1.4,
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
