import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/calendar_event.dart';

class EventEditorPage extends StatelessWidget {
  const EventEditorPage({super.key, required this.date, this.event});

  final DateTime date;
  final CalendarEvent? event;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final eventDate = event?.startsAt.toLocal() ?? date;

    return Scaffold(
      appBar: AppBar(
        title: Text(event == null ? strings.createEvent : strings.editEvent),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(
              MaterialLocalizations.of(context).formatFullDate(eventDate),
              style: Theme.of(context).textTheme.displayMedium,
            ),
            if (event case final existingEvent?)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.md),
                child: Text(existingEvent.title),
              ),
          ],
        ),
      ),
    );
  }
}
