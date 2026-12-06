import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:messages/messages.dart';

import '../auth/current_user.dart';

/// Srce u traci detalja terena: dodaje teren u omiljene ili ga uklanja, i bez mreže. Promena se vidi odmah, a
/// dok čeka slanje ispod srca stoji oznaka. Gost ne vidi dugme (omiljeni pripadaju nalogu).
class FavoriteButton extends StatelessWidget {
  final FieldId fieldId;

  const FavoriteButton({super.key, required this.fieldId});

  @override
  Widget build(BuildContext context) {
    if (context.watchUser == null) return const SizedBox.shrink();

    return BlocBuilder<FavoritesBloc, FavoritesState>(
      builder: (context, state) {
        final favorite = state.isFavorite(fieldId);
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (state.isWaiting(fieldId))
              const Tooltip(
                message: waitingToSendMessage,
                child: Icon(Icons.schedule, size: 18),
              ),
            IconButton(
              tooltip: favorite ? 'Ukloni iz omiljenih' : 'Dodaj u omiljene',
              icon: Icon(favorite ? Icons.favorite : Icons.favorite_border),
              onPressed: () =>
                  context.read<FavoritesBloc>().add(FavoriteToggled(fieldId)),
            ),
          ],
        );
      },
    );
  }
}
