class CalendarMonth {
  const CalendarMonth(this.year, this.month);

  factory CalendarMonth.fromDate(DateTime date) =>
      CalendarMonth(date.year, date.month);

  factory CalendarMonth.fromIndex(int index) =>
      CalendarMonth(index ~/ monthsPerYear + 1, index % monthsPerYear + 1);

  static const monthsPerYear = 12;
  static const daysPerWeek = 7;
  static const lastYear = 9999;
  static const count = lastYear * monthsPerYear;

  final int year;
  final int month;

  int get index => (year - 1) * monthsPerYear + month - 1;
  DateTime date(int day) => DateTime(year, month, day);
  int get firstColumn => date(1).weekday % daysPerWeek;
  int get days => DateTime(year, month + 1, 0).day;

  int get weeks => firstColumn + days > 5 * daysPerWeek ? 6 : 5;
  bool get hasSamplePanchanga => year == 2026 || year == 2027;
}
