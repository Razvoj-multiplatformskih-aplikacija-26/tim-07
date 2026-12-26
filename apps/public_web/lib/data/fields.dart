import 'package:api_client/api_client.dart';
import 'package:domain/domain.dart';

const serverUrl = String.fromEnvironment('SERVER_URL', defaultValue: 'http://localhost:8080');

final class FieldInfo {
  const FieldInfo({required this.field, required this.schedules});

  final SportsField field;
  final List<FieldSchedule> schedules;
}

String fieldPath(FieldId id) => '/tereni/${id.value}';

Future<List<FieldInfo>> loadFields({ApiClient? client}) async {
  final api = client ?? ApiClient(baseUri: Uri.parse(serverUrl));
  final schedules = HttpScheduleRepository(api);
  try {
    return [
      for (final field in await HttpFieldRepository(api).getPublicFields())
        FieldInfo(field: field, schedules: await schedules.getSchedules(field.id)),
    ];
  } finally {
    api.close();
  }
}
