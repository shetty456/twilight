import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ui/ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../events/domain/calendar_event.dart';

class DailySchedule extends StatelessWidget {
  const DailySchedule({
    super.key,
    required this.date,
    required this.events,
    required this.onRetry,
  });

  final DateTime date;
  final AsyncValue<List<CalendarEvent>> events;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            strings.personalSchedule,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        events.when(
          data: (allEvents) {
            final forDay =
                allEvents.where((event) => event.occursOn(date)).toList()
                  ..sort((left, right) {
                    final timeOrder = left.startsAt.compareTo(right.startsAt);
                    return timeOrder == 0
                        ? left.id.compareTo(right.id)
                        : timeOrder;
                  });
            if (forDay.isEmpty) {
              return AppEmptyState(
                title: strings.noEvents,
                icon: Icons.event_available_outlined,
              );
            }
            return _EventList(date: date, events: forDay);
          },
          loading: () => AppProgress(label: strings.loadingEvents),
          error: (error, stackTrace) => AppErrorState(
            title: strings.eventsUnavailable,
            actionLabel: strings.retry,
            onRetry: onRetry,
          ),
        ),
      ],
    );
  }
}

class _EventList extends StatelessWidget {
  const _EventList({required this.date, required this.events});

  final DateTime date;
  final List<CalendarEvent> events;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final allDay = events.where((event) => event.isAllDay);
    final timed = events.where((event) => !event.isAllDay);
    final divider = Divider(height: 1, color: theme.colorScheme.outlineVariant);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (allDay.isNotEmpty) ...[
          Text(strings.allDay, style: theme.textTheme.bodyMedium),
          for (final event in allDay)
            _EventRow(title: event.title, color: theme.colorScheme.tertiary),
          if (timed.isNotEmpty) divider,
        ],
        for (final (index, event) in timed.indexed) ...[
          if (index > 0) divider,
          _EventRow(
            title: event.title,
            color: theme.colorScheme.primary,
            time: strings.timeRange(
              _endpoint(context, event.startsAt),
              _endpoint(context, event.endsAt),
            ),
          ),
        ],
      ],
    );
  }

  String _endpoint(BuildContext context, DateTime endpoint) {
    final material = MaterialLocalizations.of(context);
    final local = endpoint.toLocal();
    final time = material.formatTimeOfDay(
      TimeOfDay.fromDateTime(local),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    if (DateUtils.isSameDay(local, date)) return time;
    return '${material.formatShortDate(local)} $time';
  }
}

class _EventRow extends StatelessWidget {
  const _EventRow({required this.title, required this.color, this.time});

  final String title;
  final Color color;
  final String? time;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final eventTime = time;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (eventTime != null) ...[
            Expanded(
              flex: 2,
              child: Text(eventTime, style: theme.textTheme.bodyMedium),
            ),
            const SizedBox(width: AppSpacing.md),
          ],
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Icon(Icons.circle, size: 9, color: color),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 3,
            child: Text(
              title,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
