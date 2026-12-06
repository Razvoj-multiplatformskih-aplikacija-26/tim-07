import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';

import 'field_filters.dart';

enum LocationNotice { denied, unavailable }

/// Katalog terena. Svako stanje nosi filtere, pa ih ni učitavanje ni greška
/// ne brišu (isto kao u primeru Rafstoran, gde svako stanje nosi dan i broj osoba).
sealed class FieldsState extends Equatable {
  final FieldFilters filters;
  final GeoPoint? origin;
  final LocationNotice? locationNotice;

  const FieldsState({
    this.filters = const FieldFilters(),
    this.origin,
    this.locationNotice,
  });

  /// Svi učitani tereni, ili prazna lista dok nisu učitani.
  List<SportsField> get fields => const [];

  /// Sportovi koji postoje u katalogu: iz njih se prave čipovi brzog filtera.
  /// Ne zavise od izabranog sporta, pa čip ne nestaje kada se izabere.
  List<SportType> get sports => const [];

  double? kmTo(SportsField field) {
    final from = origin;
    final to = field.location;
    return from == null || to == null ? null : distanceKm(from, to);
  }

  @override
  List<Object?> get props => [filters, origin, locationNotice];
}

final class FieldsInitial extends FieldsState {
  const FieldsInitial({super.filters, super.origin, super.locationNotice});
}

final class FieldsLoading extends FieldsState {
  const FieldsLoading({super.filters, super.origin, super.locationNotice});
}

final class FieldsError extends FieldsState {
  /// Poruka za korisnika (nikad tehnički tekst).
  final String message;

  const FieldsError(
    this.message, {
    super.filters,
    super.origin,
    super.locationNotice,
  });

  @override
  List<Object?> get props => [...super.props, message];
}

/// Izvor nema nijedan javan teren. Nije isto što i „filteri ništa ne pronalaze“.
final class FieldsEmpty extends FieldsState {
  const FieldsEmpty({super.filters, super.origin, super.locationNotice});
}

final class FieldsLoaded extends FieldsState {
  @override
  final List<SportsField> fields;

  /// Tereni koji odgovaraju filterima, već u traženom redosledu. Može biti
  /// prazna lista kada filteri ništa ne pronađu.
  final List<SportsField> visible;

  @override
  final List<SportType> sports;

  final DateTime? refreshedAt;

  final String? refreshFailure;

  FieldsLoaded({
    required List<SportsField> fields,
    required super.filters,
    super.origin,
    super.locationNotice,
    this.refreshedAt,
    this.refreshFailure,
  }) : fields = List.unmodifiable(fields),
       visible = List.unmodifiable(
         applyFieldFilters(fields, filters, origin: origin),
       ),
       sports = List.unmodifiable(availableSports(fields));

  @override
  List<Object?> get props => [
    ...super.props,
    fields,
    refreshedAt,
    refreshFailure,
  ];
}
