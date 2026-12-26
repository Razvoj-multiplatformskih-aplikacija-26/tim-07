import 'package:bloc/bloc.dart';
import 'package:domain/domain.dart';
import 'package:equatable/equatable.dart';
import 'package:messages/messages.dart';

/// Korisnik je uneo lozinku i potvrdio brisanje svog naloga.
final class AccountDeletionSubmitted extends Equatable {
  final UserId userId;
  final String password;

  const AccountDeletionSubmitted({required this.userId, required this.password});

  // Lozinka nije u props: ne završava u logu ni u poređenju događaja.
  @override
  List<Object?> get props => [userId];
}

sealed class AccountDeletionState extends Equatable {
  const AccountDeletionState();

  @override
  List<Object?> get props => [];
}

final class AccountDeletionIdle extends AccountDeletionState {
  const AccountDeletionIdle();
}

final class AccountDeletionInProgress extends AccountDeletionState {
  const AccountDeletionInProgress();
}

/// Nalog nije obrisan; na uređaju je sve ostalo kako je bilo.
final class AccountDeletionFailed extends AccountDeletionState {
  final String message;

  const AccountDeletionFailed(this.message);

  @override
  List<Object?> get props => [message];
}

/// Server je obrisao nalog, a sa uređaja su obrisani prijava i red izmena.
final class AccountDeleted extends AccountDeletionState {
  const AccountDeleted();
}

/// Brisanje naloga. Prvo briše server, pa tek onda uređaj: bez mreže se ne briše ništa.
///
/// Odjava ostavlja neposlate izmene, jer se isti korisnik može vratiti. Ovde se brišu i one.
final class AccountDeletionBloc extends Bloc<AccountDeletionSubmitted, AccountDeletionState> {
  final AuthRepository repository;
  final OperationQueue queue;

  AccountDeletionBloc({required this.repository, required this.queue}) : super(const AccountDeletionIdle()) {
    on<AccountDeletionSubmitted>(_onSubmitted);
  }

  Future<void> _onSubmitted(AccountDeletionSubmitted event, Emitter<AccountDeletionState> emit) async {
    // Dvostruki dodir ne šalje dva zahteva.
    if (state is AccountDeletionInProgress || state is AccountDeleted) return;
    if (event.password.isEmpty) {
      emit(const AccountDeletionFailed(deletionPasswordRequiredMessage));
      return;
    }

    emit(const AccountDeletionInProgress());
    try {
      await repository.deleteAccount(password: event.password);
    } catch (error) {
      emit(AccountDeletionFailed(accountDeletionError(error)));
      return;
    }

    await _quietly(() => queue.discardAll(event.userId));
    await _quietly(repository.logOut);
    emit(const AccountDeleted());
  }

  // Nalog je na serveru već obrisan, pa greška skladišta ne sme da izgleda kao neuspelo brisanje.
  Future<void> _quietly(Future<void> Function() clean) async {
    try {
      await clean();
    } catch (error, stackTrace) {
      addError(error, stackTrace);
    }
  }
}
