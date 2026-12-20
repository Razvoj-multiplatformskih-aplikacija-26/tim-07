import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:messages/messages.dart';

import '../actions/rate_field.dart';
import '../actions/reservation_cancel.dart';
import '../auth/current_user.dart';
import '../fields/field_names.dart';
import '../text/reservation_texts.dart';
import '../widgets/reservation_status_chip.dart';
import 'message_screen.dart';
import '../widgets/sync_status.dart';

/// Detalj jedne rezervacije na posebnom ekranu (/reservations/:id).
class ReservationDetailsScreen extends StatelessWidget {
  final ReservationId reservationId;

  const ReservationDetailsScreen({super.key, required this.reservationId});

  static const title = 'Detalji rezervacije';

  void _reload(BuildContext context) =>
      context.read<MyReservationsBloc>().add(const MyReservationsRefreshed());

  @override
  Widget build(BuildContext context) {
    // Bez korisnika (prijava je upravo istekla) router vodi na prijavu.
    final user = context.watchUser;
    if (user == null) return const SizedBox.shrink();

    return BlocBuilder<MyReservationsBloc, MyReservationsState>(
      builder: (context, state) {
        return switch (state) {
          MyReservationsInitial() || MyReservationsLoading() => Scaffold(
            appBar: AppBar(title: const Text(title)),
            body: const Center(child: CircularProgressIndicator()),
          ),
          MyReservationsError(:final message) => Scaffold(
            appBar: AppBar(title: const Text(title)),
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(errorDetails(message), textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _reload(context),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Pokušaj ponovo'),
                  ),
                ],
              ),
            ),
          ),
          MyReservationsLoaded() => _body(context, state, user),
        };
      },
    );
  }

  Widget _body(
    BuildContext context,
    MyReservationsLoaded loaded,
    AppUser user,
  ) {
    Reservation? reservation;
    for (final candidate in loaded.reservations) {
      if (candidate.id == reservationId && candidate.userId == user.id) {
        reservation = candidate;
      }
    }

    if (reservation == null) {
      return const MessageScreen(
        title: title,
        message: 'Rezervacija nije pronađena.',
      );
    }

    final theme = Theme.of(context);
    final cancellationError = validateCancellation(
      reservation: reservation,
      now: DateTime.now(),
    );

    return Scaffold(
      appBar: AppBar(title: const Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SyncStatus(
            refreshedAt: loaded.refreshedAt,
            refreshFailure: loaded.refreshFailure,
            padding: const EdgeInsets.only(bottom: 12),
          ),
          Text(
            context.fieldName(reservation.fieldId),
            style: theme.textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: ReservationStatusChip(reservation: reservation),
          ),
          const SizedBox(height: 16),
          _DetailRow(
            icon: Icons.calendar_today_outlined,
            label: 'Datum',
            value: formatDate(reservation.startTime),
          ),
          _DetailRow(
            icon: Icons.access_time,
            label: 'Termin',
            value: formatTimeRange(reservation.startTime, reservation.endTime),
          ),
          _DetailRow(
            icon: Icons.person_outline,
            label: 'Korisnik',
            value: user.fullName,
          ),
          _DetailRow(
            icon: Icons.payments_outlined,
            label: 'Cena',
            value: formatPrice(reservation.totalPrice),
          ),
          _DetailRow(
            icon: Icons.event_note_outlined,
            label: 'Kreirana',
            value: formatDate(reservation.createdAt),
          ),
          if (reservation.cancellationReason != null)
            _DetailRow(
              icon: Icons.info_outline,
              label: 'Razlog otkazivanja',
              value: reservation.cancellationReason!,
            ),
          if (reservation.status == ReservationStatus.completed) ...[
            const SizedBox(height: 16),
            BlocConsumer<FieldRatingBloc, FieldRatingState>(
              listenWhen: (previous, current) =>
                  current.error != null && current.error != previous.error,
              listener: (context, state) => ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(content: Text(state.error!))),
              builder: (context, ratings) {
                final waiting = ratings.isWaiting(reservation!.id);
                final given = reservation.fieldRating;
                if (given != null) {
                  return _DetailRow(
                    icon: Icons.star,
                    label: 'Tvoja ocena terena',
                    value: '$given/5',
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OutlinedButton.icon(
                      onPressed: waiting
                          ? null
                          : () => rateFieldWithDialog(context, reservation!),
                      icon: const Icon(Icons.star_outline),
                      label: const Text('Oceni teren'),
                    ),
                    if (waiting)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text(
                          'Ocena čeka slanje.',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
          if (reservation.isActive &&
              !cancellationWaiting(context, reservation.id)) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: cancellationError == null
                  ? () =>
                        cancelReservationWithConfirmation(context, reservation!)
                  : null,
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('Otkaži rezervaciju'),
            ),
            if (cancellationError != null) ...[
              const SizedBox(height: 8),
              Text(
                validationMessage(cancellationError),
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.labelMedium),
                Text(value, style: Theme.of(context).textTheme.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
