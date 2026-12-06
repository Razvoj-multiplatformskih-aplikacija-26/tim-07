// Terenzo — zajednički domenski modeli i pravila.
// Ovaj paket koriste mobilna i backoffice aplikacija.
// Ne zavisi od Flutter-a.

// Tipizirani ID-jevi.
export 'src/ids.dart';

// Enum tipovi.
export 'src/enums.dart';

// Domenski modeli.
export 'src/models/app_user.dart';
export 'src/models/sports_field.dart';
export 'src/models/reservation.dart';
export 'src/models/field_schedule.dart';
export 'src/models/review.dart';
export 'src/models/occupancy.dart';
export 'src/models/availability.dart';
export 'src/location/geo_point.dart';
export 'src/location/location_port.dart';
export 'src/location/nearest_fields.dart';

// T06 — Statusi i automatski životni ciklus.
export 'src/rules/reservation_transitions.dart';
export 'src/rules/reservation_auto_status.dart';

// T07 — Tipizirane greške i validacije.
export 'src/rules/reservation_validation_error.dart';
export 'src/rules/reservation_validation.dart';
export 'src/rules/domain_exceptions.dart';
export 'src/rules/field_approval.dart';
export 'src/rules/field_schedule_validation.dart';
export 'src/rules/occupancy.dart';
export 'src/rules/staff_cancellation.dart';
export 'src/rules/field_details_validation.dart';
export 'src/rules/availability.dart';
export 'src/rules/blocked_period_validation.dart';
export 'src/rules/field_calendar.dart';
export 'src/rules/reservation_search.dart';
export 'src/rules/user_search.dart';
export 'src/models/reservation_query.dart';
export 'src/rules/permissions.dart';
export 'src/rules/field_rating.dart';
export 'src/rules/status_change_conflict.dart';

// T08 — Preklapanje, blokirani termini i radno vreme.
export 'src/rules/reservation_overlap.dart';
export 'src/rules/reservation_blocked_periods.dart';
export 'src/rules/reservation_working_hours.dart';
export 'src/rules/reservation_price.dart';

// T09 — Repository port za rezervacije.
export 'src/repositories/reservation_repository.dart';
export 'src/repositories/reservation_search_repository.dart';
export 'src/repositories/auth_repository.dart';
export 'src/repositories/availability_repository.dart';

export 'src/repositories/sports_field_repository.dart';
export 'src/repositories/field_schedule_repository.dart';
export 'src/repositories/favorite_repository.dart';
export 'src/repositories/user_repository.dart';
export 'src/repositories/user_administration_repository.dart';
export 'src/repositories/statistics_repository.dart';

export 'src/offline/offline_operation.dart';
export 'src/offline/offline_ports.dart';
export 'src/offline/operation_key.dart';
export 'src/offline/retry_policy.dart';
export 'src/offline/synced.dart';
