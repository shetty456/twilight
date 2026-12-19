import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/daily_calendar/presentation/daily_calendar_page.dart';
import '../features/events/presentation/event_editor_page.dart';
import '../features/monthly_calendar/presentation/monthly_calendar_page.dart';
import '../l10n/generated/app_localizations.dart';
import 'dinachari_theme.dart';

final deviceClockProvider = Provider<DateTime Function()>(
  (ref) => DateTime.now,
);

class DinachariApp extends StatelessWidget {
  const DinachariApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: DinachariTheme.light,
      darkTheme: DinachariTheme.dark,
      debugShowCheckedModeBanner: false,
      home: Consumer(
        builder: (context, ref, child) {
          final today = DateUtils.dateOnly(ref.watch(deviceClockProvider)());
          return Theme(
            // The printed-paper palette stays legible in either device theme.
            data: DinachariTheme.light,
            child: MonthlyCalendarPage(
              today: today,
              onOpenDate: (date) => _openDay(context, date),
            ),
          );
        },
      ),
    );
  }

  void _openDay(BuildContext context, DateTime date) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => Theme(
          // Keep the daily sheet on the shared white surface in either mode.
          data: DinachariTheme.light,
          child: DailyCalendarPage(
            date: date,
            onCreateEvent: (selectedDate) => _openEditor(context, selectedDate),
          ),
        ),
      ),
    );
  }

  void _openEditor(BuildContext context, DateTime date) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (context) => EventEditorPage(date: date)),
    );
  }
}
