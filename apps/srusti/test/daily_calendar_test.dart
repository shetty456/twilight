import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:srusti/features/daily_calendar/presentation/daily_calendar_page.dart';
import 'package:srusti/features/panchanga/panchanga_samples.dart';
import 'package:srusti/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('shares Panchanga and hides observances on ordinary days', (
    tester,
  ) async {
    final holiday = DateTime(2026, 12, 25);
    await _pumpDay(tester, holiday);
    final context = tester.element(find.byType(DailyCalendarPage));
    final strings = AppLocalizations.of(context)!;
    final source = PanchangaSamples(strings).forDate(holiday);

    expect(find.text(strings.christmas), findsOneWidget);
    expect(find.text(strings.panchangaSampleNotice), findsOneWidget);
    expect(find.text(source.tithi!), findsOneWidget);
    expect(find.text(source.nakshatra!), findsOneWidget);
    expect(
      tester.getTopLeft(find.text(strings.tithiLabel)).dy,
      lessThan(tester.getTopLeft(find.text(strings.nakshatraLabel)).dy),
    );
    expect(find.text(source.paksha!), findsOneWidget);
    expect(find.text(source.sunrise!), findsOneWidget);
    expect(find.text(source.sunset!), findsOneWidget);
    expect(find.text(strings.unavailable), findsNWidgets(5));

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
    expect(find.text(strings.unavailable), findsNWidgets(5));
  });

  testWidgets('daily details fit a narrow screen with larger Kannada text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.binding.platformDispatcher.textScaleFactorTestValue = 1.8;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(
      tester.binding.platformDispatcher.clearTextScaleFactorTestValue,
    );

    await _pumpDay(tester, DateTime(2026, 12, 25));
    final strings = AppLocalizations.of(
      tester.element(find.byType(DailyCalendarPage)),
    )!;
    await tester.ensureVisible(find.text(strings.gulika));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text(strings.gulika).hitTestable(), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsNothing);
  });
}

Future<void> _pumpDay(WidgetTester tester, DateTime date) async {
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: DailyCalendarPage(date: date),
    ),
  );
  await tester.pumpAndSettle();
}
