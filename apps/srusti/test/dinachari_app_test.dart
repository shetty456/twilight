import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:srusti/app/dinachari_app.dart';
import 'package:srusti/features/events/domain/calendar_event.dart';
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

    await tester.pumpWidget(
      ProviderScope(
        overrides: [deviceClockProvider.overrideWithValue(() => date)],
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
    expect(find.text(dates.formatMonthYear(date)), findsOneWidget);

    await tester.tap(find.text('ಇಂದಿನ ವೇಳಾಪಟ್ಟಿ'));
    await tester.pumpAndSettle();
    expect(find.text('ದಿನದ ವೇಳಾಪಟ್ಟಿ'), findsOneWidget);
    expect(find.text(dates.formatFullDate(date)), findsOneWidget);

    await tester.tap(find.text('ಹೊಸ ಕಾರ್ಯಕ್ರಮ'));
    await tester.pumpAndSettle();
    expect(find.byType(EventEditorPage), findsOneWidget);
    expect(find.text(dates.formatFullDate(date)), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('ದಿನದ ವೇಳಾಪಟ್ಟಿ'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('ದಿನಚರಿ'), findsOneWidget);
  });

  testWidgets('editor shell can show an existing event', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deviceClockProvider.overrideWithValue(() => DateTime(2027, 1, 15)),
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
