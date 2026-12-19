import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:srusti/app/dinachari_app.dart';
import 'package:srusti/features/events/domain/calendar_event.dart';
import 'package:srusti/features/events/event_providers.dart';
import 'package:srusti/features/monthly_calendar/domain/calendar_month.dart';
import 'package:srusti/features/monthly_calendar/presentation/month_grid.dart';
import 'package:srusti/features/monthly_calendar/presentation/month_picker.dart';
import 'package:srusti/l10n/generated/app_localizations.dart';

void main() {
  test(
    'Gregorian months have correct Sunday offsets, lengths and week rows',
    () {
      const february = CalendarMonth(2026, 2);
      expect(february.firstColumn, 0);
      expect(february.days, 28);
      expect(february.weeks, 5);
      expect(const CalendarMonth(2028, 2).days, 29);
      expect(const CalendarMonth(2100, 2).days, 28);
      expect(const CalendarMonth(2000, 2).days, 29);
      const may = CalendarMonth(2027, 5);
      expect(may.firstColumn, 6);
      expect(may.weeks, 6);
      final next = CalendarMonth.fromIndex(
        const CalendarMonth(2026, 12).index + 1,
      );
      expect(next.date(1), DateTime(2027));
    },
  );

  testWidgets('moves between months by arrow, swipe, picker and Today', (
    tester,
  ) async {
    final today = DateTime(2026, 12, 19);
    await _pumpCalendar(tester, today);
    final context = tester.element(find.byType(MonthGrid));
    final strings = AppLocalizations.of(context)!;
    final dates = MaterialLocalizations.of(context);

    Finder heading(DateTime date) =>
        find.bySemanticsLabel(dates.formatMonthYear(date));

    expect(heading(today), findsOneWidget);
    await tester.tap(find.byTooltip(strings.nextMonth));
    await tester.pumpAndSettle();
    expect(heading(DateTime(2027)), findsOneWidget);

    await tester.fling(find.byType(MonthGrid), const Offset(420, 0), 900);
    await tester.pumpAndSettle();
    expect(heading(today), findsOneWidget);

    await tester.tap(heading(today));
    await tester.pumpAndSettle();
    final picker = find.byType(MonthPicker);
    expect(picker, findsOneWidget);
    await tester.tap(find.byTooltip(strings.nextYear));
    await tester.pumpAndSettle();
    final may = find.descendant(
      of: picker,
      matching: find.text(DateFormat.LLLL('kn').format(DateTime(2027, 5))),
    );
    await tester.ensureVisible(may);
    await tester.tap(may);
    await tester.pumpAndSettle();
    expect(heading(DateTime(2027, 5)), findsOneWidget);
    expect(tester.widget<Table>(find.byType(Table)).children.length, 7);

    await tester.tap(find.text(strings.today));
    await tester.pumpAndSettle();
    expect(heading(today), findsOneWidget);
    expect(tester.widget<Table>(find.byType(Table)).children.length, 6);
  });

  testWidgets('six-row Kannada grid fits and labels real and sample data', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    tester.binding.platformDispatcher.textScaleFactorTestValue = 1.8;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
    );

    final today = DateTime(2027, 1, 26);
    await _pumpCalendar(
      tester,
      today,
      events: [
        CalendarEvent(
          id: 'personal-event',
          title: 'ಸಭೆ',
          startsAt: DateTime(2027, 1, 25, 23).toUtc(),
          endsAt: DateTime(2027, 1, 27).toUtc(),
        ),
      ],
    );
    final context = tester.element(find.byType(MonthGrid));
    final strings = AppLocalizations.of(context)!;
    final dates = MaterialLocalizations.of(context);
    final table = tester.widget<Table>(find.byType(Table));

    expect(tester.takeException(), isNull);
    expect(table.children.length, 7);
    expect(table.children.every((row) => row.children.length == 7), isTrue);
    expect(find.text(strings.panchangaSampleNotice), findsOneWidget);
    expect(find.text(strings.sundayShort), findsOneWidget);
    expect(find.text(strings.republicDay), findsOneWidget);
    Finder marked(DateTime date) => find.bySemanticsLabel(
      RegExp(
        '^${RegExp.escape(dates.formatFullDate(date))},.*${strings.personalEvent}',
      ),
    );
    await tester.ensureVisible(find.text(strings.republicDay));
    await tester.pumpAndSettle();
    expect(marked(DateTime(2027, 1, 25)), findsOneWidget);
    expect(marked(today), findsOneWidget);
    expect(marked(DateTime(2027, 1, 27)), findsNothing);
    expect(
      find.bySemanticsLabel(
        RegExp(
          '^${RegExp.escape(dates.formatFullDate(today))}, '
          '${strings.today},.*${strings.panchangaSampleDay}',
        ),
      ),
      findsOneWidget,
    );
  });
}

Future<void> _pumpCalendar(
  WidgetTester tester,
  DateTime today, {
  List<CalendarEvent> events = const [],
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        deviceClockProvider.overrideWithValue(() => today),
        personalEventsProvider.overrideWith((ref) async => events),
      ],
      child: const DinachariApp(),
    ),
  );
  await tester.pumpAndSettle();
}
