import 'package:flutter_test/flutter_test.dart';
import 'package:sri/tracker/today_page.dart';

void main() {
  test('formats an elapsed duration for the timer', () {
    expect(durationLabel(0), '00:00');
    expect(durationLabel(125), '02:05');
  });

  test('counts locked-screen time and caps long sessions', () {
    final started = DateTime.utc(2026, 1, 1, 10);
    expect(
      cappedSessionSeconds(
        started,
        started.add(const Duration(minutes: 12)),
        5400,
      ),
      720,
    );
    expect(
      cappedSessionSeconds(
        started,
        started.add(const Duration(hours: 3)),
        5400,
      ),
      5400,
    );
    expect(
      cappedSessionSeconds(
        started,
        started.add(const Duration(hours: 3)),
        null,
      ),
      10800,
    );
  });
}
