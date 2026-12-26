import 'package:design_tokens/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tokens/flutter_tokens.dart';

void main() {
  test('tema čita boje i tipografiju iz design_tokens', () {
    for (final (brightness, tokens) in [
      (Brightness.light, ColorTokens.light),
      (Brightness.dark, ColorTokens.dark),
    ]) {
      final theme = themeFrom(brightness);

      expect(theme.colorScheme.brightness, brightness);
      expect(theme.colorScheme.primary.toARGB32(), tokens.primary);
      expect(theme.colorScheme.surface.toARGB32(), tokens.surface);
      expect(theme.textTheme.titleLarge!.fontSize, TextTokens.titleLarge.size);
      expect(theme.textTheme.titleLarge!.fontFamily, Fonts.family);
    }
  });
}
