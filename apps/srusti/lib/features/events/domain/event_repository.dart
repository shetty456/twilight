import 'calendar_event.dart';

abstract interface class EventRepository {
  Future<List<CalendarEvent>> listEvents();

  /// Inserts an event or replaces the existing event with the same ID.
  Future<void> saveEvent(CalendarEvent event);
}
