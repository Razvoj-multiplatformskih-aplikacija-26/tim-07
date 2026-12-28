import 'package:design_tokens/design_tokens.dart' as tokens;
import 'package:jaspr/dom.dart';

String cssColor(int argb) => '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

Map<String, String> colorVariables(tokens.ColorTokens colors) => {
  '--color-primary': cssColor(colors.primary),
  '--color-on-primary': cssColor(colors.onPrimary),
  '--color-surface': cssColor(colors.surface),
  '--color-on-surface': cssColor(colors.onSurface),
  '--color-on-surface-variant': cssColor(colors.onSurfaceVariant),
  '--color-surface-container': cssColor(colors.surfaceContainer),
  '--color-outline-variant': cssColor(colors.outlineVariant),
  '--color-error': cssColor(colors.error),
  '--color-focus': cssColor(colors.primary),
};

Map<String, String> get sizeVariables => {
  '--space-s': '${tokens.Spacing.s}px',
  '--space-m': '${tokens.Spacing.m}px',
  '--space-l': '${tokens.Spacing.l}px',
  '--space-xl': '${tokens.Spacing.xl}px',
  '--space-xxl': '${tokens.Spacing.xxl}px',
  '--corner-small': '${tokens.Corners.small}px',
  '--corner-large': '${tokens.Corners.large}px',
  '--text-headline': _rem(tokens.TextTokens.headlineLarge),
  '--text-title': _rem(tokens.TextTokens.titleLarge),
  '--text-body': _rem(tokens.TextTokens.bodyLarge),
  '--text-small': _rem(tokens.TextTokens.bodyMedium),
  '--font-family': [
    for (final name in [tokens.Fonts.family, ...tokens.Fonts.fallback]) "'$name'",
    'sans-serif',
  ].join(', '),
};

String _rem(tokens.TextToken token) => '${token.size / 16}rem';

final brandStyles = [
  css(':root').styles(raw: {'color-scheme': 'light dark', ...colorVariables(tokens.ColorTokens.light), ...sizeVariables}),
  css.media(MediaQuery.all(prefersColorScheme: .dark), [
    css(':root').styles(raw: colorVariables(tokens.ColorTokens.dark)),
  ]),
  css('body').styles(
    margin: .zero,
    color: const Color.variable('--color-on-surface'),
    backgroundColor: const Color.variable('--color-surface'),
    raw: {
      'font-family': 'var(--font-family)',
      'font-size': 'var(--text-body)',
      'line-height': '${tokens.TextTokens.bodyLarge.height}',
    },
  ),
  css('h1').styles(
    raw: {'font-size': 'var(--text-headline)', 'line-height': '${tokens.TextTokens.headlineLarge.height}'},
  ),
  css('h2').styles(raw: {'font-size': 'var(--text-title)', 'line-height': '${tokens.TextTokens.titleLarge.height}'}),
  css('a').styles(color: const Color.variable('--color-primary')),
  // Okvir se vidi samo kad se stranica koristi tastaturom, ne i posle klika mišem.
  css(':focus-visible').styles(raw: {'outline': '3px solid var(--color-focus)', 'outline-offset': '2px'}),
  css('main').styles(
    maxWidth: 60.rem,
    padding: .symmetric(horizontal: const Unit.variable('--space-l')),
    margin: .symmetric(horizontal: .auto),
    raw: {'overflow-wrap': 'anywhere'},
  ),
];
