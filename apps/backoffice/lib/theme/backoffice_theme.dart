import 'package:flutter/material.dart';
import 'package:flutter_tokens/flutter_tokens.dart';

/// Boje i tipografija dolaze iz paketa design_tokens, istog izvora koji čita javni veb.
abstract final class BackofficeTheme {
  static final ThemeData lightTheme = themeFrom(
    Brightness.light,
    visualDensity: VisualDensity.compact,
  );

  static final ThemeData darkTheme = themeFrom(
    Brightness.dark,
    visualDensity: VisualDensity.compact,
  );
}
