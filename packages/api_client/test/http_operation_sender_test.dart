import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:contract/contract.dart';
import 'package:domain/domain.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:messages/messages.dart';
import 'package:test/test.dart';

http.Response answer(int status, [Object? body]) => http.Response.bytes(
  utf8.encode(body == null ? '' : jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json'},
);

Map<String, Object?> error(String code, [Map<String, Object?> details = const {}]) =>
    ErrorDto(code: code, details: details).toJson();

void main() {
  late List<http.Request> requests;

  HttpOperationSender senderAnswering(http.Response Function(http.Request request) reply) {
    requests = [];
    final client = MockClient((request) async {
      requests.add(request);
      return reply(request);
    });
    return HttpOperationSender(
      ApiClient(
        baseUri: Uri.parse('http://server'),
        session: MemorySessionStore()..write('token'),
        httpClient: client,
      ),
    );
  }

  group('šta red šalje', () {
    test('svaka operacija ide na svoju adresu, sa ključem u zaglavlju', () async {
      final sender = senderAnswering((_) => answer(200, {}));

      await sender.send(const AddFavorite(FieldId(3)), idempotencyKey: 'k1');
      await sender.send(const RemoveFavorite(FieldId(3)), idempotencyKey: 'k2');
      await sender.send(const RateField(reservationId: ReservationId(7), rating: 5, comment: 'Dobro'), idempotencyKey: 'k3');
      await sender.send(
        const CancelOwnReservation(reservationId: ReservationId(8), expectedStatus: ReservationStatus.pending),
        idempotencyKey: 'k4',
      );

      expect(requests.map((request) => '${request.method} ${request.url.path}'), [
        'PUT /favorites/3',
        'DELETE /favorites/3',
        'POST /reservations/7/rating',
        'POST /reservations/8/cancel',
      ]);
      expect(requests.map((request) => request.headers[ApiHeaders.idempotencyKey]), ['k1', 'k2', 'k3', 'k4']);
      expect(requests.every((request) => request.headers[ApiHeaders.authorization] == 'Bearer token'), isTrue);
      expect(jsonDecode(requests[2].body), {'rating': 5, 'comment': 'Dobro'});
      expect(jsonDecode(requests[3].body), {'expectedStatus': 'pending'});
    });

    test('ponovni pokušaj nosi isti ključ', () async {
      final sender = senderAnswering((_) => answer(503, error(ErrorCodes.internal)));

      await sender.send(const AddFavorite(FieldId(1)), idempotencyKey: 'same');
      await sender.send(const AddFavorite(FieldId(1)), idempotencyKey: 'same');

      expect(requests.map((request) => request.headers[ApiHeaders.idempotencyKey]), ['same', 'same']);
    });
  });

  group('pravilo ponavljanja (odluka 7)', () {
    Future<SendOutcome> outcomeOf(http.Response Function(http.Request request) reply) =>
        senderAnswering(reply).send(const AddFavorite(FieldId(1)), idempotencyKey: 'k');

    test('uspeh izlazi iz reda', () async {
      expect(await outcomeOf((_) => answer(200, {})), isA<Delivered>());
      expect(await outcomeOf((_) => answer(204)), isA<Delivered>());
    });

    test('nema veze, greška servera i zahtev koji je još u obradi se šalju ponovo', () async {
      expect(await outcomeOf((_) => throw http.ClientException('nema mreže')), isA<TryLater>());
      expect(await outcomeOf((_) => answer(500, error(ErrorCodes.internal))), isA<TryLater>());
      expect(await outcomeOf((_) => answer(502)), isA<TryLater>());
      expect(await outcomeOf((_) => answer(409, error(ErrorCodes.idempotencyKeyInUse))), isA<TryLater>());
    });

    test('istekla prijava i deaktiviran nalog čekaju novu prijavu', () async {
      expect(await outcomeOf((_) => answer(401, error(ErrorCodes.tokenExpired))), isA<SignInRequired>());
      expect(await outcomeOf((_) => answer(403, error(ErrorCodes.accountDeactivated))), isA<SignInRequired>());
    });

    test('odbijanje servera izlazi iz reda i nosi razlog', () async {
      final conflict = await outcomeOf(
        (_) => answer(409, error(ErrorCodes.invalidStatusTransition, {ErrorDetailKeys.changedBy: 'owner'})),
      );
      final rated = await outcomeOf((_) => answer(409, error(ErrorCodes.alreadyRated)));
      final notFound = await outcomeOf((_) => answer(404, error(ErrorCodes.notFound)));

      for (final outcome in [conflict, rated, notFound]) {
        expect(outcome, isA<RefusedByServer>());
        expect((outcome as RefusedByServer).reason, isA<ServerRejectedException>());
      }
      final reason = (conflict as RefusedByServer).reason! as ServerRejectedException;
      expect(reason.error.details[ErrorDetailKeys.changedBy], 'owner');
    });
  });
}
