@Tags(['db'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:contract/contract.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:domain/domain.dart' show EntityNotFound, FieldId, UserId;
import 'package:http/http.dart' as http;
import 'package:postgres/postgres.dart';
import 'package:relic/relic.dart' show IOAdapter, RelicServer;
import 'package:server/server.dart';
import 'package:server/src/passwords.dart';
import 'package:test/test.dart';

late Pool<void> database;
late RelicServer server;
late Uri base;
late String demoPassword;
late String jwtSecret;
late FakeNotificationGateway notifications;

const testUsers = 10;

Future<String> logIn(String email, {String? password}) async {
  final answer = await http.post(
    base.replace(path: ApiPaths.login),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode(LoginRequestDto(email: email, password: password ?? demoPassword).toJson()),
  );
  return SessionDto.fromJson(jsonDecode(answer.body) as Map<String, Object?>).token!;
}

Map<String, String> as(String token) => {'Content-Type': 'application/json', 'Authorization': 'Bearer $token'};

Future<int> fieldId(String name) async {
  final answer = await http.get(base.replace(path: ApiPaths.fields, queryParameters: {ApiQuery.limit: '100'}));
  final page = PageDto.fromJson(jsonDecode(answer.body) as Map<String, Object?>, FieldDto.fromJson);
  return page.items.firstWhere((field) => field.name == name).id;
}

DateTime day(int offset, int hour) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + offset, hour);
}

Future<http.Response> reserve(String token, int field, DateTime start, DateTime end, {Map<String, Object?>? extra}) =>
    http.post(
      base.replace(path: ApiPaths.reservations),
      headers: as(token),
      body: jsonEncode({
        ...CreateReservationRequestDto(fieldId: field, startTime: start, endTime: end).toJson(),
        ...?extra,
      }),
    );

Future<http.Response> act(String token, String path, {Map<String, Object?>? body}) =>
    http.post(base.replace(path: path), headers: as(token), body: body == null ? null : jsonEncode(body));

String codeOf(http.Response response) => ErrorDto.fromJson(jsonDecode(response.body) as Map<String, Object?>).code;

ReservationDto reservationOf(http.Response response) =>
    ReservationDto.fromJson(jsonDecode(response.body) as Map<String, Object?>);

Future<void> migrateWithDbmate(Uri databaseUrl) async {
  final insideCompose = databaseUrl.replace(host: 'db', port: 5432, path: '/terenzo_test');
  final result = await Process.run('docker', [
    'compose',
    'run',
    '--rm',
    '-e',
    'DATABASE_URL=$insideCompose',
    'migrate',
  ], workingDirectory: '../..');
  if (result.exitCode != 0) throw StateError('dbmate failed: ${result.stderr}');
}

void main() {
  setUpAll(() async {
    final config = ServerConfig.fromEnvironment(serverEnvironment());
    demoPassword = config.demoPassword!;
    jwtSecret = config.jwtSecret;
    final admin = Pool<void>.withUrl(config.databaseUrl);
    await admin.execute('DROP DATABASE IF EXISTS terenzo_test WITH (FORCE)');
    await admin.execute('CREATE DATABASE terenzo_test');
    await admin.close();
    database = Pool<void>.withUrl(Uri.parse(config.databaseUrl).replace(path: '/terenzo_test').toString());
    await migrateWithDbmate(Uri.parse(config.databaseUrl));
    await seedDemoData(database, now: DateTime.now(), demoPassword: demoPassword);
    final hash = await hashPassword(demoPassword);
    for (var n = 1; n <= testUsers; n++) {
      await database.execute(
        Sql.named('''
          INSERT INTO users (first_name, last_name, email, phone_number, date_of_birth, role, password_hash)
          VALUES ('Test', @n, @email, '060', '2000-01-01', 'user', @hash)
        '''),
        parameters: {'n': '$n', 'email': 'test$n@terenzo.rs', 'hash': hash},
      );
    }
    notifications = FakeNotificationGateway(apiKey: 'test-key', log: (_) {});
    final handlers = TerenzoHandlers(terenzo: PostgresTerenzo(database), notifications: notifications);
    final sessions = SessionHandlers(store: TerenzoStore(database), secret: jwtSecret, ttl: const Duration(hours: 1));
    server = RelicServer(() => IOAdapter.bind(InternetAddress.loopbackIPv4, port: 0));
    await server.mountAndStart(
      buildHandler(
        handlers,
        sessions,
        idempotency: IdempotencyKeys(database),
        corsOrigins: const ['http://localhost:8081'],
      ),
    );
    base = Uri.parse('http://localhost:${server.port}');
  });

  tearDownAll(() async {
    await server.close();
    await database.close();
  });

  group('početni podaci', () {
    // Ova grupa ide prva, dok u bazi ima samo ono što je upisao `seedDemoData`.
    test('the database has at least 10 reservations and every one of the 4 states', () async {
      final rows = await database.execute(
        "SELECT status, count(*) FROM reservations GROUP BY status",
      );
      final byStatus = {for (final row in rows) row[0]! as String: row[1]! as int};

      expect(byStatus.values.fold<int>(0, (sum, count) => sum + count), greaterThanOrEqualTo(10));
      expect(byStatus.keys, containsAll(['pending', 'confirmed', 'completed', 'cancelled']));
    });

    test('there is an account for each role and at least two for the mobile app', () async {
      final rows = await database.execute('SELECT role, count(*) FROM users GROUP BY role');
      final byRole = {for (final row in rows) row[0]! as String: row[1]! as int};

      expect(byRole['admin'], greaterThanOrEqualTo(1));
      expect(byRole['owner'], greaterThanOrEqualTo(1));
      expect(byRole['user'], greaterThanOrEqualTo(2));
    });

    test('every KT3 defense scenario has data, whatever the time of day', () async {
      Future<int> count(String sql) async => (await database.execute(sql)).single[0]! as int;

      final unrated = await count("""
        SELECT count(*) FROM reservations r JOIN users u ON u.id = r.user_id
        WHERE r.status = 'completed' AND u.email IN ('korisnik1@terenzo.rs', 'korisnik2@terenzo.rs')
          AND NOT EXISTS (SELECT 1 FROM reviews v WHERE v.reservation_id = r.id AND v.type = 'field')
      """);
      final rated = await count("SELECT count(*) FROM reviews WHERE type = 'field'");
      final cancellable = await count("""
        SELECT count(*) FROM reservations r JOIN users u ON u.id = r.user_id
        JOIN sports_fields f ON f.id = r.field_id
        WHERE r.status = 'pending' AND f.confirmation_mode = 'manual' AND r.start_time > now() + interval '1 day'
          AND u.email = 'korisnik1@terenzo.rs'
      """);
      final placed = await count("SELECT count(*) FROM sports_fields WHERE latitude IS NOT NULL AND approval_status = 'approved'");

      expect(unrated, greaterThanOrEqualTo(2));
      expect(rated, greaterThanOrEqualTo(1));
      expect(cancellable, greaterThanOrEqualTo(2));
      expect(placed, greaterThanOrEqualTo(3));
    });

    test('korisnik3 has everything that account deletion removes, whatever the time of day', () async {
      Future<int> count(String sql) async => (await database.execute(sql)).single[0]! as int;

      final ratedPast = await count("""
        SELECT count(*) FROM reservations r JOIN users u ON u.id = r.user_id
        JOIN reviews v ON v.reservation_id = r.id AND v.reviewer_id = u.id
        WHERE u.email = 'korisnik3@terenzo.rs' AND r.status = 'completed' AND r.end_time < now() AND v.comment <> ''
      """);
      final future = await count("""
        SELECT count(*) FROM reservations r JOIN users u ON u.id = r.user_id
        WHERE u.email = 'korisnik3@terenzo.rs' AND r.status IN ('pending', 'confirmed')
          AND r.start_time > now() + interval '1 day'
      """);
      final favorites = await count("""
        SELECT count(*) FROM favorite_fields f JOIN users u ON u.id = f.user_id WHERE u.email = 'korisnik3@terenzo.rs'
      """);

      expect(ratedPast, greaterThanOrEqualTo(1));
      expect(future, greaterThanOrEqualTo(1));
      expect(favorites, greaterThanOrEqualTo(1));
    });

    test('an approved field has an image that is part of the public site', () async {
      final rows = await database.execute("""
        SELECT i.url FROM field_images i JOIN sports_fields f ON f.id = i.field_id
        WHERE f.approval_status = 'approved' AND f.is_active
      """);

      expect(rows, isNotEmpty);
      for (final row in rows) {
        final url = Uri.parse(row[0]! as String);
        expect(url.origin, 'http://localhost:8084');
        expect(File('../public_web/web${url.path}').existsSync(), isTrue, reason: '$url');
      }
    });

    test('every demo account from the README exists and can log in', () async {
      for (final account in demoAccounts) {
        final token = await logIn(account.email);
        expect(token, isNotEmpty, reason: account.email);
      }
    });

    test('passwords are stored only as hashes, never as plain text', () async {
      final rows = await database.execute('SELECT email, password_hash FROM users');

      for (final row in rows) {
        final hash = row[1]! as String;
        expect(hash, isNot(demoPassword), reason: row[0]! as String);
        expect(hash, isNot(contains(demoPassword)), reason: row[0]! as String);
        expect(hash, startsWith(r'$argon2id$'), reason: row[0]! as String);
      }
    });

    test('the seed runs only on an empty database, so a restart does not duplicate anything', () async {
      final before = await database.execute('SELECT count(*) FROM users');

      await seedDemoData(database, now: DateTime.now(), demoPassword: demoPassword);

      final after = await database.execute('SELECT count(*) FROM users');
      expect(after.single[0], before.single[0]);
    });
  });

  group('pravila na serveru', () {
    test('ten users book the same slot at the same moment: the database lets exactly one in', () async {
      final arena = await fieldId('Arena Fudbal');
      final tokens = [for (var n = 1; n <= testUsers; n++) await logIn('test$n@terenzo.rs')];

      final answers = await Future.wait([
        for (final token in tokens) reserve(token, arena, day(10, 18), day(10, 19)),
      ]);

      expect(answers.where((a) => a.statusCode == 201), hasLength(1));
      final refused = answers.where((a) => a.statusCode != 201).toList();
      expect(refused, hasLength(testUsers - 1));
      expect(refused.map((a) => a.statusCode).toSet(), {409});
      expect(refused.map(codeOf).toSet(), {ErrorCodes.slotTaken});
    });

    test('the database itself refuses an overlapping booking, even without the check in the code', () async {
      Future<void> insert(int user, int hour) => database.execute(
        Sql.named('''
          INSERT INTO reservations (field_id, user_id, start_time, end_time, total_price, status)
          SELECT f.id, u.id, @start, @end, 3000, 'pending'
          FROM sports_fields f, users u WHERE f.name = 'Arena Fudbal' AND u.email = @email
        '''),
        parameters: {
          'start': day(48, hour).toUtc(),
          'end': day(48, hour + 2).toUtc(),
          'email': 'test$user@terenzo.rs',
        },
      );
      await insert(1, 10);

      await expectLater(
        insert(2, 11),
        throwsA(isA<ServerException>().having((error) => error.code, 'code', '23P01')),
      );
      await insert(2, 12);
    });

    test('one user books the same hour on two fields from two devices at once: one booking is kept', () async {
      final token = await logIn('korisnik3@terenzo.rs');
      final arena = await fieldId('Arena Fudbal');
      final basket = await fieldId('Basket Park');

      final answers = await Future.wait([
        reserve(token, arena, day(11, 12), day(11, 13)),
        reserve(token, basket, day(11, 12), day(11, 13)),
      ]);

      expect(answers.map((a) => a.statusCode).toList()..sort(), [201, 409]);
    });

    test('a call around the app that breaks a rule is refused with the same code as in the app', () async {
      final token = await logIn('korisnik2@terenzo.rs');
      final tennis = await fieldId('Tenis Centar');
      final arena = await fieldId('Arena Fudbal');

      final outside = await reserve(token, tennis, day(12, 6), day(12, 7));
      final past = await reserve(token, tennis, day(-1, 10), day(-1, 11));
      final backwards = await reserve(token, tennis, day(12, 11), day(12, 10));
      final blocked = await reserve(token, arena, day(7, 9), day(7, 10));

      expect((outside.statusCode, codeOf(outside)), (422, ErrorCodes.outsideWorkingHours));
      expect((past.statusCode, codeOf(past)), (422, ErrorCodes.reservationInPast));
      expect((backwards.statusCode, codeOf(backwards)), (422, ErrorCodes.invalidTimeRange));
      expect((blocked.statusCode, codeOf(blocked)), (422, ErrorCodes.fieldBlocked));
    });

    test('cancelling less than 5 hours before the start is refused with the limit in the error', () async {
      final token = await logIn('korisnik2@terenzo.rs');
      final soon = DateTime.now().add(const Duration(hours: 3));
      final rows = await database.execute(
        Sql.named('''
          INSERT INTO reservations (field_id, user_id, start_time, end_time, total_price, status, checked_in_at)
          SELECT f.id, u.id, @start, @end, 2000, 'confirmed', @checkedIn
          FROM sports_fields f, users u WHERE f.name = 'Tenis Centar' AND u.email = 'korisnik2@terenzo.rs'
          RETURNING id
        '''),
        parameters: {
          'start': soon.toUtc(),
          'end': soon.add(const Duration(hours: 1)).toUtc(),
          'checkedIn': soon.subtract(const Duration(hours: 6)).toUtc(),
        },
      );

      final answer = await act(token, ApiPaths.cancelReservation(rows.single[0]! as int));

      expect(answer.statusCode, 422);
      final error = ErrorDto.fromJson(jsonDecode(answer.body) as Map<String, Object?>);
      expect(error.code, ErrorCodes.cancellationDeadlineExpired);
      expect(error.detailInt(ErrorDetailKeys.hours), 5);
    });

    test('two owners acting on the same reservation at once: one wins, the other is told it already changed', () async {
      final user = await logIn('korisnik1@terenzo.rs');
      final owner = await logIn('vlasnik1@terenzo.rs');
      final created = reservationOf(await reserve(user, await fieldId('Arena Fudbal'), day(13, 15), day(13, 16)));

      final answers = await Future.wait([
        act(owner, ApiPaths.confirmReservation(created.id)),
        act(owner, ApiPaths.rejectReservation(created.id), body: {'reason': 'Turnir'}),
      ]);

      expect(answers.map((a) => a.statusCode).toList()..sort(), [200, 409]);
      expect(codeOf(answers.firstWhere((a) => a.statusCode == 409)), ErrorCodes.invalidStatusTransition);
    });

    test('a refused booking leaves the slot free for the next user after a reload', () async {
      final first = await logIn('test1@terenzo.rs');
      final tennis = await fieldId('Tenis Centar');
      final created = reservationOf(await reserve(first, tennis, day(14, 11), day(14, 12)));
      await act(first, ApiPaths.cancelReservation(created.id));

      final again = await reserve(await logIn('test2@terenzo.rs'), tennis, day(14, 11), day(14, 12));

      expect(again.statusCode, 201);
    });
  });

  group('korisnici i uloge', () {
    test('a mobile user confirming or rejecting around the app is refused', () async {
      final user = await logIn('korisnik1@terenzo.rs');
      final created = reservationOf(await reserve(user, await fieldId('Arena Fudbal'), day(15, 10), day(15, 11)));

      final confirm = await act(user, ApiPaths.confirmReservation(created.id));
      final reject = await act(user, ApiPaths.rejectReservation(created.id));

      expect((confirm.statusCode, codeOf(confirm)), (403, ErrorCodes.forbidden));
      expect((reject.statusCode, codeOf(reject)), (403, ErrorCodes.forbidden));
    });

    test('the owner of the field sees who booked, and the user sees his own reservation without that block', () async {
      final user = await logIn('korisnik1@terenzo.rs');
      final owner = await logIn('vlasnik1@terenzo.rs');
      final created = reservationOf(await reserve(user, await fieldId('Arena Fudbal'), day(19, 12), day(19, 13)));

      final seenByUser = await http.get(base.replace(path: ApiPaths.reservation(created.id)), headers: as(user));
      final seenByOwner = await http.get(base.replace(path: ApiPaths.reservation(created.id)), headers: as(owner));
      final listedForOwner = await http.get(
        base.replace(path: ApiPaths.reservations, queryParameters: {ApiQuery.limit: '100'}),
        headers: as(owner),
      );

      expect(reservationOf(seenByUser).customer, isNull);
      final customer = reservationOf(seenByOwner).customer!;
      expect((customer.firstName, customer.lastName, customer.email), ('Ana', 'Anić', 'korisnik1@terenzo.rs'));
      expect(customer.phoneNumber, isNotNull);
      final page = PageDto.fromJson(jsonDecode(listedForOwner.body) as Map<String, Object?>, ReservationDto.fromJson);
      expect(page.items.every((r) => r.customer != null), isTrue);
    });

    test('a user cannot see or cancel another user’s reservation', () async {
      final ana = await logIn('korisnik1@terenzo.rs');
      final marko = await logIn('korisnik2@terenzo.rs');
      final created = reservationOf(await reserve(ana, await fieldId('Tenis Centar'), day(15, 14), day(15, 15)));

      final cancel = await act(marko, ApiPaths.cancelReservation(created.id));
      final read = await http.get(base.replace(path: ApiPaths.reservation(created.id)), headers: as(marko));

      expect((cancel.statusCode, codeOf(cancel)), (404, ErrorCodes.notFound));
      expect(read.statusCode, 404);
    });

    test('every attempt on another user’s reservation gets 404 and leaves it unchanged', () async {
      final ana = await logIn('korisnik1@terenzo.rs');
      final marko = await logIn('korisnik2@terenzo.rs');
      final otherOwner = await logIn('vlasnik2@terenzo.rs');
      final created = reservationOf(await reserve(ana, await fieldId('Arena Fudbal'), day(49, 14), day(49, 15)));
      Future<List<Object?>> row() async => (await database.execute(
        Sql.named('SELECT status, checked_in_at, cancellation_reason, status_changed_by FROM reservations WHERE id = @id'),
        parameters: {'id': created.id},
      )).single;
      final before = await row();

      final answers = [
        await act(marko, ApiPaths.cancelReservation(created.id), body: {'reason': 'nije moja'}),
        await act(marko, ApiPaths.checkInReservation(created.id)),
        await act(marko, ApiPaths.reservationRating(created.id), body: {'rating': 1}),
        await act(otherOwner, ApiPaths.confirmReservation(created.id)),
        await act(otherOwner, ApiPaths.rejectReservation(created.id), body: {'reason': 'nije moj teren'}),
      ];

      expect(answers.map((answer) => answer.statusCode), everyElement(404));
      expect(answers.map(codeOf), everyElement(ErrorCodes.notFound));
      expect(await row(), before);
    });

    test('an owner cannot change another owner’s field', () async {
      final milica = await logIn('vlasnik2@terenzo.rs');
      final arena = await fieldId('Arena Fudbal');
      final current = FieldDto.fromJson(
        jsonDecode((await http.get(base.replace(path: ApiPaths.field(arena)))).body) as Map<String, Object?>,
      );

      final answer = await http.patch(
        base.replace(path: ApiPaths.field(arena)),
        headers: as(milica),
        body: jsonEncode({...current.toJson(), 'pricePerHour': 1}),
      );

      expect((answer.statusCode, codeOf(answer)), (403, ErrorCodes.forbidden));
    });

    test('the server takes the user from the token, not from the request body', () async {
      final ana = await logIn('korisnik1@terenzo.rs');
      final created = reservationOf(
        await reserve(ana, await fieldId('Basket Park'), day(16, 10), day(16, 11), extra: {'userId': 999}),
      );
      final me = SessionDto.fromJson(
        jsonDecode((await http.get(base.replace(path: ApiPaths.me), headers: as(ana))).body) as Map<String, Object?>,
      );

      expect(created.userId, me.user.id);
    });

    test('each user sees only their own reservations, an owner only those on their fields', () async {
      final ana = await logIn('korisnik1@terenzo.rs');
      final milica = await logIn('vlasnik2@terenzo.rs');
      Future<List<ReservationDto>> list(String token) async => PageDto.fromJson(
        jsonDecode((await http.get(base.replace(path: ApiPaths.reservations, queryParameters: {ApiQuery.limit: '100'}), headers: as(token))).body)
            as Map<String, Object?>,
        ReservationDto.fromJson,
      ).items;
      final me = SessionDto.fromJson(
        jsonDecode((await http.get(base.replace(path: ApiPaths.me), headers: as(ana))).body) as Map<String, Object?>,
      );
      final tennis = await fieldId('Tenis Centar');

      expect((await list(ana)).every((r) => r.userId == me.user.id), isTrue);
      expect((await list(milica)).every((r) => r.fieldId == tennis), isTrue);
    });

    test('wrong password and unknown account give the same answer', () async {
      Future<http.Response> attempt(String email, String password) => http.post(
        base.replace(path: ApiPaths.login),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(LoginRequestDto(email: email, password: password).toJson()),
      );

      final wrong = await attempt('korisnik1@terenzo.rs', 'pogresna');
      final unknown = await attempt('nema@terenzo.rs', demoPassword);

      expect((wrong.statusCode, codeOf(wrong)), (401, ErrorCodes.invalidCredentials));
      expect((unknown.statusCode, codeOf(unknown)), (401, ErrorCodes.invalidCredentials));
    });

    test('no token, a forged token and an expired token are told apart', () async {
      final token = await logIn('korisnik1@terenzo.rs');
      final me = base.replace(path: ApiPaths.me);
      final expired = JWT(
        {'role': 'user', 'iat': 1, 'exp': 2},
        subject: '1',
      ).sign(SecretKey(jwtSecret), algorithm: JWTAlgorithm.HS256, noIssueAt: true);

      final none = await http.get(me);
      final forged = await http.get(me, headers: as('${token.substring(0, token.length - 2)}xx'));
      final old = await http.get(me, headers: as(expired));

      expect((none.statusCode, codeOf(none)), (401, ErrorCodes.unauthenticated));
      expect((forged.statusCode, codeOf(forged)), (401, ErrorCodes.invalidToken));
      expect((old.statusCode, codeOf(old)), (401, ErrorCodes.tokenExpired));
    });

    test('only the admin approves a field, and then it shows in the public catalog', () async {
      final owner = await logIn('vlasnik2@terenzo.rs');
      final admin = await logIn('admin@terenzo.rs');
      final waiting = PageDto.fromJson(
        jsonDecode((await http.get(base.replace(path: ApiPaths.fieldsAwaitingApproval), headers: as(admin))).body)
            as Map<String, Object?>,
        FieldDto.fromJson,
      ).items.single;

      final byOwner = await act(owner, ApiPaths.fieldReview(waiting.id), body: {'decision': 'approved'});
      final byAdmin = await act(admin, ApiPaths.fieldReview(waiting.id), body: {'decision': 'approved'});

      expect((byOwner.statusCode, codeOf(byOwner)), (403, ErrorCodes.forbidden));
      expect(byAdmin.statusCode, 200);
      expect(await fieldId('Padel Klub'), waiting.id);
    });

    test('confirming a reservation sends the notification through the port', () async {
      final user = await logIn('korisnik2@terenzo.rs');
      final owner = await logIn('vlasnik1@terenzo.rs');
      final created = reservationOf(await reserve(user, await fieldId('Arena Fudbal'), day(17, 10), day(17, 11)));
      final before = notifications.sent.length;

      final answer = await act(owner, ApiPaths.confirmReservation(created.id));

      expect(reservationOf(answer).status, ReservationStatusCodes.confirmed);
      expect(notifications.sent.length, before + 1);
      expect(notifications.sent.last.recipient.email, 'korisnik2@terenzo.rs');
    });
  });

  group('blokiranje termina', () {
    test('an owner blocks and unblocks a slot; a block over a confirmed reservation is refused', () async {
      final owner = await logIn('vlasnik1@terenzo.rs');
      final user = await logIn('korisnik2@terenzo.rs');
      final basket = await fieldId('Basket Park');
      final booked = reservationOf(await reserve(user, basket, day(18, 18), day(18, 19)));
      expect(booked.status, ReservationStatusCodes.confirmed);

      final overBooking = await act(
        owner,
        ApiPaths.blockedPeriods(basket),
        body: CreateBlockedPeriodRequestDto(startTime: day(18, 17), endTime: day(18, 20), reason: 'Turnir').toJson(),
      );
      final free = await act(
        owner,
        ApiPaths.blockedPeriods(basket),
        body: CreateBlockedPeriodRequestDto(startTime: day(18, 8), endTime: day(18, 10), reason: 'Održavanje').toJson(),
      );
      final block = BlockedPeriodDto.fromJson(jsonDecode(free.body) as Map<String, Object?>);
      final reserveBlocked = await reserve(user, basket, day(18, 9), day(18, 10));
      final removed = await http.delete(base.replace(path: ApiPaths.blockedPeriod(basket, block.id!)), headers: as(owner));
      final afterRemoval = await reserve(user, basket, day(18, 9), day(18, 10));

      expect((overBooking.statusCode, codeOf(overBooking)), (409, ErrorCodes.blockOverlapsReservation));
      expect(free.statusCode, 201);
      expect(codeOf(reserveBlocked), ErrorCodes.fieldBlocked);
      expect(removed.statusCode, 204);
      expect(afterRemoval.statusCode, 201);
    });
  });

  group('nalozi za administratora', () {
    Future<int> idOf(String token) async {
      final answer = await http.get(base.replace(path: ApiPaths.me), headers: as(token));
      return SessionDto.fromJson(jsonDecode(answer.body) as Map<String, Object?>).user.id;
    }

    Future<http.Response> setActive(String token, int id, {required bool active}) => http.patch(
      base.replace(path: ApiPaths.user(id)),
      headers: as(token),
      body: jsonEncode(SetUserActiveRequestDto(isActive: active).toJson()),
    );

    Future<http.Response> tryLogIn(String email) => http.post(
      base.replace(path: ApiPaths.login),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(LoginRequestDto(email: email, password: demoPassword).toJson()),
    );

    Future<String> addUser(String email) async {
      await database.execute(
        Sql.named('''
          INSERT INTO users (first_name, last_name, email, phone_number, date_of_birth, role, password_hash)
          VALUES ('Za', 'Gašenje', @email, '060', '2000-01-01', 'user', @hash)
        '''),
        parameters: {'email': email, 'hash': await hashPassword(demoPassword)},
      );
      return email;
    }

    test('an owner and a user get 403 on the list of accounts, an administrator gets all of them', () async {
      final owner = await http.get(base.replace(path: ApiPaths.users), headers: as(await logIn('vlasnik1@terenzo.rs')));
      final user = await http.get(base.replace(path: ApiPaths.users), headers: as(await logIn('korisnik1@terenzo.rs')));
      final admin = await http.get(
        base.replace(path: ApiPaths.users, queryParameters: {ApiQuery.limit: '100'}),
        headers: as(await logIn('admin@terenzo.rs')),
      );

      expect((owner.statusCode, codeOf(owner)), (403, ErrorCodes.forbidden));
      expect((user.statusCode, codeOf(user)), (403, ErrorCodes.forbidden));
      expect(admin.statusCode, 200);
      final page = PageDto.fromJson(jsonDecode(admin.body) as Map<String, Object?>, UserDto.fromJson);
      expect(page.items.map((u) => u.role).toSet(), containsAll(['user', 'owner', 'admin']));
      expect(page.items.every((u) => u.isActive == true && u.phoneNumber != null), isTrue);
    });

    test('a deactivated account cannot log in, and the session it had stops working at once', () async {
      final email = await addUser('gasenje1@terenzo.rs');
      final admin = await logIn('admin@terenzo.rs');
      final token = await logIn(email);
      final id = await idOf(token);

      final off = await setActive(admin, id, active: false);
      final login = await tryLogIn(email);
      final old = await http.get(base.replace(path: ApiPaths.me), headers: as(token));

      expect(off.statusCode, 200);
      expect(UserDto.fromJson(jsonDecode(off.body) as Map<String, Object?>).isActive, isFalse);
      expect((login.statusCode, codeOf(login)), (403, ErrorCodes.accountDeactivated));
      expect((old.statusCode, codeOf(old)), (403, ErrorCodes.accountDeactivated));
    });

    test('a wrong password on a deactivated account does not reveal that it is deactivated', () async {
      final email = await addUser('gasenje2@terenzo.rs');
      final admin = await logIn('admin@terenzo.rs');
      await setActive(admin, await idOf(await logIn(email)), active: false);

      final answer = await http.post(
        base.replace(path: ApiPaths.login),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(LoginRequestDto(email: email, password: 'pogresna-lozinka').toJson()),
      );

      expect((answer.statusCode, codeOf(answer)), (401, ErrorCodes.invalidCredentials));
    });

    test('an account that is activated again can log in', () async {
      final email = await addUser('gasenje3@terenzo.rs');
      final admin = await logIn('admin@terenzo.rs');
      final id = await idOf(await logIn(email));
      await setActive(admin, id, active: false);

      final on = await setActive(admin, id, active: true);
      final login = await tryLogIn(email);

      expect(on.statusCode, 200);
      expect(login.statusCode, 200);
    });

    test('only an administrator deactivates, and not their own account', () async {
      final admin = await logIn('admin@terenzo.rs');
      final victim = await idOf(await logIn('korisnik3@terenzo.rs'));

      final byOwner = await setActive(await logIn('vlasnik1@terenzo.rs'), victim, active: false);
      final byUser = await setActive(await logIn('korisnik1@terenzo.rs'), victim, active: false);
      final own = await setActive(admin, await idOf(admin), active: false);
      final unknown = await setActive(admin, 999999, active: false);
      final stillIn = await tryLogIn('korisnik3@terenzo.rs');

      expect((byOwner.statusCode, codeOf(byOwner)), (403, ErrorCodes.forbidden));
      expect((byUser.statusCode, codeOf(byUser)), (403, ErrorCodes.forbidden));
      expect((own.statusCode, codeOf(own)), (403, ErrorCodes.forbidden));
      expect((unknown.statusCode, codeOf(unknown)), (404, ErrorCodes.notFound));
      expect(stillIn.statusCode, 200);
    });
  });

  group('radno vreme i postojeće rezervacije', () {
    Future<http.Response> putSchedule(String token, int field, int opens, int closes) => http.put(
      base.replace(path: ApiPaths.schedule(field)),
      headers: as(token),
      body: jsonEncode(
        ScheduleDto(
          days: [
            for (final day in [
              WeekDayCodes.monday,
              WeekDayCodes.tuesday,
              WeekDayCodes.wednesday,
              WeekDayCodes.thursday,
              WeekDayCodes.friday,
              WeekDayCodes.saturday,
              WeekDayCodes.sunday,
            ])
              ScheduleDayDto(dayOfWeek: day, opensAt: ClockTime(opens, 0), closesAt: ClockTime(closes, 0)),
          ],
        ).toJson(),
      ),
    );

    test('shortening the hours over an existing booking is refused with the count and the earliest one', () async {
      final user = await logIn('korisnik3@terenzo.rs');
      final owner = await logIn('vlasnik1@terenzo.rs');
      final basket = await fieldId('Basket Park');
      final created = await reserve(user, basket, day(21, 15), day(21, 16));
      expect(created.statusCode, 201);

      final refused = await putSchedule(owner, basket, 8, 14);

      expect((refused.statusCode, codeOf(refused)), (409, ErrorCodes.scheduleConflictsWithReservations));
      final error = ErrorDto.fromJson(jsonDecode(refused.body) as Map<String, Object?>);
      expect(error.detailInt(ErrorDetailKeys.count), greaterThanOrEqualTo(1));
      expect(error.details[ErrorDetailKeys.time], isNotNull);
      // Radno vreme je ostalo staro.
      final current = await http.get(base.replace(path: ApiPaths.schedule(basket)));
      expect(
        ScheduleDto.fromJson(jsonDecode(current.body) as Map<String, Object?>).days.first.closesAt,
        const ClockTime(23, 0),
      );
    });

    test('a change that still covers every booking is saved', () async {
      final owner = await logIn('vlasnik1@terenzo.rs');
      final basket = await fieldId('Basket Park');

      final saved = await putSchedule(owner, basket, 8, 23);

      expect(saved.statusCode, 200);
    });

    test('after the booking is cancelled the same shortening goes through', () async {
      final user = await logIn('korisnik3@terenzo.rs');
      final owner = await logIn('vlasnik1@terenzo.rs');
      final arena = await fieldId('Arena Fudbal');
      final created = reservationOf(await reserve(user, arena, day(22, 17), day(22, 18)));
      expect((await putSchedule(owner, arena, 8, 12)).statusCode, 409);

      final cancel = await act(user, ApiPaths.cancelReservation(created.id));
      expect(cancel.statusCode, 200);
      // Ostale rezervacije Arene (iz početnih podataka) još drže termine do 21 h.
      final again = await putSchedule(owner, arena, 8, 22);

      expect(again.statusCode, 200);
    });

    test('the owner of another field cannot change the hours at all', () async {
      final other = await logIn('vlasnik2@terenzo.rs');
      final basket = await fieldId('Basket Park');

      final answer = await putSchedule(other, basket, 8, 23);

      expect(answer.statusCode, 403);
    });
  });

  group('ugovor i pregledač', () {
    test('the public catalog works without signing in and pages with total', () async {
      final answer = await http.get(base.replace(path: ApiPaths.fields, queryParameters: {ApiQuery.limit: '2'}));
      final page = PageDto.fromJson(jsonDecode(answer.body) as Map<String, Object?>, FieldDto.fromJson);

      expect(answer.statusCode, 200);
      expect(page.items, hasLength(2));
      expect(page.total, greaterThan(2));
      expect(page.hasMore, isTrue);
    });

    test('free slots for a day come from the schedule and the bookings in the database', () async {
      final arena = await fieldId('Arena Fudbal');
      final date = day(7, 0);
      final answer = await http.get(
        base.replace(
          path: ApiPaths.availability(arena),
          queryParameters: {ApiQuery.date: dateToJson(date.year, date.month, date.day)},
        ),
      );
      final availability = AvailabilityDto.fromJson(jsonDecode(answer.body) as Map<String, Object?>);

      expect(availability.slots.first.state, SlotStateCodes.blocked);
      expect(availability.slots.last.state, SlotStateCodes.free);
    });

    test('a browser page from a foreign origin cannot change data', () async {
      final answer = await http.post(
        base.replace(path: ApiPaths.login),
        headers: {'Content-Type': 'application/json', 'Origin': 'https://evil.example'},
        body: jsonEncode(LoginRequestDto(email: 'korisnik1@terenzo.rs', password: demoPassword).toJson()),
      );
      final allowed = await http.get(
        base.replace(path: ApiPaths.fields),
        headers: {'Origin': 'http://localhost:8081'},
      );

      expect(answer.statusCode, 403);
      expect(allowed.headers['access-control-allow-origin'], 'http://localhost:8081');
    });

    test('the backoffice and the public website may read the server by default', () {
      final config = ServerConfig.fromEnvironment({'DATABASE_URL': 'x', 'JWT_SECRET': 'a' * 64});

      expect(config.corsOrigins, ['http://localhost:8081', 'http://localhost:8084']);
    });

    test('an unknown route answers with the error format of the contract', () async {
      final answer = await http.get(base.replace(path: '/nema'));

      expect((answer.statusCode, codeOf(answer)), (404, ErrorCodes.notFound));
    });
  });

  group('koordinate terena', () {
    Map<String, Object?> newField(Map<String, Object?> extra) => {
      ...SaveFieldRequestDto(
        name: 'Teren sa lokacijom',
        description: 'Opis',
        sport: 'football',
        address: 'Knez Mihailova 1',
        city: 'Beograd',
        pricePerHour: 2000,
        contactPhone: '0601234567',
        confirmationMode: 'manual',
      ).toJson(),
      ...extra,
    };

    test('seed fields carry coordinates in the catalog', () async {
      final answer = await http.get(base.replace(path: ApiPaths.fields, queryParameters: {ApiQuery.limit: '100'}));
      final arena = PageDto.fromJson(jsonDecode(answer.body) as Map<String, Object?>, FieldDto.fromJson)
          .items
          .singleWhere((f) => f.name == 'Arena Fudbal');

      expect((arena.latitude, arena.longitude), (44.8031, 20.4789));
    });

    test('an owner saves coordinates, and a half or out of range pair is refused', () async {
      final owner = await logIn('vlasnik1@terenzo.rs');
      final path = base.replace(path: ApiPaths.fields);

      final created = await http.post(path, headers: as(owner), body: jsonEncode(newField({'latitude': 44.8176, 'longitude': 20.4569})));
      final half = await http.post(path, headers: as(owner), body: jsonEncode(newField({'latitude': 44.8})));
      final outside = await http.post(path, headers: as(owner), body: jsonEncode(newField({'latitude': 120, 'longitude': 20})));

      final dto = FieldDto.fromJson(jsonDecode(created.body) as Map<String, Object?>);
      expect(created.statusCode, 201);
      expect((dto.latitude, dto.longitude), (44.8176, 20.4569));
      expect((half.statusCode, codeOf(half)), (400, ErrorCodes.badRequest));
      expect((outside.statusCode, codeOf(outside)), (400, ErrorCodes.badRequest));
      expect(
        ErrorDto.fromJson(jsonDecode(outside.body) as Map<String, Object?>).details[ErrorDetailKeys.fields],
        ['invalidLocation'],
      );
    });
  });

  group('isti zahtev tačno jednom (Idempotency-Key)', () {
    Map<String, String> keyed(String token, String key) => {...as(token), ApiHeaders.idempotencyKey: key};

    Future<int> keysNamed(String key) async =>
        (await database.execute(
              Sql.named('SELECT count(*) FROM idempotency_keys WHERE key = @key'),
              parameters: {'key': key},
            )).single[0]!
            as int;

    test('a repeated request with the same key gets the first answer and makes no second change', () async {
      final user = await logIn('test6@terenzo.rs');
      final created = reservationOf(await reserve(user, await fieldId('Arena Fudbal'), day(25, 10), day(25, 11)));
      final key = 'cancel-${created.id}';
      final path = base.replace(path: ApiPaths.cancelReservation(created.id));

      final first = await http.post(path, headers: keyed(user, key));
      final repeated = await http.post(path, headers: keyed(user, key));
      final withoutKey = await http.post(path, headers: as(user));

      expect([first.statusCode, repeated.statusCode, withoutKey.statusCode], [200, 200, 200]);
      expect(repeated.body, first.body);
      expect(repeated.headers['idempotent-replayed'], 'true');
      expect(first.headers['idempotent-replayed'], isNull);
      expect(withoutKey.headers['idempotent-replayed'], isNull);
      expect(await keysNamed(key), 1);
    });

    test('a repeated confirmation gets the first answer even after the user cancelled in between', () async {
      final user = await logIn('test7@terenzo.rs');
      final owner = await logIn('vlasnik1@terenzo.rs');
      final created = reservationOf(await reserve(user, await fieldId('Arena Fudbal'), day(25, 12), day(25, 13)));
      final confirm = base.replace(path: ApiPaths.confirmReservation(created.id));
      final key = 'confirm-${created.id}';

      final first = await http.post(confirm, headers: keyed(owner, key));
      await act(user, ApiPaths.cancelReservation(created.id));
      final repeated = await http.post(confirm, headers: keyed(owner, key));
      final withoutKey = await http.post(confirm, headers: as(owner));

      expect([first.statusCode, repeated.statusCode, withoutKey.statusCode], [200, 200, 409]);
      expect(reservationOf(repeated).status, ReservationStatusCodes.confirmed);
      expect(codeOf(withoutKey), ErrorCodes.invalidStatusTransition);
    });

    test(
      'one key is one request: another request is refused, a running one waits, an abandoned one runs again',
      () async {
        final user = await logIn('test8@terenzo.rs');
        final owner = await logIn('vlasnik1@terenzo.rs');
        final created = reservationOf(await reserve(user, await fieldId('Arena Fudbal'), day(25, 14), day(25, 15)));
        final key = 'key-${created.id}';
        final headers = keyed(owner, key);
        final confirm = base.replace(path: ApiPaths.confirmReservation(created.id));

        final first = await http.post(confirm, headers: headers);
        final other = await http.post(
          base.replace(path: ApiPaths.rejectReservation(created.id)),
          headers: headers,
          body: jsonEncode({'reason': 'Turnir'}),
        );
        await database.execute(
          Sql.named('UPDATE idempotency_keys SET status = NULL, body = NULL WHERE key = @key'),
          parameters: {'key': key},
        );
        final running = await http.post(confirm, headers: headers);
        await database.execute(
          Sql.named("UPDATE idempotency_keys SET created_at = now() - interval '2 minutes' WHERE key = @key"),
          parameters: {'key': key},
        );
        final abandoned = await http.post(confirm, headers: headers);

        expect([first, other, running, abandoned].map((answer) => answer.statusCode), [200, 422, 409, 200]);
        expect([codeOf(other), codeOf(running)], [ErrorCodes.idempotencyKeyReused, ErrorCodes.idempotencyKeyInUse]);
        expect(reservationOf(abandoned).status, reservationOf(first).status);
      },
    );

    test('two copies of one request sent at once make one change', () async {
      final user = await logIn('test9@terenzo.rs');
      final created = reservationOf(await reserve(user, await fieldId('Arena Fudbal'), day(26, 10), day(26, 11)));
      final path = base.replace(path: ApiPaths.cancelReservation(created.id));
      final headers = keyed(user, 'twice-${created.id}');

      final answers = await Future.wait([http.post(path, headers: headers), http.post(path, headers: headers)]);

      expect(answers.where((answer) => answer.statusCode == 200), isNotEmpty);
      for (final refused in answers.where((answer) => answer.statusCode != 200)) {
        expect((refused.statusCode, codeOf(refused)), (409, ErrorCodes.idempotencyKeyInUse));
      }
    });

    test('a refusal is remembered too, so the queue gets the same answer again', () async {
      final user = await logIn('test10@terenzo.rs');
      final created = reservationOf(await reserve(user, await fieldId('Arena Fudbal'), day(26, 12), day(26, 13)));
      final path = base.replace(path: ApiPaths.confirmReservation(created.id));
      final headers = keyed(user, 'refused-${created.id}');

      final first = await http.post(path, headers: headers);
      final repeated = await http.post(path, headers: headers);

      expect([first.statusCode, repeated.statusCode], [403, 403]);
      expect(repeated.headers['idempotent-replayed'], 'true');
    });

    test('the same key from two accounts is two different requests', () async {
      final first = await logIn('test6@terenzo.rs');
      final second = await logIn('test7@terenzo.rs');
      final arena = await fieldId('Arena Fudbal');
      final mine = reservationOf(await reserve(first, arena, day(27, 10), day(27, 11)));
      final theirs = reservationOf(await reserve(second, arena, day(27, 12), day(27, 13)));

      final answers = [
        await http.post(base.replace(path: ApiPaths.cancelReservation(mine.id)), headers: keyed(first, 'shared')),
        await http.post(base.replace(path: ApiPaths.cancelReservation(theirs.id)), headers: keyed(second, 'shared')),
      ];

      expect(answers.map((answer) => answer.statusCode), [200, 200]);
      expect(answers.map((answer) => reservationOf(answer).id), [mine.id, theirs.id]);
    });

    test('keys older than seven days are forgotten', () async {
      final user = await logIn('test6@terenzo.rs');
      final userId = (await database.execute("SELECT id FROM users WHERE email = 'test6@terenzo.rs'")).single[0];
      await database.execute(
        Sql.named('''
          INSERT INTO idempotency_keys (user_id, key, fingerprint, status, body, created_at)
          VALUES (@user, 'old', 'x', 200, '{}', now() - interval '8 days')
        '''),
        parameters: {'user': userId},
      );
      final created = reservationOf(await reserve(user, await fieldId('Arena Fudbal'), day(27, 15), day(27, 16)));

      await http.post(base.replace(path: ApiPaths.cancelReservation(created.id)), headers: keyed(user, 'new'));

      expect(await keysNamed('old'), 0);
    });

    test('a key that is empty or too long is refused before anything changes', () async {
      final user = await logIn('test8@terenzo.rs');
      final created = reservationOf(await reserve(user, await fieldId('Arena Fudbal'), day(27, 17), day(27, 18)));
      final path = base.replace(path: ApiPaths.cancelReservation(created.id));

      final empty = await http.post(path, headers: keyed(user, ''));
      final long = await http.post(path, headers: keyed(user, 'k' * 256));
      final seen = await http.get(base.replace(path: ApiPaths.reservation(created.id)), headers: as(user));

      expect([empty.statusCode, long.statusCode], [400, 400]);
      expect(reservationOf(seen).status, isNot(ReservationStatusCodes.cancelled));
    });
  });

  group('omiljeni tereni', () {
    Future<http.Response> put(String token, int field, {String? key}) => http.put(
      base.replace(path: ApiPaths.favorite(field)),
      headers: {...as(token), ApiHeaders.idempotencyKey: ?key},
    );

    Future<http.Response> remove(String token, int field, {String? key}) => http.delete(
      base.replace(path: ApiPaths.favorite(field)),
      headers: {...as(token), ApiHeaders.idempotencyKey: ?key},
    );

    Future<List<int>> favoritesOf(String token) async {
      final answer = await http.get(base.replace(path: ApiPaths.favorites), headers: as(token));
      expect(answer.statusCode, 200);
      return FavoritesDto.fromJson(jsonDecode(answer.body) as Map<String, Object?>).fieldIds;
    }

    Future<int> rowsOf(String email, int field) async =>
        (await database.execute(
              Sql.named(
                'SELECT count(*) FROM favorite_fields f JOIN users u ON u.id = f.user_id '
                'WHERE u.email = @email AND f.field_id = @field',
              ),
              parameters: {'email': email, 'field': field},
            )).single[0]!
            as int;

    test('seed gives korisnik1 two favorites and each user reads only their own', () async {
      final ana = await logIn('korisnik1@terenzo.rs');
      final marko = await logIn('korisnik2@terenzo.rs');
      final jelena = await logIn('korisnik3@terenzo.rs');

      expect(await favoritesOf(ana), unorderedEquals([await fieldId('Arena Fudbal'), await fieldId('Tenis Centar')]));
      expect(await favoritesOf(marko), [await fieldId('Basket Park')]);
      expect(await favoritesOf(jelena), [await fieldId('Arena Fudbal')]);
    });

    test('adding and removing change only the caller; adding twice and removing twice are not errors', () async {
      final token = await logIn('test8@terenzo.rs');
      final other = await logIn('test9@terenzo.rs');
      final arena = await fieldId('Arena Fudbal');
      final basket = await fieldId('Basket Park');

      final added = await put(token, arena);
      final addedAgain = await put(token, arena);
      await put(token, basket);
      final removed = await remove(token, basket);
      final removedAgain = await remove(token, basket);

      expect([added.statusCode, addedAgain.statusCode, removed.statusCode, removedAgain.statusCode], [
        204,
        204,
        204,
        204,
      ]);
      expect(await favoritesOf(token), [arena]);
      expect(await rowsOf('test8@terenzo.rs', arena), 1);
      expect(await favoritesOf(other), isEmpty);
    });

    test('a request needs a sign-in and a field the user may see', () async {
      final token = await logIn('test8@terenzo.rs');
      final owner = await logIn('vlasnik1@terenzo.rs');
      final created = await http.post(
        base.replace(path: ApiPaths.fields),
        headers: as(owner),
        body: jsonEncode(
          SaveFieldRequestDto(
            name: 'Teren za omiljene',
            description: 'Čeka odobrenje',
            sport: 'football',
            address: 'Knez Mihailova 1',
            city: 'Beograd',
            pricePerHour: 2000,
            contactPhone: '0601234567',
            confirmationMode: 'manual',
          ).toJson(),
        ),
      );
      expect(created.statusCode, 201);
      final awaiting = FieldDto.fromJson(jsonDecode(created.body) as Map<String, Object?>).id;

      final guest = await http.get(base.replace(path: ApiPaths.favorites));
      final guestAdds = await http.put(base.replace(path: ApiPaths.favorite(1)));
      final hidden = await put(token, awaiting);
      final missing = await put(token, 999999);
      final malformed = await http.put(base.replace(path: '${ApiPaths.favorites}/abc'), headers: as(token));

      expect([guest.statusCode, guestAdds.statusCode], [401, 401]);
      expect((hidden.statusCode, codeOf(hidden)), (404, ErrorCodes.notFound));
      expect((missing.statusCode, codeOf(missing)), (404, ErrorCodes.notFound));
      expect(malformed.statusCode, 400);
      expect(await rowsOf('test8@terenzo.rs', awaiting), 0);
    });

    test('a repeated request with the same key gets the first answer and makes one row', () async {
      final token = await logIn('test10@terenzo.rs');
      final tennis = await fieldId('Tenis Centar');

      final first = await put(token, tennis, key: 'favorite-add-1');
      final repeated = await put(token, tennis, key: 'favorite-add-1');
      final reused = await put(token, await fieldId('Basket Park'), key: 'favorite-add-1');

      expect([first.statusCode, repeated.statusCode], [204, 204]);
      expect(repeated.headers['idempotent-replayed'], 'true');
      expect(first.headers['idempotent-replayed'], isNull);
      expect((reused.statusCode, codeOf(reused)), (422, ErrorCodes.idempotencyKeyReused));
      expect(await rowsOf('test10@terenzo.rs', tennis), 1);
      expect(await favoritesOf(token), [tennis]);
    });
  });

  group('ocena terena posle završene rezervacije', () {
    Future<int> playedBy(String email, int daysAgo, {String status = 'completed'}) async {
      final start = day(-daysAgo, 10);
      final rows = await database.execute(
        Sql.named('''
          INSERT INTO reservations (field_id, user_id, start_time, end_time, total_price, status)
          SELECT f.id, u.id, @start, @end, 3000, @status
          FROM sports_fields f, users u WHERE f.name = 'Arena Fudbal' AND u.email = @email
          RETURNING id
        '''),
        parameters: {
          'start': start.toUtc(),
          'end': start.add(const Duration(hours: 1)).toUtc(),
          'status': status,
          'email': email,
        },
      );
      return rows.single[0]! as int;
    }

    Future<http.Response> rate(String token, int reservation, Object? body, {String? key}) => http.post(
      base.replace(path: ApiPaths.reservationRating(reservation)),
      headers: {...as(token), ApiHeaders.idempotencyKey: ?key},
      body: jsonEncode(body),
    );

    Future<int> ratingsOf(int reservation) async =>
        (await database.execute(
              Sql.named('SELECT count(*) FROM reviews WHERE reservation_id = @id'),
              parameters: {'id': reservation},
            )).single[0]!
            as int;

    test('a user rates a field once after a finished reservation; a second rating is refused', () async {
      final token = await logIn('test4@terenzo.rs');
      final played = await playedBy('test4@terenzo.rs', 2);

      final first = await rate(token, played, const RateFieldRequestDto(rating: 5, comment: 'Odlična trava').toJson());
      final second = await rate(token, played, const RateFieldRequestDto(rating: 1).toJson());

      expect(first.statusCode, 201);
      final rating = FieldRatingDto.fromJson(jsonDecode(first.body) as Map<String, Object?>);
      expect((rating.reservationId, rating.fieldId, rating.rating, rating.comment), (
        played,
        await fieldId('Arena Fudbal'),
        5,
        'Odlična trava',
      ));
      expect((second.statusCode, codeOf(second)), (409, ErrorCodes.alreadyRated));
      expect(await ratingsOf(played), 1);
    });

    test('the rating a user gave comes back with their reservation, and only with theirs', () async {
      final token = await logIn('test4@terenzo.rs');
      final played = await playedBy('test4@terenzo.rs', 2);

      Future<int?> ratingShown() async {
        final listed = await http.get(base.replace(path: ApiPaths.reservations), headers: as(token));
        final page = PageDto.fromJson(jsonDecode(listed.body) as Map<String, Object?>, ReservationDto.fromJson);
        return page.items.singleWhere((reservation) => reservation.id == played).fieldRating;
      }

      expect(await ratingShown(), isNull);
      await rate(token, played, const RateFieldRequestDto(rating: 4).toJson());
      expect(await ratingShown(), 4);
    });

    test('a reservation that is not finished cannot be rated', () async {
      final token = await logIn('test4@terenzo.rs');
      final upcoming = reservationOf(await reserve(token, await fieldId('Arena Fudbal'), day(28, 10), day(28, 11)));
      final cancelled = await playedBy('test4@terenzo.rs', 3, status: 'cancelled');

      final answers = [
        await rate(token, upcoming.id, const RateFieldRequestDto(rating: 4).toJson()),
        await rate(token, cancelled, const RateFieldRequestDto(rating: 4).toJson()),
      ];

      for (final answer in answers) {
        expect((answer.statusCode, codeOf(answer)), (422, ErrorCodes.ratingNotAllowed));
      }
    });

    test('only the user who played rates: another user gets 404, the owner 403', () async {
      final played = await playedBy('test5@terenzo.rs', 4);

      final stranger = await rate(await logIn('test4@terenzo.rs'), played, const RateFieldRequestDto(rating: 3).toJson());
      final owner = await rate(await logIn('vlasnik1@terenzo.rs'), played, const RateFieldRequestDto(rating: 3).toJson());

      expect((stranger.statusCode, codeOf(stranger)), (404, ErrorCodes.notFound));
      expect((owner.statusCode, codeOf(owner)), (403, ErrorCodes.forbidden));
      expect(await ratingsOf(played), 0);
    });

    test('a rating outside 1 to 5, a too long comment or a missing rating is refused', () async {
      final token = await logIn('test5@terenzo.rs');
      final played = await playedBy('test5@terenzo.rs', 5);

      final zero = await rate(token, played, const RateFieldRequestDto(rating: 0).toJson());
      final six = await rate(token, played, const RateFieldRequestDto(rating: 6).toJson());
      final long = await rate(token, played, RateFieldRequestDto(rating: 4, comment: 'a' * 1001).toJson());
      final missing = await rate(token, played, {'comment': 'bez ocene'});

      expect([zero, six, long].map(codeOf), everyElement(ErrorCodes.invalidRating));
      expect([zero.statusCode, six.statusCode, long.statusCode, missing.statusCode], [422, 422, 422, 400]);
      expect(await ratingsOf(played), 0);
    });

    test('a rating sent again from the queue with the same key gets the first answer and stays one rating', () async {
      final token = await logIn('test5@terenzo.rs');
      final played = await playedBy('test5@terenzo.rs', 6);
      final body = const RateFieldRequestDto(rating: 4).toJson();

      final first = await rate(token, played, body, key: 'rate-$played');
      final again = await rate(token, played, body, key: 'rate-$played');

      expect([first.statusCode, again.statusCode], [201, 201]);
      expect(again.body, first.body);
      expect(await ratingsOf(played), 1);
    });

    test('two ratings of one reservation at once: one is kept, the other is told it is already rated', () async {
      final token = await logIn('test4@terenzo.rs');
      final played = await playedBy('test4@terenzo.rs', 7);

      final answers = await Future.wait([
        rate(token, played, const RateFieldRequestDto(rating: 5).toJson()),
        rate(token, played, const RateFieldRequestDto(rating: 2).toJson()),
      ]);

      expect(answers.map((answer) => answer.statusCode).toList()..sort(), [201, 409]);
      expect(await ratingsOf(played), 1);
    });
  });

  group('sukob dva korisnika i ista namera', () {
    Future<http.Response> cancelAs(String token, int id, {String? expected, String? key}) => http.post(
      base.replace(path: ApiPaths.cancelReservation(id)),
      headers: {...as(token), ApiHeaders.idempotencyKey: ?key},
      body: jsonEncode(ReservationReasonRequestDto(expectedStatus: expected).toJson()),
    );

    ErrorDto errorIn(http.Response response) => ErrorDto.fromJson(jsonDecode(response.body) as Map<String, Object?>);

    Future<String> statusIn(int id) async =>
        (await database.execute(Sql.named('SELECT status FROM reservations WHERE id = @id'), parameters: {'id': id}))
                .single[0]!
            as String;

    test('a cancel made without network over a pending reservation the owner has confirmed meanwhile is refused with who and when', () async {
      final user = await logIn('test1@terenzo.rs');
      final owner = await logIn('vlasnik1@terenzo.rs');
      final created = reservationOf(await reserve(user, await fieldId('Arena Fudbal'), day(29, 10), day(29, 11)));
      expect(created.status, ReservationStatusCodes.pending);

      final confirmed = await act(owner, ApiPaths.confirmReservation(created.id));
      final cancelled = await cancelAs(user, created.id, expected: ReservationStatusCodes.pending, key: 'offline-${created.id}');

      expect([confirmed.statusCode, cancelled.statusCode], [200, 409]);
      final error = errorIn(cancelled);
      expect(error.code, ErrorCodes.invalidStatusTransition);
      expect(error.details[ErrorDetailKeys.status], ReservationStatusCodes.confirmed);
      expect(error.details[ErrorDetailKeys.changedBy], RoleCodes.owner);
      expect(DateTime.parse(error.details[ErrorDetailKeys.changedAt]! as String).isBefore(DateTime.now()), isTrue);
      expect(await statusIn(created.id), 'confirmed');
    });

    test('when the owner has already rejected, the cancel made without network is the same intent and succeeds', () async {
      final user = await logIn('test2@terenzo.rs');
      final owner = await logIn('vlasnik1@terenzo.rs');
      final created = reservationOf(await reserve(user, await fieldId('Arena Fudbal'), day(29, 12), day(29, 13)));

      await act(owner, ApiPaths.rejectReservation(created.id), body: {'reason': 'Turnir'});
      final cancelled = await cancelAs(user, created.id, expected: ReservationStatusCodes.pending);

      expect(cancelled.statusCode, 200);
      final seen = reservationOf(cancelled);
      expect((seen.status, seen.cancellationReason), (ReservationStatusCodes.cancelled, 'Turnir'));
    });

    test('an owner confirming a reservation the user has cancelled meanwhile is told who cancelled it', () async {
      final user = await logIn('test3@terenzo.rs');
      final owner = await logIn('vlasnik1@terenzo.rs');
      final created = reservationOf(await reserve(user, await fieldId('Arena Fudbal'), day(29, 14), day(29, 15)));

      await cancelAs(user, created.id, expected: ReservationStatusCodes.pending);
      final confirmed = await act(owner, ApiPaths.confirmReservation(created.id));

      expect((confirmed.statusCode, codeOf(confirmed)), (409, ErrorCodes.invalidStatusTransition));
      expect(errorIn(confirmed).details[ErrorDetailKeys.changedBy], RoleCodes.user);
      expect(await statusIn(created.id), 'cancelled');
    });

    test('two owners confirming at once both succeed with the same status', () async {
      final user = await logIn('test4@terenzo.rs');
      final owner = await logIn('vlasnik1@terenzo.rs');
      final created = reservationOf(await reserve(user, await fieldId('Arena Fudbal'), day(29, 16), day(29, 17)));

      final answers = await Future.wait([
        act(owner, ApiPaths.confirmReservation(created.id)),
        act(owner, ApiPaths.confirmReservation(created.id)),
      ]);

      expect(answers.map((answer) => answer.statusCode), [200, 200]);
      expect(answers.map((answer) => reservationOf(answer).status).toSet(), {ReservationStatusCodes.confirmed});
    });

    test('a cancel made online over a confirmed reservation still works without an expected status', () async {
      final user = await logIn('test5@terenzo.rs');
      final owner = await logIn('vlasnik1@terenzo.rs');
      final created = reservationOf(await reserve(user, await fieldId('Arena Fudbal'), day(29, 18), day(29, 19)));
      await act(owner, ApiPaths.confirmReservation(created.id));

      final cancelled = await cancelAs(user, created.id);

      expect((cancelled.statusCode, reservationOf(cancelled).status), (200, ReservationStatusCodes.cancelled));
    });

    test('an unknown expected status is a bad request and changes nothing', () async {
      final user = await logIn('test6@terenzo.rs');
      final created = reservationOf(await reserve(user, await fieldId('Arena Fudbal'), day(29, 20), day(29, 21)));

      final answer = await cancelAs(user, created.id, expected: 'lost');

      expect((answer.statusCode, codeOf(answer)), (400, ErrorCodes.badRequest));
      expect(await statusIn(created.id), 'pending');
    });

    test('a stranger learns nothing about the conflict and still gets 404', () async {
      final user = await logIn('test7@terenzo.rs');
      final created = reservationOf(await reserve(user, await fieldId('Arena Fudbal'), day(30, 10), day(30, 11)));

      final answer = await cancelAs(await logIn('test8@terenzo.rs'), created.id, expected: ReservationStatusCodes.confirmed);

      expect((answer.statusCode, codeOf(answer)), (404, ErrorCodes.notFound));
    });
  });

  group('brisanje naloga', () {
    Future<int> newUser(String email) async {
      final rows = await database.execute(
        Sql.named('''
          INSERT INTO users (first_name, last_name, email, phone_number, date_of_birth, role, password_hash)
          VALUES ('Petar', 'Petrović', @email, '0641112223', '1999-05-05', 'user', @hash)
          RETURNING id
        '''),
        parameters: {'email': email, 'hash': await hashPassword(demoPassword)},
      );
      return rows.single[0]! as int;
    }

    Future<int> booked(int user, DateTime start, String status, {String? reason}) async {
      final rows = await database.execute(
        Sql.named('''
          INSERT INTO reservations
            (field_id, user_id, start_time, end_time, total_price, status, checked_in_at, cancellation_reason)
          SELECT f.id, @user, @start, @end, 3000, @status, @checkedIn, @reason
          FROM sports_fields f WHERE f.name = 'Arena Fudbal'
          RETURNING id
        '''),
        parameters: {
          'user': user,
          'start': start.toUtc(),
          'end': start.add(const Duration(hours: 1)).toUtc(),
          'status': status,
          'checkedIn': start.subtract(const Duration(hours: 6)).toUtc(),
          'reason': reason,
        },
      );
      return rows.single[0]! as int;
    }

    Future<http.Response> deleteAccount(String token, String password) =>
        act(token, ApiPaths.accountDeletion, body: DeleteAccountRequestDto(password: password).toJson());

    Future<http.Response> tryLogIn(String email) => http.post(
      base.replace(path: ApiPaths.login),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(LoginRequestDto(email: email, password: demoPassword).toJson()),
    );

    Future<int> count(String sql, int user) async =>
        (await database.execute(Sql.named(sql), parameters: {'user': user})).single[0]! as int;

    test('the old token and a new login stop working, and no personal data is left', () async {
      final id = await newUser('brisanje1@terenzo.rs');
      final token = await logIn('brisanje1@terenzo.rs');
      final arena = await fieldId('Arena Fudbal');
      final played = await booked(id, day(-20, 10), 'completed');
      await booked(id, day(-21, 10), 'cancelled', reason: 'Petar je bolestan');
      await http.post(
        base.replace(path: ApiPaths.reservationRating(played)),
        headers: {...as(token), ApiHeaders.idempotencyKey: 'brisanje-ocena'},
        body: jsonEncode({'rating': 4, 'comment': 'Zovite Petra na 0641112223'}),
      );
      await http.put(base.replace(path: ApiPaths.favorite(arena)), headers: as(token));

      final deleted = await deleteAccount(token, demoPassword);
      final oldToken = await http.get(base.replace(path: ApiPaths.me), headers: as(token));
      final newLogin = await tryLogIn('brisanje1@terenzo.rs');

      expect(deleted.statusCode, 204);
      expect((oldToken.statusCode, codeOf(oldToken)), (401, ErrorCodes.invalidToken));
      expect((newLogin.statusCode, codeOf(newLogin)), (401, ErrorCodes.invalidCredentials));
      final account = await database.execute(
        Sql.named(
          'SELECT first_name, last_name, email, phone_number, date_of_birth, password_hash FROM users WHERE id = @id',
        ),
        parameters: {'id': id},
      );
      expect(account.single, everyElement(isNull));
      expect(await count('SELECT count(*) FROM favorite_fields WHERE user_id = @user', id), 0);
      expect(await count('SELECT count(*) FROM idempotency_keys WHERE user_id = @user', id), 0);
      expect(
        await count(
          'SELECT count(*) FROM reservations WHERE user_id = @user AND cancellation_reason IS NOT NULL',
          id,
        ),
        0,
      );
      final reviews = await database.execute(
        Sql.named('SELECT rating, comment FROM reviews WHERE reviewer_id = @id'),
        parameters: {'id': id},
      );
      expect(reviews.single, [4, null]);
    });

    test('future bookings are cancelled and free the slot, past and running ones stay without the user', () async {
      final id = await newUser('brisanje2@terenzo.rs');
      final token = await logIn('brisanje2@terenzo.rs');
      final now = DateTime.now();
      final past = await booked(id, day(-22, 10), 'completed');
      final running = await booked(id, now.subtract(const Duration(minutes: 30)), 'confirmed');
      final soon = await booked(id, now.add(const Duration(hours: 2)), 'confirmed');
      final future = await booked(id, day(45, 12), 'pending');

      final deleted = await deleteAccount(token, demoPassword);

      expect(deleted.statusCode, 204);
      final owner = await logIn('vlasnik1@terenzo.rs');
      Future<ReservationDto> seenByOwner(int id) async =>
          reservationOf(await http.get(base.replace(path: ApiPaths.reservation(id)), headers: as(owner)));
      final seen = [for (final id in [past, running, soon, future]) await seenByOwner(id)];
      expect(seen.map((r) => r.status), ['completed', 'confirmed', 'cancelled', 'cancelled']);
      expect(seen.map((r) => r.customer), everyElement(isNull));
      expect(seen.last.cancellationReason, 'Korisnik je obrisao nalog.');
      final again = await reserve(
        await logIn('test3@terenzo.rs'),
        await fieldId('Arena Fudbal'),
        day(45, 12),
        day(45, 13),
      );
      expect(again.statusCode, 201);
    });

    test('a wrong password, a missing password and an owner are refused and nothing changes', () async {
      final id = await newUser('brisanje3@terenzo.rs');
      final token = await logIn('brisanje3@terenzo.rs');
      final future = await booked(id, day(46, 12), 'pending');

      final wrong = await deleteAccount(token, 'pogresna');
      final missing = await act(token, ApiPaths.accountDeletion, body: const {});
      final byOwner = await deleteAccount(await logIn('vlasnik1@terenzo.rs'), demoPassword);
      final guest = await http.post(base.replace(path: ApiPaths.accountDeletion));

      expect((wrong.statusCode, codeOf(wrong)), (401, ErrorCodes.invalidCredentials));
      expect((missing.statusCode, codeOf(missing)), (400, ErrorCodes.badRequest));
      expect((byOwner.statusCode, codeOf(byOwner)), (403, ErrorCodes.forbidden));
      expect(guest.statusCode, 401);
      expect((await tryLogIn('brisanje3@terenzo.rs')).statusCode, 200);
      expect((await tryLogIn('vlasnik1@terenzo.rs')).statusCode, 200);
      final kept = await http.get(base.replace(path: ApiPaths.reservation(future)), headers: as(token));
      expect(reservationOf(kept).status, 'pending');
    });

    test('a deleted account is gone from the list of accounts and cannot be activated', () async {
      final id = await newUser('brisanje4@terenzo.rs');
      await deleteAccount(await logIn('brisanje4@terenzo.rs'), demoPassword);
      final admin = await logIn('admin@terenzo.rs');

      final list = await http.get(
        base.replace(path: ApiPaths.users, queryParameters: {ApiQuery.limit: '100'}),
        headers: as(admin),
      );
      final activate = await http.patch(
        base.replace(path: ApiPaths.user(id)),
        headers: as(admin),
        body: jsonEncode(const SetUserActiveRequestDto(isActive: true).toJson()),
      );

      final page = PageDto.fromJson(jsonDecode(list.body) as Map<String, Object?>, UserDto.fromJson);
      expect(page.items.map((user) => user.id), isNot(contains(id)));
      expect(activate.statusCode, 404);
    });

    test('a deleted demo account stays deleted when the server starts again', () async {
      final deleted = await deleteAccount(await logIn('korisnik3@terenzo.rs'), demoPassword);

      await seedDemoData(database, now: DateTime.now(), demoPassword: demoPassword);

      expect(deleted.statusCode, 204);
      expect((await tryLogIn('korisnik3@terenzo.rs')).statusCode, 401);
    });

    test('a booking that arrives while the account is being deleted is refused', () async {
      final id = await newUser('istovremeno@terenzo.rs');
      final arena = await fieldId('Arena Fudbal');
      final config = ServerConfig.fromEnvironment(serverEnvironment());
      final second = Pool<void>.withUrl(Uri.parse(config.databaseUrl).replace(path: '/terenzo_test').toString());
      addTearDown(second.close);
      late Future<Object?> booking;

      await database.runTx((tx) async {
        await TerenzoStore(tx).deleteAccount(UserId(id), at: DateTime.now());
        booking = PostgresTerenzo(second)
            .createReservation(
              fieldId: FieldId(arena),
              userId: UserId(id),
              startTime: day(47, 10),
              endTime: day(47, 11),
            )
            .then<Object?>((created) => created, onError: (Object error) => error);
        var waiting = 0;
        for (var attempt = 0; waiting == 0 && attempt < 500; attempt++) {
          final rows = await tx.execute('SELECT count(*) FROM pg_locks WHERE NOT granted');
          waiting = rows.single[0]! as int;
        }
        expect(waiting, 1);
      });

      expect(await booking, isA<EntityNotFound>());
      expect(await count('SELECT count(*) FROM reservations WHERE user_id = @user', id), 0);
    });
  });
}
