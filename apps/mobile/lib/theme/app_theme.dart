import 'package:flutter/material.dart';
import 'package:flutter_tokens/flutter_tokens.dart';

/// Boje i tipografija dolaze iz paketa design_tokens, istog izvora koji čita javni veb.
class AppTheme {
  static final ThemeData lightTheme = themeFrom(Brightness.light).copyWith(
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(centerTitle: true),
  );

  static final ThemeData darkTheme = themeFrom(Brightness.dark);
}
