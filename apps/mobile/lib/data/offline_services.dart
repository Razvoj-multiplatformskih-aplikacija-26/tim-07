import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';

import 'local/app_database.dart';
import 'local/drift_feeds.dart';
import 'local/drift_operation_queue.dart';
import 'mobile_server.dart';

/// Sve što aplikacija koristi za rad bez mreže: lokalni feed-ovi, trajni red i njegovo slanje.
///
/// [user] postavlja aplikacija pri prijavi i odjavi; feed-ovi i red rade samo za prijavljenog korisnika.
final class OfflineServices {
  OfflineServices({
    required this.fields,
    required this.reservations,
    required this.favorites,
    required this.queue,
  }) : runner = QueueRunner(queue: queue);

  final FieldsFeed fields;
  final MyReservationsFeed reservations;
  final FavoritesFeed favorites;
  final OperationQueue queue;
  final QueueRunner runner;

  /// Prijavljeni korisnik; `null` kada niko nije prijavljen.
  UserId? user;

  /// Nad lokalnom bazom i serverom: ono što radi u aplikaciji.
  factory OfflineServices.onDevice({
    required AppDatabase database,
    required MobileServer server,
  }) {
    late OfflineServices services;
    UserId? currentUser() => services.user;
    final fields = DriftFieldsFeed(
      database: database,
      repository: server.fields,
    );
    final reservations = DriftMyReservationsFeed(
      database: database,
      repository: server.reservations,
      currentUser: currentUser,
    );
    final favorites = DriftFavoritesFeed(
      database: database,
      repository: server.favorites,
      currentUser: currentUser,
    );
    final sender = RereadingSender(
      inner: server.operations,
      fields: fields,
      reservations: reservations,
      favorites: favorites,
    );
    return services = OfflineServices(
      fields: fields,
      reservations: reservations,
      favorites: favorites,
      queue: DriftOperationQueue(
        database: database,
        sender: sender,
        currentUser: currentUser,
      ),
    );
  }

  /// U memoriji, bez baze i servera: testovi i demo režim. Operacije se "šalju" uspešno.
  factory OfflineServices.inMemory() {
    late OfflineServices services;
    UserId? currentUser() => services.user;
    return services = OfflineServices(
      fields: InMemoryFieldsFeed(load: () async => const []),
      reservations: InMemoryMyReservationsFeed(load: () async => const []),
      favorites: InMemoryFavoritesFeed(load: () async => const {}),
      queue: InMemoryOperationQueue(
        sender: const _DeliveringSender(),
        currentUser: currentUser,
      ),
    );
  }
}

final class _DeliveringSender implements OperationSender {
  const _DeliveringSender();

  @override
  Future<SendOutcome> send(
    OfflineOperation operation, {
    required String idempotencyKey,
  }) async => const Delivered();
}
