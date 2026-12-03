import 'package:contract/contract.dart';
import 'package:hashlib/hashlib.dart';
import 'package:postgres/postgres.dart' show Session, Sql;
import 'package:relic/relic.dart';

import 'http.dart';
import 'sessions.dart';

final class IdempotencyKeys {
  IdempotencyKeys(
    this._database, {
    DateTime Function()? clock,
    this.keepFor = const Duration(days: 7),
    this.abandonedAfter = const Duration(seconds: 60),
  }) : _clock = clock ?? DateTime.now;

  final Session _database;
  final DateTime Function() _clock;
  final Duration keepFor;
  final Duration abandonedAfter;

  Handler once(Handler handler) => (Request request) async {
    final key = request.headers[ApiHeaders.idempotencyKey]?.firstOrNull;
    if (key == null) return handler(request);
    if (key.isEmpty || key.length > 255) throw Refused.badRequest('idempotency_key_length');
    final String body;
    try {
      body = await request.readAsString(maxLength: maxBodyBytes);
    } on MaxBodySizeExceeded {
      throw const Refused(ErrorDto(code: ErrorCodes.payloadTooLarge));
    }
    final fingerprint = sha256.string('${request.method.value} ${request.url.path}\n$body').hex();
    final user = actorOf(request).id.value;
    final now = _clock().toUtc();
    await _database.execute(
      Sql.named('DELETE FROM idempotency_keys WHERE created_at < @before'),
      parameters: {'before': now.subtract(keepFor)},
    );
    final claimed = await _database.execute(
      Sql.named('''
        INSERT INTO idempotency_keys AS saved (user_id, key, fingerprint, created_at)
        VALUES (@user, @key, @fingerprint, @now)
        ON CONFLICT (user_id, key) DO UPDATE SET created_at = @now
          WHERE saved.status IS NULL AND saved.fingerprint = @fingerprint AND saved.created_at < @abandoned
      '''),
      parameters: {
        'user': user,
        'key': key,
        'fingerprint': fingerprint,
        'now': now,
        'abandoned': now.subtract(abandonedAfter),
      },
    );
    if (claimed.affectedRows == 0) return _earlier(user, key, fingerprint);
    final Result result;
    try {
      result = await handler(request.copyWith(body: Body.fromString(body, mimeType: request.mimeType)));
    } catch (error) {
      if (errorOf(error) case final known? when httpStatusFor(known.code) < 500) {
        return _remember(user, key, errorResponse(known));
      }
      await _forget(user, key);
      rethrow;
    }
    if (result is! Response) {
      await _forget(user, key);
      return result;
    }
    return _remember(user, key, result);
  };

  Future<Response> _remember(int user, String key, Response response) async {
    final text = await response.readAsString();
    if (response.statusCode >= 500) {
      await _forget(user, key);
    } else {
      await _database.execute(
        Sql.named(
          'UPDATE idempotency_keys SET status = @status, media_type = @type, body = @body '
          'WHERE user_id = @user AND key = @key',
        ),
        parameters: {
          'status': response.statusCode,
          'type': response.mimeType?.toHeaderValue(),
          'body': text,
          'user': user,
          'key': key,
        },
      );
    }
    return response.copyWith(body: Body.fromString(text, mimeType: response.mimeType));
  }

  Future<Response> _earlier(int user, String key, String fingerprint) async {
    final rows = await _database.execute(
      Sql.named(
        'SELECT fingerprint, status, media_type, body FROM idempotency_keys WHERE user_id = @user AND key = @key',
      ),
      parameters: {'user': user, 'key': key},
    );
    final [saved, status, type, body] = rows.single;
    if (saved != fingerprint) return errorResponse(const ErrorDto(code: ErrorCodes.idempotencyKeyReused));
    if (status is! int || body is! String) {
      return errorResponse(const ErrorDto(code: ErrorCodes.idempotencyKeyInUse));
    }
    return Response(
      status,
      body: Body.fromString(body, mimeType: type is String ? MimeType.parse(type) : null),
      headers: Headers.build((headers) => headers[ApiHeaders.idempotentReplayed] = ['true']),
    );
  }

  Future<void> _forget(int user, String key) => _database.execute(
    Sql.named('DELETE FROM idempotency_keys WHERE user_id = @user AND key = @key'),
    parameters: {'user': user, 'key': key},
  );
}
