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
    required this.panchanga,
    required this.onOpenDate,
  });

  final CalendarMonth month;
  final DateTime today;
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
    final textScaler = MediaQuery.textScalerOf(context);
    final minimumRowHeight =
        textScaler.scale(_DateCell.numberSize) * _DateCell.numberLineHeight +
        _DateCell.captionHeight(textScaler) +
        12;

    return LayoutBuilder(
      builder: (context, constraints) {
        final fittedRowHeight =
            constraints.maxHeight / CalendarMonth.daysPerWeek;
        final rowHeight = math.max(minimumRowHeight, fittedRowHeight);
        final grid = AppCard(
          padding: EdgeInsets.zero,
          child: Table(
            columnWidths: const {0: FlexColumnWidth(0.96)},
            border: _monthTableBorder(scheme),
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
    required this.date,
    required this.isToday,
    required this.panchanga,
    required this.onTap,
  });

  static const numberSize = 26.0;
  static const numberLineHeight = 1.1;
  static const _captionSize = 6.0;
  static const _captionLineHeight = 1.15;

  static double captionHeight(TextScaler scaler) =>
      (scaler.scale(_captionSize) * _captionLineHeight * 2).ceilToDouble() + 1;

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
    final observances = panchanga.observances;
    final hasHoliday = observances.isNotEmpty;
    final phaseLabel = switch (panchanga.moonPhase) {
      MoonPhase.amavasya => strings.amavasya,
      MoonPhase.purnima => strings.purnima,
      null => null,
    };
    final phaseIcon = switch (panchanga.moonPhase) {
      MoonPhase.amavasya => Icons.circle,
      MoonPhase.purnima => Icons.circle_outlined,
      null => null,
    };
    final captions = [
      for (final observance in observances)
        (label: observance, color: scheme.primary, icon: null),
      if (phaseLabel != null)
        (label: phaseLabel, color: scheme.onSurfaceVariant, icon: phaseIcon),
      if (!hasHoliday && phaseLabel == null) ...[
        if (panchanga.tithi case final tithi?)
          (label: tithi, color: scheme.onSurfaceVariant, icon: null),
        if (panchanga.nakshatra case final nakshatra?)
          (label: nakshatra, color: scheme.onSurfaceVariant, icon: null),
      ],
    ].take(2).toList();
    final label = [
      dates.formatFullDate(date),
      if (isToday) strings.today,
      for (final observance in observances) '${strings.holiday}: $observance',
      if (panchanga.isSample) strings.panchangaSampleDay,
      if (panchanga.tithi case final tithi?) '${strings.tithiLabel}: $tithi',
      if (panchanga.nakshatra case final nakshatra?)
        '${strings.nakshatraLabel}: $nakshatra',
    ].join(', ');
    final numberColor = isToday
        ? scheme.onPrimary
        : sunday || hasHoliday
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
                padding: const EdgeInsets.fromLTRB(2, 5, 2, 0),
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
                        vertical: 2,
                      ),
                      child: Text(
                        dates.formatDecimal(date.day),
                        style: TextStyle(
                          color: numberColor,
                          fontFamily: AppFonts.googleSansFlex,
                          fontFamilyFallback: const ['NotoSansKannada'],
                          fontFeatures: const [FontFeature.tabularFigures()],
                          fontSize: numberSize,
                          fontWeight: FontWeight.w700,
                          height: numberLineHeight,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: captionHeight(MediaQuery.textScalerOf(context)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(
                    children: [
                      for (final caption in captions)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (caption.icon case final icon?) ...[
                              Icon(icon, size: 6, color: caption.color),
                              const SizedBox(width: 2),
                            ],
                            Flexible(
                              child: Text(
                                caption.label,
                                textAlign: TextAlign.center,
                                maxLines: captions.length == 1 ? 2 : 1,
                                overflow: TextOverflow.ellipsis,
                                textHeightBehavior: const TextHeightBehavior(
                                  applyHeightToLastDescent: false,
                                ),
                                style: TextStyle(
                                  color: caption.color,
                                  fontSize: _captionSize,
                                  height: _captionLineHeight,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A compact month with the same weekday rows and week columns as home.
class MonthPreview extends StatelessWidget {
  const MonthPreview({super.key, required this.month, required this.today});

  final CalendarMonth month;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dates = MaterialLocalizations.of(context);
    final weekdays = dates.narrowWeekdays;

    return LayoutBuilder(
      builder: (context, constraints) {
        final rowHeight = constraints.maxHeight / CalendarMonth.daysPerWeek;
        return Table(
          columnWidths: const {0: FlexColumnWidth(0.96)},
          border: _monthTableBorder(scheme),
          children: [
            for (var row = 0; row < CalendarMonth.daysPerWeek; row++)
              TableRow(
                children: [
                  _label(
                    weekdays[row],
                    rowHeight,
                    row == 0
                        ? scheme.primaryContainer
                        : scheme.surfaceContainerLow,
                    row == 0
                        ? scheme.onPrimaryContainer
                        : scheme.onSurfaceVariant,
                  ),
                  for (var week = 0; week < month.weeks; week++)
                    _day(row, week, rowHeight, scheme, dates),
                ],
              ),
          ],
        );
      },
    );
  }

  Widget _day(
    int row,
    int week,
    double height,
    ColorScheme scheme,
    MaterialLocalizations dates,
  ) {
    final day = month.dayAt(weekdayRow: row, weekColumn: week);
    if (day < 1 || day > month.days) {
      return ColoredBox(
        color: scheme.surfaceContainerLow,
        child: SizedBox(height: height),
      );
    }
    final isToday = DateUtils.isSameDay(month.date(day), today);
    return _label(
      dates.formatDecimal(day),
      height,
      isToday ? scheme.primary : scheme.surface,
      isToday
          ? scheme.onPrimary
          : row == 0
          ? scheme.primary
          : scheme.onSurface,
    );
  }

  Widget _label(
    String label,
    double height,
    Color background,
    Color foreground,
  ) {
    return ColoredBox(
      color: background,
      child: SizedBox(
        height: height,
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                color: foreground,
                fontFamily: AppFonts.googleSansFlex,
                fontFamilyFallback: const ['NotoSansKannada'],
                fontSize: 11,
                fontWeight: FontWeight.w600,
                height: 1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

TableBorder _monthTableBorder(ColorScheme scheme) => TableBorder(
  horizontalInside: BorderSide(
    color: scheme.outlineVariant.withValues(alpha: 0.55),
  ),
  verticalInside: BorderSide(
    color: scheme.outlineVariant.withValues(alpha: 0.34),
  ),
);
