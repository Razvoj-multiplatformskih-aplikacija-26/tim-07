import 'package:blocs/blocs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:messages/messages.dart';

import '../widgets/field_card.dart';
import '../widgets/sync_status.dart';

/// Omiljeni tereni prijavljenog korisnika (`/favorites`). Čitaju se iz lokalne baze, pa ekran radi i bez mreže;
/// promena koja još nije stigla na server stoji uz teren kao „čeka slanje“.
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Omiljeni tereni')),
      body: BlocBuilder<FavoritesBloc, FavoritesState>(
        builder: (context, favorites) => BlocBuilder<FieldsBloc, FieldsState>(
          builder: (context, fields) => Column(
            children: [
              SyncStatus(refreshedAt: favorites.refreshedAt),
              Expanded(child: _content(context, favorites, fields)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    FavoritesState favorites,
    FieldsState fields,
  ) {
    final known = switch (fields) {
      FieldsLoaded(:final fields) => fields,
      _ => const [],
    };
    final shown = [
      for (final field in known)
        if (favorites.isFavorite(field.id)) field,
    ];

    if (shown.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            favorites.hasData || favorites.favorites.isNotEmpty
                ? 'Još nemate omiljenih terena.'
                : 'Omiljeni tereni još nisu učitani. Povežite se sa serverom.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async =>
          context.read<FavoritesBloc>().add(const FavoritesRefreshRequested()),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          for (final field in shown) ...[
            FieldCard(
              name: field.name,
              location: '${field.address}, ${field.city}',
              sport: field.sport,
              pricePerHour: field.pricePerHour,
              onTap: () => context.push('/fields/${field.id.value}'),
            ),
            if (favorites.isWaiting(field.id))
              const Padding(
                padding: EdgeInsets.only(bottom: 12, left: 4),
                child: Text(waitingToSendMessage),
              ),
          ],
        ],
      ),
    );
  }
}
