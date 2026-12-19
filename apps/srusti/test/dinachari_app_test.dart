import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:srusti/app/dinachari_app.dart';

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

    await tester.pumpWidget(DinachariApp(today: date));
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
    expect(find.text('ದಿನದ ವಿವರಗಳು'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.text('ದಿನದ ವಿವರಗಳು'))).colorScheme.surface,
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

    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.text('ನನ್ನ ಕಾರ್ಯಕ್ರಮಗಳು'), findsNothing);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('ದಿನಚರಿ'), findsOneWidget);
    expect(find.bySemanticsLabel(dates.formatMonthYear(date)), findsOneWidget);
    expect(find.byType(BackButton), findsNothing);
  });
}
