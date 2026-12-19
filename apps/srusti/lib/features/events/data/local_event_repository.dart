import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/calendar_event.dart';
import '../domain/event_repository.dart';

final class LocalEventRepository implements EventRepository {
  LocalEventRepository(this._preferences);

  static const _keyPrefix = 'dinachari.events.v1.';
  final SharedPreferencesAsync _preferences;

  @override
  Future<List<CalendarEvent>> listEvents() async {
    final entries = await _preferences.getAll();
    final events = [
      for (final entry in entries.entries)
        if (entry.key.startsWith(_keyPrefix))
          _decode(
            entry.key.substring(_keyPrefix.length),
            entry.value as String,
          ),
    ];
    return events..sort((a, b) => a.startsAt.compareTo(b.startsAt));
  }

  @override
  Future<void> saveEvent(CalendarEvent event) {
    return _preferences.setString(
      '$_keyPrefix${event.id}',
      jsonEncode({
        'title': event.title,
        'startsAt': event.startsAt.toUtc().toIso8601String(),
        'endsAt': event.endsAt.toUtc().toIso8601String(),
      }),
    );
  }

  CalendarEvent _decode(String id, String value) {
    final json = jsonDecode(value) as Map<String, dynamic>;
    return CalendarEvent(
      id: id,
      title: json['title'] as String,
      startsAt: DateTime.parse(json['startsAt'] as String),
      endsAt: DateTime.parse(json['endsAt'] as String),
    );
  }
}
