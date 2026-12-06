import 'package:blocs/blocs.dart';
import 'package:test/test.dart';

void main() {
  final at = DateTime(2026, 12, 3, 14);
  final field = DemoData.fields.first;
  final reservations = DemoData.createReservations(now: at);

  group('tereni iz lokalne baze', () {
    test(
      'posle osvežavanja lista dolazi iz feed-a sa vremenom osvežavanja',
      () async {
        final feed = InMemoryFieldsFeed(
          load: () async => [field],
          clock: () => at,
        );
        final bloc = FieldsBloc(
          repository: FakeSportsFieldRepository(fields: const []),
          feed: feed,
        );

        bloc.add(const FieldsRequested());
        final loaded = await bloc.stream.firstWhere(
          (state) => state is FieldsLoaded,
        ) as FieldsLoaded;

        expect(loaded.fields, [field]);
        expect(loaded.refreshedAt, at);
        expect(loaded.refreshFailure, isNull);
        await bloc.close();
      },
    );

    test(
      'bez veze ostaju sačuvani tereni uz razlog neuspelog osvežavanja',
      () async {
        var fail = false;
        final feed = InMemoryFieldsFeed(
          load: () async => fail ? throw StateError('nema veze') : [field],
          clock: () => at,
        );
        final bloc = FieldsBloc(
          repository: FakeSportsFieldRepository(fields: const []),
          feed: feed,
        );
        bloc.add(const FieldsRequested());
        await bloc.stream.firstWhere((state) => state is FieldsLoaded);

        fail = true;
        bloc.add(const FieldsRequested());
        final kept = await bloc.stream.firstWhere(
          (state) => state is FieldsLoaded && state.refreshFailure != null,
        ) as FieldsLoaded;

        expect(kept.fields, [field]);
        expect(kept.refreshedAt, at);
        await bloc.close();
      },
    );

    test('bez veze i bez sačuvanih terena prikazuje se greška', () async {
      final feed = InMemoryFieldsFeed(
        load: () async => throw StateError('nema veze'),
      );
      final bloc = FieldsBloc(
        repository: FakeSportsFieldRepository(fields: const []),
        feed: feed,
      );

      bloc.add(const FieldsRequested());

      expect(
        await bloc.stream.firstWhere((state) => state is FieldsError),
        isA<FieldsError>(),
      );
      await bloc.close();
    });
  });

  group('detalj terena iz lokalne baze', () {
    test('bez veze detalj dolazi iz sačuvane liste', () async {
      var fail = false;
      final feed = InMemoryFieldsFeed(
        load: () async => fail ? throw StateError('nema veze') : [field],
        loadOne: (_) async => throw StateError('nema veze'),
      );
      await feed.refreshFields();
      fail = true;
      final bloc = FieldDetailsBloc(
        repository: FakeSportsFieldRepository(fields: const []),
        feed: feed,
      );

      bloc.add(FieldDetailsRequested(field.id));

      expect(
        await bloc.stream.firstWhere((state) => state is! FieldDetailsLoading),
        FieldDetailsLoaded(field),
      );
      await bloc.close();
    });

    test('bez veze i bez sačuvanog terena prikazuje se greška', () async {
      final feed = InMemoryFieldsFeed(
        load: () async => throw StateError('nema veze'),
        loadOne: (_) async => throw StateError('nema veze'),
      );
      final bloc = FieldDetailsBloc(
        repository: FakeSportsFieldRepository(fields: const []),
        feed: feed,
      );

      bloc.add(FieldDetailsRequested(field.id));

      expect(
        await bloc.stream.firstWhere((state) => state is! FieldDetailsLoading),
        isA<FieldDetailsError>(),
      );
      await bloc.close();
    });
  });

  group('moje rezervacije iz lokalne baze', () {
    test('prijava učitava rezervacije, najnovije prve', () async {
      final feed = InMemoryMyReservationsFeed(
        load: () async => reservations,
        clock: () => at,
      );
      final bloc = MyReservationsBloc(feed: feed);

      bloc.add(const MyReservationsStarted());
      final loaded = await bloc.stream.firstWhere(
        (state) => state is MyReservationsLoaded,
      ) as MyReservationsLoaded;

      expect(loaded.reservations.toSet(), reservations.toSet());
      for (var i = 1; i < loaded.reservations.length; i++) {
        expect(
          loaded.reservations[i - 1].startTime.isBefore(
            loaded.reservations[i].startTime,
          ),
          isFalse,
        );
      }
      expect(loaded.refreshedAt, at);
      await bloc.close();
    });

    test('bez veze ostaju sačuvane rezervacije uz razlog', () async {
      var fail = false;
      final feed = InMemoryMyReservationsFeed(
        load: () async => fail ? throw StateError('nema veze') : reservations,
        clock: () => at,
      );
      final bloc = MyReservationsBloc(feed: feed);
      bloc.add(const MyReservationsStarted());
      await bloc.stream.firstWhere((state) => state is MyReservationsLoaded);

      fail = true;
      bloc.add(const MyReservationsRefreshed());
      final kept = await bloc.stream.firstWhere(
        (state) =>
            state is MyReservationsLoaded && state.refreshFailure != null,
      ) as MyReservationsLoaded;

      expect(kept.reservations, hasLength(reservations.length));
      await bloc.close();
    });

    test('bez veze i bez sačuvanih rezervacija prikazuje se greška', () async {
      final bloc = MyReservationsBloc(
        feed: InMemoryMyReservationsFeed(
          load: () async => throw StateError('nema veze'),
        ),
      );

      bloc.add(const MyReservationsStarted());

      expect(
        await bloc.stream.firstWhere((state) => state is MyReservationsError),
        isA<MyReservationsError>(),
      );
      await bloc.close();
    });

    test('odjava pa nova prijava ne meša stare podatke', () async {
      var mine = reservations;
      final feed = InMemoryMyReservationsFeed(load: () async => mine);
      final bloc = MyReservationsBloc(feed: feed);
      bloc.add(const MyReservationsStarted());
      await bloc.stream.firstWhere((state) => state is MyReservationsLoaded);

      mine = [reservations.first];
      bloc
        ..add(const MyReservationsCleared())
        ..add(const MyReservationsStarted());
      final next = await bloc.stream.firstWhere(
        (state) =>
            state is MyReservationsLoaded && state.reservations.length == 1,
      ) as MyReservationsLoaded;

      expect(next.reservations, [reservations.first]);
      await bloc.close();
    });
  });
}
