import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:messages/messages.dart';

sealed class ReservationCancellationEvent extends Equatable {
  const ReservationCancellationEvent();

  @override
  List<Object?> get props => [];
}

/// Počni da pratiš red operacija (koja otkazivanja čekaju slanje).
final class ReservationCancellationStarted extends ReservationCancellationEvent {
  const ReservationCancellationStarted();
}

/// Odjava: prestani da pratiš red prethodnog korisnika.
final class ReservationCancellationCleared extends ReservationCancellationEvent {
  const ReservationCancellationCleared();
}

/// Otkaži svoju rezervaciju. Radi i bez mreže: operacija nosi stanje koje je korisnik video, a konačnu odluku
/// donosi server (odluka 9).
final class ReservationCancellationRequested extends ReservationCancellationEvent {
  final Reservation reservation;

  const ReservationCancellationRequested(this.reservation);

  @override
  List<Object?> get props => [reservation.id, reservation.status];
}

final class _CancellationQueueChanged extends ReservationCancellationEvent {
  const _CancellationQueueChanged();
}

final class ReservationCancellationState extends Equatable {
  /// Rezervacije čije otkazivanje čeka slanje; ekran ih lokalno prikazuje kao otkazane.
  final Set<ReservationId> waiting;

  /// Poruka kada otkazivanje nije upisano u red (npr. rok je prošao); `null` inače.
  final String? error;

  const ReservationCancellationState({this.waiting = const {}, this.error});

  bool isWaiting(ReservationId id) => waiting.contains(id);

  @override
  List<Object?> get props => [waiting, error];
}

final class ReservationCancellationBloc extends Bloc<ReservationCancellationEvent, ReservationCancellationState> {
  final OperationQueue queue;

  /// Pokreće slanje reda (`QueueRunner.nudge`), bez čekanja na korisnika.
  final Future<void> Function() nudge;

  /// Zove se kada otkazivanje napusti red bez odbijanja, da se rezervacije ponovo pročitaju sa servera.
  final Future<void> Function() onDelivered;

  final DateTime Function() _clock;

  StreamSubscription<List<QueuedOperation>>? _subscription;
  var _queued = const <QueuedOperation>[];

  ReservationCancellationBloc({
    required this.queue,
    required this.nudge,
    required this.onDelivered,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const ReservationCancellationState()) {
    on<ReservationCancellationStarted>(_onStarted);
    on<ReservationCancellationCleared>(_onCleared);
    on<ReservationCancellationRequested>(_onRequested);
    on<_CancellationQueueChanged>((event, emit) => emit(ReservationCancellationState(waiting: _waiting(_queued))));
  }

  static Set<ReservationId> _waiting(List<QueuedOperation> queued) => {
    for (final operation in queued)
      if (operation.isWaiting)
        if (operation.operation case CancelOwnReservation(:final reservationId)) reservationId,
  };

  static Set<ReservationId> _present(List<QueuedOperation> queued) => {
    for (final operation in queued)
      if (operation.operation case CancelOwnReservation(:final reservationId)) reservationId,
  };

  Future<void> _onStarted(ReservationCancellationStarted event, Emitter<ReservationCancellationState> emit) async {
    await _subscription?.cancel();
    _subscription = queue.watchQueue().listen((queued) {
      final delivered = _waiting(_queued).difference(_present(queued));
      _queued = queued;
      add(const _CancellationQueueChanged());
      // Ono što je nestalo iz reda bez odbijanja je stiglo na server: ekran dobija stanje sa servera.
      if (delivered.isNotEmpty) unawaited(onDelivered().catchError((Object _) {}));
    });
  }

  Future<void> _onCleared(ReservationCancellationCleared event, Emitter<ReservationCancellationState> emit) async {
    await _subscription?.cancel();
    _subscription = null;
    _queued = const [];
    emit(const ReservationCancellationState());
  }

  Future<void> _onRequested(
    ReservationCancellationRequested event,
    Emitter<ReservationCancellationState> emit,
  ) async {
    final reservation = event.reservation;
    // Isto pravilo roka kao na serveru (5 sati pre početka); vreme sa telefona služi samo za ranu poruku, a
    // konačnu odluku donosi server po svom vremenu (odluka 6).
    final error = validateCancellation(reservation: reservation, now: _clock());
    if (error != null) {
      emit(ReservationCancellationState(waiting: state.waiting, error: validationMessage(error)));
      return;
    }
    if (_waiting(_queued).contains(reservation.id)) return;
    await queue.enqueue(
      CancelOwnReservation(reservationId: reservation.id, expectedStatus: reservation.status),
    );
    unawaited(nudge().catchError((Object _) {}));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
