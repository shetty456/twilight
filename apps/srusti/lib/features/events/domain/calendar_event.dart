class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.title,
    required this.startsAt,
    required this.endsAt,
    this.isAllDay = false,
  });

  final String id;
  final String title;
  final DateTime startsAt;
  final DateTime endsAt;
  final bool isAllDay;

  /// All-day endpoints are civil dates and the end date is exclusive.
  /// Timed endpoints are instants and are checked against local midnight.
  bool occursOn(DateTime date) {
    final startOfDay = DateTime(date.year, date.month, date.day);
    final nextDay = DateTime(date.year, date.month, date.day + 1);
    final start = isAllDay ? _civilDate(startsAt) : startsAt;
    final end = isAllDay ? _civilDate(endsAt) : endsAt;
    return start.isBefore(nextDay) &&
        (end.isAfter(startOfDay) || !start.isBefore(startOfDay));
  }

  static DateTime _civilDate(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
