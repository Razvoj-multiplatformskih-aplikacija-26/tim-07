import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

import 'privacy_page.dart';

class AccountDeletionPage extends StatelessComponent {
  const AccountDeletionPage({super.key});

  @override
  Component build(BuildContext context) => .fragment([
    const Document.head(
      meta: {'description': 'Kako da obrišete nalog na Terenzu, u aplikaciji ili bez nje, i šta se tada briše.'},
    ),
    h1([.text('Brisanje naloga')]),
    section([
      h2([.text('U aplikaciji')]),
      ol([
        li([.text('Prijavite se i proverite da imate vezu sa internetom.')]),
        li([.text('Dodirnite „Nalog“, ikonicu osobe gore desno, pa „Obriši nalog“.')]),
        li([.text('Unesite lozinku i dodirnite „Obriši nalog“.')]),
        li([.text('Potvrdite sa „Obriši trajno“.')]),
      ]),
      p([.text('Nalog se briše odmah i ne može da se vrati. Odjavljeni ste i na svim ostalim uređajima.')]),
    ]),
    section([
      h2([.text('Bez aplikacije')]),
      p([
        .text('Pišite na '),
        a(href: 'mailto:$privacyEmail?subject=Brisanje%20naloga', [.text(privacyEmail)]),
        .text(
          ' sa e-mail adrese kojom se prijavljujete, uz naslov „Brisanje naloga“. '
          'Nalog brišemo u roku od 30 dana i javljamo vam kada je obrisan.',
        ),
      ]),
      p([
        .text(
          'Vlasnici terena i administratori ne mogu sami da obrišu nalog, jer uz njega idu tereni i tuđe rezervacije. '
          'Neka pišu na istu adresu.',
        ),
      ]),
    ]),
    section([
      h2([.text('Šta se briše')]),
      ul([
        li([.text('Ime, prezime, e-mail, telefon, datum rođenja i lozinka.')]),
        li([.text('Omiljeni tereni, komentari uz ocene i razlozi otkazivanja.')]),
        li([.text('Izmene na telefonu koje još nisu poslate, ako nalog brišete u aplikaciji.')]),
      ]),
      p([.text('Sve buduće rezervacije se otkazuju, i one koje počinju za manje od 5 sati.')]),
    ]),
    section([
      h2([.text('Šta ostaje')]),
      p([
        .text('Prošle rezervacije, rezervacija koja je već počela i broj zvezdica, bez podataka o vama.'),
      ]),
      p([
        .text('Više o podacima: '),
        a(href: '/privatnost', [.text('pravila privatnosti')]),
        .text('.'),
      ]),
    ]),
  ]);
}
