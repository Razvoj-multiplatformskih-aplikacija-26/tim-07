import 'package:api_client/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  late bool serverUp;
  late ApiClient api;

  setUp(() {
    serverUp = true;
    api = ApiClient(
      baseUri: Uri.parse('http://localhost:8080'),
      httpClient: MockClient((request) async {
        if (!serverUp) {
          throw http.ClientException('Connection refused', request.url);
        }
        if (request.url.path == '/health') return http.Response('ok', 200);
        return http.Response('{"code":"not_found"}', 404);
      }),
    );
  });

  tearDown(() => api.close());

  test('ping javlja da server radi i da ga nema', () async {
    final seen = <bool>[];
    final subscription = api.reachability.listen(seen.add);

    expect(await api.ping(), isTrue);
    serverUp = false;
    expect(await api.ping(), isFalse);
    serverUp = true;
    expect(await api.ping(), isTrue);

    await pumpEventQueue();
    await subscription.cancel();
    expect(seen, [true, false, true]);
  });

  test('običan poziv bez odgovora javlja da nema veze', () async {
    final seen = <bool>[];
    final subscription = api.reachability.listen(seen.add);
    serverUp = false;

    await expectLater(api.get('/fields'), throwsA(anything));
    await pumpEventQueue();
    await subscription.cancel();

    expect(seen, [false]);
  });

  test('greška servera znači da je server tu', () async {
    final seen = <bool>[];
    final subscription = api.reachability.listen(seen.add);

    await expectLater(api.get('/fields'), throwsA(anything));
    await pumpEventQueue();
    await subscription.cancel();

    expect(seen, [true]);
  });
}
