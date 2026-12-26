import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:messages/messages.dart';
import 'package:test/test.dart';

final _ana = AppUser(
  id: const UserId(1),
  firstName: 'Ana',
  lastName: 'Anić',
  email: 'ana@example.com',
  phoneNumber: '0640000001',
  dateOfBirth: DateTime(1999),
  role: UserRole.user,
  createdAt: DateTime(2026),
);

final class _Offline implements OperationSender {
  @override
  Future<SendOutcome> send(OfflineOperation operation, {required String idempotencyKey}) async =>
      const TryLater('nema veze');
}

void main() {
  late FakeAuthRepository repository;
  late InMemoryOperationQueue queue;
  late AccountDeletionBloc bloc;
  late UserId signedIn;

  setUp(() async {
    signedIn = _ana.id;
    repository = FakeAuthRepository(accounts: [FakeAccount(user: _ana, password: 'tajna')]);
    await repository.logIn(email: _ana.email, password: 'tajna');
    queue = InMemoryOperationQueue(sender: _Offline(), currentUser: () => signedIn);
    await queue.enqueue(const AddFavorite(FieldId(1)));
    bloc = AccountDeletionBloc(repository: repository, queue: queue);
  });
  tearDown(() => bloc.close());

  Future<List<AccountDeletionState>> submit(String password) async {
    final states = <AccountDeletionState>[];
    final subscription = bloc.stream.listen(states.add);
    bloc.add(AccountDeletionSubmitted(userId: _ana.id, password: password));
    await pumpEventQueue();
    await subscription.cancel();
    return states;
  }

  test('uspeh: nema prijave ni reda, a nova prijava ne prolazi', () async {
    signedIn = const UserId(2);
    final other = await queue.enqueue(const AddFavorite(FieldId(2)));

    expect(await submit('tajna'), const [AccountDeletionInProgress(), AccountDeleted()]);

    expect(repository.stored, isNull);
    expect(queue.stored.map((operation) => operation.key), [other.key]);
    await expectLater(
      repository.logIn(email: _ana.email, password: 'tajna'),
      throwsA(isA<ServerRejectedException>()),
    );
  });

  test('pogrešna lozinka: jasna poruka i ništa se ne briše', () async {
    expect(await submit('pogrešna'), const [
      AccountDeletionInProgress(),
      AccountDeletionFailed(deletionWrongPasswordMessage),
    ]);

    expect(repository.stored, isNotNull);
    expect(queue.stored, hasLength(1));
  });

  test('bez mreže: kaže da traži vezu i ništa se ne briše', () async {
    repository.simulateUnreachable = true;

    expect(await submit('tajna'), const [
      AccountDeletionInProgress(),
      AccountDeletionFailed(deletionNeedsConnectionMessage),
    ]);

    expect(repository.stored, isNotNull);
    expect(queue.stored, hasLength(1));
  });

  test('prazna lozinka se ne šalje serveru', () async {
    expect(await submit(''), const [AccountDeletionFailed(deletionPasswordRequiredMessage)]);
    expect(repository.stored, isNotNull);
  });
}
