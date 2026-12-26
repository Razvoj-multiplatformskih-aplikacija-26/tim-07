import 'dart:convert';

import 'package:contract/contract.dart';
import 'package:domain/domain.dart';
import 'package:drift/drift.dart';
import 'package:mapping/mapping.dart';
import 'package:messages/messages.dart';

import 'app_database.dart';

/// Prijava koja preživljava nedostatak mreže (T79).
///
/// Token čuva bezbedno skladište platforme, a ovde se uz njega čuva korisnik i do kada prijava važi, u lokalnoj
/// bazi. Kada se aplikacija pokrene bez mreže, `restore` vraća tu sačuvanu prijavu pa se aplikacija otvara sa
/// prijavljenim korisnikom i poslednjim podacima, bez greške i bez ekrana za prijavu. Da li prijava još važi,
/// odlučuje server: kada se veza vrati i server odbije token, stiže istek prijave kao i do sada.
final class OfflineAuthRepository implements AuthRepository {
  OfflineAuthRepository({required this.inner, required this._database});

  final AuthRepository inner;
  final AppDatabase _database;

  static const _row = 1;

  @override
  Future<UserSession> logIn({
    required String email,
    required String password,
  }) async {
    final session = await inner.logIn(email: email, password: password);
    await _save(session);
    return session;
  }

  @override
  Future<UserSession?> restore() async {
    try {
      final session = await inner.restore();
      // Server je odgovorio: sačuvana prijava prati njegov odgovor.
      if (session == null) {
        await _clear();
      } else {
        await _save(session);
      }
      return session;
    } on ServerRejectedException catch (error) {
      // Server je odgovorio da nalog više ne važi (deaktiviran): sačuvana prijava ne sme da ostane.
      if (error.error.code == ErrorCodes.accountDeactivated) await _clear();
      rethrow;
    } on ServerUnreachableException {
      // Nema veze: ako postoji prijava sačuvana pre gašenja, koristi se ona.
      final saved = await _saved();
      if (saved == null) rethrow;
      return saved;
    }
  }

  @override
  Future<void> deleteAccount({required String password}) =>
      inner.deleteAccount(password: password);

  @override
  Future<void> logOut() async {
    await _clear();
    await inner.logOut();
  }

  @override
  Stream<void> get expirations => inner.expirations.asyncMap((_) => _clear());

  Future<void> _save(UserSession session) => _database
      .into(_database.savedSessions)
      .insertOnConflictUpdate(
        SavedSessionsCompanion.insert(
          id: Value(_row),
          json: jsonEncode(
            SessionDto(
              user: session.user.toDto(),
              expiresAt: session.expiresAt,
            ).toJson(),
          ),
        ),
      );

  Future<UserSession?> _saved() async {
    final row = await (_database.select(
      _database.savedSessions,
    )..where((table) => table.id.equals(_row))).getSingleOrNull();
    if (row == null) return null;
    try {
      final dto = SessionDto.fromJson(
        jsonDecode(row.json) as Map<String, Object?>,
      );
      return UserSession(user: dto.user.toDomain(), expiresAt: dto.expiresAt);
    } on Object {
      // Oštećen zapis nije prijava: bolje da korisnik vidi grešku nego tuđe podatke.
      return null;
    }
  }

  Future<void> _clear() => _database.delete(_database.savedSessions).go();
}
