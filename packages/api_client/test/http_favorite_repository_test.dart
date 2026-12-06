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

void main() {
  late List<http.Request> requests;

  HttpFavoriteRepository repositoryAnswering(http.Response Function(http.Request request) reply) {
    requests = [];
    final client = MockClient((request) async {
      requests.add(request);
      return reply(request);
    });
    return HttpFavoriteRepository(
      ApiClient(baseUri: Uri.parse('http://server'), session: MemorySessionStore()..write('token'), httpClient: client),
    );
  }

  group('omiljeni tereni preko HTTP-a', () {
    test('čitanje daje skup oznaka sa adrese iz ugovora', () async {
      final repository = repositoryAnswering((_) => answer(200, const FavoritesDto(fieldIds: [2, 5]).toJson()));

      expect(await repository.getFavorites(), {const FieldId(2), const FieldId(5)});
      expect('${requests.single.method} ${requests.single.url.path}', 'GET /favorites');
      expect(requests.single.headers['authorization'], 'Bearer token');
    });

    test('dodavanje je PUT, a uklanjanje DELETE na adresi terena', () async {
      final repository = repositoryAnswering((_) => answer(204));

      await repository.addFavorite(const FieldId(3));
      await repository.removeFavorite(const FieldId(3));

      expect(requests.map((request) => '${request.method} ${request.url.path}'), ['PUT /favorites/3', 'DELETE /favorites/3']);
    });

    test('teren koji korisnik ne vidi stiže kao odbijanje servera', () async {
      final repository = repositoryAnswering((_) => answer(404, const ErrorDto(code: ErrorCodes.notFound).toJson()));

      await expectLater(repository.addFavorite(const FieldId(9)), throwsA(isA<ServerRejectedException>()));
    });

    test('bez veze se javlja da server nije dostupan', () async {
      final repository = HttpFavoriteRepository(
        ApiClient(
          baseUri: Uri.parse('http://server'),
          httpClient: MockClient((_) async => throw http.ClientException('offline')),
        ),
      );

      await expectLater(repository.getFavorites(), throwsA(isA<ServerUnreachableException>()));
    });

    test('odgovor koji nije spisak je greška servera, ne pad', () async {
      final repository = repositoryAnswering((_) => answer(200, const {'fieldIds': 'x'}));

      await expectLater(repository.getFavorites(), throwsA(isA<ServerRejectedException>()));
    });
  });
}
