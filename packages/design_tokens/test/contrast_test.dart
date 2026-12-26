import 'dart:math' as math;

import 'package:design_tokens/design_tokens.dart';
import 'package:test/test.dart';

double _channel(int value) {
  final c = value / 255;
  return c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
}

double _luminance(int argb) =>
    0.2126 * _channel((argb >> 16) & 0xFF) + 0.7152 * _channel((argb >> 8) & 0xFF) + 0.0722 * _channel(argb & 0xFF);

double contrast(int a, int b) {
  final (la, lb) = (_luminance(a), _luminance(b));
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  test('crno na belom ima najveći kontrast', () {
    expect(contrast(0xFF000000, 0xFFFFFFFF), closeTo(21, 0.01));
  });

  for (final (scheme, c) in [('svetla', ColorTokens.light), ('tamna', ColorTokens.dark)]) {
    test('$scheme šema: tekst i pozadina imaju kontrast najmanje 4,5 : 1', () {
      final pairs = <String, (int, int)>{
        'onSurface / surface': (c.onSurface, c.surface),
        'onSurface / surfaceContainer': (c.onSurface, c.surfaceContainer),
        'onSurface / surfaceContainerHighest': (c.onSurface, c.surfaceContainerHighest),
        'onSurfaceVariant / surface': (c.onSurfaceVariant, c.surface),
        'onSurfaceVariant / surfaceContainerHighest': (c.onSurfaceVariant, c.surfaceContainerHighest),
        'primary / surface': (c.primary, c.surface),
        'primary / surfaceContainer': (c.primary, c.surfaceContainer),
        'onPrimary / primary': (c.onPrimary, c.primary),
        'onPrimaryContainer / primaryContainer': (c.onPrimaryContainer, c.primaryContainer),
        'onSecondary / secondary': (c.onSecondary, c.secondary),
        'onSecondaryContainer / secondaryContainer': (c.onSecondaryContainer, c.secondaryContainer),
        'onTertiary / tertiary': (c.onTertiary, c.tertiary),
        'onTertiaryContainer / tertiaryContainer': (c.onTertiaryContainer, c.tertiaryContainer),
        'error / surface': (c.error, c.surface),
        'onError / error': (c.onError, c.error),
        'onErrorContainer / errorContainer': (c.onErrorContainer, c.errorContainer),
        'onInverseSurface / inverseSurface': (c.onInverseSurface, c.inverseSurface),
      };
      for (final MapEntry(key: name, value: (text, background)) in pairs.entries) {
        expect(contrast(text, background), greaterThanOrEqualTo(4.5), reason: name);
      }
    });

    test('$scheme šema: okvir se razlikuje od pozadine najmanje 3 : 1', () {
      expect(contrast(c.outline, c.surface), greaterThanOrEqualTo(3));
    });
  }
}
