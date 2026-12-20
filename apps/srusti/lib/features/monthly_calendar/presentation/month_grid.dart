import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ui/ui.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../panchanga/panchanga_samples.dart';
import '../domain/calendar_month.dart';

class MonthGrid extends StatelessWidget {
  const MonthGrid({
    super.key,
    required this.month,
    required this.today,
    required this.todayCellKey,
    required this.panchanga,
    required this.onOpenDate,
  });

  final CalendarMonth month;
  final DateTime today;
  final Key todayCellKey;
  final PanchangaSamples panchanga;
  final ValueChanged<DateTime> onOpenDate;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final scheme = Theme.of(context).colorScheme;
    final weekdays = [
      strings.sundayShort,
      strings.mondayShort,
      strings.tuesdayShort,
      strings.wednesdayShort,
      strings.thursdayShort,
      strings.fridayShort,
      strings.saturdayShort,
    ];
    final englishWeekdays = DateFormat.E('en').dateSymbols.SHORTWEEKDAYS;
    final minimumRowHeight = math.max(
      48.0,
      MediaQuery.textScalerOf(context).scale(44) + AppSpacing.sm,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final fittedRowHeight =
            constraints.maxHeight / CalendarMonth.daysPerWeek;
        final rowHeight = math.max(minimumRowHeight, fittedRowHeight);
        final grid = AppCard(
          padding: EdgeInsets.zero,
          child: Table(
            columnWidths: const {0: FlexColumnWidth(0.96)},
            border: TableBorder(
              horizontalInside: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.55),
              ),
              verticalInside: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.34),
              ),
            ),
            children: [
              for (final (row, weekday) in weekdays.indexed)
                TableRow(
                  children: [
                    SizedBox(
                      height: rowHeight,
                      child: _WeekdayLabel(
                        kannada: weekday,
                        english: englishWeekdays[row].toUpperCase(),
                        sunday: row == 0,
                      ),
                    ),
                    for (var week = 0; week < month.weeks; week++)
                      SizedBox(
                        height: rowHeight,
                        child: _cell(
                          month.dayAt(weekdayRow: row, weekColumn: week),
                          scheme,
                        ),
                      ),
                  ],
                ),
            ],
          ),
        );
        // Short windows and larger type can scroll without shrinking the dates.
        return rowHeight > fittedRowHeight
            ? SingleChildScrollView(
                key: PageStorageKey(month.index),
                child: grid,
              )
            : grid;
      },
    );
  }

  Widget _cell(int day, ColorScheme scheme) {
    if (day < 1 || day > month.days) {
      return ColoredBox(color: scheme.surfaceContainerLow);
    }
    final date = month.date(day);
    final isToday = DateUtils.isSameDay(date, today);
    return _DateCell(
      key: isToday ? todayCellKey : null,
      date: date,
      isToday: isToday,
      panchanga: panchanga.forDate(date),
      onTap: () => onOpenDate(date),
    );
  }
}

class _WeekdayLabel extends StatelessWidget {
  const _WeekdayLabel({
    required this.kannada,
    required this.english,
    required this.sunday,
  });

  final String kannada;
  final String english;
  final bool sunday;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: sunday
          ? scheme.primaryContainer.withValues(alpha: 0.6)
          : scheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Semantics(
              header: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  kannada,
                  style: TextStyle(
                    color: sunday
                        ? scheme.onPrimaryContainer
                        : scheme.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.45,
                  ),
                ),
              ),
            ),
            ExcludeSemantics(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  english,
                  style: TextStyle(
                    color: sunday
                        ? scheme.onPrimaryContainer
                        : scheme.onSurfaceVariant,
                    fontFamily: AppFonts.googleSansFlex,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                    height: 1.25,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DateCell extends StatelessWidget {
  const _DateCell({
    super.key,
    required this.date,
    required this.isToday,
    required this.panchanga,
    required this.onTap,
  });

  final DateTime date;
  final bool isToday;
  final PanchangaDay panchanga;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final dates = MaterialLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final sunday = date.weekday == DateTime.sunday;
    final holiday = panchanga.observances.firstOrNull;
    final phase = panchanga.moonPhase;
    final label = [
      dates.formatFullDate(date),
      if (isToday) strings.today,
      if (holiday != null) '${strings.holiday}: $holiday',
      if (panchanga.isSample) strings.panchangaSampleDay,
      if (panchanga.tithi case final tithi?) '${strings.tithiLabel}: $tithi',
      if (panchanga.nakshatra case final nakshatra?)
        '${strings.nakshatraLabel}: $nakshatra',
    ].join(', ');
    final numberColor = isToday
        ? scheme.onPrimary
        : sunday || holiday != null
        ? scheme.primary
        : scheme.onSurface;

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: sunday ? scheme.surfaceContainerLowest : scheme.surface,
        child: InkWell(
          // The full day cell is the calendar-specific tap target.
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: isToday ? scheme.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 3,
                      ),
                      child: Text(
                        dates.formatDecimal(date.day),
                        style: TextStyle(
                          color: numberColor,
                          fontFamily: AppFonts.googleSansFlex,
                          fontFamilyFallback: const ['NotoSansKannada'],
                          fontFeatures: const [FontFeature.tabularFigures()],
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 9,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (holiday != null)
                      Icon(Icons.diamond, size: 7, color: scheme.primary),
                    if (holiday != null && phase != null)
                      const SizedBox(width: AppSpacing.xs),
                    if (phase != null)
                      Icon(
                        phase == MoonPhase.amavasya
                            ? Icons.circle
                            : Icons.circle_outlined,
                        size: 7,
                        color: scheme.onSurfaceVariant,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
