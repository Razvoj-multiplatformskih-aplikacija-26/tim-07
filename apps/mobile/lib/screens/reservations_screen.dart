import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:messages/messages.dart';

import '../widgets/reservation_status_chip.dart';
import '../actions/reservation_cancel.dart';
import '../auth/current_user.dart';
import '../fields/field_names.dart';
import '../text/reservation_texts.dart';
import '../widgets/account_button.dart';
import '../widgets/simulation_menu.dart';
import '../widgets/sync_status.dart';

class ReservationsScreen extends StatelessWidget {
  const ReservationsScreen({super.key});

  static void reload(BuildContext context) =>
      context.read<MyReservationsBloc>().add(const MyReservationsRefreshed());

  @override
  Widget build(BuildContext context) {
    // Bez korisnika (prijava je upravo istekla) router vodi na prijavu.
    final user = context.watchUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Moje rezervacije'),
        actions: const [AccountButton(), SimulationMenu()],
      ),
      body: user == null
          ? const SizedBox.shrink()
          : BlocBuilder<MyReservationsBloc, MyReservationsState>(
              builder: (context, state) => Column(
                children: [
                  switch (state) {
                    MyReservationsLoaded(
                      :final refreshedAt,
                      :final refreshFailure,
                    ) =>
                      SyncStatus(
                        refreshedAt: refreshedAt,
                        refreshFailure: refreshFailure,
                      ),
                    _ => const SyncStatus(),
                  },
                  Expanded(child: _content(context, state, user)),
                ],
              ),
            ),
    );
  }

  static Widget _content(
    BuildContext context,
    MyReservationsState state,
    AppUser user,
  ) {
    return switch (state) {
      MyReservationsInitial() ||
      MyReservationsLoading() => const _LoadingView(),
      MyReservationsError(:final message) => _ErrorView(
        message: errorDetails(message),
        onRetry: () => reload(context),
      ),
      MyReservationsLoaded(:final reservations)
          when _mine(reservations, user.id).isEmpty =>
        _EmptyView(onReload: () => reload(context)),
      MyReservationsLoaded(:final reservations) => _ReservationsList(
        reservations: _mine(reservations, user.id),
        userName: user.fullName,
      ),
    };
  }

  static List<Reservation> _mine(List<Reservation> reservations, UserId id) {
    return [
      for (final reservation in reservations)
        if (reservation.userId == id) reservation,
    ]..sort((a, b) => b.startTime.compareTo(a.startTime));
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Učitavanje rezervacija...'),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 72, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text('Rezervacije nisu učitane', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Pokušaj ponovo'),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyView extends StatelessWidget {
  final VoidCallback onReload;

  const _EmptyView({required this.onReload});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.event_busy_outlined, size: 72, color: Colors.grey),
            const SizedBox(height: 16),
            const Text('Nemate rezervacija', style: TextStyle(fontSize: 20)),
            const SizedBox(height: 8),
            const Text('Izaberite teren i rezervišite termin.'),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: onReload,
              icon: const Icon(Icons.refresh),
              label: const Text('Osveži'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReservationsList extends StatelessWidget {
  final List<Reservation> reservations;
  final String userName;

  const _ReservationsList({required this.reservations, required this.userName});

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async => ReservationsScreen.reload(context),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: reservations.length,
        itemBuilder: (context, index) => _ReservationCard(
          reservation: reservations[index],
          userName: userName,
        ),
      ),
    );
  }
}

class _ReservationCard extends StatelessWidget {
  final Reservation reservation;
  final String userName;

  const _ReservationCard({required this.reservation, required this.userName});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isActive = reservation.isActive;
    final cancellationError = validateCancellation(
      reservation: reservation,
      now: DateTime.now(),
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/reservations/${reservation.id.value}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.fieldName(reservation.fieldId),
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              _InfoRow(
                icon: Icons.calendar_today_outlined,
                text: formatDate(reservation.startTime),
              ),
              const SizedBox(height: 8),
              _InfoRow(
                icon: Icons.access_time,
                text: formatTimeRange(
                  reservation.startTime,
                  reservation.endTime,
                ),
              ),
              const SizedBox(height: 8),
              _InfoRow(icon: Icons.person_outline, text: userName),
              const SizedBox(height: 12),
              Text(
                formatPrice(reservation.totalPrice),
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 12),
              ReservationStatusChip(reservation: reservation),
              if (isActive &&
                  !cancellationWaiting(context, reservation.id)) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: cancellationError == null
                      ? () => cancelReservationWithConfirmation(
                          context,
                          reservation,
                        )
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
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon),
        const SizedBox(width: 8),
        Expanded(child: Text(text)),
      ],
    );
  }
}
