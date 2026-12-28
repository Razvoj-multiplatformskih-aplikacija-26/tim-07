# Platforma za rezervaciju sportskih terena

Platforma za rezervaciju sportskih terena – Aplikacija koja omogućava vlasnicima sportskih objekata da objavljuju terene za fudbal, košarku, tenis, padel i druge sportove, definišu cene i dostupne termine i upravljaju rezervacijama. Korisnici preko mobilne aplikacije mogu da pretražuju terene prema lokaciji, vrsti sporta, ceni i dostupnosti, rezervišu slobodne termine i prate svoje rezervacije. Vlasnici putem backoffice aplikacije upravljaju svojim terenima, rasporedima i rezervacijama, dok administratori nadgledaju rad platforme.

## Tim

| **Ime i prezime**  | **Broj indeksa** | **Grupa** | **GitHub nalog**   |
| ------------------ | ---------------- | --------- | ------------------ |
| Mihajlo Marinković | 127/24 SI        | 413       | mmarinkovic12724si |
| Ilija Ivković      | 92/24 SI         | 413       | iivkovic9224si     |

## Zahtevi za temu

### 1. Uloge

Sistem ima tri uloge: korisnik, vlasnik sportskog objekta i administrator.

- **Korisnik** – pretražuje sportske terene, pregleda dostupne termine, kreira i otkazuje rezervacije, dodaje terene u omiljene i ocenjuje terene nakon korišćenja.
- **Vlasnik sportskog objekta** – objavljuje i uređuje svoje sportske objekte i terene, određuje cene, radno vreme i dostupne termine, potvrđuje ili odbija zahteve za rezervaciju i prati zauzetost svojih terena.
- **Administrator** – upravlja korisničkim nalozima, odobrava objavljivanje sportskih objekata, nadgleda sadržaj platforme i rešava prijavljene nepravilnosti.

Korisnik vidi samo svoje rezervacije, vlasnik upravlja isključivo svojim objektima i rezervacijama, dok administrator ima pristup podacima potrebnim za upravljanje celokupnom platformom.

### 2. Stanja

Rezervacija sportskog terena prolazi kroz sledeća stanja:

**Na čekanju → Potvrđena → Završena**

Uz dodatno stanje:

- **Otkazana** – korisnik ili vlasnik otkazuje rezervaciju pre početka termina. Kada vlasnik odbije zahtev za rezervaciju, rezervacija takođe prelazi u ovo stanje.

Rezervacija se kreira kada korisnik odabere teren i slobodan termin. Nakon potvrde vlasnika, rezervacija postaje aktivna, a nakon isteka termina prelazi u stanje „Završena“.

### 3. Pravila

- Isti sportski teren ne može imati dve aktivne rezervacije čiji se termini vremenski preklapaju.
- Korisnik ne može rezervisati termin koji je već zauzet ili koji se nalazi van radnog vremena sportskog objekta.
- Korisnik može otkazati rezervaciju najkasnije 5 sati pre početka termina.
- Vlasnik može privremeno blokirati određene termine zbog održavanja terena ili organizovanja događaja.
- Korisnik može oceniti teren samo ukoliko ima završenu rezervaciju za taj teren.
- Samo vlasnik određenog objekta može menjati njegove podatke, cene i raspoloživost.

Server proverava dostupnost termina prilikom kreiranja i potvrđivanja rezervacije. Ukoliko dva korisnika istovremeno pokušaju da rezervišu isti teren u istom terminu, server dozvoljava samo jednu rezervaciju, čime se sprečava duplo rezervisanje.

### 4. Rad bez mreže

Korisnik može bez internet konekcije da pregleda prethodno učitane terene, detalje svojih rezervacija i sačuvane omiljene terene.

Bez mreže može da:
- Doda ili ukloni teren iz omiljenih.
- Oceni teren i napiše recenziju nakon završene rezervacije.

Izmene se čuvaju lokalno na uređaju i automatski sinhronizuju sa serverom kada se internet konekcija ponovo uspostavi.

Server prilikom sinhronizacije proverava da li korisnik ima završenu rezervaciju za ocenjeni teren i da li je već ostavio recenziju za tu rezervaciju. Ukoliko uslovi nisu ispunjeni, recenzija se odbija, a korisnik dobija obaveštenje.

### 5. Posao za osoblje

Vlasnici sportskih objekata koriste backoffice aplikaciju namenjenu radu na većim ekranima.

Backoffice omogućava:

- Pregled svih sportskih objekata i terena koje vlasnik poseduje.
- Dnevni i nedeljni kalendarski prikaz rezervacija za sve terene.
- Pregled slobodnih, zauzetih i blokiranih termina.
- Potvrđivanje, odbijanje i otkazivanje rezervacija.
- Dodavanje novih terena i izmenu njihovih podataka, cena i radnog vremena.
- Pregled statistike zauzetosti terena i broja realizovanih rezervacija.

Administrator kroz backoffice aplikaciju ima pregled svih registrovanih sportskih objekata, vlasnika i korisnika, kao i mogućnost odobravanja novih objekata i upravljanja prijavljenim nepravilnostima.

### 6. Javni sadržaj

Bez prijave na sistem posetiocima su dostupni:

- Katalog sportskih objekata i terena.
- Pretraga i filtriranje prema lokaciji, vrsti sporta i ceni.
- Fotografije, opisi i lokacije sportskih objekata.
- Cenovnici i radno vreme.
- Pregled slobodnih termina za izabrani datum.
- Ocene i komentari prethodnih korisnika.

Javni veb omogućava pretraživačima da indeksiraju stranice sportskih objekata, čime korisnici mogu pronaći terene i putem internet pretrage.

Za kreiranje rezervacije potrebna je prijava na sistem.

## Delovi sistema

| **Deo**            | **Korisnici**                     | **Tehnologija**   | **Platforme**  |
| ------------------ | --------------------------------- | ----------------- | -------------- |
| Mobilna aplikacija | korisnici                         | Flutter           | Android        |
| Backoffice         | vlasnici objekata, administratori | Flutter           | Windows, veb   |
| Javni veb          | svi posetioci                     | Jaspr             | pregledač      |
| Server             | ostali delovi sistema             | Relic, PostgreSQL | Linux, Windows |
| Domenski paket     | svi delovi sistema                | Dart              | sve            |

## Implementacija KT1

Gore opisana tema je prijavljena tema celog sistema. U KT1 su urađeni zahtevi 1, 2, 3 i 5 za glavni pojam, rezervaciju terena. Zahtev 4 (rad bez mreže) ulazi u KT3, a zahtev 6 (javni sadržaj) u KT4.

### Kako se pokreće

```bash
flutter pub get          # u korenu repozitorijuma (pub workspace)
cd apps/mobile && flutter run          # Android emulator ili telefon
cd apps/backoffice && flutter run -d windows   # desktop
cd apps/backoffice && flutter run -d chrome    # veb
```

Testovi: `dart test` u `packages/domain` i `packages/blocs`, `flutter test` u `apps/mobile` i `apps/backoffice`.

### Struktura

| Folder | Sadržaj |
| ------ | ------- |
| `packages/domain` | Čist Dart paket: model, stanja, pravila i `ReservationRepository` (port). Koriste ga oba klijenta. |
| `packages/blocs` | Čist Dart paket: `ReservationBloc` (događaji i stanja, `Equatable`). |
| `apps/mobile` | Flutter aplikacija za korisnike (Android), `go_router`, tema, ikonica. |
| `apps/backoffice` | Flutter aplikacija za osoblje (desktop i veb). |

Svaki klijent ima svoju lažnu implementaciju repozitorijuma u memoriji (`MobileFakeRepository`, `BackofficeFakeRepository`) sa kašnjenjem. Podaci nisu sinhronizovani između klijenata.

### Stanja u KT1

Rezervacija ima četiri stanja (`ReservationStatus`): **na čekanju, potvrđena, završena i otkazana**. Dozvoljeni prelazi (`canTransitionReservationStatus`):

- na čekanju → potvrđena ili otkazana,
- potvrđena → završena ili otkazana,
- završena i otkazana su konačna.

Odbijanje zahteva od strane vlasnika vodi u stanje „otkazana“ (u backoffice-u je akcija „Odbij“ za rezervaciju na čekanju, a „Otkaži“ za potvrđenu).

Vremenska pravila životnog ciklusa (`resolveReservationStatus`, računaju se nad vremenom koje funkcija dobija, bez `DateTime.now()`):

- Rok je 5 sati pre početka termina. Do tada korisnik može da otkaže, a vlasnik da potvrdi.
- Rezervacija na čekanju koju vlasnik nije potvrdio do roka postaje otkazana.
- Korisnik potvrđuje dolazak (check-in) od 24 do 5 sati pre početka. Potvrđena rezervacija bez check-in-a do roka postaje otkazana, a sa check-in-om postaje završena kad termin istekne.

### Zahtevi KT1

**1. Uloge.** Mobilna aplikacija radi kao jedan korisnik (pregled terena, rezervisanje, otkazivanje svojih rezervacija), a backoffice radi kao vlasnik objekta (pregled, potvrda, odbijanje i otkazivanje rezervacija svojih terena). Prijava stiže u KT2.

**2. Stanja.** Rezervacija prolazi kroz stanja iz sekcije iznad. Korisnik kreira i otkazuje rezervaciju, a vlasnik potvrđuje, odbija i otkazuje. Dozvoljene prelaze određuje jedna funkcija u domenskom paketu.

**3. Pravila.** Pravila su u `packages/domain/lib/src/rules` i vraćaju grešku kao `sealed` tip (`ReservationValidationError`), a poruke na srpskom bira aplikacija. Pravila: preklapanje termina (`hasReservationOverlap`), radno vreme terena, blokirani periodi, ispravnost i budućnost termina, otkazivanje najkasnije 5 sati pre početka (`validateCancellation`), provera prelaza stanja. Funkcija `validateReservationSlot` sabira pravila za slobodan termin i vraća prvu grešku kao tip. Polja forme za rezervaciju u mobilnoj aplikaciji (početak i kraj termina) proveravaju se tom funkcijom pri unosu, a ista pravila koristi i backoffice.

**5. Posao za osoblje.** Backoffice prikazuje rezervacije u tabeli, sa detaljima u bočnom panelu, i omogućava potvrđivanje, odbijanje i otkazivanje. Radi i tastaturom: ↑ ↓ (kretanje), Home / End, Enter (akcije), P (potvrdi), O (odbij / otkaži), R (osveži), Esc (nazad). Ispod širine od 900 px tabela prelazi u listu, a izabrana rezervacija se čuva.

### Mobilna aplikacija

- 15 lažnih rezervacija, sva četiri stanja zastupljena.
- Ekrani i adrese (`go_router`, bez prosleđivanja objekata, pa rade i kad se adresa otvori direktno):

  | Adresa | Ekran |
  | ------ | ----- |
  | `/` | početna |
  | `/fields` | katalog terena |
  | `/fields/:fieldId` | detalj terena |
  | `/fields/:fieldId/reserve?date=&start=&end=` | forma za rezervaciju |
  | `/reservations` | moje rezervacije |
  | `/reservations/:reservationId` | detalj rezervacije |

- Forma za rezervaciju ima polja „Početak“ i „Kraj“ (HH:mm). Pri unosu ih proverava `validateReservationSlot` iz paketa domain (budućnost, preklapanje sa korisnikovim rezervacijama, radno vreme), a cenu računa `calculateReservationPrice`. Poruke na srpskom bira aplikacija (`reservation_texts.dart`).
- Otkazivanje (sa liste i sa detalja rezervacije) traži potvrdu u dijalogu.
- Ekran rezervacija prikazuje učitavanje, grešku sa dugmetom „Pokušaj ponovo“, prazan prikaz i podatke. Meni simulacije izaziva grešku ili prazan odgovor sledećeg zahteva.

### Domenski paket

- Model: `Reservation`, `SportsField`, `FieldSchedule`, `AppUser`, `Review` sa `final` poljima i posebnim tipovima identifikatora.
- Pravila nad listama (preklapanje, blokirani periodi, radno vreme) računaju se u paketu; konačnu odluku o njima donosi server u KT2.
- U paketu nema `package:flutter`, `dart:io`, `dart:ffi` ni `dart:js_interop`.

### Upravljanje stanjem

- `ReservationBloc` vodi učitavanje i promenu statusa rezervacije; stanja su `Equatable`.
- Podaci stižu kroz `ReservationRepository` (`abstract interface class`), pa se implementacija menja bez izmene ekrana.
- Ekrani samo šalju događaje i crtaju stanje.

## Implementacija KT2

Server i baza su izvor istine za oba klijenta. Server koristi isti domenski paket kao aplikacije i pre svakog upisa proverava pravila iz KT1; o preklapanju termina konačno odlučuje baza (`EXCLUDE` u PostgreSQL-u). Odluke za svaki red „Zavisno od teme“ su u [`docs/kt2-decisions.md`](docs/kt2-decisions.md).

### Pokretanje

Potrebni su Docker (Docker Desktop na Windows-u i macOS-u) i Flutter 3.47.

#### Baza i server

Iz korena repozitorijuma:

```sh
cp .env.example .env    # Windows: copy .env.example .env
docker compose up -d
```

`compose.yaml` podiže tri servisa:

| Servis | Šta radi | Adresa |
| ------ | -------- | ------ |
| `db` | PostgreSQL 17 | `localhost:5434` |
| `migrate` | dbmate primeni migracije iz `apps/server/migrations`, pa izlazi | — |
| `server` | server u Dartu na Relic-u, slika iz `apps/server/Dockerfile` | http://localhost:8080 |

Lozinka baze, `DEMO_PASSWORD`, `JWT_SECRET` i portovi su u `.env`, koji nije u git-u. Kada je baza prazna, server upisuje početne podatke.

Provera: `docker compose ps -a` (servis `migrate` je `Exited (0)`) i `curl localhost:8080/health` (odgovor `ok`; u PowerShell-u `curl.exe`).

| Komanda | Šta radi |
| ------- | -------- |
| `docker compose logs server` | ispis servera; `logs migrate` za migracije |
| `docker compose up -d --build server` | nova slika servera posle izmene u `apps/server` ili u paketima |
| `docker compose down` | gasi sistem, podaci ostaju |
| `docker compose down -v` | gasi sistem i briše bazu; sledeći `up -d` kreće od nule |

Baza u pregledaču: `docker compose --profile tools up -d adminer`, pa http://127.0.0.1:8082. SQL iz terminala: `docker compose exec db psql -U terenzo -d terenzo`.

Server bez kontejnera:

```sh
docker compose stop server
cd apps/server
dart run bin/server.dart    # Ctrl+C zaustavlja
```

Testovi servera traže pokrenutu bazu i rade nad posebnom bazom `terenzo_test`: u `apps/server` pokrenuti `dart test`.

#### Aplikacije

Svaka aplikacija u svom terminalu, iz korena repozitorijuma:

```sh
cd apps/backoffice
flutter run -d macos    # ili -d windows, ili -d chrome --web-port 8081
```

```sh
cd apps/mobile
flutter run
```

Backoffice nalazi server na `http://localhost:8080`; druga adresa se zadaje sa `--dart-define=SERVER_URL=http://<adresa>:8080`. Mobilna aplikacija bira adresu sama: Android emulator vidi računar na `http://10.0.2.2:8080`, ostalo (simulator, desktop, veb) na `http://localhost:8080`. Pravi telefon sa USB kablom: `adb reverse tcp:8080 tcp:8080`, pa `flutter run --dart-define=SERVER_URL=http://localhost:8080`; telefon na istoj mreži: `--dart-define=SERVER_URL=http://<adresa računara>:8080` (Android dozvoljava HTTP bez TLS-a samo za `10.0.2.2`, `localhost` i `127.0.0.1`, vidi `network_security_config.xml`, pa za drugu adresu treba HTTPS ili `adb reverse`). Pregledač sme da zove server samo sa adrese iz `CORS_ORIGINS` u `.env`, pa se backoffice u pregledaču pokreće na portu 8081.

#### Demo nalozi

Lozinka za sve naloge je vrednost `DEMO_PASSWORD` iz `.env` (`terenzo-demo`).

| Nalog | Uloga | Aplikacija |
| ----- | ----- | ---------- |
| `korisnik1@terenzo.rs`, `korisnik2@terenzo.rs` | korisnik | mobilna |
| `korisnik3@terenzo.rs` | korisnik, za proveru brisanja naloga | mobilna |
| `vlasnik1@terenzo.rs` (Arena Fudbal, Basket Park) | vlasnik | backoffice |
| `vlasnik2@terenzo.rs` (Tenis Centar, Padel Klub) | vlasnik | backoffice |
| `admin@terenzo.rs` | administrator | backoffice |

Backoffice odbija prijavu korisnika mobilne aplikacije, a mobilna aplikacija prijavu osoblja.

#### Početni podaci

Kada je baza prazna, server pri podizanju upisuje početne podatke (`apps/server/lib/src/seed.dart`): 6 naloga (3 korisnika, 2 vlasnika, administrator), 4 terena sa koordinatama (jedan čeka odobrenje), 15 rezervacija u sva četiri stanja (završene, otkazane, na čekanju i potvrđene, relativno u odnosu na dan podizanja), dve ocene sa komentarom, slika za Arena Fudbal, jedna blokada terena i radno vreme svih terena. Lozinke se upisuju samo kao Argon2id heš. Ponovno podizanje servera ne dodaje ništa, jer se seed izvršava samo nad praznom bazom.

Podaci za proveru rada bez mreže (KT3), relativno u odnosu na dan podizanja, pa rade u bilo koje doba dana:

| Provera | Podaci |
| ------- | ------ |
| Ocena terena bez mreže | `korisnik1` ima dve završene neocenjene rezervacije (Arena Fudbal pre 6 dana, Basket Park juče), `korisnik2` jednu (Tenis Centar juče) |
| Već ocenjen termin | `korisnik2`, Tenis Centar pre 4 dana, ocena 5 |
| Otkazivanje bez mreže i sukob sa vlasnikom | `korisnik1` ima dve rezervacije na čekanju na Arena Fudbal (za 2 i 4 dana); `vlasnik1` ih potvrđuje u backoffice-u dok je telefon bez mreže |
| Tereni najbliži korisniku | tri odobrena terena u Beogradu i Novom Sadu sa koordinatama |
| Dva uređaja | `korisnik1` na dva telefona, ili `korisnik1` i `korisnik2`, uz `vlasnik1` u backoffice-u |

Datumi se računaju u trenutku prvog upisa. Pred odbranu bazu treba obrisati i podići ponovo (`docker compose down -v`, pa `docker compose up -d`), da bi rezervacije „za 2 dana“ zaista bile u budućnosti.

Podaci za KT4:

| Provera | Podaci |
| ------- | ------ |
| Brisanje naloga | `korisnik3` ima završenu rezervaciju sa ocenom i komentarom (Basket Park, pre 2 dana), dve buduće rezervacije (Tenis Centar za 4 dana, Arena Fudbal za 6 dana) i omiljeni teren (Arena Fudbal) |
| Slika sa alternativnim tekstom na javnom sajtu | Arena Fudbal; fajl je u `apps/public_web/web/slike` |

Klijenti više ne nose ove podatke: mobilna aplikacija i backoffice čitaju sve sa servera. `MobileDemoData`, `BackofficeDemoData` i `demo_data.dart` ostaju samo kao izvor za lažne repozitorijume u testovima i za demo režim backoffice-a bez prijave; ime korisnika pored rezervacije se ne uzima iz njih kada postoji server: vlasnik terena i administrator dobijaju ga uz samu rezervaciju (`ReservationDto.customer`), a korisnik svoju rezervaciju vidi bez tog bloka.

### Struktura u KT2

| Folder | Sadržaj |
| ------ | ------- |
| `apps/server` | Relic server nad PostgreSQL-om: rute, prijava (Argon2id, JWT), početni podaci, testovi scenarija sa odbrane |
| `packages/contract` | zahtevi, odgovori i greške na mreži; ne uvozi domen, Flutter ni `dart:io` |
| `packages/mapping` | prevod između `contract` i domena u oba smera, i za greške |
| `packages/messages` | poruka za korisnika iz koda greške, ista za klijent i server |
| `packages/api_client` | HTTP implementacija portova, radi na VM-u i u pregledaču |
| `packages/session_storage` | čuvanje prijave: bezbedno skladište platforme ili skladište pregledača |

## Implementacija KT3

Zahtev 4 (rad bez mreže) radi **mobilna aplikacija**. Backoffice ostaje samo uz mrežu i kaže to u zaglavlju. Sve odluke, sa odbačenim mogućnostima, su u [`docs/kt3-decisions.md`](docs/kt3-decisions.md).

### Izabrani klijent i zašto

- **Čiji posao staje bez mreže.** Posao **igrača** koji je rezervisao termin. Signala nema ili je slab baš tamo gde je teren (podzemni nivoi hale, balon-hale, tereni na obodu grada), od nekoliko minuta do nekoliko sati.
- **Šta tada mora da vidi i uradi.** Da vidi svoju rezervaciju (teren, adresu, vreme, stanje) da bi stigao i pokazao je na ulazu, da vidi terene koje je već gledao i svoje omiljene, da otkaže rezervaciju kada shvati da ne stiže, i da odmah posle igre oceni teren i doda ga u omiljene.
- **Koliko uređaja menja iste podatke.** Igrač svoje omiljene i ocene menja sa jednog ili dva telefona. Rezervaciju istovremeno menjaju igrač sa telefona i vlasnik iz backoffice-a (potvrda, odbijanje, otkazivanje), pa sukob nastaje baš između njih.
- **Zašto ne backoffice.** Vlasnik radi iz kancelarije ili sa recepcije, gde je veza stabilna. Njegove odluke (potvrda, blokada termina) zavise od zauzetosti koju određuje server, pa potvrda nad starim podacima može da potvrdi termin koji je u međuvremenu blokiran. Naš backoffice je uz to rađen za pregledač, koji po zadatku radi samo uz mrežu.

Šta radi bez mreže (odluke 2 i 5):

| Radi bez mreže | Samo uz mrežu |
| -------------- | ------------- |
| pregled terena i detalja, moje rezervacije i detalj, omiljeni tereni | nova rezervacija i slobodni termini, prijava |
| dodavanje i uklanjanje omiljenih, ocena terena, otkazivanje svoje rezervacije | promena naloga |

Izmene bez mreže idu u trajni red operacija u lokalnoj bazi (drift) i čekaju slanje; uz njih stoji oznaka „čeka slanje“. Prijava se čuva uz token, pa se aplikacija pokrenuta bez mreže otvara sa prijavljenim korisnikom i poslednjim podacima.

### Pokretanje iz čistog klona

Isti koraci kao u KT2 (Docker i Flutter 3.47), uz jednu razliku: mobilna aplikacija sada ima lokalnu bazu, pa posle `flutter pub get` u korenu nema dodatnih koraka (`build_runner` je već pokrenut, generisani fajlovi su u repozitorijumu).

```sh
cp .env.example .env              # Windows: copy .env.example .env
docker compose down -v            # prazna baza, da rezervacije „za 2 dana“ zaista budu u budućnosti
docker compose up -d
flutter pub get                   # u korenu repozitorijuma
cd apps/mobile
flutter run                       # Android emulator ili telefon
```

U drugom terminalu backoffice: `cd apps/backoffice && flutter run -d chrome --web-port 8081`. Na Windows-u lokalna baza koristi sistemski `winsqlite3` (podešeno u korenskom `pubspec.yaml`), pa nije potrebno ništa preuzimati.

Demo nalozi i početni podaci su u sekcijama „Demo nalozi“ i „Početni podaci“ iznad: `korisnik1@terenzo.rs` i `korisnik2@terenzo.rs` u mobilnoj aplikaciji, `vlasnik1@terenzo.rs` u backoffice-u, lozinka je `DEMO_PASSWORD` iz `.env` (`terenzo-demo`).

### Kako se proverava rad bez mreže

Bez mreže se aplikacija stavlja na tri načina; svaki daje isti ishod, a koji se koristi zavisi od uređaja:

- **Avionski režim** na telefonu ili emulatoru (Android: `adb shell cmd connectivity airplane-mode enable`, a `disable` vraća vezu);
- **isključen Wi-Fi** (`adb shell svc wifi disable` / `enable`) na telefonu koji se do servera povezuje preko Wi-Fi-ja;
- **zaustavljen server**: `docker compose stop server`, a `docker compose start server` vraća vezu. Ovo je jedini način za emulator koji do servera ide preko `adb reverse` i za backoffice u pregledaču.

Pre svake provere aplikacija mora jednom da bude otvorena uz mrežu, da bi lokalna baza dobila podatke.

1. **Pregled bez mreže.** Prijaviti se kao `korisnik1`, otvoriti terene, moje rezervacije i omiljene. Isključiti vezu, ugasiti aplikaciju i pokrenuti je ponovo: korisnik je i dalje prijavljen, nema greške niti ekrana za prijavu, a vide se poslednji podaci.
2. **Omiljeni.** Bez mreže dodati teren u omiljene: srce se odmah menja, uz oznaku „čeka slanje“. Vratiti vezu: oznaka nestaje, a `GET /favorites` (ili drugi uređaj) pokazuje isti teren.
3. **Ocena.** Prijaviti se kao `korisnik1` (završene neocenjene rezervacije na Arena Fudbal i Basket Park), bez mreže oceniti teren. Vratiti vezu: ocena stiže na server.
4. **Otkazivanje.** Prijaviti se kao `korisnik1`, bez mreže otkazati rezervaciju na čekanju: odmah se prikazuje kao otkazana, uz „čeka slanje“. Vratiti vezu: otkazivanje stiže, a stanje se čita sa servera.
5. **Sukob sa vlasnikom** (odluka 9). `korisnik1` bez mreže otkaže rezervaciju na čekanju na Arena Fudbal. U backoffice-u kao `vlasnik1` potvrditi **istu** rezervaciju. Vratiti vezu na telefonu: otkazivanje se odbija, rezervacija ostaje potvrđena, a iznad ekrana stoji „1 izmena nije primenjeno“; spisak kaže da je vlasnik u međuvremenu potvrdio rezervaciju. „Potvrdi“ uklanja obaveštenje.
6. **Ista namera.** Isto kao 5, ali vlasnik rezervaciju **odbije** (ili otkaže): otkazivanje sa telefona se primenjuje bez greške, jer obe strane žele isto stanje.
7. **Prekid usred slanja i gašenje sa operacijom u redu.** Trenutak između upisa na serveru i odgovora ne može pouzdano da se uhvati rukom, pa se on proverava testovima: u `packages/api_client` i `packages/blocs` ih pokreće `dart test test/interrupted_send_test.dart`, a oni pokazuju da ponovljen zahtev sa istim ključem daje jedan efekat. Rukom se proverava gašenje: bez mreže otkazati rezervaciju, potpuno ugasiti aplikaciju (ne samo poslati u pozadinu), vratiti vezu i pokrenuti je. Operacija ostaje u redu, šalje se sa istim ključem i stiže jednom; u backoffice-u se vidi samo jedno otkazivanje.
8. **Odbijanje posle gašenja.** Posle koraka 5 ugasiti aplikaciju pre nego što se obaveštenje potvrdi, pa je pokrenuti: obaveštenje i razlog su i dalje tu.
9. **Lokacija.** Na telefonu uz dozvolu, „Najbliži meni“ ređa terene po udaljenosti. Odbijena dozvola ostavlja dosadašnji redosled uz poruku i dugme „Dozvoli“.
10. **Stanje veze na telefonu.** Na vrhu terena, rezervacija i omiljenih stoji „Na vezi sa serverom“ i vreme poslednjeg osvežavanja. Uključiti avionski režim ili zaustaviti server: za najviše 30 s piše „Nema veze sa serverom“, bez dodira ekrana, a odjava tada prvo pita „Odjaviti se bez veze sa serverom?“. Vratiti vezu: oznaka se vraća, a izmene iz reda odlaze same.
11. **Backoffice bez veze.** `docker compose stop server`: u zaglavlju backoffice-a se pojavljuje „Nema veze sa serverom“. `docker compose start server`: oznaka nestaje sama, bez ponovnog učitavanja stranice.

### Pravila ponavljanja, sukoba i odbijanja

| Pravilo | Gde je zapisano | Gde je u kodu |
| ------- | --------------- | ------------- |
| Kada red šalje i koliko ponavlja (2, 4, 8, 16, 32 s, pa svakih 60 s; ne odustaje) | [odluka 7](docs/kt3-decisions.md#7-kada-red-šalje-i-pravilo-ponavljanja) | `retryDelay` u `packages/domain/lib/src/offline/retry_policy.dart`, `QueueRunner` u `packages/blocs`, `outcomeOfRejection` u `packages/api_client` |
| Ključ operacije i 7 dana pamćenja na serveru | [odluka 8](docs/kt3-decisions.md#8-ključ-operacije-i-koliko-ga-server-pamti) | `once(...)` na serveru, `ApiClient.once`, `newOperationKey` |
| Sukob („važi prva izmena koja stigne na server“) i ista namera | [odluka 9](docs/kt3-decisions.md#9-pravilo-sukoba-i-ista-namera) | `decideStatusChange` u domenu, `expectedStatus` u `CancelOwnReservation`, grupa „sukob dva korisnika i ista namera“ u `apps/server/test/server_test.dart` |
| Odbijanje: gde se vidi i šta korisnik može | [odluka 10](docs/kt3-decisions.md#10-gde-korisnik-vidi-odbijanje-i-šta-može-dalje) | `RejectedOperationsBloc`, `RejectedOperationsBanner`, ekran `/rejected` |
| Čije vreme važi (vreme servera) | [odluka 6](docs/kt3-decisions.md#6-čije-vreme-važi) | `validateCancellation` na serveru |
| Šta se briše pri odjavi, a šta ostaje | [odluka 4](docs/kt3-decisions.md#4-šta-se-briše-pri-odjavi-i-isteku-prijave) | `OperationQueue` ostaje, feed-ovi se brišu |

### Testovi

```sh
# čisti Dart paketi, na VM-u i u pregledaču (u svakom od packages/domain, contract, mapping, messages, blocs, api_client)
dart test -p vm,chrome

# Flutter paketi i aplikacije (packages/session_storage, plugins/terenzo_location, apps/mobile, apps/backoffice)
flutter test

# server, uz pokrenutu bazu iz Compose-a
cd apps/server && dart test
```

Testovi koji koriste `dart:io` (npr. drift nad datotekom) imaju `@TestOn('vm')`, pa `-p vm,chrome` prolazi u svim zajedničkim paketima.

### Struktura u KT3

| Folder | Šta je novo |
| ------ | ----------- |
| `packages/domain/lib/src/offline` | portovi (`FieldsFeed`, `MyReservationsFeed`, `FavoritesFeed`, `OperationQueue`, `OperationSender`), operacije, pravilo ponavljanja |
| `packages/blocs` | `QueueRunner`, `RereadingSender`, Bloc-ovi za omiljene, ocenu, otkazivanje i odbijene izmene, `ConnectionCubit`, implementacije u memoriji |
| `packages/api_client` | `HttpOperationSender` (ključ uz svaki pokušaj), `ApiClient.reachability` i `ping` |
| `packages/messages` | poruke reda, odbijanja i veze |
| `apps/mobile/lib/data/local` | drift baza, trajni red, feed-ovi, sačuvana prijava |
| `plugins/terenzo_location` | plugin za lokaciju, Kotlin i Swift ([README](plugins/terenzo_location/README.md)) |
| `apps/server` | omiljeni tereni, ključ operacije (`Idempotency-Key`), sukob pri promeni stanja |

## Implementacija KT4

Zajednička logika, javni sajt, brisanje naloga, testovi i isporuka. Sve odluke, sa odbačenim mogućnostima, su u [`docs/kt4-decisions.md`](docs/kt4-decisions.md).

### Provera brisanja naloga

Za ovo služi nalog `korisnik3@terenzo.rs`. Server mora da radi, a komande idu iz korena repozitorijuma (macOS, Linux ili Git Bash na Windows-u).

**1. Prijava i token.** Odgovor na poslednju komandu je nalog Jelene Jovanović.

```sh
password=$(sed -n 's/^DEMO_PASSWORD=//p' .env)
login() { curl -s localhost:8080/auth/login -H 'Content-Type: application/json' -d "{\"email\":\"korisnik3@terenzo.rs\",\"password\":\"$password\"}"; }
token=$(login | sed -n 's/.*"token":"\([^"]*\)".*/\1/p')
curl -s localhost:8080/auth/me -H "Authorization: Bearer $token"
```

**2. Brisanje.** U mobilnoj aplikaciji: prijava kao `korisnik3@terenzo.rs`, „Nalog“ gore desno, „Obriši nalog“, lozinka, „Obriši nalog“, „Obriši trajno“.

**3. Stari token.** U istom terminalu; odgovor je 401 i `invalid_token`.

```sh
curl -si localhost:8080/auth/me -H "Authorization: Bearer $token"
```

**4. Nova prijava.** Odgovor je `invalid_credentials`.

```sh
login
```

**5. Šta je ostalo u bazi.** Red postoji, ali bez ličnih podataka. Buduće rezervacije su otkazane, a ocena nema komentar.

```sh
docker compose exec db psql -U terenzo -d terenzo -c "SELECT id, first_name, email, phone_number, deleted_at FROM users WHERE deleted_at IS NOT NULL" -c "SELECT r.status, r.start_time, v.rating, v.comment FROM reservations r JOIN users u ON u.id = r.user_id LEFT JOIN reviews v ON v.reservation_id = r.id WHERE u.deleted_at IS NOT NULL ORDER BY r.start_time"
```

**6. Vraćanje naloga.** Briše celu lokalnu bazu i podiže početne podatke iz početka.

```sh
docker compose down -v && docker compose up -d --build
```

Isto to, bez aplikacije, proveravaju testovi: `cd apps/server && dart test --name "deleted"`.

### Tri najskuplja pravila i njihovi testovi

Zašto baš ova tri pravila piše u [odluci 9](docs/kt4-decisions.md#9-tri-najskuplja-pravila). Kada se pravilo pokvari, njegov test pada.

| Pravilo | Gde je | Test | Komanda |
| ------- | ------ | ---- | ------- |
| Teren nema dve rezervacije u isto vreme | `hasReservationOverlap` u `packages/domain/lib/src/rules/reservation_overlap.dart` | `reservation_overlap_test.dart` | `cd packages/domain && dart test test/reservation_overlap_test.dart` |
| Isto pravilo, kada dvoje rezerviše u istom trenutku | `EXCLUDE` u `apps/server/migrations/20261119100000_terenzo.sql` | „ten users book the same slot…“ i „the database itself refuses…“ u `server_test.dart` | `cd apps/server && dart test --name "same slot\|database itself"` |
| Otkazivanje najkasnije 5 sati pre početka | `validateCancellation` u `packages/domain/lib/src/rules/reservation_validation.dart` | `reservation_validation_test.dart` | `cd packages/domain && dart test test/reservation_validation_test.dart` |
| Cena prati trajanje termina | `calculateReservationPrice` u `packages/domain/lib/src/rules/reservation_price.dart` | `reservation_slot_test.dart` | `cd packages/domain && dart test test/reservation_slot_test.dart` |

Da korisnik ne vidi i ne menja tuđe podatke proveravaju serverski testovi nad pravom bazom: `cd apps/server && dart test --name "another user"`.

### Testovi na tri mete i po platformi

Čisti Dart paketi (`domain`, `contract`, `mapping`, `messages`, `design_tokens`, `api_client`, `blocs`) prolaze na Dart VM-u, u JavaScript-u i u WebAssembly-ju. U folderu paketa:

```sh
dart test -p vm,chrome
dart test -p chrome -c dart2wasm
```

| Šta se proverava | Test |
| ---------------- | ---- |
| Bloc glavnog ekrana (`FieldsBloc`) nad lažnim repozitorijumom, za uspeh i za grešku | grupa „FieldsBloc: učitavanje“ u `packages/blocs/test/fields_bloc_test.dart` |
| Prečica za pretragu rezervacija: ⌘K na macOS-u, Ctrl+K na Windows-u, bez uređaja te platforme | `apps/backoffice/test/platform_test.dart` |

### Integracioni test na uređaju

Test prolazi glavni tok kroz ekrane: početni ekran, tereni, teren, termin prekosutra, prijava, rezervacija i ishod „Na čekanju“. Podaci su lažni, pa ne treba server ([odluka 10](docs/kt4-decisions.md#10-integracioni-test-rezervacija-termina-nad-lažnim-podacima)). Uz pokrenut emulator ili priključen telefon:

```sh
cd apps/mobile
flutter test integration_test/reservation_flow_test.dart
```

### Backoffice za Windows (MSIX)

Posao `backoffice-windows` radi samo na `main`-u i tagu `v*`. Pravi MSIX, potpisuje ga probnim sertifikatom, pa ga instalira i pokreće na istoj mašini. Artefakt `backoffice-windows` sadrži paket i javni sertifikat. Privatni ključ nastaje u poslu i nestaje sa mašinom.

Instalacija na svom računaru, u PowerShell-u pokrenutom kao administrator, u folderu raspakovanog artefakta:

```powershell
Import-Certificate terenzo-test.cer -CertStoreLocation Cert:\LocalMachine\TrustedPeople
Add-AppxPackage terenzo-backoffice.msix
```

Adresa servera se u build upisuje iz promenljive `SERVER_URL` u podešavanjima repozitorijuma; bez nje važi podrazumevana, za lokalni server.

### Potpis Android aplikacije

Aplikacija `rs.terenzo.mobile` se potpisuje našim ključem. Ključ i lozinke su u GitHub Secrets i nikada nisu u repozitorijumu ([odluka 12](docs/kt4-decisions.md#12-šta-je-tajna-i-gde-se-čuva)). SHA-256 otisak sertifikata je:

```text
EF:38:2E:29:2A:98:49:EF:E8:08:8B:5F:70:0D:90:AA:5B:8E:F4:AD:1E:C9:DB:C6:F2:B9:DB:20:6C:F4:61:40
```

Provera: red `SHA256` iz ove komande mora da bude isti kao otisak iznad.

```sh
keytool -printcert -jarfile terenzo-mobile.aab
```

Za potpis na svom računaru treba fajl `apps/mobile/android/key.properties` sa poljima `storeFile` (cela putanja do ključa), `storePassword`, `keyAlias` i `keyPassword`. Bez njega se lokalni release build potpisuje debug ključem.

### Javni veb

Stranice o terenima su gotov HTML. Nastaju pri build-u iz podataka sa API servera, pa server mora da radi dok build traje ([odluka 1](docs/kt4-decisions.md#1-kada-nastaju-stranice-pri-build-u)).

```sh
dart pub global activate jaspr_cli 0.23.5
docker compose up -d --build
cd apps/public_web
dart pub global run jaspr_cli:jaspr build
dart run tool/serve.dart
```

Prva komanda je potrebna samo jednom. Sajt je na http://localhost:8084. Druga adresa servera se zadaje pri build-u: `--dart-define=SERVER_URL=http://<adresa>:8080`. Posle promene podataka o terenu treba ponoviti build.

Slobodni termini nisu u HTML-u: čita ih ostrvo iz pregledača, direktno sa API servera, kroz isti `AvailabilityBloc` kao mobilna aplikacija ([odluka 5](docs/kt4-decisions.md#5-ostrvo-slobodni-termini-na-stranici-terena)). Zato adresa sajta mora da bude u `CORS_ORIGINS` u `.env`. Pre novog build-a ugasi `serve.dart`, jer koriste isti port.

Gotove stranice proverava `sh tool/check_pages.sh`: jezik, naslov, opis, nivoe naslova, opise slika i podatke o terenu. Ceo sajt radi tastaturom, a okvir fokusa i tamna šema su u `brand.dart`.

| Šta | Gde |
| --- | --- |
| rute i okvir stranice | `apps/public_web/lib/app.dart` |
| čitanje terena sa servera | `apps/public_web/lib/data/fields.dart` |
| slobodni termini u pregledaču (ostrvo) | `apps/public_web/lib/components/available_slots.dart` |
| CSS promenljive iz `design_tokens` | `apps/public_web/lib/styles/brand.dart` |
| slanje stranica i status 404 | `apps/public_web/tool/serve.dart` |

### CI

Svaki push pokreće poslove iz `.github/workflows/ci.yml` ([odluka 11](docs/kt4-decisions.md#11-šta-se-kada-pokreće)).

| Posao | Šta proverava | Kada |
| ----- | ------------- | ---- |
| `packages` | analiza i testovi paketa na tri mete | svaki push |
| `server` | testovi servera nad PostgreSQL bazom | svaki push |
| `apps` | widget testovi mobilne aplikacije i backoffice-a | svaki push |
| `public-web` | testovi sajta, build nad pravim API serverom i `check_pages.sh` | svaki push |
| `integration` | integracioni test na Android emulatoru | `main` i tag `v*` |
| `android`, `backoffice-web`, `backoffice-windows`, `server-image` | buildovi za objavu; `android` poredi potpis sa otiskom iz README-a, a MSIX se instalira i pokreće | `main` i tag `v*` |
| `release` | GitHub Release sa svim buildovima, tek kada prođu svi poslovi | tag `v*` |

### Tajne

U repozitorijumu piše kako se tajna zove, a ne koliko iznosi ([odluka 12](docs/kt4-decisions.md#12-šta-je-tajna-i-gde-se-čuva)).

| Tajna | Gde je | Ko je koristi |
| ----- | ------ | ------------- |
| `UPLOAD_KEYSTORE_BASE64`, `UPLOAD_KEYSTORE_PASSWORD`, `UPLOAD_KEY_ALIAS`, `UPLOAD_KEY_PASSWORD` | GitHub Secrets | CI posao `android`, za potpis |
| `POSTGRES_PASSWORD`, `JWT_SECRET`, `DEMO_PASSWORD`, `NOTIFICATION_API_KEY` | `.env` na računaru | baza i server |

Vrednosti u `.env.example` su namerno javne i služe samo za lokalno pokretanje i testove. `SERVER_URL` nije tajna: to je promenljiva repozitorijuma.

### Objavljivanje verzije

```sh
git tag v1.2.0
git push origin v1.2.0
```

Ime verzije dolazi iz taga, a `versionCode` je redni broj pokretanja CI-ja ([odluka 14](docs/kt4-decisions.md#14-verzija-aplikacije)). Tag drugog oblika, na primer `v1.2`, obara posao `version`, pa Release ne nastaje.

| Fajl | Šta je |
| ---- | ------ |
| `terenzo-mobile.aab` | mobilna aplikacija, potpisana našim ključem |
| `backoffice-web.zip` | backoffice za pregledač |
| `terenzo-backoffice.msix`, `terenzo-test.cer` | backoffice za Windows i sertifikat koji se instalira pre njega |
| `public-web.zip` | javni sajt |
| `terenzo-server.tar.gz` | Docker slika servera: `docker load -i terenzo-server.tar.gz` |
