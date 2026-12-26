import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

const privacyEmail = 'privatnost@terenzo.example';

class PrivacyPage extends StatelessComponent {
  const PrivacyPage({super.key});

  static const _untilDeletion = 'Do brisanja naloga.';

  static const data = [
    (
      name: 'Ime, prezime, e-mail i telefon',
      purpose: 'E-mail služi za prijavu, a vlasnik terena po ovim podacima zna ko dolazi.',
      kept: _untilDeletion,
    ),
    (
      name: 'Datum rođenja',
      purpose: 'Deo je podataka naloga. Ne prikazuje se nikome i ne utiče na rezervacije.',
      kept: _untilDeletion,
    ),
    (
      name: 'Lozinka',
      purpose: 'Za prijavu. Čuva se samo njen heš, iz koga lozinka ne može da se pročita.',
      kept: _untilDeletion,
    ),
    (
      name: 'Rezervacije: teren, vreme, cena, plaćanje, dolazak i status',
      purpose: 'Za korišćenje terena i statistiku vlasnika.',
      kept: 'Ostaju i posle brisanja naloga, ali bez podataka o vama.',
    ),
    (name: 'Razlog otkazivanja', purpose: 'Da druga strana zna zašto je termin otkazan.', kept: _untilDeletion),
    (name: 'Omiljeni tereni', purpose: 'Za spisak u aplikaciji.', kept: _untilDeletion),
    (
      name: 'Ocena i komentar',
      purpose: 'Za prosečnu ocenu terena.',
      kept: 'Komentar do brisanja naloga. Broj zvezdica ostaje, bez podataka o vama.',
    ),
    (
      name: 'Oznake poslatih izmena',
      purpose: 'Da se ista izmena ne izvrši dvaput kada veza pukne.',
      kept: '7 dana ili do brisanja naloga.',
    ),
  ];

  @override
  Component build(BuildContext context) => .fragment([
    const Document.head(
      meta: {'description': 'Koje podatke Terenzo čuva, zašto, koliko dugo i šta uklanja brisanje naloga.'},
    ),
    h1([.text('Pravila privatnosti')]),
    p([
      .text(
        'Terenzo je projekat sa predmeta Razvoj multiplatformskih aplikacija na RAF-u. '
        'Podatke ne prodajemo i ne koristimo za reklame.',
      ),
    ]),
    section([
      h2([.text('Koje podatke čuvamo')]),
      dl(classes: 'privacy', [
        for (final item in data) ...[
          dt([.text(item.name)]),
          dd([
            p([.text(item.purpose)]),
            p([
              strong([.text('Koliko dugo: ')]),
              .text(item.kept),
            ]),
          ]),
        ],
      ]),
    ]),
    section([
      h2([.text('Ko vidi vaše podatke')]),
      ul([
        li([.text('Vlasnik terena vidi ime, prezime, e-mail i telefon korisnika koji je rezervisao njegov teren.')]),
        li([.text('Administrator vidi iste podatke za sve naloge i datum njihovog otvaranja.')]),
        li([.text('Kontakt telefon koji vlasnik upiše uz teren je javan.')]),
      ]),
    ]),
    section([
      h2([.text('Na vašem telefonu')]),
      ul([
        li([.text('Lokacija služi samo da se tereni poređaju po udaljenosti. Ne šalje se serveru i ne čuva se.')]),
        li([.text('Prijava se čuva u bezbednom skladištu telefona, dok se ne odjavite.')]),
        li([
          .text(
            'Rezervacije i omiljeni tereni se čuvaju da biste ih videli i bez interneta. Brišu se kada se odjavite.',
          ),
        ]),
        li([.text('Izmene koje još nisu poslate ostaju i posle odjave, a uklanja ih brisanje naloga.')]),
      ]),
    ]),
    section([
      h2([.text('Brisanje podataka')]),
      p([
        a(href: '/brisanje-naloga', [.text('Kako da obrišete nalog')]),
        .text('. Za pitanja o podacima pišite na '),
        a(href: 'mailto:$privacyEmail', [.text(privacyEmail)]),
        .text('.'),
      ]),
    ]),
  ]);

  @css
  static List<StyleRule> get styles => [
    css('.privacy', [
      css('dt').styles(fontWeight: .w700),
      css('dd').styles(
        padding: .only(bottom: const Unit.variable('--space-m')),
        margin: .only(left: .zero, bottom: const Unit.variable('--space-m')),
        raw: {'border-bottom': '1px solid var(--color-outline-variant)'},
      ),
      css('p').styles(margin: .only(top: const Unit.variable('--space-s'), bottom: .zero)),
    ]),
  ];
}
