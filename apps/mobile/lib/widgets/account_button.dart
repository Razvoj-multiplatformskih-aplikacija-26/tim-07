import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:messages/messages.dart';

import '../navigation/app_router.dart';

/// Dugme u traci aplikacije: prijava kada niko nije prijavljen, a kada jeste,
/// meni sa imenom korisnika, odjavom i brisanjem naloga.
class AccountButton extends StatelessWidget {
  const AccountButton({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        final user = state.user;

        if (user != null) {
          return _AccountMenu(key: ValueKey(user.id), user: user);
        }

        if (state is AuthUnknown) return const SizedBox.shrink();

        return IconButton(
          tooltip: 'Prijavi se',
          icon: const Icon(Icons.login),
          onPressed: () => context.go(
            AppRouter.loginLocation(GoRouterState.of(context).uri.toString()),
          ),
        );
      },
    );
  }
}

class _AccountMenu extends StatefulWidget {
  final AppUser user;

  const _AccountMenu({super.key, required this.user});

  @override
  State<_AccountMenu> createState() => _AccountMenuState();
}

class _AccountMenuState extends State<_AccountMenu> {
  late final Stream<List<QueuedOperation>> _queue = context
      .read<OperationQueue>()
      .watchQueue();

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return StreamBuilder<List<QueuedOperation>>(
      stream: _queue,
      builder: (context, snapshot) {
        final unsent = [
          for (final operation in snapshot.data ?? const <QueuedOperation>[])
            if (operation.isWaiting) operation,
        ].length;
        return PopupMenuButton<String>(
          tooltip: 'Nalog',
          icon: const Icon(Icons.account_circle_outlined),
          onSelected: (action) => action == 'delete'
              ? context.push('/account/delete')
              : _logOut(unsent),
          itemBuilder: (_) => [
            PopupMenuItem<String>(
              enabled: false,
              child: ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(user.fullName),
                subtitle: Text(user.email),
              ),
            ),
            const PopupMenuItem<String>(
              value: 'logout',
              child: ListTile(
                leading: Icon(Icons.logout),
                title: Text('Odjavi se'),
              ),
            ),
            const PopupMenuItem<String>(
              value: 'delete',
              child: ListTile(
                leading: Icon(Icons.delete_forever_outlined),
                title: Text('Obriši nalog'),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _logOut(int unsent) async {
    final offline = context.read<ConnectionCubit>().isOffline;
    if (unsent > 0 || offline) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(offline ? signOutOfflineTitle : 'Odjava'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (offline) const Text(signOutOfflineMessage),
              if (offline && unsent > 0) const SizedBox(height: 12),
              if (unsent > 0) Text(unsentChangesMessage(unsent)),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Ostani prijavljen'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Odjavi se'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    if (!mounted) return;
    context.go('/');
    context.read<AuthBloc>().add(const AuthLogoutRequested());
  }
}
