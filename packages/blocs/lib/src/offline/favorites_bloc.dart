import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

sealed class FavoritesEvent extends Equatable {
  const FavoritesEvent();

  @override
  List<Object?> get props => [];
}

/// Počni da pratiš omiljene i red operacija; osvežava sa servera ako veze ima.
final class FavoritesStarted extends FavoritesEvent {
  const FavoritesStarted();
}

/// „Pokušaj ponovo“ / povlačenje za osvežavanje.
final class FavoritesRefreshRequested extends FavoritesEvent {
  const FavoritesRefreshRequested();
}

/// Dodaj teren u omiljene ako nije, a ukloni ako jeste. Radi i bez mreže.
final class FavoriteToggled extends FavoritesEvent {
  final FieldId fieldId;

  const FavoriteToggled(this.fieldId);

  @override
  List<Object?> get props => [fieldId];
}

/// Odjava: prestani da pratiš i zaboravi omiljene prethodnog korisnika.
final class FavoritesCleared extends FavoritesEvent {
  const FavoritesCleared();
}

final class _FavoritesChanged extends FavoritesEvent {
  const _FavoritesChanged();
}

/// Omiljeni kako ih korisnik vidi: poslednje stanje sa servera (iz lokalne baze) sa operacijama koje čekaju
/// slanje već primenjenim, da ekran odmah pokaže promenu.
final class FavoritesState extends Equatable {
  /// `false` dok na uređaju još nema sačuvanih omiljenih (pre prvog osvežavanja).
  final bool hasData;

  final Set<FieldId> favorites;

  /// Tereni čija promena još čeka slanje („čeka slanje“ uz njih).
  final Set<FieldId> waiting;

  /// Kada su omiljeni poslednji put uspešno osvežavani sa servera.
  final DateTime? refreshedAt;

  const FavoritesState({
    this.hasData = false,
    this.favorites = const {},
    this.waiting = const {},
    this.refreshedAt,
  });

  bool isFavorite(FieldId id) => favorites.contains(id);

  bool isWaiting(FieldId id) => waiting.contains(id);

  @override
  List<Object?> get props => [hasData, favorites, waiting, refreshedAt];
}

final class FavoritesBloc extends Bloc<FavoritesEvent, FavoritesState> {
  final FavoritesFeed feed;
  final OperationQueue queue;

  /// Pokreće slanje reda (`QueueRunner.nudge`), bez čekanja na korisnika.
  final Future<void> Function() nudge;

  StreamSubscription<Synced<Set<FieldId>>?>? _feedSubscription;
  StreamSubscription<List<QueuedOperation>>? _queueSubscription;
  Synced<Set<FieldId>>? _stored;
  var _queued = const <QueuedOperation>[];

  FavoritesBloc({required this.feed, required this.queue, required this.nudge})
    : super(const FavoritesState()) {
    on<FavoritesStarted>(_onStarted);
    on<FavoritesRefreshRequested>(_onRefresh);
    on<FavoriteToggled>(_onToggled);
    on<FavoritesCleared>(_onCleared);
    on<_FavoritesChanged>((event, emit) => emit(_combine()));
  }

  Future<void> _onStarted(FavoritesStarted event, Emitter<FavoritesState> emit) async {
    await _feedSubscription?.cancel();
    await _queueSubscription?.cancel();
    _feedSubscription = feed.watchFavorites().listen((stored) {
      _stored = stored;
      add(const _FavoritesChanged());
    });
    _queueSubscription = queue.watchQueue().listen((queued) {
      final delivered = _waitingFavorites(_queued).difference(_favoriteKeys(queued));
      _queued = queued;
      add(const _FavoritesChanged());
      // Operacija koja je izašla iz reda bez odbijanja je stigla na server: stanje se čita sa servera, da ekran
      // ne bi pokazao staro dok ne stigne sledeće osvežavanje.
      if (delivered.isNotEmpty) unawaited(_refresh());
    });
    await _refresh();
  }

  Future<void> _onCleared(FavoritesCleared event, Emitter<FavoritesState> emit) async {
    await _feedSubscription?.cancel();
    await _queueSubscription?.cancel();
    _feedSubscription = null;
    _queueSubscription = null;
    _stored = null;
    _queued = const [];
    emit(const FavoritesState());
  }

  Future<void> _onRefresh(FavoritesRefreshRequested event, Emitter<FavoritesState> emit) => _refresh();

  /// Bez mreže osvežavanje ne uspe, a podaci u bazi ostaju; razlog beleži feed (stanje sinhronizacije).
  Future<void> _refresh() async {
    try {
      await feed.refreshFavorites();
    } on Object {
      return;
    }
  }

  Future<void> _onToggled(FavoriteToggled event, Emitter<FavoritesState> emit) async {
    final operation = state.isFavorite(event.fieldId) ? RemoveFavorite(event.fieldId) : AddFavorite(event.fieldId);
    await queue.enqueue(operation);
    unawaited(nudge().catchError((Object _) {}));
  }

  static Set<String> _waitingFavorites(List<QueuedOperation> queued) => {
    for (final operation in queued)
      if (operation.isWaiting && (operation.operation is AddFavorite || operation.operation is RemoveFavorite))
        operation.key,
  };

  static Set<String> _favoriteKeys(List<QueuedOperation> queued) => {
    for (final operation in queued)
      if (operation.operation is AddFavorite || operation.operation is RemoveFavorite) operation.key,
  };

  FavoritesState _combine() {
    final favorites = {...?_stored?.value};
    final waiting = <FieldId>{};
    for (final queued in _queued) {
      if (!queued.isWaiting) continue;
      switch (queued.operation) {
        case AddFavorite(:final fieldId):
          favorites.add(fieldId);
          waiting.add(fieldId);
        case RemoveFavorite(:final fieldId):
          favorites.remove(fieldId);
          waiting.add(fieldId);
        case RateField() || CancelOwnReservation():
          break;
      }
    }
    return FavoritesState(
      hasData: _stored != null,
      favorites: Set.unmodifiable(favorites),
      waiting: Set.unmodifiable(waiting),
      refreshedAt: _stored?.refreshedAt,
    );
  }

  @override
  Future<void> close() async {
    await _feedSubscription?.cancel();
    await _queueSubscription?.cancel();
    return super.close();
  }
}
