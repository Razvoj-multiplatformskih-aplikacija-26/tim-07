import 'package:blocs/blocs.dart';
import 'package:domain/domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:messages/messages.dart';
import 'package:session_storage/session_storage.dart';
import 'package:terenzo_location/terenzo_location.dart';

import 'data/mobile_server.dart';
import 'navigation/app_router.dart';
import 'server_address.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  final server = MobileServer.connect(
    baseUri: serverAddress(),
    session: createSessionStore(),
  );

  runApp(
    MyApp(
      repository: server.reservations,
      availabilityRepository: server.availability,
      fieldRepository: server.fields,
      scheduleRepository: server.schedules,
      authRepository: server.auth,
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

  const MyApp({
    super.key,
    required this.repository,
    required this.fieldRepository,
    required this.scheduleRepository,
    required this.availabilityRepository,
    required this.authRepository,
    this.initialLocation = '/',
    this.locationSource = const NoLocationSource(),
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
  late final FieldsBloc _fields = FieldsBloc(
    repository: widget.fieldRepository,
    location: widget.locationSource,
  )..add(const FieldsRequested());

  late final AuthRefresh _refresh = AuthRefresh(_auth.stream);

  late final GoRouter _router = AppRouter.create(
    auth: _auth,
    refresh: _refresh,
    initialLocation: widget.initialLocation,
  );

  @override
  void dispose() {
    _router.dispose();
    _refresh.dispose();
    _reservations.close();
    _fields.close();
    _auth.close();
    super.dispose();
  }

  // Rezervacije pripadaju prijavljenom korisniku: učitavaju se pri prijavi, a
  // pri odjavi se brišu, da sledeći korisnik ne vidi tuđe.
  void _onAuthChanged(BuildContext context, AuthState state) {
    final user = state.user;
    if (user != null) {
      _reservations.add(UserReservationsRequested(user.id));
    } else if (state is! AuthUnknown && state is! AuthSigningIn) {
      _reservations.add(const ReservationsCleared());
    }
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
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider.value(value: _auth),
          BlocProvider.value(value: _reservations),
          BlocProvider.value(value: _fields),
        ],
        child: MultiBlocListener(
          listeners: [
            BlocListener<AuthBloc, AuthState>(listener: _onAuthChanged),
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
