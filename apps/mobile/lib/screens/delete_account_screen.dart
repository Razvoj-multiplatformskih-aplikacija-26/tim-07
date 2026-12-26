import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:messages/messages.dart';

import '../auth/current_user.dart';

/// Brisanje svog naloga (/account/delete): šta se briše, lozinka i potvrda.
class DeleteAccountScreen extends StatelessWidget {
  const DeleteAccountScreen({super.key});

  static const title = 'Brisanje naloga';

  @override
  Widget build(BuildContext context) {
    final user = context.watchUser;
    if (user == null) return const SizedBox.shrink();

    return BlocProvider(
      create: (context) => AccountDeletionBloc(
        repository: context.read<AuthRepository>(),
        queue: context.read<OperationQueue>(),
      ),
      child: _DeleteAccountView(user: user),
    );
  }
}

class _DeleteAccountView extends StatefulWidget {
  final AppUser user;

  const _DeleteAccountView({required this.user});

  @override
  State<_DeleteAccountView> createState() => _DeleteAccountViewState();
}

class _DeleteAccountViewState extends State<_DeleteAccountView> {
  final _password = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final bloc = context.read<AccountDeletionBloc>();
    if (_password.text.isNotEmpty) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Obrisati nalog?'),
          content: Text(
            'Nalog ${widget.user.email} biće trajno obrisan. Ovo ne može da se poništi.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Odustani'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Obriši trajno'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    bloc.add(
      AccountDeletionSubmitted(
        userId: widget.user.id,
        password: _password.text,
      ),
    );
  }

  void _onDeleted(BuildContext context, AccountDeletionState state) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text(accountDeletedMessage)));
    // Prvo se napušta zaštićena adresa, da router ne bi vodio na prijavu.
    context.go('/');
    context.read<AuthBloc>().add(const AuthAccountDeleted());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocConsumer<AccountDeletionBloc, AccountDeletionState>(
      listenWhen: (_, state) => state is AccountDeleted,
      listener: _onDeleted,
      builder: (context, state) {
        final busy =
            state is AccountDeletionInProgress || state is AccountDeleted;

        return Scaffold(
          appBar: AppBar(title: const Text(DeleteAccountScreen.title)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Šta se briše', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              const _Item(
                'Ime, prezime, e-mail, telefon, datum rođenja i lozinka.',
              ),
              const _Item('Omiljeni tereni i komentari uz ocene.'),
              const _Item('Izmene na ovom uređaju koje još nisu poslate.'),
              const _Item(
                'Sve buduće rezervacije se otkazuju, i one koje počinju za manje od 5 sati.',
              ),
              const SizedBox(height: 16),
              Text('Šta ostaje', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              const _Item(
                'Prošle rezervacije i broj zvezdica, bez vaših podataka.',
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _password,
                enabled: !busy,
                obscureText: true,
                autofillHints: const [AutofillHints.password],
                decoration: const InputDecoration(
                  labelText: 'Lozinka',
                  prefixIcon: Icon(Icons.lock_outline),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              // Poruka je u živoj oblasti, da je čitač ekrana pročita.
              if (state is AccountDeletionFailed)
                Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      state.message,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.error,
                  foregroundColor: theme.colorScheme.onError,
                ),
                onPressed: busy ? null : _submit,
                icon: busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.delete_forever_outlined),
                label: const Text('Obriši nalog'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Item extends StatelessWidget {
  final String text;

  const _Item(this.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ExcludeSemantics(child: Text('•  ')),
        Expanded(child: Text(text)),
      ],
    ),
  );
}
