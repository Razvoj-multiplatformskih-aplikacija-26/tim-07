
import '../enums.dart';
import '../ids.dart';
import 'app_user.dart';

/// Rezervacija sportskog terena.
///
/// Ovo je glavni domenski model Terenza.
/// Koriste ga i mobilna aplikacija i backoffice.
final class Reservation {
  final ReservationId id;

  /// Teren koji je rezervisan.
  final FieldId fieldId;

  /// Korisnik koji je napravio rezervaciju.
  final UserId userId;

  /// Početak i kraj rezervisanog termina.
  final DateTime startTime;
  final DateTime endTime;

  /// Ukupna cena u dinarima u trenutku rezervisanja.
  final int totalPrice;

  /// Trenutni status rezervacije.
  final ReservationStatus status;

  /// Evidencija plaćanja, bez online naplate u KT1.
  final PaymentStatus paymentStatus;

  /// Vreme kada je korisnik potvrdio dolazak.
  /// null znači da check-in nije izvršen.
  final DateTime? checkedInAt;

  /// Opcioni razlog otkazivanja ili odbijanja.
  final String? cancellationReason;

  /// Vreme kreiranja rezervacije.
  final DateTime createdAt;

  /// Ko je rezervisao, kako ga vidi osoblje terena. Server ga šalje samo
  /// vlasniku terena i administratoru (korisnik svoju rezervaciju ne vidi sa
  /// ovim poljem), pa je `null` kada ga ima samo [userId]. Ekran tada piše
  /// „Obrisan nalog“, ne tuđe ime.
  final AppUser? customer;

  /// Ocena (1-5) koju je rezervisao dao terenu za ovu rezervaciju; `null` dok teren nije ocenjen.
  final int? fieldRating;

  const Reservation({
    required this.id,
    required this.fieldId,
    required this.userId,
    required this.startTime,
    required this.endTime,
    required this.totalPrice,
    required this.status,
    this.paymentStatus = PaymentStatus.unpaid,
    this.checkedInAt,
    this.cancellationReason,
    required this.createdAt,
    this.customer,
    this.fieldRating,
  });

  /// Trajanje rezervacije, bez ograničenja na 60 minuta.
  Duration get duration => endTime.difference(startTime);

  /// Da li je rezervacija aktivna i zauzima termin.
  bool get isActive =>
      status == ReservationStatus.pending ||
          status == ReservationStatus.confirmed;

  /// Koliko sati pre početka se otvara check-in prozor.
  static const checkInOpensHoursBefore = 24;

  /// Koliko sati pre početka se zatvara check-in prozor. Isto je i rok za
  /// otkazivanje i za potvrdu rezervacije od strane vlasnika.
  static const checkInClosesHoursBefore = 5;

  /// Vreme otvaranja check-in prozora.
  DateTime get checkInOpensAt =>
      startTime.subtract(const Duration(hours: checkInOpensHoursBefore));

  /// Poslednji dozvoljeni trenutak za check-in.
  DateTime get checkInDeadline =>
      startTime.subtract(const Duration(hours: checkInClosesHoursBefore));

  /// Da li je korisnik već potvrdio dolazak.
  bool get isCheckedIn => checkedInAt != null;

  /// Vraća novu rezervaciju sa izmenjenim podacima.
  ///
  /// Sam model ne odlučuje da li je promena dozvoljena.
  /// Ta pravila implementiramo u T06–T08.
  Reservation copyWith({
    ReservationStatus? status,
    PaymentStatus? paymentStatus,
    DateTime? checkedInAt,
    String? cancellationReason,
    int? fieldRating,
  }) {
    return Reservation(
      id: id,
      fieldId: fieldId,
      userId: userId,
      startTime: startTime,
      endTime: endTime,
      totalPrice: totalPrice,
      status: status ?? this.status,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      checkedInAt: checkedInAt ?? this.checkedInAt,
      cancellationReason: cancellationReason ?? this.cancellationReason,
      createdAt: createdAt,
      customer: customer,
      fieldRating: fieldRating ?? this.fieldRating,
    );
  }

  /// Ista rezervacija sa podacima o korisniku (za odgovor osoblju terena).
  Reservation withCustomer(AppUser? customer) => Reservation(
    id: id,
    fieldId: fieldId,
    userId: userId,
    startTime: startTime,
    endTime: endTime,
    totalPrice: totalPrice,
    status: status,
    paymentStatus: paymentStatus,
    checkedInAt: checkedInAt,
    cancellationReason: cancellationReason,
    createdAt: createdAt,
    customer: customer,
    fieldRating: fieldRating,
  );
}
