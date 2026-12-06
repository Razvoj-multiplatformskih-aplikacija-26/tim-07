import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

sealed class RejectedOperationsEvent extends Equatable {
  const RejectedOperationsEvent();

  @override
  List<Object?> get props => [];
}

/// Počni da pratiš odbijene operacije u redu (i one sačuvane pre ponovnog pokretanja aplikacije).
final class RejectedOperationsStarted extends RejectedOperationsEvent {
  const RejectedOperationsStarted();
}

/// Odjava: prestani da pratiš red prethodnog korisnika.
final class RejectedOperationsCleared extends RejectedOperationsEvent {
  const RejectedOperationsCleared();
}

/// Korisnik je pročitao odbijanje: uklanja se iz lokalne baze.
final class RejectionAcknowledged extends RejectedOperationsEvent {
  final String key;

  const RejectionAcknowledged(this.key);

  @override
  List<Object?> get props => [key];
}

final class AllRejectionsAcknowledged extends RejectedOperationsEvent {
  const AllRejectionsAcknowledged();
}

final class _RejectedQueueChanged extends RejectedOperationsEvent {
  const _RejectedQueueChanged();
}

final class RejectedOperationsState extends Equatable {
  /// Odbijene izmene, od najnovije; ostaju dok ih korisnik ne potvrdi.
  final List<QueuedOperation> rejected;

  const RejectedOperationsState({this.rejected = const []});

  int get count => rejected.length;

  bool get isEmpty => rejected.isEmpty;

  @override
  List<Object?> get props => [
    rejected.map((operation) => operation.key).toList(),
  ];
}

/// Odbijena operacija izlazi iz reda i ne šalje se ponovo, ali ostaje u lokalnoj bazi dok je korisnik ne potvrdi
/// (odluka 8). Ovaj Bloc ih pokazuje (spisak i obaveštenje) i čim se pojavi novo odbijanje traži da se ono što ekrani
/// prikazuju ponovo pročita sa servera, pa se lokalno stanje vraća na serversko.
final class RejectedOperationsBloc
    extends Bloc<RejectedOperationsEvent, RejectedOperationsState> {
  final OperationQueue queue;

  /// Ponovo čitanje feed-ova sa servera posle odbijanja. Greška (nema mreže) se ignoriše: lokalno stanje se ionako
  /// više ne menja operacijom koja je odbijena.
  final Future<void> Function() onRejected;

  StreamSubscription<List<QueuedOperation>>? _subscription;
  var _seen = const <String>{};
  var _rejected = const <QueuedOperation>[];

  RejectedOperationsBloc({required this.queue, required this.onRejected})
    : super(const RejectedOperationsState()) {
    on<RejectedOperationsStarted>(_onStarted);
    on<RejectedOperationsCleared>(_onCleared);
    on<RejectionAcknowledged>((event, emit) => queue.acknowledge(event.key));
    on<AllRejectionsAcknowledged>((event, emit) async {
      for (final operation in _rejected) {
        await queue.acknowledge(operation.key);
      }
    });
    on<_RejectedQueueChanged>(
      (event, emit) => emit(RejectedOperationsState(rejected: _rejected)),
    );
  }

  Future<void> _onStarted(
    RejectedOperationsStarted event,
    Emitter<RejectedOperationsState> emit,
  ) async {
    await _subscription?.cancel();
    _seen = const {};
    _subscription = queue.watchQueue().listen((queued) {
      _rejected = [
        for (final operation in queued.reversed)
          if (operation.isRejected) operation,
      ];
      final keys = {for (final operation in _rejected) operation.key};
      final fresh = keys.difference(_seen);
      _seen = keys;
      add(const _RejectedQueueChanged());
      if (fresh.isNotEmpty) unawaited(onRejected().catchError((Object _) {}));
    });
  }

  Future<void> _onCleared(
    RejectedOperationsCleared event,
    Emitter<RejectedOperationsState> emit,
  ) async {
    await _subscription?.cancel();
    _subscription = null;
    _seen = const {};
    _rejected = const [];
    emit(const RejectedOperationsState());
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
