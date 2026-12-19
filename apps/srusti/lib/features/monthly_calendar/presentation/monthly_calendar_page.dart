import 'package:flutter/material.dart';
import 'package:ui/ui.dart';

import '../../../l10n/generated/app_localizations.dart';

class MonthlyCalendarPage extends StatelessWidget {
  const MonthlyCalendarPage({
    super.key,
    required this.today,
    required this.onOpenToday,
  });

  final DateTime today;
  final VoidCallback onOpenToday;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(title: Text(strings.appTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Text(
              MaterialLocalizations.of(context).formatMonthYear(today),
              style: Theme.of(context).textTheme.displayMedium,
            ),
            const SizedBox(height: AppSpacing.lg),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton(
                label: strings.openToday,
                onPressed: onOpenToday,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
