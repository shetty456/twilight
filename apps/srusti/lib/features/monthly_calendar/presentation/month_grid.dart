import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../../panchanga/panchanga_samples.dart';
import '../domain/calendar_month.dart';
import 'calendar_paper.dart';

const _edge = BorderSide(color: CalendarPaper.rule);
const _grid = BorderSide(color: CalendarPaper.gridRule);
// Fixed examples for the printed weekday rail. They are not computed timings.
const _weekdaySampleTimes = [
  '16:30–18:00',
  '07:30–09:00',
  '15:00–16:30',
  '12:00–13:30',
  '13:30–15:00',
  '10:30–12:00',
  '09:00–10:30',
];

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
    final englishWeekdays = DateFormat.EEEE('en').dateSymbols.WEEKDAYS;
    final showSamples = panchanga.hasSamplesInMonth(month.date(1));
    final calendar = Table(
      columnWidths: const {0: FlexColumnWidth(0.63)},
      defaultVerticalAlignment: TableCellVerticalAlignment.intrinsicHeight,
      border: const TableBorder(
        top: _edge,
        left: _edge,
        right: _edge,
        bottom: _edge,
        verticalInside: _grid,
        horizontalInside: _grid,
      ),
      children: [
        for (final (row, weekday) in weekdays.indexed)
          TableRow(
            children: [
              _WeekdayLabel(
                weekday: weekday,
                english: englishWeekdays[row].toUpperCase(),
                color: CalendarPaper.weekdays[row],
                sampleTime: showSamples ? _weekdaySampleTimes[row] : null,
              ),
              for (var week = 0; week < month.weeks; week++)
                _cell(month.dayAt(weekdayRow: row, weekColumn: week)),
            ],
          ),
      ],
    );
    if (!showSamples) return calendar;
    final sample = panchanga.forDate(month.date(1));

    return LayoutBuilder(
      builder: (context, constraints) {
        if (MediaQuery.textScalerOf(context).scale(10) > 14) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              calendar,
              _NotesRail(stacked: true, example: sample),
            ],
          );
        }
        final railWidth = constraints.maxWidth * 0.151;
        return Stack(
          children: [
            Padding(
              padding: EdgeInsets.only(right: railWidth),
              child: calendar,
            ),
            Positioned(
              top: 0,
              bottom: 0,
              right: 0,
              width: railWidth,
              child: _NotesRail(stacked: false, example: sample),
            ),
          ],
        );
      },
    );
  }

  Widget _cell(int day) {
    if (day < 1 || day > month.days) {
      return const ColoredBox(
        color: CalendarPaper.emptyCell,
        child: SizedBox(
          height: _DateCell.minimumHeight,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              Divider(
                height: 1,
                color: CalendarPaper.gridRule,
                indent: 2,
                endIndent: 2,
              ),
              Divider(
                height: 1,
                color: CalendarPaper.gridRule,
                indent: 2,
                endIndent: 2,
              ),
              Divider(
                height: 1,
                color: CalendarPaper.gridRule,
                indent: 2,
                endIndent: 2,
              ),
            ],
          ),
        ),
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
  const _WeekdayLabel({
    required this.weekday,
    required this.english,
    required this.color,
    required this.sampleTime,
  });

  final String weekday;
  final String english;
  final Color color;
  final String? sampleTime;

  @override
  Widget build(BuildContext context) {
    final title = Text(
      weekday,
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: CalendarPaper.sheet,
        fontFamily: CalendarPaper.displayFont,
        fontSize: 20,
        height: 1.25,
        fontWeight: FontWeight.w900,
      ),
    );
    final enlargeText = MediaQuery.textScalerOf(context).scale(10) > 14;
    final time = sampleTime;
    final strings = AppLocalizations.of(context)!;
    return ColoredBox(
      color: color,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              header: true,
              child: enlargeText
                  ? title
                  : FittedBox(fit: BoxFit.scaleDown, child: title),
            ),
            if (time != null)
              Semantics(
                label: '${strings.panchangaSampleDay}: $time',
                excludeSemantics: true,
                child: _RailCaption(time, size: 7),
              ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 3),
              child: Divider(height: 1, color: CalendarPaper.gold),
            ),
            ExcludeSemantics(child: _RailCaption(english, size: 10)),
          ],
        ),
      ),
    );
  }
}

class _RailCaption extends StatelessWidget {
  const _RailCaption(this.text, {required this.size});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      text,
      style: TextStyle(
        color: CalendarPaper.sheet,
        fontFamily: CalendarPaper.condensedFont,
        fontSize: size,
        fontWeight: FontWeight.w900,
        height: 1.2,
      ),
    ),
  );
}

class _DateCell extends StatelessWidget {
  const _DateCell({
    super.key,
    required this.date,
    required this.isToday,
    required this.panchanga,
    required this.onTap,
  });

  static const minimumHeight = 86.0;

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
    final phase = panchanga.moonPhase;
    final sunrise = panchanga.sunrise;
    final sunset = panchanga.sunset;
    final label = [
      dates.formatFullDate(date),
      if (isToday) strings.today,
      if (holiday != null) '${strings.holiday}: $holiday',
      if (panchanga.isSample) strings.panchangaSampleDay,
      if (tithi != null) '${strings.tithiLabel}: $tithi',
      if (nakshatra != null) '${strings.nakshatraLabel}: $nakshatra',
      if (sunrise != null) '${strings.sunrise}: $sunrise',
      if (sunset != null) '${strings.sunset}: $sunset',
      if (panchanga.paksha case final paksha?) paksha,
      if (panchanga.yoga case final yoga?) '${strings.yoga}: $yoga',
      if (panchanga.karana case final karana?) '${strings.karana}: $karana',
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
            // The printed date cell is the navigation target.
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: minimumHeight),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(3, 2, 2, 4),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final narrow = constraints.maxWidth < 45;
                    final inlineTimes =
                        !narrow &&
                        MediaQuery.textScalerOf(context).scale(10) <= 13;
                    final times = [
                      if (sunrise != null) sunrise,
                      if (sunset != null) sunset,
                    ];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  dates.formatDecimal(date.day),
                                  style: TextStyle(
                                    color: sunday || holiday != null
                                        ? CalendarPaper.red
                                        : CalendarPaper.ink,
                                    fontFamily: CalendarPaper.condensedFont,
                                    fontSize: narrow
                                        ? 34
                                        : constraints.maxWidth >= 72
                                        ? 46
                                        : 39,
                                    fontWeight: FontWeight.w900,
                                    height: 0.98,
                                  ),
                                ),
                              ),
                            ),
                            if (inlineTimes && times.isNotEmpty) ...[
                              const SizedBox(width: 2),
                              Expanded(
                                child: Text(
                                  times.join('\n'),
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    color: CalendarPaper.blue,
                                    fontSize: 6.8,
                                    height: 1.2,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (!inlineTimes && times.isNotEmpty)
                          _CellCaption(
                            times.join(' · '),
                            color: CalendarPaper.blue,
                          ),
                        if (holiday != null)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                date.month == 12
                                    ? Icons.park
                                    : Icons.flag_rounded,
                                size: 8,
                                color: CalendarPaper.red,
                              ),
                              const SizedBox(width: 2),
                              Expanded(
                                child: _CellCaption(
                                  holiday,
                                  color: CalendarPaper.red,
                                  bold: true,
                                ),
                              ),
                            ],
                          ),
                        if (tithi != null)
                          _CellCaption(
                            '${strings.tithiLabel} · $tithi',
                            bold: true,
                          ),
                        if (nakshatra != null)
                          _CellCaption(
                            '${strings.nakshatraLabel} · $nakshatra',
                          ),
                        if (panchanga.paksha case final paksha?)
                          _CellCaption(paksha, color: CalendarPaper.violet),
                        if ((panchanga.yoga, panchanga.karana) case (
                          final yoga?,
                          final karana?,
                        ))
                          _CellCaption(
                            '${strings.yoga} $yoga · ${strings.karana} $karana',
                            color: CalendarPaper.blue,
                          ),
                        if (phase != null)
                          Align(
                            alignment: Alignment.centerRight,
                            child: CalendarMark(phase: phase),
                          ),
                      ],
                    );
                  },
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
    style: TextStyle(
      color: color,
      fontSize: 7.2,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      height: 1.28,
    ),
  );
}

class _NotesRail extends StatelessWidget {
  const _NotesRail({required this.stacked, required this.example});

  final bool stacked;
  final PanchangaDay example;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final notes = _NotesPanel(
      title: strings.printedNotesTitle,
      body: [
        strings.printedNotesBody,
        if (example.tithi case final tithi?) '${strings.tithiLabel} · $tithi',
        if (example.nakshatra case final nakshatra?)
          '${strings.nakshatraLabel} · $nakshatra',
        if (example.paksha case final paksha?) '${strings.paksha} · $paksha',
        if (example.yoga case final yoga?) '${strings.yoga} · $yoga',
        if (example.karana case final karana?) '${strings.karana} · $karana',
      ].join('\n\n'),
    );
    final key = _NotesPanel(
      title: strings.printedKeyTitle,
      body: [
        strings.printedKeyBody,
        if (example.sunrise case final time?) '${strings.sunrise} · $time',
        if (example.sunset case final time?) '${strings.sunset} · $time',
        strings.panchangaSampleNotice,
      ].join('\n\n'),
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: CalendarPaper.sidebar,
        border: Border(top: _edge, right: _edge, bottom: _edge),
      ),
      child: stacked
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [notes, key],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: notes),
                Expanded(child: key),
              ],
            ),
    );
  }
}

class _NotesPanel extends StatelessWidget {
  const _NotesPanel({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      ColoredBox(
        color: CalendarPaper.red,
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: Text(
            title,
            style: const TextStyle(
              color: CalendarPaper.sheet,
              fontWeight: FontWeight.w800,
              fontSize: 8,
              height: 1.25,
            ),
          ),
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(4),
        child: Text(
          body,
          style: const TextStyle(
            color: CalendarPaper.ink,
            fontSize: 7,
            height: 1.4,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ],
  );
}

class CalendarMark extends StatelessWidget {
  const CalendarMark({super.key, required this.phase});

  final MoonPhase phase;

  @override
  Widget build(BuildContext context) => Icon(
    phase == MoonPhase.amavasya ? Icons.circle : Icons.circle_outlined,
    size: 8,
    color: CalendarPaper.ink,
  );
}
