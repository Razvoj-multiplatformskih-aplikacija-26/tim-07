import 'dart:async';
import 'dart:collection';

import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:test/test.dart';

final class ScriptedSender implements OperationSender {
  ScriptedSender(Iterable<SendOutcome> outcomes) : _outcomes = Queue.of(outcomes);

  final Queue<SendOutcome> _outcomes;
  var attempts = 0;

  @override
  Future<SendOutcome> send(OfflineOperation operation, {required String idempotencyKey}) async {
    attempts++;
    return _outcomes.isEmpty ? const Delivered() : _outcomes.removeFirst();
  }
}

final class FakeTimer implements Timer {
  FakeTimer(this.delay, this.run);

  final Duration delay;
  final void Function() run;
  var _active = true;

  @override
  void cancel() => _active = false;

  @override
  bool get isActive => _active;

  @override
  int get tick => 0;

  void fire() {
    _active = false;
    run();
  }
}

void main() {
  late List<FakeTimer> timers;
  late ScriptedSender sender;
  late InMemoryOperationQueue queue;
  late QueueRunner runner;
  UserId? signedIn;

  void setUpWith(List<SendOutcome> outcomes) {
    timers = [];
    signedIn = const UserId(1);
    sender = ScriptedSender(outcomes);
    queue = InMemoryOperationQueue(sender: sender, currentUser: () => signedIn, clock: () => DateTime(2026, 12, 3));
    runner = QueueRunner(
      queue: queue,
      startTimer: (delay, run) {
        final timer = FakeTimer(delay, run);
        timers.add(timer);
        return timer;
      },
    );
  }

  test('pri pokretanju red šalje bez akcije korisnika', () async {
    setUpWith([]);
    await queue.enqueue(const AddFavorite(FieldId(1)));

    await runner.start();

    expect(sender.attempts, 1);
    expect(await queue.watchQueue().first, isEmpty);
    expect(timers, isEmpty);
  });

  test('bez veze red pokušava ponovo posle 2, pa 4, pa 8 sekundi', () async {
    setUpWith([const TryLater('nema veze'), const TryLater('nema veze'), const TryLater('nema veze')]);
    await queue.enqueue(const AddFavorite(FieldId(1)));

    await runner.start();
    timers.last.fire();
    await pumpEventQueue();
    timers.last.fire();
    await pumpEventQueue();

    expect(timers.map((timer) => timer.delay.inSeconds), [2, 4, 8]);
    expect(sender.attempts, 3);
  });

  test('povratak veze šalje odmah i vraća razmak na početak', () async {
    setUpWith([const TryLater('nema veze'), const TryLater('nema veze')]);
    await queue.enqueue(const AddFavorite(FieldId(1)));
    await runner.start();
    timers.last.fire();
    await pumpEventQueue();
    expect(runner.failures, 2);

    await runner.nudge();

    expect(timers.first.isActive, isFalse);
    expect(runner.failures, 0);
    expect(await queue.watchQueue().first, isEmpty);
    expect(runner.retryScheduled, isFalse);
  });

  test('odbijena operacija ne pokreće ponavljanje', () async {
    setUpWith([const RefusedByServer('already_rated')]);
    await queue.enqueue(const RateField(reservationId: ReservationId(1), rating: 4));

    await runner.start();

    expect(timers, isEmpty);
    expect((await queue.watchQueue().first).single.isRejected, isTrue);
  });

  test('posle odjave red ne šalje tuđe operacije i ne ponavlja', () async {
    setUpWith([]);
    await queue.enqueue(const AddFavorite(FieldId(1)));
    signedIn = null;

    await runner.start();

    expect((sender.attempts, timers.length), (0, 0));
  });

  test('zaustavljen pokretač otkazuje zakazan pokušaj', () async {
    setUpWith([const TryLater('nema veze')]);
    await queue.enqueue(const AddFavorite(FieldId(1)));
    await runner.start();

    runner.stop();

    expect(timers.single.isActive, isFalse);
  });
}
