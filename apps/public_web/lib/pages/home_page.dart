import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

class HomePage extends StatelessComponent {
  const HomePage({super.key});

  @override
  Component build(BuildContext context) => .fragment([
    const Document.head(
      meta: {'description': 'Terenzo: sportski tereni na jednom mestu, sa cenama, radnim vremenom i rezervacijom u aplikaciji.'},
    ),
    h1([.text('Rezerviši sportski teren')]),
    p([
      .text('Pogledaj terene, cene i radno vreme ovde, a termin rezerviši u aplikaciji Terenzo.'),
    ]),
    p([
      a(href: '/tereni', classes: 'button', [.text('Pogledaj terene')]),
    ]),
    section([
      h2([.text('Kako radi')]),
      ol([
        li([.text('Izaberi teren i pogledaj cenu i radno vreme.')]),
        li([.text('U aplikaciji izaberi slobodan termin i pošalji rezervaciju.')]),
        li([.text('Ako se plan promeni, otkaži najkasnije 5 sati pre početka.')]),
      ]),
    ]),
  ]);

  @css
  static List<StyleRule> get styles => [
    css('.button').styles(
      display: .inlineFlex,
      minHeight: 48.px,
      padding: .symmetric(horizontal: const Unit.variable('--space-xl')),
      alignItems: .center,
      color: const Color.variable('--color-on-primary'),
      backgroundColor: const Color.variable('--color-primary'),
      raw: {'border-radius': 'var(--corner-small)', 'text-decoration': 'none'},
    ),
  ];
}
