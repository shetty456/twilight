import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:srusti/features/daily_calendar/presentation/daily_calendar_page.dart';
import 'package:srusti/features/events/domain/calendar_event.dart';
import 'package:srusti/features/events/event_providers.dart';
import 'package:srusti/features/panchanga/panchanga_providers.dart';
import 'package:srusti/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('shares Panchanga and hides observances on ordinary days', (
    tester,
  ) async {
    final holiday = DateTime(2026, 12, 25);
    await _pumpDay(tester, holiday);
    final context = tester.element(find.byType(DailyCalendarPage));
    final strings = AppLocalizations.of(context)!;
    final source = ProviderScope.containerOf(
      context,
    ).read(panchangaRepositoryProvider(strings)).forDate(holiday);

    expect(find.text(strings.christmas), findsOneWidget);
    expect(find.text(strings.panchangaSampleNotice), findsOneWidget);
    expect(find.text(source.tithi!), findsOneWidget);
    expect(find.text(source.nakshatra!), findsOneWidget);
    expect(find.text(strings.unavailable), findsNWidgets(10));

    await tester.tap(find.byTooltip(strings.nextDay));
    await tester.pumpAndSettle();
    expect(find.text(strings.christmas), findsNothing);
    expect(
      find.text(DateFormat.yMMMMd('kn').format(DateTime(2026, 12, 26))),
      findsOneWidget,
    );
  });

  testWidgets('shows unavailable Panchanga across the year boundary', (
    tester,
  ) async {
    await _pumpDay(tester, DateTime(2028));
    final context = tester.element(find.byType(DailyCalendarPage));
    final strings = AppLocalizations.of(context)!;
    expect(find.text(strings.panchangaSampleNotice), findsNothing);
    expect(find.text(strings.unavailable), findsNWidgets(12));

    await tester.tap(find.byTooltip(strings.previousDay));
    await tester.pumpAndSettle();
    expect(
      find.text(DateFormat.yMMMMd('kn').format(DateTime(2027, 12, 31))),
      findsOneWidget,
    );
    expect(find.text(strings.panchangaSampleNotice), findsOneWidget);
    expect(find.text(strings.unavailable), findsNWidgets(10));
  });

  testWidgets('lists all-day events first and sorts the timed schedule', (
    tester,
  ) async {
    final day = DateTime(2027, 3, 12);
    final morning = DateTime(2027, 3, 12, 9);
    final afternoon = DateTime(2027, 3, 12, 14);
    await _pumpDay(
      tester,
      day,
      events: [
        CalendarEvent(
          id: 'late',
          title: 'ಮಧ್ಯಾಹ್ನದ ಸಭೆ',
          startsAt: afternoon.toUtc(),
          endsAt: afternoon.add(const Duration(hours: 1)).toUtc(),
        ),
        CalendarEvent(
          id: 'all',
          title: 'ಪ್ರವಾಸ',
          startsAt: DateTime.utc(2027, 3, 11),
          endsAt: DateTime.utc(2027, 3, 13),
          isAllDay: true,
        ),
        CalendarEvent(
          id: 'early',
          title: 'ಬೆಳಗಿನ ಸಭೆ',
          startsAt: morning.toUtc(),
          endsAt: morning.add(const Duration(minutes: 30)).toUtc(),
        ),
        CalendarEvent(
          id: 'ended',
          title: 'ಹಿಂದಿನ ಕಾರ್ಯಕ್ರಮ',
          startsAt: DateTime(2027, 3, 11, 23),
          endsAt: day,
        ),
      ],
    );
    final context = tester.element(find.byType(DailyCalendarPage));
    final strings = AppLocalizations.of(context)!;
    final material = MaterialLocalizations.of(context);
    await _scrollTo(tester, find.text('ಮಧ್ಯಾಹ್ನದ ಸಭೆ'));

    expect(find.text(strings.allDay), findsOneWidget);
    expect(find.text('ಹಿಂದಿನ ಕಾರ್ಯಕ್ರಮ'), findsNothing);
    expect(
      find.text(
        strings.timeRange(
          material.formatTimeOfDay(const TimeOfDay(hour: 9, minute: 0)),
          material.formatTimeOfDay(const TimeOfDay(hour: 9, minute: 30)),
        ),
      ),
      findsOneWidget,
    );
    final allDay = tester.getTopLeft(find.text('ಪ್ರವಾಸ')).dy;
    final early = tester.getTopLeft(find.text('ಬೆಳಗಿನ ಸಭೆ')).dy;
    final late = tester.getTopLeft(find.text('ಮಧ್ಯಾಹ್ನದ ಸಭೆ')).dy;
    expect(allDay, lessThan(early));
    expect(early, lessThan(late));

    await tester.tap(find.byTooltip(strings.nextDay));
    await tester.pumpAndSettle();
    await _scrollTo(tester, find.text(strings.noEvents));
    expect(find.text(strings.noEvents), findsOneWidget);
  });
}

Future<void> _pumpDay(
  WidgetTester tester,
  DateTime date, {
  List<CalendarEvent> events = const [],
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [personalEventsProvider.overrideWith((ref) async => events)],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: DailyCalendarPage(date: date, onCreateEvent: (_) {}),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, Finder target) async {
  await tester.scrollUntilVisible(
    target,
    240,
    scrollable: find.byWidgetPredicate(
      (widget) =>
          widget is Scrollable && widget.axisDirection == AxisDirection.down,
    ),
  );
}
