import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:srusti/app/dinachari_app.dart';
import 'package:srusti/features/monthly_calendar/domain/calendar_month.dart';
import 'package:srusti/features/monthly_calendar/presentation/month_grid.dart';
import 'package:srusti/l10n/generated/app_localizations.dart';

void main() {
  test(
    'Gregorian months have correct Sunday offsets, lengths and week rows',
    () {
      const february = CalendarMonth(2026, 2);
      expect(february.leadingEmptyDays, 0);
      expect(february.days, 28);
      expect(february.weeks, 5);
      expect(const CalendarMonth(2028, 2).days, 29);
      expect(const CalendarMonth(2100, 2).days, 28);
      expect(const CalendarMonth(2000, 2).days, 29);
      const may = CalendarMonth(2027, 5);
      expect(may.leadingEmptyDays, 6);
      expect(may.weeks, 6);
      expect(may.dayAt(weekdayRow: 6, weekColumn: 0), 1);
      expect(may.dayAt(weekdayRow: 6, weekColumn: 1), 8);
      expect(may.dayAt(weekdayRow: 1, weekColumn: 5), 31);
      final next = CalendarMonth.fromIndex(
        const CalendarMonth(2026, 12).index + 1,
      );
      expect(next.date(1), DateTime(2027));
    },
  );

  testWidgets('moves between months by swiping', (tester) async {
    final today = DateTime(2026, 12, 19);
    await _pumpCalendar(tester, today);
    final context = tester.element(find.byType(MonthGrid));
    final strings = AppLocalizations.of(context)!;
    final dates = MaterialLocalizations.of(context);

    Finder heading(DateTime date) =>
        find.bySemanticsLabel(dates.formatMonthYear(date));

    expect(heading(today), findsOneWidget);
    expect(find.text(strings.today), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsNothing);
    expect(find.byIcon(Icons.chevron_right), findsNothing);
    await tester.fling(heading(today), const Offset(-420, 0), 900);
    await tester.pumpAndSettle();
    expect(heading(DateTime(2027)), findsOneWidget);

    await tester.fling(heading(DateTime(2027)), const Offset(420, 0), 900);
    await tester.pumpAndSettle();
    expect(heading(today), findsOneWidget);

    await tester.fling(heading(today), const Offset(-420, 0), 900);
    await tester.pumpAndSettle();
    expect(heading(DateTime(2027)), findsOneWidget);
    final januaryTable = tester.widget<Table>(find.byType(Table));
    expect(januaryTable.children.length, 7);
    expect(
      januaryTable.children.every((row) => row.children.length == 7),
      isTrue,
    );

    await tester.fling(heading(DateTime(2027)), const Offset(420, 0), 900);
    await tester.pumpAndSettle();
    expect(heading(today), findsOneWidget);
    final decemberTable = tester.widget<Table>(find.byType(Table));
    expect(decemberTable.children.length, 7);
    expect(
      decemberTable.children.every((row) => row.children.length == 6),
      isTrue,
    );
  });

  testWidgets('opens another year and returns to today from either view', (
    tester,
  ) async {
    final today = DateTime(2026, 12, 19);
    await _pumpCalendar(tester, today);
    final context = tester.element(find.byType(MonthGrid));
    final dates = MaterialLocalizations.of(context);
    final todayTooltip = AppLocalizations.of(context)!.today;
    final currentMonth = find.bySemanticsLabel(dates.formatMonthYear(today));
    final nextJanuary = find.bySemanticsLabel(
      dates.formatMonthYear(DateTime(2027)),
    );

    expect(find.text('2026/12'), findsOneWidget);
    final fab = find.byType(FloatingActionButton);
    final fabNumber = find.descendant(
      of: fab,
      matching: find.text(dates.formatDecimal(today.day)),
    );
    expect(tester.getCenter(fabNumber), tester.getCenter(fab));
    await tester.tap(currentMonth);
    await tester.pumpAndSettle();
    final previews = find.byType(MonthPreview);
    expect(previews, findsNWidgets(12));
    expect(
      tester.getTopLeft(previews.at(0)).dy,
      tester.getTopLeft(previews.at(3)).dy,
    );
    expect(
      tester.getTopLeft(previews.at(4)).dy,
      greaterThan(tester.getTopLeft(previews.at(3)).dy),
    );
    final previewTable = tester.widget<Table>(
      find.descendant(of: previews.first, matching: find.byType(Table)),
    );
    expect(previewTable.children, hasLength(7));
    await tester.fling(find.byType(PageView), const Offset(-450, 0), 1000);
    await tester.pumpAndSettle();
    await tester.tap(nextJanuary);
    await tester.pumpAndSettle();
    expect(nextJanuary, findsOneWidget);

    expect(
      find.descendant(
        of: find.byType(FloatingActionButton),
        matching: find.text(dates.formatDecimal(today.day)),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip(todayTooltip));
    await tester.pumpAndSettle();
    expect(currentMonth, findsOneWidget);

    await tester.tap(currentMonth);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(todayTooltip));
    await tester.pumpAndSettle();
    expect(currentMonth, findsOneWidget);
    expect(find.byType(MonthGrid), findsOneWidget);
  });

  testWidgets('six-week Kannada grid fits and labels real and sample data', (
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
    await _pumpCalendar(tester, today);
    final context = tester.element(find.byType(MonthGrid));
    final strings = AppLocalizations.of(context)!;
    final dates = MaterialLocalizations.of(context);
    final table = tester.widget<Table>(find.byType(Table));

    expect(tester.takeException(), isNull);
    expect(table.children.length, 7);
    expect(table.children.every((row) => row.children.length == 7), isTrue);
    expect(find.text(strings.panchangaSampleNotice), findsNothing);
    expect(find.text('ಮಾದರಿ ಟಿಪ್ಪಣಿಗಳು'), findsNothing);
    expect(find.text('ದಿನಗಳ ಗುರುತುಗಳು'), findsNothing);
    expect(find.textContaining('ಮಾದರಿ'), findsNothing);
    expect(find.text('16:30–18:00'), findsNothing);
    expect(find.text('07:30–09:00'), findsNothing);
    expect(find.text(strings.sundayShort), findsOneWidget);
    expect(find.text(strings.republicDay), findsOneWidget);
    expect(find.text(strings.amavasya), findsOneWidget);
    expect(find.text(strings.purnima), findsOneWidget);
    expect(find.byIcon(Icons.circle), findsOneWidget);
    expect(find.byIcon(Icons.circle_outlined), findsOneWidget);
    expect(find.text(strings.sampleTithiTritiya), findsWidgets);
    expect(find.text(strings.sampleNakshatraAshwini), findsWidgets);
    final republicDay = find.bySemanticsLabel(
      RegExp(
        '^${RegExp.escape(dates.formatFullDate(today))}, '
        '${strings.today},.*${strings.republicDay}.*${strings.panchangaSampleDay}',
      ),
    );
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    await tester.ensureVisible(republicDay);
    await tester.pumpAndSettle();
    expect(republicDay.hitTestable(), findsOneWidget);
    await tester.tap(republicDay);
    await tester.pumpAndSettle();
    expect(find.text(strings.dailyCalendar), findsOneWidget);
    expect(find.text(strings.republicDay), findsOneWidget);
  });

  testWidgets(
    'weekdays run down the left and the month heading stays in view',
    (tester) async {
      tester.view.physicalSize = const Size(390, 670);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpCalendar(tester, DateTime(2026, 12, 19));
      final context = tester.element(find.byType(MonthGrid));
      final strings = AppLocalizations.of(context)!;
      final dates = MaterialLocalizations.of(context);
      for (final abbreviation in [
        'SUN',
        'MON',
        'TUE',
        'WED',
        'THU',
        'FRI',
        'SAT',
      ]) {
        expect(find.text(abbreviation), findsOneWidget);
      }
      final sunday = tester.getCenter(find.text(strings.sundayShort));
      final monday = tester.getCenter(find.text(strings.mondayShort));
      expect(sunday.dx, closeTo(monday.dx, 0.01));
      expect(sunday.dy, lessThan(monday.dy));

      Finder cell(int day) => find.bySemanticsLabel(
        RegExp(
          '^${RegExp.escape(dates.formatFullDate(DateTime(2026, 12, day)))},',
        ),
      );
      final first = tester.getCenter(cell(1));
      final second = tester.getCenter(cell(2));
      final eighth = tester.getCenter(cell(8));
      expect(first.dx, greaterThan(sunday.dx));
      expect(second.dx, first.dx);
      expect(second.dy, greaterThan(first.dy));
      expect(eighth.dy, first.dy);
      expect(eighth.dx, greaterThan(first.dx));

      final heading = find.bySemanticsLabel(
        dates.formatMonthYear(DateTime(2026, 12)),
      );
      final initialHeading = tester.getCenter(heading);
      await tester.drag(cell(1), const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(tester.getCenter(heading), initialHeading);
      expect(cell(19).hitTestable(), findsOneWidget);
    },
  );

  for (final size in [const Size(320, 568), const Size(390, 844)]) {
    testWidgets('all dates fit without scrolling at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final month = DateTime(2027, 1);
      await _pumpCalendar(tester, month);
      final grid = find.byType(MonthGrid);
      final dates = MaterialLocalizations.of(tester.element(grid));

      expect(find.byType(SingleChildScrollView), findsNothing);
      expect(tester.getBottomRight(grid).dy, lessThanOrEqualTo(size.height));
      for (var day = 1; day <= 31; day++) {
        final label = dates.formatFullDate(DateTime(2027, 1, day));
        expect(
          find
              .bySemanticsLabel(RegExp('^${RegExp.escape(label)},'))
              .hitTestable(),
          findsOneWidget,
        );
      }
      expect(tester.takeException(), isNull);
    });
  }
}

Future<void> _pumpCalendar(WidgetTester tester, DateTime today) async {
  await tester.pumpWidget(DinachariApp(today: today));
  await tester.pumpAndSettle();
}
