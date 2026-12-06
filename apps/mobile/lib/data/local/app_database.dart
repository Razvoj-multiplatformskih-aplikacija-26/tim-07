import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Tereni sa servera (KT3, odluka 3): kolone po kojima ekran filtrira i sortira, a ceo `FieldDto`
/// kao JSON tekst, pa se odgovor servera upisuje bez posebnog prevoda i čita istim mapiranjem kao sa mreže.
@DataClassName('CachedFieldRow')
class CachedFields extends Table {
  IntColumn get id => integer()();

  TextColumn get name => text()();

  TextColumn get city => text()();

  TextColumn get sport => text()();

  /// Teren iz poslednjeg osvežavanja liste; ostali su otvoreni detalji.
  BoolColumn get listed => boolean()();

  TextColumn get json => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Rezervacije prijavljenog korisnika; `userId` je vlasnik keša, pa tuđe nikad ne stignu na ekran.
@DataClassName('CachedReservationRow')
class CachedReservations extends Table {
  IntColumn get id => integer()();

  IntColumn get userId => integer()();

  IntColumn get fieldId => integer()();

  /// Kod stanja iz ugovora (`pending`, `confirmed`...).
  TextColumn get status => text()();

  DateTimeColumn get startTime => dateTime()();

  TextColumn get json => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('FavoriteRow')
class FavoriteFields extends Table {
  IntColumn get userId => integer()();

  IntColumn get fieldId => integer()();

  @override
  Set<Column<Object>> get primaryKey => {userId, fieldId};
}

/// Trajni red operacija i odbijene operacije (odluke 4, 7, 10). Ostaje posle odjave i gašenja
/// aplikacije; briše se samo kada operacija stigne ili kada korisnik potvrdi odbijanje.
@DataClassName('QueuedOperationRow')
class QueuedOperations extends Table {
  /// Redosled nastanka: operacije se šalju redom, jedna po jedna.
  IntColumn get seq => integer().autoIncrement()();

  /// Ključ (UUID v4) nastaje jednom, pri upisu u red, i ide u `Idempotency-Key` uz svaki pokušaj.
  TextColumn get key => text().unique()();

  IntColumn get userId => integer()();

  /// Vrsta operacije (`add_favorite`, `remove_favorite`, `rate_field`, `cancel_reservation`).
  TextColumn get kind => text()();

  /// Podaci operacije kao JSON tekst.
  TextColumn get payload => text()();

  /// Vreme na uređaju; služi samo za prikaz („otkazano u 14:05, čeka slanje“), ne za odluke servera.
  DateTimeColumn get createdAt => dateTime()();

  IntColumn get attempts => integer().withDefault(const Constant(0))();

  /// Popunjeno kada je server odbio operaciju; takva se više ne šalje.
  DateTimeColumn get rejectedAt => dateTime().nullable()();

  /// `ErrorDto` kao JSON tekst: kod i podaci pravila (npr. ko je i kada promenio rezervaciju).
  TextColumn get rejection => text().nullable()();
}

/// Kada je ekran poslednji put uspešno osvežen i zašto poslednje osvežavanje nije uspelo, po ekranu.
@DataClassName('SyncStateRow')
class SyncStates extends Table {
  /// `fields`, `reservations:<korisnik>`, `favorites:<korisnik>`.
  TextColumn get scope => text()();

  DateTimeColumn get refreshedAt => dateTime().nullable()();

  TextColumn get failure => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {scope};
}

/// Prijava sačuvana na uređaju (odluka 11): korisnik i do kada prijava važi, bez tokena (token je u bezbednom
/// skladištu platforme). Služi da se aplikacija bez mreže otvori sa prijavljenim korisnikom. Uvek jedan red.
@DataClassName('SavedSessionRow')
class SavedSessions extends Table {
  IntColumn get id => integer()();

  /// `SessionDto` bez tokena, kao JSON tekst.
  TextColumn get json => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    CachedFields,
    CachedReservations,
    FavoriteFields,
    QueuedOperations,
    SyncStates,
    SavedSessions,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.connection);

  /// Baza u memoriji, za testove.
  AppDatabase.inMemory() : super(NativeDatabase.memory());

  /// Baza aplikacije: SQLite datoteka na uređaju.
  AppDatabase.onDevice() : super(driftDatabase(name: 'terenzo'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => migrator.createAll(),
    // Nova verzija šeme dobija korak ovde, na primer `if (from < 3) await migrator.addColumn(...)`.
    // Red operacija se nikad ne briše pri migraciji, jer su to neposlate izmene korisnika.
    onUpgrade: (migrator, from, to) async {
      if (from < 2) await migrator.createTable(savedSessions);
    },
  );
}
