/// Jedan stil teksta: veličina u logičkim pikselima, visina reda kao umnožak veličine i debljina slova.
final class TextToken {
  final double size;
  final double height;
  final int weight;

  const TextToken({required this.size, required this.height, this.weight = 400});
}

abstract final class Fonts {
  static const family = 'Roboto';

  /// Kada uređaj nema Roboto.
  static const fallback = ['Segoe UI', 'Helvetica', 'Arial'];
}

abstract final class TextTokens {
  static const headlineLarge = TextToken(size: 32, height: 1.25);
  static const headlineMedium = TextToken(size: 28, height: 1.29);
  static const titleLarge = TextToken(size: 22, height: 1.27);
  static const titleMedium = TextToken(size: 16, height: 1.5, weight: 500);
  static const bodyLarge = TextToken(size: 16, height: 1.5);
  static const bodyMedium = TextToken(size: 14, height: 1.43);
  static const bodySmall = TextToken(size: 12, height: 1.33);
  static const labelLarge = TextToken(size: 14, height: 1.43, weight: 500);
}
