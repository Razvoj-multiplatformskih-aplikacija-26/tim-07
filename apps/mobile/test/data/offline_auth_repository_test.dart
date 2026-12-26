import 'dart:async';

import 'package:blocs/blocs.dart';
import 'package:contract/contract.dart';
import 'package:domain/domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messages/messages.dart';
import 'package:mobile/data/local/app_database.dart';
import 'package:mobile/data/local/offline_auth_repository.dart';

final class _Server implements AuthRepository {
  _Server(this.session);

  final UserSession session;
  var reachable = true;
  var tokenStored = false;
  var tokenValid = true;
  Object? restoreError;
  final expired = StreamController<void>.broadcast();

  @override
  Future<UserSession> logIn({
    required String email,
    required String password,
  }) async {
    if (!reachable) throw const ServerUnreachableException();
    tokenStored = true;
    return session;
  }

  @override
  Future<UserSession?> restore() async {
    if (!tokenStored) return null;
    if (!reachable) throw const ServerUnreachableException();
    if (restoreError != null) throw restoreError!;
    if (!tokenValid) {
      tokenStored = false;
      return null;
    }
    return session;
  }

  @override
  Future<void> deleteAccount({required String password}) async {}

  @override
  Future<void> logOut() async => tokenStored = false;

  @override
  Stream<void> get expirations => expired.stream;
}

void main() {
  final user = AppUser(
    id: const UserId(1),
    firstName: 'Ana',
    lastName: 'Anić',
    email: 'ana@terenzo.rs',
    phoneNumber: '',
    dateOfBirth: DateTime.utc(1970),
    role: UserRole.user,
    createdAt: DateTime.utc(1970),
  );
  final expiresAt = DateTime.utc(2026, 12, 20, 12);

  late AppDatabase database;
  late _Server server;
  late OfflineAuthRepository auth;

  OfflineAuthRepository fresh() =>
      OfflineAuthRepository(inner: server, database: database);

  setUp(() {
    database = AppDatabase.inMemory();
    server = _Server(UserSession(user: user, expiresAt: expiresAt));
    auth = fresh();
  });

  tearDown(() => database.close());

  test('pokretanje bez mreže vraća prijavu sačuvanu pri prijavi', () async {
    await auth.logIn(email: 'ana@terenzo.rs', password: 'x');
    server.reachable = false;

    // Nova instanca: kao ponovno pokretanje aplikacije nad istom bazom.
    final restored = await fresh().restore();

    expect(restored!.user.id, user.id);
    expect(restored.user.email, 'ana@terenzo.rs');
    expect(restored.user.role, UserRole.user);
    expect(restored.expiresAt, expiresAt);
  });

  test('bez sačuvane prijave nedostupan server je i dalje greška', () async {
    server
      ..tokenStored = true
      ..reachable = false;

    expect(auth.restore, throwsA(isA<ServerUnreachableException>()));
  });

  test('bez tokena nema prijave, ni sa mrežom ni bez nje', () async {
    expect(await auth.restore(), isNull);
    server.reachable = false;
    expect(await auth.restore(), isNull);
  });

  test('server koji odbija token briše sačuvanu prijavu', () async {
    await auth.logIn(email: 'ana@terenzo.rs', password: 'x');
    server.tokenValid = false;
    expect(await auth.restore(), isNull);

    server
      ..tokenStored = true
      ..reachable = false;
    expect(auth.restore, throwsA(isA<ServerUnreachableException>()));
  });

  test('deaktiviran nalog briše sačuvanu prijavu', () async {
    await auth.logIn(email: 'ana@terenzo.rs', password: 'x');
    server.restoreError = const ServerRejectedException(
      ErrorDto(code: ErrorCodes.accountDeactivated),
    );
    await expectLater(auth.restore, throwsA(isA<ServerRejectedException>()));

    server
      ..restoreError = null
      ..tokenStored = true
      ..reachable = false;
    expect(auth.restore, throwsA(isA<ServerUnreachableException>()));
  });

  test('istek prijave dok aplikacija radi briše sačuvanu prijavu', () async {
    await auth.logIn(email: 'ana@terenzo.rs', password: 'x');
    final seen = auth.expirations.first;
    server.expired.add(null);
    await seen;

    server
      ..tokenStored = true
      ..reachable = false;
    expect(auth.restore, throwsA(isA<ServerUnreachableException>()));
  });

  test('odjava briše sačuvanu prijavu', () async {
    await auth.logIn(email: 'ana@terenzo.rs', password: 'x');
    await auth.logOut();

    server
      ..tokenStored = true
      ..reachable = false;
    expect(auth.restore, throwsA(isA<ServerUnreachableException>()));
  });

  test('uspešno vraćanje osvežava sačuvanu prijavu', () async {
    await auth.logIn(email: 'ana@terenzo.rs', password: 'x');
    final later = DateTime.utc(2026, 12, 27, 12);
    server = _Server(UserSession(user: user, expiresAt: later))
      ..tokenStored = true;
    await fresh().restore();

    server.reachable = false;
    expect((await fresh().restore())!.expiresAt, later);
  });

  test('AuthBloc bez mreže otvara aplikaciju prijavljenog korisnika', () async {
    await auth.logIn(email: 'ana@terenzo.rs', password: 'x');
    server.reachable = false;

    final bloc = AuthBloc(repository: fresh(), app: ClientApp.mobile)
      ..add(const AuthStarted());
    final state = await bloc.stream.firstWhere((s) => s is! AuthUnknown);

    expect(state, isA<AuthAuthenticated>());
    expect(state.user!.id, user.id);
    await bloc.close();
  });

  test(
    'AuthBloc bez mreže i bez sačuvane prijave javlja da nema servera',
    () async {
      server
        ..tokenStored = true
        ..reachable = false;

      final bloc = AuthBloc(repository: auth, app: ClientApp.mobile)
        ..add(const AuthStarted());
      final state = await bloc.stream.firstWhere((s) => s is! AuthUnknown);

      expect(state, isA<AuthUnauthenticated>());
      await bloc.close();
    },
  );
}
