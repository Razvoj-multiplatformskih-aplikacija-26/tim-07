import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:test/test.dart';

import '../tool/serve.dart';

void main() {
  late Directory folder;
  late HttpServer server;

  Uri address(String path) => Uri.parse('http://localhost:${server.port}$path');

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('terenzo_site');
    final root = '${folder.path}/site';
    for (final (page, text) in [('404', 'Nije pronađeno'), ('tereni/1', 'Arena Fudbal')]) {
      await File('$root/$page/index.html').create(recursive: true).then((file) => file.writeAsString(text));
    }
    await File('${folder.path}/tajna.txt').writeAsString('tajna');
    try {
      await Link('$root/precica.txt').create('${folder.path}/tajna.txt');
    } on FileSystemException {
      // Windows bez Developer Mode-a ne dozvoljava prečice; tu se proverava samo adresa.
      if (!Platform.isWindows) rethrow;
    }
    server = await shelf_io.serve(siteHandler(root), InternetAddress.loopbackIPv4, 0);
  });

  tearDown(() async {
    await server.close(force: true);
    await folder.delete(recursive: true);
  });

  test('an existing page has status 200', () async {
    final response = await http.get(address('/tereni/1'));

    expect(response.statusCode, 200);
    expect(response.body, 'Arena Fudbal');
  });

  test('an unknown address has status 404 and our page', () async {
    for (final path in ['/tereni/99999', '/nema', '/nema/slika.png']) {
      final response = await http.get(address(path));

      expect(response.statusCode, 404, reason: path);
      expect(response.body, 'Nije pronađeno', reason: path);
      expect(response.headers['content-type'], 'text/html; charset=utf-8');
    }
  });

  test('a file outside the site cannot be read', () async {
    for (final path in ['/%2e%2e/tajna.txt', '/..%2ftajna.txt', '/tereni/..%2f..%2f..%2ftajna.txt', '/precica.txt']) {
      final socket = await Socket.connect(InternetAddress.loopbackIPv4, server.port);
      socket.write('GET $path HTTP/1.1\r\nHost: localhost\r\nConnection: close\r\n\r\n');
      final answer = String.fromCharCodes(await socket.expand((bytes) => bytes).toList());

      expect(answer, isNot(contains('tajna')), reason: path);
      expect(answer, isNot(startsWith('HTTP/1.1 200')), reason: path);
    }
  });
}
