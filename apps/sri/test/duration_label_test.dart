import 'package:flutter_test/flutter_test.dart';
import 'package:sri/tracker/today_page.dart';

void main() {
  test('formats an elapsed duration for the timer', () {
    expect(durationLabel(0), '00:00');
    expect(durationLabel(125), '02:05');
  });
}
