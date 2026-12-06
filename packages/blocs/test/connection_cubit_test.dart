import 'dart:async';

import 'package:blocs/blocs.dart';
import 'package:test/test.dart';

final class _Timers {
  final scheduled = <(Duration, void Function())>[];

  Timer start(Duration delay, void Function() run) {
    scheduled.add((delay, run));
    return Timer(const Duration(days: 1), () {});
  }

  void fireLast() => scheduled.last.$2();
}

void main() {
  late StreamController<bool> reachability;
  late _Timers timers;
  late bool serverUp;
  var probes = 0;
  late ConnectionCubit cubit;

  setUp(() {
    reachability = StreamController<bool>.broadcast();
    timers = _Timers();
    serverUp = false;
    probes = 0;
    cubit = ConnectionCubit(
      reachability: reachability.stream,
      probe: () async {
        probes++;
        reachability.add(serverUp);
        return serverUp;
      },
      recheck: const Duration(seconds: 5),
      startTimer: timers.start,
    );
  });

  tearDown(() async {
    await cubit.close();
    await reachability.close();
  });

  Future<void> settle() => pumpEventQueue(times: 20);

  test('počinje na vezi: bez dokaza o suprotnom nema upozorenja', () {
    expect(cubit.state, ConnectionStatus.online);
  });

  test('poziv bez odgovora javlja da nema veze i zakazuje proveru', () async {
    reachability.add(false);
    await settle();

    expect(cubit.state, ConnectionStatus.offline);
    expect(timers.scheduled.single.$1, const Duration(seconds: 5));
  });

  test(
    'provera dok veze nema se ponavlja, a kada server odgovori oznaka nestaje',
    () async {
      reachability.add(false);
      await settle();

      timers.fireLast();
      await settle();
      expect(probes, 1);
      expect(cubit.state, ConnectionStatus.offline);
      expect(timers.scheduled, hasLength(2));

      serverUp = true;
      timers.fireLast();
      await settle();

      expect(probes, 2);
      expect(cubit.state, ConnectionStatus.online);
      expect(
        timers.scheduled,
        hasLength(2),
        reason: 'kada je veza tu, provera se ne zakazuje',
      );
    },
  );

  test('odgovor servera na običan poziv vraća vezu bez provere', () async {
    reachability.add(false);
    await settle();
    reachability.add(true);
    await settle();

    expect(cubit.state, ConnectionStatus.online);
    expect(probes, 0);
  });

  test('više uzastopnih padova ne zakazuje više provera odjednom', () async {
    reachability
      ..add(false)
      ..add(false)
      ..add(false);
    await settle();

    expect(timers.scheduled, hasLength(1));
  });

  test('alwaysOnline nikad ne pokazuje upozorenje', () async {
    final online = ConnectionCubit.alwaysOnline();
    expect(online.state, ConnectionStatus.online);
    await online.close();
  });
}
