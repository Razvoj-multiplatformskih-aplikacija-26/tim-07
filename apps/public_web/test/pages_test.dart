import 'dart:convert';
import 'dart:math';

import 'package:api_client/api_client.dart';
import 'package:design_tokens/design_tokens.dart';
import 'package:domain/domain.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:jaspr/server.dart';
import 'package:mapping/mapping.dart';
import 'package:messages/messages.dart';
import 'package:public_web/app.dart';
import 'package:public_web/data/fields.dart';
import 'package:public_web/main.server.options.dart';
import 'package:public_web/pages/account_deletion_page.dart';
import 'package:public_web/pages/field_page.dart';
import 'package:public_web/pages/fields_page.dart';
import 'package:public_web/pages/not_found_page.dart';
import 'package:public_web/pages/privacy_page.dart';
import 'package:public_web/styles/brand.dart';
import 'package:test/test.dart';

SportsField field(
  int id, {
  String name = 'Arena Fudbal',
  List<String> images = const [],
  ApprovalStatus approval = ApprovalStatus.approved,
}) => SportsField(
  id: FieldId(id),
  ownerId: const UserId(9),
  name: name,
  description: 'Teren sa veštačkom travom.',
  sport: SportType.football,
  address: 'Glavna 1',
  city: 'Beograd',
  pricePerHour: 3000,
  contactPhone: '011 123-456',
  imageUrls: images,
  confirmationMode: ConfirmationMode.manual,
  approvalStatus: approval,
);

FieldInfo info(SportsField field) => FieldInfo(
  field: field,
  schedules: [
    FieldSchedule(
      fieldId: field.id,
      dayOfWeek: WeekDay.monday,
      opensAt: const TimeOfDay(hour: 8, minute: 0),
      closesAt: const TimeOfDay(hour: 22, minute: 30),
    ),
  ],
);

Future<String> html(Component page) async =>
    utf8.decode((await renderComponent(Document(lang: 'sr-Latn', body: page))).body);

/// Kontrast po WCAG pravilu: 4,5 je najmanje za običan tekst.
double contrast(int a, int b) {
  double luminance(int argb) {
    double channel(int shift) {
      final value = (argb >> shift & 0xFF) / 255;
      return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4).toDouble();
    }

    return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0);
  }

  final (first, second) = (luminance(a), luminance(b));
  return (max(first, second) + 0.05) / (min(first, second) + 0.05);
}

void main() {
  setUpAll(() => Jaspr.initializeApp(options: defaultServerOptions));

  test('the field page has the name, price and opening hours in the HTML', () async {
    final page = await html(FieldPage(info: info(field(1))));

    expect(page, contains('<h1>Arena Fudbal</h1>'));
    expect(page, contains('3.000 RSD po satu'));
    expect(page, contains('08:00 - 22:30'));
    expect('Zatvoreno'.allMatches(page), hasLength(6));
    expect(page, contains('href="tel:011123456"'));
    expect(page, contains('content="Arena Fudbal: Fudbal, Beograd, Glavna 1.'));
  });

  test('every image has its own alternative text and a field without images has none', () async {
    final withImages = await html(FieldPage(info: info(field(1, images: ['https://x.rs/1.jpg', 'https://x.rs/2.jpg']))));
    final withOne = await html(FieldPage(info: info(field(1, images: ['https://x.rs/1.jpg']))));
    final without = await html(FieldPage(info: info(field(1))));

    expect(withImages, contains('alt="Arena Fudbal, slika 1 od 2"'));
    expect(withImages, contains('alt="Arena Fudbal, slika 2 od 2"'));
    expect(withOne, contains('alt="Arena Fudbal, slika terena"'));
    expect(without, isNot(contains('<img')));
    expect(without, isNot(contains('class="photos"')));
  });

  test('text written by an owner is escaped', () async {
    final page = await html(FieldPage(info: info(field(1, name: '"><script>alert(1)</script>'))));

    expect(page, isNot(contains('<script>alert(1)')));
  });

  test('the list links to every field and says when there are none', () async {
    final list = await html(FieldsPage(fields: [info(field(1)), info(field(2, name: 'Basket Park'))]));

    expect(list, allOf(contains('href="/tereni/1"'), contains('href="/tereni/2"')));
    expect(await html(const FieldsPage(fields: [])), contains('Trenutno nema dostupnih terena.'));
  });

  test('every page has the header, menu and main part', () async {
    final page = await html(App(fields: [info(field(1))]));

    expect(page, allOf(contains('<html lang="sr-Latn"'), contains('<header'), contains('<nav'), contains('<main')));
  });

  test('the footer of every page links to privacy and account deletion', () async {
    final page = await html(App(fields: [info(field(1))]));
    final footer = page.substring(page.indexOf('<footer'));

    expect(footer, allOf(contains('href="/privatnost"'), contains('href="/brisanje-naloga"')));
  });

  test('the privacy page names every personal column of the users table', () async {
    final page = (await html(const PrivacyPage())).toLowerCase();

    for (final text in ['ime, prezime', 'e-mail', 'telefon', 'datum rođenja', 'heš']) {
      expect(page, contains(text), reason: text);
    }
    expect(page, contains('ne šalje se serveru'));
  });

  test('the deletion page has the steps from the app and a way without it', () async {
    final page = await html(const AccountDeletionPage());

    expect(page, allOf(contains('„Obriši nalog“'), contains('„Obriši trajno“'), contains('mailto:$privacyEmail')));
    expect(page, contains('manje od 5 sati'));
  });

  test('the not found page links to the fields', () async {
    final page = await html(const NotFoundPage());

    expect(page, allOf(contains('<h1>Nije pronađeno</h1>'), contains('href="/tereni"')));
  });

  test('colors come from design_tokens for the light and the dark scheme', () {
    expect(colorVariables(ColorTokens.light)['--color-primary'], '#3c6939');
    expect(colorVariables(ColorTokens.dark)['--color-primary'], '#a1d39a');
  });

  test('text and the focus outline are readable in both schemes', () {
    for (final colors in [ColorTokens.light, ColorTokens.dark]) {
      for (final (text, background) in [
        (colors.onSurface, colors.surface),
        (colors.onSurfaceVariant, colors.surface),
        (colors.primary, colors.surface),
        (colors.onPrimary, colors.primary),
        (colors.onSurface, colors.surfaceContainer),
        (colors.onSurfaceVariant, colors.surfaceContainer),
        (colors.primary, colors.surfaceContainer),
      ]) {
        expect(contrast(text, background), greaterThanOrEqualTo(4.5), reason: '${cssColor(text)} na ${cssColor(background)}');
      }
    }
  });

  test('every page shows the keyboard focus', () async {
    final page = await html(App(fields: [info(field(1))]));
    final rules = brandStyles.map((rule) => rule.toCss()).join();

    expect(rules, contains(':focus-visible'));
    expect(page, contains('--color-focus: var(--color-on-primary)'));
  });

  group('loadFields', () {
    ApiClient api(Future<http.Response> Function(http.Request request) handler) =>
        ApiClient(baseUri: Uri.parse('http://server'), httpClient: MockClient(handler));

    test('reads all pages and leaves out a field that waits for approval', () async {
      final all = [
        for (var id = 1; id <= 150; id++) field(id),
        field(151, approval: ApprovalStatus.pending),
      ];
      final fields = await loadFields(
        client: api((request) async {
          if (request.url.path != '/fields') return http.Response('{"days": []}', 200);
          final offset = int.parse(request.url.queryParameters['offset']!);
          final limit = int.parse(request.url.queryParameters['limit']!);
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'items': [for (final item in all.skip(offset).take(limit)) item.toDto().toJson()],
                'total': all.length,
                'limit': limit,
                'offset': offset,
              }),
            ),
            200,
          );
        }),
      );

      expect([for (final item in fields) item.field.id.value], [for (var id = 1; id <= 150; id++) id]);
    });

    test('fails when the server is not reachable', () {
      final client = api((request) async => throw http.ClientException('no connection'));

      expect(loadFields(client: client), throwsA(isA<ServerUnreachableException>()));
    });
  });
}
