import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:contract/contract.dart';
import 'package:domain/domain.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

final class _Server {
  final favorites = <int>{};
  final remembered = <String, String>{};
  var writes = 0;
  var dropNextAnswer = false;

  late final client = MockClient((request) async {
    final key = request.headers[ApiHeaders.idempotencyKey]!;
    final known = remembered[key];
    if (known != null) {
      return http.Response(known, 200, headers: {ApiHeaders.idempotentReplayed: 'true'});
    }
    favorites.add(int.parse(request.url.pathSegments.last));
    writes++;
    final body = jsonEncode({'fieldIds': favorites.toList()});
    remembered[key] = body;
    if (dropNextAnswer) {
      dropNextAnswer = false;
      throw http.ClientException('connection reset');
    }
    return http.Response(body, 200);
  });

  HttpOperationSender sender() => HttpOperationSender(
    ApiClient(
      baseUri: Uri.parse('http://server'),
      session: MemorySessionStore()..write('token'),
      httpClient: client,
    ),
  );
}

void main() {
  test('veza pukne posle upisa na serveru: ponovo sa istim ključem, jedan efekat', () async {
    final server = _Server()..dropNextAnswer = true;
    final sender = server.sender();

    final lost = await sender.send(const AddFavorite(FieldId(4)), idempotencyKey: 'k');
    final again = await sender.send(const AddFavorite(FieldId(4)), idempotencyKey: 'k');

    expect(lost, isA<TryLater>());
    expect(again, isA<Delivered>().having((d) => d.replayed, 'replayed', isTrue));
    expect(server.writes, 1);
    expect(server.favorites, {4});
  });

  test('običan odgovor nije ponovljen', () async {
    final outcome = await _Server().sender().send(const AddFavorite(FieldId(1)), idempotencyKey: 'n');

    expect(outcome, isA<Delivered>().having((d) => d.replayed, 'replayed', isFalse));
  });

  test('novi ključ je nova operacija', () async {
    final server = _Server();
    final sender = server.sender();

    await sender.send(const AddFavorite(FieldId(2)), idempotencyKey: 'a');
    await sender.send(const AddFavorite(FieldId(3)), idempotencyKey: 'b');

    expect(server.writes, 2);
  });
}
