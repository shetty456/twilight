import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../events/domain/calendar_event.dart';
import '../data/monthly_calendar_samples.dart';
import '../domain/calendar_month.dart';
import 'calendar_paper.dart';

const _gridRule = BorderSide(color: CalendarPaper.rule);

class MonthGrid extends StatelessWidget {
  const MonthGrid({
    super.key,
    required this.month,
    required this.today,
    required this.todayCellKey,
    required this.events,
    required this.onOpenDate,
  });

  final CalendarMonth month;
  final DateTime today;
  final Key todayCellKey;
  final List<CalendarEvent> events;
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
        bottom: _gridRule,
        horizontalInside: _gridRule,
        verticalInside: _gridRule,
      ),
      children: [
        for (final (row, weekday) in weekdays.indexed)
          TableRow(
            children: [
              _WeekdayLabel(weekday: weekday, sunday: row == 0),
              for (var week = 0; week < month.weeks; week++)
                _cell(strings, month.dayAt(weekdayRow: row, weekColumn: week)),
            ],
          ),
      ],
    );
  }

  Widget _cell(AppLocalizations strings, int day) {
    if (day < 1 || day > month.days) {
      return const ColoredBox(
        color: CalendarPaper.emptyCell,
        child: SizedBox(height: _DateCell.minimumHeight),
      );
    }

    final date = month.date(day);
    final nextDate = month.date(day + 1);
    final isToday = DateUtils.isSameDay(date, today);
    return _DateCell(
      key: isToday ? todayCellKey : null,
      date: date,
      isToday: isToday,
      observance: fixedObservance(strings, date),
      sample: month.hasSamplePanchanga ? samplePanchanga(strings, day) : null,
      hasEvent: events.any(
        (event) =>
            event.startsAt.isBefore(nextDate) &&
            (event.endsAt.isAfter(date) || !event.startsAt.isBefore(date)),
      ),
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
                fontWeight: FontWeight.w700,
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
    required this.observance,
    required this.sample,
    required this.hasEvent,
    required this.onTap,
  });

  static const minimumHeight = 73.0;

  final DateTime date;
  final bool isToday;
  final String? observance;
  final SamplePanchanga? sample;
  final bool hasEvent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final dates = MaterialLocalizations.of(context);
    final sunday = date.weekday == DateTime.sunday;
    final holiday = observance;
    final panchanga = sample;
    final moonPhase = panchanga?.moonPhase;
    final label = [
      dates.formatFullDate(date),
      if (isToday) strings.today,
      if (holiday != null) '${strings.holiday}: $holiday',
      if (panchanga != null) ...[
        strings.panchangaSampleDay,
        '${strings.tithiLabel}: ${panchanga.tithi}',
        '${strings.nakshatraLabel}: ${panchanga.nakshatra}',
      ],
      if (hasEvent) strings.personalEvent,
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
                padding: const EdgeInsets.fromLTRB(2, 5, 2, 5),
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
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          height: 1.05,
                          letterSpacing: -0.65,
                        ),
                      ),
                    ),
                    if (panchanga != null) ...[
                      const SizedBox(height: 2),
                      _CellCaption(panchanga.tithi),
                      _CellCaption(panchanga.nakshatra),
                    ],
                    if (holiday != null)
                      _CellCaption(
                        holiday,
                        color: CalendarPaper.red,
                        bold: true,
                      ),
                    if (moonPhase != null || hasEvent)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 4,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (moonPhase != null)
                              CalendarMark(
                                kind: moonPhase == SampleMoonPhase.amavasya
                                    ? CalendarMarkKind.amavasya
                                    : CalendarMarkKind.purnima,
                              ),
                            if (hasEvent)
                              const CalendarMark(kind: CalendarMarkKind.event),
                          ],
                        ),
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
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(
      color: color,
      fontSize: 10.5,
      fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
      height: 1.28,
    ),
  );
}

enum CalendarMarkKind { amavasya, purnima, event }

class CalendarMark extends StatelessWidget {
  const CalendarMark({super.key, required this.kind});

  final CalendarMarkKind kind;

  @override
  Widget build(BuildContext context) {
    return switch (kind) {
      CalendarMarkKind.amavasya => const Icon(
        Icons.circle,
        size: 9,
        color: CalendarPaper.ink,
      ),
      CalendarMarkKind.purnima => const Icon(
        Icons.circle_outlined,
        size: 9,
        color: CalendarPaper.ink,
      ),
      CalendarMarkKind.event => const Icon(
        Icons.diamond,
        size: 8,
        color: CalendarPaper.red,
      ),
    };
  }
}
