import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:contract/contract.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:messages/messages.dart';
import 'package:test/test.dart';

void main() {
  late List<http.Request> requests;
  late MemorySessionStore store;

  HttpSessionRepository answering(int status, [ErrorDto? error]) {
    requests = [];
    store = MemorySessionStore()..write('token');
    return HttpSessionRepository(
      ApiClient(
        baseUri: Uri.parse('http://server'),
        session: store,
        httpClient: MockClient((request) async {
          requests.add(request);
          return http.Response(error == null ? '' : jsonEncode(error.toJson()), status);
        }),
      ),
    );
  }

  test('brisanje naloga šalje lozinku uz token, na adresu iz ugovora', () async {
    await answering(204).deleteAccount(password: 'tajna');

    final request = requests.single;
    expect('${request.method} ${request.url.path}', 'POST ${ApiPaths.accountDeletion}');
    expect(request.headers['authorization'], 'Bearer token');
    expect(jsonDecode(request.body), {'password': 'tajna'});
  });

  test('pogrešna lozinka ne odjavljuje korisnika', () async {
    final repository = answering(401, const ErrorDto(code: ErrorCodes.invalidCredentials));

    await expectLater(repository.deleteAccount(password: 'x'), throwsA(isA<ServerRejectedException>()));
    expect(await store.read(), 'token');
  });
}
