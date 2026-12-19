import 'package:flutter/material.dart';

import '../features/daily_calendar/presentation/daily_calendar_page.dart';
import '../features/monthly_calendar/presentation/monthly_calendar_page.dart';
import '../l10n/generated/app_localizations.dart';
import 'dinachari_theme.dart';

class DinachariApp extends StatelessWidget {
  const DinachariApp({super.key, this.today});

  final DateTime? today;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: DinachariTheme.light,
      debugShowCheckedModeBanner: false,
      home: Builder(
        builder: (context) => MonthlyCalendarPage(
          today: DateUtils.dateOnly(today ?? DateTime.now()),
          onOpenDate: (date) => _openDay(context, date),
        ),
      ),
    );
  }

  void _openDay(BuildContext context, DateTime date) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (context) => DailyCalendarPage(date: date)),
    );
  }
}
