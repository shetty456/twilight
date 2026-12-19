import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:ui/ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../events/event_providers.dart';
import '../../panchanga/panchanga_providers.dart';
import 'daily_details.dart';
import 'daily_schedule.dart';

class DailyCalendarPage extends ConsumerStatefulWidget {
  const DailyCalendarPage({
    super.key,
    required this.date,
    required this.onCreateEvent,
  });

  final DateTime date;
  final ValueChanged<DateTime> onCreateEvent;

  @override
  ConsumerState<DailyCalendarPage> createState() => _DailyCalendarPageState();
}

class _DailyCalendarPageState extends ConsumerState<DailyCalendarPage> {
  // Page indices are civil days. UTC arithmetic keeps consecutive pages one
  // date apart even when the device time zone changes its UTC offset.
  static final _firstDay = DateTime.utc(1);
  static final _dayCount =
      DateTime.utc(9999, 12, 31).difference(_firstDay).inDays + 1;

  late int _dayIndex = DateTime.utc(
    widget.date.year,
    widget.date.month,
    widget.date.day,
  ).difference(_firstDay).inDays;
  late final _pages = PageController(initialPage: _dayIndex);

  DateTime _dateAt(int index) {
    final civilDay = _firstDay.add(Duration(days: index));
    return DateTime(civilDay.year, civilDay.month, civilDay.day);
  }

  void _goTo(int index) {
    _pages.animateToPage(
      index,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toString();
    final panchanga = ref.watch(panchangaRepositoryProvider(strings));
    final events = ref.watch(personalEventsProvider);
    final scrollBehavior = ScrollConfiguration.of(context);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        title: Text(strings.dailyCalendar),
        actions: [
          AppIconButton(
            icon: Icons.chevron_left,
            tooltip: strings.previousDay,
            size: 48,
            onPressed: _dayIndex > 0 ? () => _goTo(_dayIndex - 1) : null,
          ),
          AppIconButton(
            icon: Icons.chevron_right,
            tooltip: strings.nextDay,
            size: 48,
            onPressed: _dayIndex < _dayCount - 1
                ? () => _goTo(_dayIndex + 1)
                : null,
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ScrollConfiguration(
              behavior: scrollBehavior.copyWith(
                dragDevices: {
                  ...scrollBehavior.dragDevices,
                  PointerDeviceKind.mouse,
                },
              ),
              child: PageView.builder(
                controller: _pages,
                itemCount: _dayCount,
                onPageChanged: (index) => setState(() => _dayIndex = index),
                itemBuilder: (context, index) {
                  final date = _dateAt(index);
                  return ListView(
                    key: PageStorageKey(date),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      96,
                    ),
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          DateFormat.yMMMMd(locale).format(date),
                          style: theme.textTheme.displayMedium?.copyWith(
                            fontSize: 32,
                            height: 1.35,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        DateFormat.EEEE(locale).format(date),
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      DailyDetails(day: panchanga.forDate(date)),
                      DailySchedule(
                        date: date,
                        events: events,
                        onRetry: () => ref.invalidate(personalEventsProvider),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: AppFloatingActionButton(
        icon: Icons.add,
        tooltip: strings.createEvent,
        onPressed: () => widget.onCreateEvent(_dateAt(_dayIndex)),
      ),
    );
  }
}
