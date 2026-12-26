import 'package:domain/domain.dart';

String weekDayLabel(WeekDay day) => switch (day) {
  WeekDay.monday => 'Ponedeljak',
  WeekDay.tuesday => 'Utorak',
  WeekDay.wednesday => 'Sreda',
  WeekDay.thursday => 'Četvrtak',
  WeekDay.friday => 'Petak',
  WeekDay.saturday => 'Subota',
  WeekDay.sunday => 'Nedelja',
};

String formatTimeOfDay(TimeOfDay time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
