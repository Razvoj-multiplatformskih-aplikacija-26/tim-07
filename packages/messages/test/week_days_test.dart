import 'package:domain/domain.dart';
import 'package:messages/messages.dart';
import 'package:test/test.dart';

void main() {
  test('every day has its own label', () {
    expect(weekDayLabel(WeekDay.monday), 'Ponedeljak');
    expect(weekDayLabel(WeekDay.sunday), 'Nedelja');
    expect(WeekDay.values.map(weekDayLabel).toSet(), hasLength(7));
  });

  test('time of day has two digits for hours and minutes', () {
    expect(formatTimeOfDay(const TimeOfDay(hour: 8, minute: 5)), '08:05');
    expect(formatTimeOfDay(const TimeOfDay(hour: 23, minute: 0)), '23:00');
  });
}
