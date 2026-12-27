import 'package:domain/domain.dart';

/// Šta piše uz termin.
String slotStateLabel(SlotState state) => switch (state) {
  SlotState.free => 'Slobodan termin',
  SlotState.taken => 'Zauzet termin',
  SlotState.blocked => 'Teren je blokiran',
  SlotState.past => 'Termin je prošao',
};

const fieldNotAvailableMessage = 'Ovaj teren više nije dostupan.';
const fieldClosedMessage = 'Teren ne radi izabranog dana.';

String freeSlotsLabel(int free, int total) => 'Slobodnih termina: $free od $total';
