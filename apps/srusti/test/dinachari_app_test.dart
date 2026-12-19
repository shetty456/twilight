import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:srusti/app/dinachari_app.dart';
import 'package:srusti/features/events/domain/calendar_event.dart';
import 'package:srusti/features/events/event_providers.dart';
import 'package:srusti/features/events/presentation/event_editor_page.dart';

void main() {
  testWidgets('navigates in Kannada and keeps the selected date', (
    tester,
  ) async {
    final date = DateTime(2027, 1, 15);
    tester.binding.platformDispatcher.localeTestValue = const Locale(
      'en',
      'US',
    );
    addTearDown(tester.binding.platformDispatcher.clearLocaleTestValue);
    tester.binding.platformDispatcher.platformBrightnessTestValue =
        Brightness.dark;
    addTearDown(
      tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deviceClockProvider.overrideWithValue(() => date),
          personalEventsProvider.overrideWith((ref) async => []),
        ],
        child: const DinachariApp(),
      ),
    );
    await tester.pumpAndSettle();

    final context = tester.element(find.text('ದಿನಚರಿ'));
    final dates = MaterialLocalizations.of(context);
    expect(Localizations.localeOf(context), const Locale('kn'));
    expect(
      Theme.of(context).textTheme.displayMedium?.fontFamily,
      'NotoSansKannada',
    );
    expect(find.bySemanticsLabel(dates.formatMonthYear(date)), findsOneWidget);

    final selected = DateTime(2027, 1, 12);
    await tester.tap(
      find.bySemanticsLabel(
        RegExp('^${RegExp.escape(dates.formatFullDate(selected))},'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('ದಿನದ ವೇಳಾಪಟ್ಟಿ'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.text('ದಿನದ ವೇಳಾಪಟ್ಟಿ'))).colorScheme.surface,
      Colors.white,
    );
    expect(find.text(DateFormat.yMMMMd('kn').format(selected)), findsOneWidget);
    expect(find.text(DateFormat.EEEE('kn').format(selected)), findsOneWidget);

    await tester.tap(find.byTooltip('ಮುಂದಿನ ದಿನ'));
    await tester.pumpAndSettle();
    final next = DateTime(2027, 1, 13);
    final nextHeading = find.text(DateFormat.yMMMMd('kn').format(next));
    expect(nextHeading, findsOneWidget);
    await tester.fling(nextHeading, const Offset(-410, 0), 900);
    await tester.pumpAndSettle();
    final swipedTo = DateTime(2027, 1, 14);
    expect(find.text(DateFormat.yMMMMd('kn').format(swipedTo)), findsOneWidget);

    await tester.tap(find.byTooltip('ಹೊಸ ಕಾರ್ಯಕ್ರಮ'));
    await tester.pumpAndSettle();
    expect(find.byType(EventEditorPage), findsOneWidget);
    expect(find.text(dates.formatFullDate(swipedTo)), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('ದಿನದ ವೇಳಾಪಟ್ಟಿ'), findsOneWidget);
    expect(find.text(DateFormat.yMMMMd('kn').format(swipedTo)), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('ದಿನಚರಿ'), findsOneWidget);
  });

  testWidgets('editor shell can show an existing event', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deviceClockProvider.overrideWithValue(() => DateTime(2027, 1, 15)),
          personalEventsProvider.overrideWith((ref) async => []),
        ],
        child: const DinachariApp(),
      ),
    );
    await tester.pumpAndSettle();

    final date = DateTime(2027, 1, 16, 10);
    final context = tester.element(find.text('ದಿನಚರಿ'));
    final dates = MaterialLocalizations.of(context);
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => EventEditorPage(
          date: DateTime(2027, 1, 15),
          event: CalendarEvent(
            id: 'event-1',
            title: 'ಸಭೆ',
            startsAt: date,
            endsAt: date.add(const Duration(hours: 1)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('ಕಾರ್ಯಕ್ರಮ ತಿದ್ದುಪಡಿ'), findsOneWidget);
    expect(find.text(dates.formatFullDate(date)), findsOneWidget);
    expect(find.text('ಸಭೆ'), findsOneWidget);
  });
}
