import 'package:domain/domain.dart';

String sportLabel(SportType sport) => switch (sport) {
  SportType.football => 'Fudbal',
  SportType.basketball => 'Košarka',
  SportType.tennis => 'Tenis',
  SportType.padel => 'Padel',
  SportType.volleyball => 'Odbojka',
  SportType.swimming => 'Plivanje',
  SportType.futsal => 'Futsal',
  SportType.other => 'Ostalo',
};
