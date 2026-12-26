import 'package:backoffice/text/labels.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Formatiranje trajanja', () {
    expect(formatDuration(const Duration(minutes: 45)), '45 min');
    expect(formatDuration(const Duration(hours: 2)), '2 h');
    expect(formatDuration(const Duration(minutes: 90)), '1 h 30 min');
  });

  test('Naziv akcije zavisi od trenutnog statusa', () {
    expect(
      actionLabel(ReservationStatus.pending, ReservationStatus.confirmed),
      'Potvrdi',
    );
    expect(
      actionLabel(ReservationStatus.pending, ReservationStatus.cancelled),
      'Odbij',
    );
    expect(
      actionLabel(ReservationStatus.confirmed, ReservationStatus.cancelled),
      'Otkaži',
    );
  });
}
