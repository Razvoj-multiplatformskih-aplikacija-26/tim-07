import 'package:blocs/blocs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:messages/messages.dart';

/// Obaveštenje „N izmena nije primenjeno“: vidi se na glavnim ekranima dok korisnik ne pogleda i potvrdi odbijanja,
/// i posle ponovnog pokretanja aplikacije. Dodir vodi na spisak.
class RejectedOperationsBanner extends StatelessWidget {
  const RejectedOperationsBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RejectedOperationsBloc, RejectedOperationsState>(
      builder: (context, state) {
        if (state.isEmpty) return const SizedBox.shrink();
        final colors = Theme.of(context).colorScheme;
        return Material(
          color: colors.errorContainer,
          child: InkWell(
            onTap: () => context.push('/rejected'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: colors.onErrorContainer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      notAppliedMessage(state.count),
                      style: TextStyle(color: colors.onErrorContainer),
                    ),
                  ),
                  Icon(Icons.chevron_right, color: colors.onErrorContainer),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
