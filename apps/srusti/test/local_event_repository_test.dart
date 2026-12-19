import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:srusti/features/events/domain/calendar_event.dart';
import 'package:srusti/features/events/event_providers.dart';

void main() {
  test('persists separate records and updates an event by ID', () async {
    final originalPlatform = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({'unrelated.preference': true});
    addTearDown(
      () => SharedPreferencesAsyncPlatform.instance = originalPlatform,
    );

    final firstApp = ProviderContainer();
    addTearDown(firstApp.dispose);
    final repository = firstApp.read(eventRepositoryProvider);
    expect(await repository.listEvents(), isEmpty);

    final morning = DateTime(2027, 1, 15, 9);
    final afternoon = DateTime(2027, 1, 15, 14);
    await Future.wait([
      repository.saveEvent(
        CalendarEvent(
          id: 'afternoon',
          title: 'ಊಟ',
          startsAt: afternoon,
          endsAt: afternoon.add(const Duration(hours: 1)),
        ),
      ),
      repository.saveEvent(
        CalendarEvent(
          id: 'morning',
          title: 'ಸಭೆ',
          startsAt: morning,
          endsAt: morning.add(const Duration(hours: 1)),
        ),
      ),
    ]);

    final secondApp = ProviderContainer();
    addTearDown(secondApp.dispose);
    final reopened = secondApp.read(eventRepositoryProvider);
    final events = await reopened.listEvents();
    expect(events.map((event) => event.id), ['morning', 'afternoon']);
    expect(events.first.title, 'ಸಭೆ');
    expect(events.first.isAllDay, isFalse);
    expect(events.first.startsAt, morning.toUtc());
    expect(events.first.endsAt, morning.add(const Duration(hours: 1)).toUtc());

    await reopened.saveEvent(
      CalendarEvent(
        id: 'morning',
        title: 'ತಂಡದ ಸಭೆ',
        startsAt: morning,
        endsAt: morning.add(const Duration(minutes: 30)),
      ),
    );
    expect((await reopened.listEvents()).map((event) => event.title), [
      'ತಂಡದ ಸಭೆ',
      'ಊಟ',
    ]);
  });

  test('round trips all-day civil dates with an exclusive end day', () async {
    final originalPlatform = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(
      () => SharedPreferencesAsyncPlatform.instance = originalPlatform,
    );

    final container = ProviderContainer();
    addTearDown(container.dispose);
    final repository = container.read(eventRepositoryProvider);
    await repository.saveEvent(
      CalendarEvent(
        id: 'all-day',
        title: 'ಪ್ರವಾಸ',
        startsAt: DateTime(2027, 1, 15),
        endsAt: DateTime(2027, 1, 17),
        isAllDay: true,
      ),
    );

    final stored = (await repository.listEvents()).single;
    expect(stored.isAllDay, isTrue);
    expect(stored.startsAt, DateTime.utc(2027, 1, 15));
    expect(stored.occursOn(DateTime(2027, 1, 14)), isFalse);
    expect(stored.occursOn(DateTime(2027, 1, 15)), isTrue);
    expect(stored.occursOn(DateTime(2027, 1, 16)), isTrue);
    expect(stored.occursOn(DateTime(2027, 1, 17)), isFalse);
  });
}
