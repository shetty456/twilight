import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/local_event_repository.dart';
import 'domain/calendar_event.dart';
import 'domain/event_repository.dart';

final eventRepositoryProvider = Provider<EventRepository>(
  (ref) => LocalEventRepository(SharedPreferencesAsync()),
);

final personalEventsProvider = FutureProvider.autoDispose<List<CalendarEvent>>(
  (ref) => ref.watch(eventRepositoryProvider).listEvents(),
);
