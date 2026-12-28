import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

class SiteHeader extends StatelessComponent {
  const SiteHeader({super.key});

  static const links = [(path: '/', label: 'Početna'), (path: '/tereni', label: 'Tereni')];

  @override
  Component build(BuildContext context) {
    final current = context.url;
    return header(classes: 'site-header', [
      a(href: '/', classes: 'brand', [.text('Terenzo')]),
      nav(
        attributes: {'aria-label': 'Glavni meni'},
        [
          for (final link in links)
            a(href: link.path, attributes: {if (link.path == current) 'aria-current': 'page'}, [.text(link.label)]),
        ],
      ),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
    css('.site-header', [
      css('&').styles(
        display: .flex,
        padding: .symmetric(vertical: const Unit.variable('--space-s'), horizontal: const Unit.variable('--space-l')),
        flexWrap: .wrap,
        justifyContent: .spaceBetween,
        alignItems: .center,
        gap: Gap.all(const Unit.variable('--space-s')),
        color: const Color.variable('--color-on-primary'),
        backgroundColor: const Color.variable('--color-primary'),
        // Zaglavlje je u boji fokusa, pa okvir ovde mora da bude svetao na tamnom ili obrnuto.
        raw: {'--color-focus': 'var(--color-on-primary)'},
      ),
      css('a').styles(
        display: .inlineFlex,
        minHeight: 48.px,
        padding: .symmetric(horizontal: const Unit.variable('--space-s')),
        alignItems: .center,
        color: .inherit,
      ),
      css('.brand').styles(
        fontWeight: .w700,
        raw: {'font-size': 'var(--text-title)', 'text-decoration': 'none'},
      ),
      css('nav').styles(display: .flex, gap: Gap.all(const Unit.variable('--space-s'))),
      css('[aria-current=page]').styles(fontWeight: .w700),
    ]),
  ];
}
