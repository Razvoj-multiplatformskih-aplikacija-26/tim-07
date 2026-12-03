import 'package:domain/domain.dart';
import 'package:test/test.dart';

void main() {
  const pending = ReservationStatus.pending;
  const confirmed = ReservationStatus.confirmed;
  const cancelled = ReservationStatus.cancelled;
  const completed = ReservationStatus.completed;

  test('izmena nad stanjem koje je uređaj video se primenjuje', () {
    expect(decideStatusChange(current: pending, expected: pending, to: cancelled), StatusChangeOutcome.apply);
    expect(decideStatusChange(current: pending, expected: pending, to: confirmed), StatusChangeOutcome.apply);
  });

  test('prva izmena važi: kasnija izmena nad starim stanjem je sukob', () {
    expect(decideStatusChange(current: confirmed, expected: pending, to: cancelled), StatusChangeOutcome.conflict);
    expect(decideStatusChange(current: cancelled, expected: pending, to: confirmed), StatusChangeOutcome.conflict);
    expect(decideStatusChange(current: completed, expected: confirmed, to: cancelled), StatusChangeOutcome.conflict);
  });

  test('isti ishod sa obe strane je ista namera, ne greška', () {
    expect(decideStatusChange(current: cancelled, expected: pending, to: cancelled), StatusChangeOutcome.sameIntent);
    expect(decideStatusChange(current: confirmed, expected: pending, to: confirmed), StatusChangeOutcome.sameIntent);
  });
}
