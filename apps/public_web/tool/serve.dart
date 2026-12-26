import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_static/shelf_static.dart';

const port = 8084;

Handler siteHandler(String root) {
  final files = createStaticHandler(root, defaultDocument: 'index.html');
  final notFoundPage = File('$root/404/index.html');
  return (request) async {
    final response = await files(request);
    if (response.statusCode != HttpStatus.notFound) return response;
    return Response.notFound(
      await notFoundPage.readAsBytes(),
      headers: {HttpHeaders.contentTypeHeader: 'text/html; charset=utf-8'},
    );
  };
}

Future<void> main() async {
  final root = Platform.script.resolve('../build/jaspr').toFilePath();
  if (!File('$root/404/index.html').existsSync()) {
    stderr.writeln('Nema gotovih stranica u $root. Prvo pokreni: jaspr build');
    exit(1);
  }
  await shelf_io.serve(siteHandler(root), InternetAddress.loopbackIPv4, port);
  print('Javni sajt radi na http://localhost:$port');
}
