import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

sealed class FieldRatingEvent extends Equatable {
  const FieldRatingEvent();

  @override
  List<Object?> get props => [];
}

/// Počni da pratiš red operacija (koje ocene čekaju slanje).
final class FieldRatingStarted extends FieldRatingEvent {
  const FieldRatingStarted();
}

/// Oceni teren posle završene rezervacije. Radi i bez mreže; konačnu odluku donosi server.
final class FieldRatingSubmitted extends FieldRatingEvent {
  final Reservation reservation;
  final int rating;
  final String? comment;

  const FieldRatingSubmitted({required this.reservation, required this.rating, this.comment});

  @override
  List<Object?> get props => [reservation.id, rating, comment];
}

/// Odjava: prestani da pratiš red prethodnog korisnika.
final class FieldRatingCleared extends FieldRatingEvent {
  const FieldRatingCleared();
}

final class _RatingQueueChanged extends FieldRatingEvent {
  const _RatingQueueChanged();
}

final class FieldRatingState extends Equatable {
  /// Rezervacije čija ocena čeka slanje.
  final Set<ReservationId> waiting;

  /// Poruka kada ocena nije upisana u red (npr. rezervacija nije završena); `null` inače.
  final String? error;

  const FieldRatingState({this.waiting = const {}, this.error});

  bool isWaiting(ReservationId id) => waiting.contains(id);

  @override
  List<Object?> get props => [waiting, error];
}

final class FieldRatingBloc extends Bloc<FieldRatingEvent, FieldRatingState> {
  final OperationQueue queue;
  final Future<void> Function() nudge;

  /// Ocena je stigla na server: ekrani dobijaju rezervaciju sa dodeljenom ocenom.
  final Future<void> Function() onDelivered;

  StreamSubscription<List<QueuedOperation>>? _subscription;
  var _queued = const <QueuedOperation>[];

  FieldRatingBloc({required this.queue, required this.nudge, this.onDelivered = _nothing}) : super(const FieldRatingState()) {
    on<FieldRatingStarted>(_onStarted);
    on<FieldRatingSubmitted>(_onSubmitted);
    on<FieldRatingCleared>((event, emit) async {
      await _subscription?.cancel();
      _subscription = null;
      _queued = const [];
      emit(const FieldRatingState());
    });
    on<_RatingQueueChanged>((event, emit) => emit(FieldRatingState(waiting: _waiting())));
  }

  static Future<void> _nothing() async {}

  static Set<ReservationId> _present(List<QueuedOperation> queued) => {
    for (final operation in queued)
      if (operation.operation case RateField(:final reservationId)) reservationId,
  };

  Set<ReservationId> _waiting() => {
    for (final queued in _queued)
      if (queued.isWaiting)
        if (queued.operation case RateField(:final reservationId)) reservationId,
  };

  Future<void> _onStarted(FieldRatingStarted event, Emitter<FieldRatingState> emit) async {
    await _subscription?.cancel();
    _subscription = queue.watchQueue().listen((queued) {
      final delivered = _waiting().difference(_present(queued));
      _queued = queued;
      add(const _RatingQueueChanged());
      if (delivered.isNotEmpty) unawaited(onDelivered().catchError((Object _) {}));
    });
  }

  Future<void> _onSubmitted(FieldRatingSubmitted event, Emitter<FieldRatingState> emit) async {
    // Ista pravila kao na serveru (rezervacija završena, ocena 1-5); da je teren već ocenjen, kaže tek server.
    final error = validateFieldRating(
      reservation: event.reservation,
      rating: event.rating,
      comment: event.comment,
      alreadyRated: _waiting().contains(event.reservation.id),
    );
    if (error != null) {
      emit(FieldRatingState(waiting: state.waiting, error: error.message));
      return;
    }
    await queue.enqueue(
      RateField(reservationId: event.reservation.id, rating: event.rating, comment: event.comment),
    );
    unawaited(nudge().catchError((Object _) {}));
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
