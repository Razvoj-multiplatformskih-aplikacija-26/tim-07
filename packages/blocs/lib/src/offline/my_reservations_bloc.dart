import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:messages/messages.dart';

sealed class MyReservationsEvent extends Equatable {
  const MyReservationsEvent();

  @override
  List<Object?> get props => [];
}

final class MyReservationsStarted extends MyReservationsEvent {
  const MyReservationsStarted();
}

final class MyReservationsRefreshed extends MyReservationsEvent {
  const MyReservationsRefreshed();
}

final class MyReservationsCleared extends MyReservationsEvent {
  const MyReservationsCleared();
}

final class MyReservationsStored extends MyReservationsEvent {
  final Synced<List<Reservation>>? stored;
  final int generation;

  const MyReservationsStored(this.stored, this.generation);

  @override
  List<Object?> get props => [stored?.value, stored?.refreshedAt, generation];
}

sealed class MyReservationsState extends Equatable {
  const MyReservationsState();

  @override
  List<Object?> get props => [];
}

final class MyReservationsInitial extends MyReservationsState {
  const MyReservationsInitial();
}

final class MyReservationsLoading extends MyReservationsState {
  const MyReservationsLoading();
}

final class MyReservationsLoaded extends MyReservationsState {
  final List<Reservation> reservations;
  final DateTime refreshedAt;
  final String? refreshFailure;

  MyReservationsLoaded({
    required List<Reservation> reservations,
    required this.refreshedAt,
    this.refreshFailure,
  }) : reservations = List.unmodifiable(
         [...reservations]..sort((a, b) => b.startTime.compareTo(a.startTime)),
       );

  Reservation? byId(ReservationId id) =>
      reservations.where((reservation) => reservation.id == id).firstOrNull;

  @override
  List<Object?> get props => [reservations, refreshedAt, refreshFailure];
}

final class MyReservationsError extends MyReservationsState {
  final String message;

  const MyReservationsError(this.message);

  @override
  List<Object?> get props => [message];
}

final class MyReservationsBloc
    extends Bloc<MyReservationsEvent, MyReservationsState> {
  MyReservationsBloc({required this.feed})
    : super(const MyReservationsInitial()) {
    on<MyReservationsStarted>(_onStarted);
    on<MyReservationsRefreshed>((event, emit) => _refresh(emit));
    on<MyReservationsCleared>(_onCleared);
    on<MyReservationsStored>(_onStored);
  }

  final MyReservationsFeed feed;
  StreamSubscription<Synced<List<Reservation>>?>? _watch;
  Synced<List<Reservation>>? _stored;
  String? _refreshFailure;
  var _generation = 0;

  Future<void> _onStarted(
    MyReservationsStarted event,
    Emitter<MyReservationsState> emit,
  ) async {
    final generation = ++_generation;
    final previous = _watch;
    _watch = null;
    _stored = null;
    _refreshFailure = null;
    emit(const MyReservationsLoading());
    await previous?.cancel();
    if (generation != _generation) return;
    _watch = feed.watchReservations().listen((stored) {
      if (generation == _generation) {
        add(MyReservationsStored(stored, generation));
      }
    });
    await _refresh(emit);
  }

  Future<void> _refresh(Emitter<MyReservationsState> emit) async {
    if (_watch == null) return;
    final generation = _generation;
    try {
      await feed.refreshReservations();
      if (generation != _generation) return;
      _refreshFailure = null;
    } catch (error) {
      if (generation != _generation) return;
      _refreshFailure = describeError(error);
      if (_stored == null) {
        emit(MyReservationsError(_refreshFailure!));
        return;
      }
    }
    final stored = _stored;
    if (stored != null) emit(_loaded(stored));
  }

  void _onStored(
    MyReservationsStored event,
    Emitter<MyReservationsState> emit,
  ) {
    if (event.generation != _generation) return;
    _stored = event.stored;
    final stored = event.stored;
    if (stored != null) emit(_loaded(stored));
  }

  Future<void> _onCleared(
    MyReservationsCleared event,
    Emitter<MyReservationsState> emit,
  ) async {
    _generation++;
    final previous = _watch;
    _watch = null;
    _stored = null;
    _refreshFailure = null;
    emit(const MyReservationsInitial());
    await previous?.cancel();
  }

  MyReservationsLoaded _loaded(Synced<List<Reservation>> stored) =>
      MyReservationsLoaded(
        reservations: stored.value,
        refreshedAt: stored.refreshedAt,
        refreshFailure: _refreshFailure,
      );

  @override
  Future<void> close() async {
    await _watch?.cancel();
    return super.close();
  }
}
