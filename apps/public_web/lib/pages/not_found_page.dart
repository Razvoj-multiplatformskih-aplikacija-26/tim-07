import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

class NotFoundPage extends StatelessComponent {
  const NotFoundPage({super.key});

  @override
  Component build(BuildContext context) => .fragment([
    const Document.head(meta: {'description': 'Stranica koju tražite ne postoji na sajtu Terenzo.'}),
    h1([.text('Nije pronađeno')]),
    p([.text('Ova stranica ne postoji ili teren više nije na sajtu.')]),
    p([
      a(href: '/tereni', [.text('Pogledaj sve terene')]),
    ]),
  ]);
}
