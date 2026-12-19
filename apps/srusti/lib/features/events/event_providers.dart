import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/local_event_repository.dart';
import 'domain/event_repository.dart';

final eventRepositoryProvider = Provider<EventRepository>(
  (ref) => LocalEventRepository(SharedPreferencesAsync()),
);
