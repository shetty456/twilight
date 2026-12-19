import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ui/ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/calendar_month.dart';
import 'calendar_paper.dart';

class MonthPicker extends StatefulWidget {
  const MonthPicker({super.key, required this.selected});

  final CalendarMonth selected;

  @override
  State<MonthPicker> createState() => _MonthPickerState();
}

class _MonthPickerState extends State<MonthPicker> {
  late var _year = widget.selected.year;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final dates = MaterialLocalizations.of(context);
    final names = DateFormat.LLLL(Localizations.localeOf(context).toString());

    return Column(
      children: [
        Text(
          strings.chooseMonth,
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            AppIconButton(
              icon: Icons.chevron_left,
              tooltip: strings.previousYear,
              size: 48,
              onPressed: _year > 1 ? () => setState(() => _year--) : null,
            ),
            Expanded(
              child: Text(
                dates.formatYear(DateTime(_year)),
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(color: CalendarPaper.maroon),
              ),
            ),
            AppIconButton(
              icon: Icons.chevron_right,
              tooltip: strings.nextYear,
              size: 48,
              onPressed: _year < CalendarMonth.lastYear
                  ? () => setState(() => _year++)
                  : null,
            ),
          ],
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = AppSpacing.sm;
            final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
            final width = largeText
                ? constraints.maxWidth
                : (constraints.maxWidth - gap) / 2;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (
                  var month = 1;
                  month <= CalendarMonth.monthsPerYear;
                  month++
                )
                  SizedBox(
                    width: width,
                    child: AppButton(
                      label: names.format(DateTime(_year, month)),
                      variant:
                          _year == widget.selected.year &&
                              month == widget.selected.month
                          ? AppButtonVariant.primary
                          : AppButtonVariant.secondary,
                      onPressed: () => Navigator.of(
                        context,
                      ).pop(CalendarMonth(_year, month)),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
