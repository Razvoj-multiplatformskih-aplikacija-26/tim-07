import 'package:backoffice/data/backoffice_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

/// Test kaže Flutter-u koja je platforma, pa ne treba ni Windows ni macOS uređaj.
const _desktops = TargetPlatformVariant({
  TargetPlatform.macOS,
  TargetPlatform.windows,
});

void main() {
  Future<void> press(WidgetTester tester, LogicalKeyboardKey modifier) async {
    await tester.sendKeyDownEvent(modifier);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(modifier);
    await tester.pumpAndSettle();
  }

  testWidgets('pretraga se otvara sa ⌘K na macOS-u i sa Ctrl+K na Windows-u', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      backofficeApp(createBackofficeRepository(delay: Duration.zero)),
    );
    await tester.pumpAndSettle();

    final onMac = defaultTargetPlatform == TargetPlatform.macOS;
    final own = onMac
        ? LogicalKeyboardKey.metaLeft
        : LogicalKeyboardKey.controlLeft;
    final other = onMac
        ? LogicalKeyboardKey.controlLeft
        : LogicalKeyboardKey.metaLeft;
    bool searching() => tester
        .widget<EditableText>(
          find.descendant(
            of: find.widgetWithText(TextField, 'Pretraga po korisniku'),
            matching: find.byType(EditableText),
          ),
        )
        .focusNode
        .hasFocus;

    expect(find.text(onMac ? '⌘K' : 'Ctrl+K'), findsOneWidget);

    await press(tester, other);
    expect(searching(), isFalse);

    await press(tester, own);
    expect(searching(), isTrue);
  }, variant: _desktops);
}
