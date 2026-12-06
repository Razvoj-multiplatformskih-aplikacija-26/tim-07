import 'dart:async';

import 'package:backoffice/app.dart';
import 'package:backoffice/data/backoffice_demo_data.dart';
import 'package:backoffice/data/backoffice_repository.dart';
import 'package:blocs/blocs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messages/messages.dart';

void main() {
  testWidgets(
    'zaustavljen server: oznaka „nema veze“; kada se veza vrati, nestaje sama',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final reachability = StreamController<bool>.broadcast();
      addTearDown(reachability.close);
      var serverUp = false;
      final repository = createBackofficeRepository(delay: Duration.zero);

      await tester.pumpWidget(
        BackofficeApp(
          repository: repository,
          fieldRepository: createBackofficeFieldRepository(),
          scheduleRepository: createBackofficeScheduleRepository(
            reservations: repository,
          ),
          owner: BackofficeDemoData.owner,
          connection: ConnectionCubit(
            reachability: reachability.stream,
            probe: () async {
              reachability.add(serverUp);
              return serverUp;
            },
            recheck: const Duration(seconds: 5),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(noServerConnectionMessage), findsNothing);

      reachability.add(false);
      await tester.pumpAndSettle();
      expect(find.text(noServerConnectionMessage), findsOneWidget);
      expect(find.byIcon(Icons.cloud_off), findsOneWidget);

      // Server je još dole: provera ne skida oznaku i zakazuje sledeću.
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(find.text(noServerConnectionMessage), findsOneWidget);

      serverUp = true;
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(find.text(noServerConnectionMessage), findsNothing);
    },
  );

  testWidgets('bez izvora veze (demo) oznake nema', (tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final repository = createBackofficeRepository(delay: Duration.zero);

    await tester.pumpWidget(
      BackofficeApp(
        repository: repository,
        fieldRepository: createBackofficeFieldRepository(),
        scheduleRepository: createBackofficeScheduleRepository(
          reservations: repository,
        ),
        owner: BackofficeDemoData.owner,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(noServerConnectionMessage), findsNothing);
  });
}
