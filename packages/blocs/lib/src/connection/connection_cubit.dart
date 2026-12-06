import 'dart:async';

import 'package:bloc/bloc.dart';

typedef StartRecheck = Timer Function(Duration delay, void Function() run);

/// Da li se server vidi (T91). Aplikacija pokazuje oznaku „nema veze“ dok je stanje [offline].
enum ConnectionStatus { online, offline }

/// Prati dostupnost servera: [reachability] javlja ishod svakog poziva, a dok veze nema, [probe] se ponavlja na
/// svakih [recheck] dok server ne odgovori, pa oznaka nestaje bez ponovnog učitavanja stranice.
///
/// Počinje kao [ConnectionStatus.online]: bez dokaza o suprotnom korisniku se ne pokazuje upozorenje.
final class ConnectionCubit extends Cubit<ConnectionStatus> {
  ConnectionCubit({
    required Stream<bool> reachability,
    required this._probe,
    this.recheck = const Duration(seconds: 5),
    StartRecheck? startTimer,
  }) : _startTimer = startTimer ?? Timer.new,
       super(ConnectionStatus.online) {
    _subscription = reachability.listen(_onReachability);
  }

  /// Uvek na vezi: za demo režim i testove bez servera.
  ConnectionCubit.alwaysOnline()
    : recheck = Duration.zero,
      _probe = (() async => true),
      _startTimer = Timer.new,
      super(ConnectionStatus.online);

  final Duration recheck;
  final Future<bool> Function() _probe;
  final StartRecheck _startTimer;
  StreamSubscription<bool>? _subscription;
  Timer? _timer;

  bool get isOffline => state == ConnectionStatus.offline;

  void _onReachability(bool reachable) {
    if (isClosed) return;
    if (reachable) {
      _timer?.cancel();
      _timer = null;
      emit(ConnectionStatus.online);
      return;
    }
    emit(ConnectionStatus.offline);
    _schedule();
  }

  void _schedule() {
    if (_timer?.isActive ?? false) return;
    _timer = _startTimer(recheck, () async {
      _timer = null;
      // Ishod ponovo stiže kroz [reachability]; ako probe ne stigne do servera, pokušaj se nastavlja.
      final reachable = await _probe();
      if (!reachable && !isClosed && isOffline) _schedule();
    });
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    await _subscription?.cancel();
    return super.close();
  }
}
