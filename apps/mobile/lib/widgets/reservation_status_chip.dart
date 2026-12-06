import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:messages/messages.dart';

import '../text/reservation_texts.dart';

/// Da li je otkazivanje ove rezervacije upisano u red i čeka slanje.
bool cancellationWaiting(BuildContext context, ReservationId id) =>
    context.select<ReservationCancellationBloc, bool>(
      (bloc) => bloc.state.isWaiting(id),
    );

/// Stanje rezervacije. Dok otkazivanje bez mreže čeka slanje, rezervacija se lokalno prikazuje kao otkazana, uz
/// oznaku „Čeka slanje“; stanje sa servera važi tek kada operacija stigne.
class ReservationStatusChip extends StatelessWidget {
  final Reservation reservation;

  const ReservationStatusChip({super.key, required this.reservation});

  @override
  Widget build(BuildContext context) {
    final waiting = cancellationWaiting(context, reservation.id);
    final status = waiting ? ReservationStatus.cancelled : reservation.status;

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        Chip(
          avatar: Icon(switch (status) {
            ReservationStatus.cancelled => Icons.cancel_outlined,
            ReservationStatus.completed => Icons.check_circle_outline,
            ReservationStatus.confirmed => Icons.event_available,
            ReservationStatus.pending => Icons.schedule,
          }, size: 18),
          label: Text(statusLabel(status)),
        ),
        if (waiting) const Text(waitingToSendMessage),
      ],
    );
  }
}
