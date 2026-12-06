import 'dart:convert';

import 'package:contract/contract.dart';
import 'package:domain/domain.dart';
import 'package:mapping/mapping.dart';
import 'package:messages/messages.dart';

/// Operacija u obliku koji ide u bazu: vrsta i podaci kao JSON tekst.
///
/// Vrste se ne uzimaju iz imena klase, da preimenovanje u kodu ne bi tiho promenilo sačuvane redove.
({String kind, String payload}) encodeOperation(OfflineOperation operation) =>
    switch (operation) {
      AddFavorite(:final fieldId) => (
        kind: 'add_favorite',
        payload: jsonEncode({'fieldId': fieldId.value}),
      ),
      RemoveFavorite(:final fieldId) => (
        kind: 'remove_favorite',
        payload: jsonEncode({'fieldId': fieldId.value}),
      ),
      RateField(:final reservationId, :final rating, :final comment) => (
        kind: 'rate_field',
        payload: jsonEncode({
          'reservationId': reservationId.value,
          'rating': rating,
          'comment': ?comment,
        }),
      ),
      CancelOwnReservation(:final reservationId, :final expectedStatus) => (
        kind: 'cancel_reservation',
        payload: jsonEncode({
          'reservationId': reservationId.value,
          'expectedStatus': reservationStatusToCode(expectedStatus),
        }),
      ),
    };

/// Obrnuto od [encodeOperation]. Red koji ova verzija ne razume (nepoznata vrsta, oštećeni podaci) baca
/// [FormatException]; pozivalac ga preskače, ali ga ne briše.
OfflineOperation decodeOperation(String kind, String payload) {
  final json = jsonDecode(payload);
  if (json is! Map<String, Object?>) {
    throw FormatException('Operation payload is not an object', payload);
  }
  int integer(String key) => switch (json[key]) {
    final int value => value,
    _ => throw FormatException('Missing "$key"', payload),
  };
  return switch (kind) {
    'add_favorite' => AddFavorite(FieldId(integer('fieldId'))),
    'remove_favorite' => RemoveFavorite(FieldId(integer('fieldId'))),
    'rate_field' => RateField(
      reservationId: ReservationId(integer('reservationId')),
      rating: integer('rating'),
      comment: switch (json['comment']) {
        final String text => text,
        _ => null,
      },
    ),
    'cancel_reservation' => CancelOwnReservation(
      reservationId: ReservationId(integer('reservationId')),
      expectedStatus: switch (json['expectedStatus']) {
        final String code =>
          reservationStatusFromCode(code) ??
              (throw FormatException('Unknown status', code)),
        _ => throw FormatException('Missing "expectedStatus"', payload),
      },
    ),
    _ => throw FormatException('Unknown operation kind', kind),
  };
}

/// Razlog odbijanja za bazu: kod i podaci pravila iz odgovora servera (npr. ko je i kada promenio rezervaciju).
/// Razlog koji nije odgovor servera postaje opšta greška, jer samo kod i podaci mogu da se sačuvaju.
String? encodeRejection(Object? reason) => switch (reason) {
  null => null,
  ServerRejectedException(:final error) => jsonEncode(error.toJson()),
  _ => jsonEncode(const ErrorDto(code: ErrorCodes.internal).toJson()),
};

Object? decodeRejection(String? stored) {
  if (stored == null) return null;
  final json = jsonDecode(stored);
  return json is Map<String, Object?>
      ? ServerRejectedException(ErrorDto.fromJson(json))
      : null;
}
