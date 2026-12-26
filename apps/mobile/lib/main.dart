import 'dart:async';

import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:messages/messages.dart';
import 'package:session_storage/session_storage.dart';
import 'package:terenzo_location/terenzo_location.dart';

import 'data/local/app_database.dart';
import 'data/local/offline_auth_repository.dart';
import 'data/mobile_server.dart';
import 'data/offline_services.dart';
import 'navigation/app_router.dart';
import 'server_address.dart';
import 'theme/app_theme.dart';

const refreshEvery = Duration(seconds: 30);

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final server = MobileServer.connect(
    baseUri: serverAddress(),
    session: createSessionStore(),
  );

  final database = AppDatabase.onDevice();
  final offline = OfflineServices.onDevice(database: database, server: server);
  final connection = ConnectionCubit(
    reachability: server.api.reachability,
    probe: server.api.ping,
  );
  unawaited(server.api.ping());

  runApp(
    MyApp(
      offline: offline,
      connection: connection,
      refreshEvery: refreshEvery,
      repository: server.reservations,
      availabilityRepository: server.availability,
      fieldRepository: server.fields,
      scheduleRepository: server.schedules,
      // Prijava se čuva i lokalno, pa se aplikacija bez mreže otvara sa prijavljenim korisnikom.
      authRepository: OfflineAuthRepository(
        inner: server.auth,
        database: database,
      ),
      locationSource: createLocationSource(),
    ),
  );
}

class MyApp extends StatefulWidget {
  final ReservationRepository repository;
  final SportsFieldRepository fieldRepository;
  final FieldScheduleRepository scheduleRepository;
  final AvailabilityRepository availabilityRepository;
  final AuthRepository authRepository;

  /// Adresa na kojoj aplikacija počinje (za testove i duboke linkove).
  final String initialLocation;

  final LocationSource locationSource;

  /// Lokalni feed-ovi i trajni red. Bez njih (testovi, demo) radi u memoriji.
  final OfflineServices? offline;

  final ConnectionCubit? connection;

  final Duration? refreshEvery;

  const MyApp({
    super.key,
    required this.repository,
    required this.fieldRepository,
    required this.scheduleRepository,
    required this.availabilityRepository,
    required this.authRepository,
    this.initialLocation = '/',
    this.locationSource = const NoLocationSource(),
    this.offline,
    this.connection,
    this.refreshEvery,
  });

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();

  late final AuthBloc _auth = AuthBloc(
    repository: widget.authRepository,
    app: ClientApp.mobile,
  )..add(const AuthStarted());

  late final ReservationBloc _reservations = ReservationBloc(
    repository: widget.repository,
  );

  // Katalog je javan, pa se učitava čim se aplikacija pokrene.
  late final OfflineServices _offline =
      widget.offline ??
      OfflineServices.inMemory(
        reservations: widget.repository,
        fields: widget.fieldRepository,
      );

  late final ConnectionCubit _connection =
      widget.connection ?? ConnectionCubit.alwaysOnline();

  late final FieldsBloc _fields = FieldsBloc(
    repository: widget.fieldRepository,
    location: widget.locationSource,
    feed: _offline.fields,
  )..add(const FieldsRequested());

  late final MyReservationsBloc _myReservations = MyReservationsBloc(
    feed: _offline.reservations,
  );

  late final FavoritesBloc _favorites = FavoritesBloc(
    feed: _offline.favorites,
    queue: _offline.queue,
    nudge: _offline.runner.nudge,
  );

  late final FieldRatingBloc _ratings = FieldRatingBloc(
    queue: _offline.queue,
    nudge: _offline.runner.nudge,
    // Ocena je stigla na server: rezervacije se ponovo čitaju, pa ekran pokazuje dodeljenu ocenu.
    onDelivered: () async =>
        _myReservations.add(const MyReservationsRefreshed()),
  );

  late final ReservationCancellationBloc
  _cancellations = ReservationCancellationBloc(
    queue: _offline.queue,
    nudge: _offline.runner.nudge,
    // Otkazivanje je stiglo na server: rezervacije se ponovo čitaju sa servera.
    onDelivered: () async =>
        _myReservations.add(const MyReservationsRefreshed()),
  );

  late final RejectedOperationsBloc _rejections = RejectedOperationsBloc(
    queue: _offline.queue,
    // Server je odbio izmenu: ono što ekrani prikazuju vraća se na stanje sa servera (odluka 8).
    onRejected: () async {
      await _offline.favorites.refreshFavorites();
      await _offline.reservations.refreshReservations();
    },
  );

  late final AuthRefresh _refresh = AuthRefresh(_auth.stream);

  late final GoRouter _router = AppRouter.create(
    auth: _auth,
    refresh: _refresh,
    initialLocation: widget.initialLocation,
  );

  Timer? _poll;

  @override
  void initState() {
    super.initState();
    if (widget.refreshEvery case final every?) {
      _poll = Timer.periodic(every, (_) => _refreshAll());
    }
  }

  @override
  void dispose() {
    _poll?.cancel();
    _router.dispose();
    _refresh.dispose();
    _reservations.close();
    _myReservations.close();
    _fields.close();
    _favorites.close();
    _ratings.close();
    _cancellations.close();
    _rejections.close();
    _offline.runner.stop();
    _connection.close();
    _auth.close();
    super.dispose();
  }

  // Rezervacije pripadaju prijavljenom korisniku: učitavaju se pri prijavi, a
  // pri odjavi se brišu, da sledeći korisnik ne vidi tuđe.
  void _onAuthChanged(BuildContext context, AuthState state) {
    final user = state.user;
    if (user != null) {
      // Red šalje samo operacije prijavljenog korisnika, bez akcije korisnika.
      _offline.user = user.id;
      _myReservations.add(const MyReservationsStarted());
      _favorites.add(const FavoritesStarted());
      _ratings.add(const FieldRatingStarted());
      _cancellations.add(const ReservationCancellationStarted());
      _rejections.add(const RejectedOperationsStarted());
      _offline.runner.start();
    } else if (state is! AuthUnknown && state is! AuthSigningIn) {
      _reservations.add(const ReservationsCleared());
      _myReservations.add(const MyReservationsCleared());
      _offline.runner.stop();
      final signedOut = _offline.user != null;
      _offline.user = null;
      _favorites.add(const FavoritesCleared());
      _ratings.add(const FieldRatingCleared());
      _cancellations.add(const ReservationCancellationCleared());
      _rejections.add(const RejectedOperationsCleared());
      if (signedOut) unawaited(_clearLocalData());
    }
  }

  Future<void> _clearLocalData() async {
    await _offline.fields.clear();
    await _offline.reservations.clear();
    await _offline.favorites.clear();
    _fields.add(const FieldsRequested());
  }

  void _onReconnected(BuildContext context, ConnectionStatus status) {
    _offline.runner.nudge();
    _refreshAll();
  }

  void _refreshAll() {
    _fields.add(const FieldsRequested());
    if (_offline.user == null) return;
    _myReservations.add(const MyReservationsRefreshed());
    _favorites.add(const FavoritesRefreshRequested());
  }

  // Adresa koja ne traži prijavu i nije sama prijava.
  bool _isPublicLocation() {
    final uri = _router.routeInformationProvider.value.uri;
    return uri.path != '/login' && !AppRouter.requiresLogin(uri);
  }

  // Istek prijave na javnom ekranu ne gura korisnika na prijavu, ali mu kaže
  // šta se desilo. Na zaštićenom ekranu to radi router.
  void _onExpired(BuildContext context, AuthState state) {
    _messenger.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(state.message ?? sessionExpiredMessage)),
      );
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<ReservationRepository>.value(
          value: widget.repository,
        ),
        RepositoryProvider<SportsFieldRepository>.value(
          value: widget.fieldRepository,
        ),
        RepositoryProvider<AvailabilityRepository>.value(
          value: widget.availabilityRepository,
        ),
        RepositoryProvider<FieldScheduleRepository>.value(
          value: widget.scheduleRepository,
        ),
        RepositoryProvider<AuthRepository>.value(value: widget.authRepository),
        RepositoryProvider<FieldsFeed>.value(value: _offline.fields),
        RepositoryProvider<OperationQueue>.value(value: _offline.queue),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: _auth),
          BlocProvider.value(value: _connection),
          BlocProvider.value(value: _reservations),
          BlocProvider.value(value: _myReservations),
          BlocProvider.value(value: _fields),
          BlocProvider.value(value: _favorites),
          BlocProvider.value(value: _ratings),
          BlocProvider.value(value: _cancellations),
          BlocProvider.value(value: _rejections),
        ],
        child: MultiBlocListener(
          listeners: [
            BlocListener<AuthBloc, AuthState>(listener: _onAuthChanged),
            BlocListener<ConnectionCubit, ConnectionStatus>(
              listenWhen: (previous, current) =>
                  previous == ConnectionStatus.offline &&
                  current == ConnectionStatus.online,
              listener: _onReconnected,
            ),
            BlocListener<AuthBloc, AuthState>(
              listenWhen: (previous, current) =>
                  previous is AuthAuthenticated &&
                  current is AuthUnauthenticated &&
                  current.reason == SignOutReason.expired &&
                  _isPublicLocation(),
              listener: _onExpired,
            ),
          ],
          child: MaterialApp.router(
            title: 'Rezervacija terena',
            scaffoldMessengerKey: _messenger,
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.system,
            routerConfig: _router,
          ),
        ),
      ),
    );
  }
}
