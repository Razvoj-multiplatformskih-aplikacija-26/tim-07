/// Boje jedne šeme, kao ARGB brojevi. Uloge su iste kao u Material 3 šemi (`ColorScheme` u Flutter-u).
///
/// Izračunate su jednom iz zelene boje 0xFF2E7D32; od tada se menjaju ovde.
final class ColorTokens {
  final int primary;
  final int onPrimary;
  final int primaryContainer;
  final int onPrimaryContainer;
  final int primaryFixed;
  final int primaryFixedDim;
  final int onPrimaryFixed;
  final int onPrimaryFixedVariant;
  final int secondary;
  final int onSecondary;
  final int secondaryContainer;
  final int onSecondaryContainer;
  final int secondaryFixed;
  final int secondaryFixedDim;
  final int onSecondaryFixed;
  final int onSecondaryFixedVariant;
  final int tertiary;
  final int onTertiary;
  final int tertiaryContainer;
  final int onTertiaryContainer;
  final int tertiaryFixed;
  final int tertiaryFixedDim;
  final int onTertiaryFixed;
  final int onTertiaryFixedVariant;
  final int error;
  final int onError;
  final int errorContainer;
  final int onErrorContainer;
  final int surface;
  final int onSurface;
  final int surfaceDim;
  final int surfaceBright;
  final int surfaceContainerLowest;
  final int surfaceContainerLow;
  final int surfaceContainer;
  final int surfaceContainerHigh;
  final int surfaceContainerHighest;
  final int onSurfaceVariant;
  final int outline;
  final int outlineVariant;
  final int shadow;
  final int scrim;
  final int inverseSurface;
  final int onInverseSurface;
  final int inversePrimary;
  final int surfaceTint;

  const ColorTokens({
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.primaryFixed,
    required this.primaryFixedDim,
    required this.onPrimaryFixed,
    required this.onPrimaryFixedVariant,
    required this.secondary,
    required this.onSecondary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.secondaryFixed,
    required this.secondaryFixedDim,
    required this.onSecondaryFixed,
    required this.onSecondaryFixedVariant,
    required this.tertiary,
    required this.onTertiary,
    required this.tertiaryContainer,
    required this.onTertiaryContainer,
    required this.tertiaryFixed,
    required this.tertiaryFixedDim,
    required this.onTertiaryFixed,
    required this.onTertiaryFixedVariant,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.surface,
    required this.onSurface,
    required this.surfaceDim,
    required this.surfaceBright,
    required this.surfaceContainerLowest,
    required this.surfaceContainerLow,
    required this.surfaceContainer,
    required this.surfaceContainerHigh,
    required this.surfaceContainerHighest,
    required this.onSurfaceVariant,
    required this.outline,
    required this.outlineVariant,
    required this.shadow,
    required this.scrim,
    required this.inverseSurface,
    required this.onInverseSurface,
    required this.inversePrimary,
    required this.surfaceTint,
  });

  static const light = ColorTokens(
    primary: 0xFF3C6939,
    onPrimary: 0xFFFFFFFF,
    primaryContainer: 0xFFBCF0B4,
    onPrimaryContainer: 0xFF245024,
    primaryFixed: 0xFFBCF0B4,
    primaryFixedDim: 0xFFA1D39A,
    onPrimaryFixed: 0xFF002204,
    onPrimaryFixedVariant: 0xFF245024,
    secondary: 0xFF52634F,
    onSecondary: 0xFFFFFFFF,
    secondaryContainer: 0xFFD6E8CE,
    onSecondaryContainer: 0xFF3B4B38,
    secondaryFixed: 0xFFD6E8CE,
    secondaryFixedDim: 0xFFBACCB3,
    onSecondaryFixed: 0xFF111F0F,
    onSecondaryFixedVariant: 0xFF3B4B38,
    tertiary: 0xFF38656A,
    onTertiary: 0xFFFFFFFF,
    tertiaryContainer: 0xFFBCEBF0,
    onTertiaryContainer: 0xFF1F4D52,
    tertiaryFixed: 0xFFBCEBF0,
    tertiaryFixedDim: 0xFFA0CFD4,
    onTertiaryFixed: 0xFF002023,
    onTertiaryFixedVariant: 0xFF1F4D52,
    error: 0xFFBA1A1A,
    onError: 0xFFFFFFFF,
    errorContainer: 0xFFFFDAD6,
    onErrorContainer: 0xFF93000A,
    surface: 0xFFF7FBF1,
    onSurface: 0xFF191D17,
    surfaceDim: 0xFFD8DBD2,
    surfaceBright: 0xFFF7FBF1,
    surfaceContainerLowest: 0xFFFFFFFF,
    surfaceContainerLow: 0xFFF1F5EB,
    surfaceContainer: 0xFFECEFE6,
    surfaceContainerHigh: 0xFFE6E9E0,
    surfaceContainerHighest: 0xFFE0E4DB,
    onSurfaceVariant: 0xFF424940,
    outline: 0xFF72796F,
    outlineVariant: 0xFFC2C9BD,
    shadow: 0xFF000000,
    scrim: 0xFF000000,
    inverseSurface: 0xFF2D322C,
    onInverseSurface: 0xFFEFF2E9,
    inversePrimary: 0xFFA1D39A,
    surfaceTint: 0xFF3C6939,
  );

  static const dark = ColorTokens(
    primary: 0xFFA1D39A,
    onPrimary: 0xFF0A390F,
    primaryContainer: 0xFF245024,
    onPrimaryContainer: 0xFFBCF0B4,
    primaryFixed: 0xFFBCF0B4,
    primaryFixedDim: 0xFFA1D39A,
    onPrimaryFixed: 0xFF002204,
    onPrimaryFixedVariant: 0xFF245024,
    secondary: 0xFFBACCB3,
    onSecondary: 0xFF253423,
    secondaryContainer: 0xFF3B4B38,
    onSecondaryContainer: 0xFFD6E8CE,
    secondaryFixed: 0xFFD6E8CE,
    secondaryFixedDim: 0xFFBACCB3,
    onSecondaryFixed: 0xFF111F0F,
    onSecondaryFixedVariant: 0xFF3B4B38,
    tertiary: 0xFFA0CFD4,
    onTertiary: 0xFF00363B,
    tertiaryContainer: 0xFF1F4D52,
    onTertiaryContainer: 0xFFBCEBF0,
    tertiaryFixed: 0xFFBCEBF0,
    tertiaryFixedDim: 0xFFA0CFD4,
    onTertiaryFixed: 0xFF002023,
    onTertiaryFixedVariant: 0xFF1F4D52,
    error: 0xFFFFB4AB,
    onError: 0xFF690005,
    errorContainer: 0xFF93000A,
    onErrorContainer: 0xFFFFDAD6,
    surface: 0xFF10140F,
    onSurface: 0xFFE0E4DB,
    surfaceDim: 0xFF10140F,
    surfaceBright: 0xFF363A34,
    surfaceContainerLowest: 0xFF0B0F0A,
    surfaceContainerLow: 0xFF191D17,
    surfaceContainer: 0xFF1D211B,
    surfaceContainerHigh: 0xFF272B25,
    surfaceContainerHighest: 0xFF323630,
    onSurfaceVariant: 0xFFC2C9BD,
    outline: 0xFF8C9388,
    outlineVariant: 0xFF424940,
    shadow: 0xFF000000,
    scrim: 0xFF000000,
    inverseSurface: 0xFFE0E4DB,
    onInverseSurface: 0xFF2D322C,
    inversePrimary: 0xFF3C6939,
    surfaceTint: 0xFFA1D39A,
  );
}
