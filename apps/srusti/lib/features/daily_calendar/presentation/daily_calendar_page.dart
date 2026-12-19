import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

import '../../../l10n/generated/app_localizations.dart';

class DailyCalendarPage extends StatelessWidget {
  const DailyCalendarPage({
    super.key,
    required this.date,
    required this.onCreateEvent,
  });

  final DateTime date;
  final VoidCallback onCreateEvent;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(strings.dailyCalendar)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(
              MaterialLocalizations.of(context).formatFullDate(date),
              style: Theme.of(context).textTheme.displayMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(
                label: strings.createEvent,
                onPressed: onCreateEvent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
