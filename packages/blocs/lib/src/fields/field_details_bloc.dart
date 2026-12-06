import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:messages/messages.dart';

/// Detalj jednog terena za adresu `/fields/:fieldId`.
sealed class FieldDetailsEvent extends Equatable {
  const FieldDetailsEvent();

  @override
  List<Object?> get props => [];
}

/// Učitaj teren (i „Pokušaj ponovo“).
final class FieldDetailsRequested extends FieldDetailsEvent {
  final FieldId fieldId;

  const FieldDetailsRequested(this.fieldId);

  @override
  List<Object?> get props => [fieldId];
}

final class FieldDetailsStored extends FieldDetailsEvent {
  final FieldId fieldId;
  final SportsField? field;

  const FieldDetailsStored(this.fieldId, this.field);

  @override
  List<Object?> get props => [fieldId, field];
}

sealed class FieldDetailsState extends Equatable {
  const FieldDetailsState();

  @override
  List<Object?> get props => [];
}

final class FieldDetailsLoading extends FieldDetailsState {
  const FieldDetailsLoading();
}

final class FieldDetailsLoaded extends FieldDetailsState {
  final SportsField field;

  const FieldDetailsLoaded(this.field);

  @override
  List<Object?> get props => [field];
}

/// Teren ne postoji ili nije javan. Za korisnika je to isto: ne vidi ga.
final class FieldDetailsNotFound extends FieldDetailsState {
  const FieldDetailsNotFound();
}

final class FieldDetailsError extends FieldDetailsState {
  /// Poruka za korisnika (nikad tehnički tekst).
  final String message;

  const FieldDetailsError(this.message);

  @override
  List<Object?> get props => [message];
}

final class FieldDetailsBloc
    extends Bloc<FieldDetailsEvent, FieldDetailsState> {
  final SportsFieldRepository repository;
  final FieldsFeed? feed;

  var _request = 0;
  StreamSubscription<SportsField?>? _watch;
  FieldId? _watched;
  SportsField? _stored;
  var _refreshing = false;

  FieldDetailsBloc({required this.repository, this.feed})
    : super(const FieldDetailsLoading()) {
    on<FieldDetailsRequested>(_onRequested);
    on<FieldDetailsStored>(_onStored);
  }

  Future<void> _onRequestedFromFeed(
    FieldsFeed feed,
    FieldId id,
    Emitter<FieldDetailsState> emit,
  ) async {
    if (_watched != id) {
      final previous = _watch;
      _watched = id;
      _stored = null;
      _watch = feed
          .watchField(id)
          .listen((field) => add(FieldDetailsStored(id, field)));
      await previous?.cancel();
    }
    if (_stored == null) emit(const FieldDetailsLoading());
    _refreshing = true;
    try {
      await feed.refreshField(id);
      _refreshing = false;
      if (_watched != id) return;
      final stored = _stored;
      emit(
        stored == null || !isFieldPublic(stored)
            ? const FieldDetailsNotFound()
            : FieldDetailsLoaded(stored),
      );
    } catch (error) {
      _refreshing = false;
      if (_watched != id) return;
      final stored = _stored;
      emit(
        stored == null
            ? FieldDetailsError(describeError(error))
            : _shown(stored),
      );
    }
  }

  void _onStored(FieldDetailsStored event, Emitter<FieldDetailsState> emit) {
    if (event.fieldId != _watched) return;
    _stored = event.field;
    final field = event.field;
    if (field != null) {
      emit(_shown(field));
    } else if (!_refreshing && state is FieldDetailsLoaded) {
      emit(const FieldDetailsNotFound());
    }
  }

  FieldDetailsState _shown(SportsField field) => isFieldPublic(field)
      ? FieldDetailsLoaded(field)
      : const FieldDetailsNotFound();

  @override
  Future<void> close() async {
    await _watch?.cancel();
    return super.close();
  }

  Future<void> _onRequested(
    FieldDetailsRequested event,
    Emitter<FieldDetailsState> emit,
  ) async {
    final feed = this.feed;
    if (feed != null) return _onRequestedFromFeed(feed, event.fieldId, emit);
    final request = ++_request;
    emit(const FieldDetailsLoading());

    try {
      final field = await repository.getFieldById(event.fieldId);
      if (request != _request) return;

      // Neodobren ili neaktivan teren nije u javnom katalogu, pa ga posetilac
      // ne vidi ni preko adrese.
      emit(
        field == null || !isFieldPublic(field)
            ? const FieldDetailsNotFound()
            : FieldDetailsLoaded(field),
      );
    } catch (error) {
      if (request != _request) return;
      emit(FieldDetailsError(describeError(error)));
    }
  }
}
