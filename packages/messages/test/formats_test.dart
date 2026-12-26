import 'package:domain/domain.dart';
import 'package:messages/messages.dart';
import 'package:test/test.dart';

void main() {
  test('datum i vreme imaju vodeće nule', () {
    final start = DateTime(2026, 3, 5, 9);
    final end = DateTime(2026, 3, 5, 10, 30);

    expect(formatDate(start), '05.03.2026.');
    expect(formatClock(start), '09:00');
    expect(formatTimeRange(start, end), '09:00 - 10:30');
  });

  test('cena razdvaja hiljade tačkom', () {
    expect(formatPrice(0), '0 RSD');
    expect(formatPrice(500), '500 RSD');
    expect(formatPrice(3000), '3.000 RSD');
    expect(formatPrice(1250000), '1.250.000 RSD');
  });

  test('svaki sport ima svoj naziv', () {
    expect(sportLabel(SportType.basketball), 'Košarka');
    expect(SportType.values.map(sportLabel).toSet(), hasLength(SportType.values.length));
  });
}
