import '../ids.dart';

/// Omiljeni tereni prijavljenog korisnika. Dodavanje i uklanjanje su namerno
/// idempotentni: dodavanje već omiljenog i uklanjanje neomiljenog nije greška
/// (ista namera, odluka 9), pa ih red operacija sme da ponovi.
abstract interface class FavoriteRepository {
  Future<Set<FieldId>> getFavorites();

  /// Teren koji korisnik ne sme da vidi server odbija kao nepostojeći.
  Future<void> addFavorite(FieldId id);

  Future<void> removeFavorite(FieldId id);
}
