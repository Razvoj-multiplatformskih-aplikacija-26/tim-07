import 'package:domain/domain.dart';
import 'package:messages/messages.dart';
import 'package:test/test.dart';

void main() {
  test('every slot state has its own label', () {
    expect(slotStateLabel(SlotState.free), 'Slobodan termin');
    expect(SlotState.values.map(slotStateLabel).toSet(), hasLength(SlotState.values.length));
  });

  test('free slots are counted out of all slots', () {
    expect(freeSlotsLabel(3, 14), 'Slobodnih termina: 3 od 14');
  });
}
