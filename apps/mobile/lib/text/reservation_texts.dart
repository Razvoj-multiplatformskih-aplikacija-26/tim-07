import 'package:domain/domain.dart';

String statusLabel(ReservationStatus status) {
  return switch (status) {
    ReservationStatus.pending => 'Na čekanju',
    ReservationStatus.confirmed => 'Potvrđena',
    ReservationStatus.completed => 'Završena',
    ReservationStatus.cancelled => 'Otkazana',
  };
}

String errorDetails(String message) => message.replaceFirst('Bad state: ', '');
