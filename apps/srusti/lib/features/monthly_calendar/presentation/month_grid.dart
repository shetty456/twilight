import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../panchanga/panchanga_samples.dart';
import '../domain/calendar_month.dart';
import 'calendar_paper.dart';

const _gridRule = BorderSide(color: CalendarPaper.rule);
const _insideRule = BorderSide(color: CalendarPaper.gridRule);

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
    final weekdays = [
      strings.sundayShort,
      strings.mondayShort,
      strings.tuesdayShort,
      strings.wednesdayShort,
      strings.thursdayShort,
      strings.fridayShort,
      strings.saturdayShort,
    ];
    return Table(
      columnWidths: const {0: FlexColumnWidth(0.95)},
      defaultVerticalAlignment: TableCellVerticalAlignment.intrinsicHeight,
      border: const TableBorder(
        top: _gridRule,
        left: _gridRule,
        right: _gridRule,
        bottom: _gridRule,
        horizontalInside: _insideRule,
        verticalInside: _insideRule,
      ),
      children: [
        for (final (row, weekday) in weekdays.indexed)
          TableRow(
            children: [
              _WeekdayLabel(weekday: weekday, sunday: row == 0),
              for (var week = 0; week < month.weeks; week++)
                _cell(month.dayAt(weekdayRow: row, weekColumn: week)),
            ],
          ),
      ],
    );
  }

  Widget _cell(int day) {
    if (day < 1 || day > month.days) {
      return const ColoredBox(
        color: CalendarPaper.emptyCell,
        child: SizedBox(height: _DateCell.minimumHeight),
      );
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
  const _WeekdayLabel({required this.weekday, required this.sunday});

  final String weekday;
  final bool sunday;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: sunday ? CalendarPaper.maroon : CalendarPaper.weekday,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
          child: Semantics(
            header: true,
            child: Text(
              weekday,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 1.35,
                fontWeight: FontWeight.w800,
                color: sunday ? CalendarPaper.sheet : CalendarPaper.maroon,
              ),
            ),
          ),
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

  static const minimumHeight = 73.0;

  final DateTime date;
  final bool isToday;
  final PanchangaDay panchanga;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final dates = MaterialLocalizations.of(context);
    final sunday = date.weekday == DateTime.sunday;
    final holiday = panchanga.observances.firstOrNull;
    final tithi = panchanga.tithi;
    final nakshatra = panchanga.nakshatra;
    final moonPhase = panchanga.moonPhase;
    final label = [
      dates.formatFullDate(date),
      if (isToday) strings.today,
      if (holiday != null) '${strings.holiday}: $holiday',
      if (panchanga.isSample) strings.panchangaSampleDay,
      if (tithi != null) '${strings.tithiLabel}: $tithi',
      if (nakshatra != null) '${strings.nakshatraLabel}: $nakshatra',
    ].join(', ');

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: isToday
            ? CalendarPaper.today
            : sunday
            ? CalendarPaper.sundayCell
            : CalendarPaper.sheet,
        child: Ink(
          decoration: isToday
              ? BoxDecoration(
                  border: Border.all(color: CalendarPaper.todayRule),
                )
              : null,
          child: InkWell(
            // Each printed date cell is itself the navigation target.
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: minimumHeight),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(2, 7, 2, 5),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        dates.formatDecimal(date.day),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: sunday || holiday != null
                              ? CalendarPaper.red
                              : CalendarPaper.ink,
                          fontSize: 31,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                          letterSpacing: -0.65,
                        ),
                      ),
                    ),
                    if (tithi != null || nakshatra != null) ...[
                      const SizedBox(height: 2),
                      if (tithi != null) _CellCaption(tithi),
                      if (nakshatra != null) _CellCaption(nakshatra),
                    ],
                    if (holiday != null)
                      _CellCaption(
                        holiday,
                        color: CalendarPaper.red,
                        bold: true,
                      ),
                    if (moonPhase != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: CalendarMark(phase: moonPhase),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CellCaption extends StatelessWidget {
  const _CellCaption(
    this.text, {
    this.color = CalendarPaper.secondaryInk,
    this.bold = false,
  });

  final String text;
  final Color color;
  final bool bold;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: color,
        fontSize: constraints.maxWidth < 48 ? 10 : 11,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
        height: 1.28,
      ),
    ),
  );
}

class CalendarMark extends StatelessWidget {
  const CalendarMark({super.key, required this.phase});

  final MoonPhase phase;

  @override
  Widget build(BuildContext context) => Icon(
    phase == MoonPhase.amavasya ? Icons.circle : Icons.circle_outlined,
    size: 9,
    color: CalendarPaper.ink,
  );
}
