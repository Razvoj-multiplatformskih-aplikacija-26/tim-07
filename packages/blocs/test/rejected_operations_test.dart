import 'dart:async';

import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

final class _Sender implements OperationSender {
  SendOutcome outcome = const RefusedByServer('nije dozvoljeno');
  var sent = 0;

  @override
  Future<SendOutcome> send(
    OfflineOperation operation, {
    required String idempotencyKey,
  }) async {
    sent++;
    return outcome;
  }
}

void main() {
  final now = DateTime(2026, 12, 6, 12);
  const user = UserId(1);
  late _Sender sender;
  late InMemoryOperationQueue queue;
  var rereads = 0;

  setUp(() {
    sender = _Sender();
    rereads = 0;
    queue = InMemoryOperationQueue(
      sender: sender,
      currentUser: () => user,
      clock: () => now,
    );
  });

  Future<void> settle() => pumpEventQueue(times: 50);

  Future<RejectedOperationsBloc> started() async {
    final bloc = RejectedOperationsBloc(
      queue: queue,
      onRejected: () async => rereads++,
    )..add(const RejectedOperationsStarted());
    await settle();
    return bloc;
  }

  const cancel = CancelOwnReservation(
    reservationId: ReservationId(5),
    expectedStatus: ReservationStatus.pending,
  );

  group('RejectedOperationsBloc', () {
    test('odbijena operacija se pokazuje, ne šalje se ponovo, a ekrani se ponovo čitaju sa servera', () async {
      final bloc = await started();
      await queue.enqueue(cancel);
      await queue.send();
      await settle();

      expect(bloc.state.count, 1);
      expect(bloc.state.rejected.single.operation, cancel);
      expect(bloc.state.rejected.single.rejection!.reason, 'nije dozvoljeno');
      expect(rereads, 1);

      await queue.send();
      await queue.send();
      expect(sender.sent, 1);
      await bloc.close();
    });

    test(
      'operacija koja čeka slanje nije odbijena i ne traži ponovno čitanje',
      () async {
        sender.outcome = const TryLater('nema veze');
        final bloc = await started();
        await queue.enqueue(cancel);
        await queue.send();
        await settle();

        expect(bloc.state.isEmpty, isTrue);
        expect(rereads, 0);
        await bloc.close();
      },
    );

    test('isporučena operacija ne ostavlja odbijanje', () async {
      sender.outcome = const Delivered();
      final bloc = await started();
      await queue.enqueue(cancel);
      await queue.send();
      await settle();

      expect(bloc.state.isEmpty, isTrue);
      expect(rereads, 0);
      await bloc.close();
    });

    test('odbijanje ostaje kada se Bloc ponovo napravi (ponovno pokretanje aplikacije)', () async {
      final first = await started();
      await queue.enqueue(cancel);
      await queue.send();
      await settle();
      await first.close();

      final second = await started();
      expect(second.state.count, 1);
      expect(
        rereads,
        2,
        reason: 'posle pokretanja se stanje ponovo čita sa servera',
      );
      await second.close();
    });

    test('potvrda uklanja jedno odbijanje, a ne dira ostala', () async {
      final bloc = await started();
      await queue.enqueue(cancel);
      await queue.enqueue(const AddFavorite(FieldId(2)));
      await queue.send();
      await settle();
      expect(bloc.state.count, 2);

      bloc.add(RejectionAcknowledged(bloc.state.rejected.first.key));
      await settle();

      expect(bloc.state.count, 1);
      expect(bloc.state.rejected.single.operation, cancel);
      await bloc.close();
    });

    test('potvrda svih prazni spisak', () async {
      final bloc = await started();
      await queue.enqueue(cancel);
      await queue.enqueue(const AddFavorite(FieldId(2)));
      await queue.send();
      await settle();

      bloc.add(const AllRejectionsAcknowledged());
      await settle();

      expect(bloc.state.isEmpty, isTrue);
      expect(await queue.watchQueue().first, isEmpty);
      await bloc.close();
    });

    test('najnovije odbijanje je prvo', () async {
      final bloc = await started();
      await queue.enqueue(cancel);
      await queue.enqueue(const AddFavorite(FieldId(2)));
      await queue.send();
      await settle();

      expect(
        bloc.state.rejected.first.operation,
        const AddFavorite(FieldId(2)),
      );
      await bloc.close();
    });

    test('odjava prazni spisak', () async {
      final bloc = await started();
      await queue.enqueue(cancel);
      await queue.send();
      await settle();

      bloc.add(const RejectedOperationsCleared());
      await settle();

      expect(bloc.state.isEmpty, isTrue);
      await bloc.close();
    });
  });
}
