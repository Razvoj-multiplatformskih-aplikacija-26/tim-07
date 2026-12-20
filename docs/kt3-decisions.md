# KT3 odluke

Ovaj dokument beleži odluke za KT3 (rad bez mreže) po redovima „Zavisno od teme“ iz zadatka. Za svaku odluku navedeno je obrazloženje iz naše teme i bar jedna odbačena mogućnost.

---

## 1. Koji klijent radi bez mreže: mobilna aplikacija

**Odluka.** Bez mreže radi **mobilna aplikacija** (Android i iOS). Backoffice, i na desktopu i u pregledaču, radi samo uz mrežu.

**Čiji posao staje bez mreže i koliko dugo.** Posao **igrača**, korisnika koji je rezervisao termin. Signala nema ili je slab baš tamo gde je teren: sportske hale sa podzemnim nivoima, balon-hale, tereni na obodu grada. Prekid traje od nekoliko minuta (ulazak u halu) do nekoliko sati (ceo termin i povratak).

**Šta tada mora da vidi i uradi.**
- da vidi detalj svoje rezervacije: teren, adresu, vreme, cenu, stanje i telefon objekta, da bi stigao i pokazao rezervaciju na ulazu;
- da vidi terene koje je ranije gledao i svoje omiljene terene;
- da otkaže rezervaciju kada shvati da ne stiže;
- da odmah posle igre oceni teren i doda ga u omiljene, dok je još na terenu.

**Koliko uređaja menja iste podatke.** Svoje omiljene i ocene igrač menja sa jednog telefona, a ponekad i sa drugog uređaja. Rezervaciju istovremeno menjaju dve strane: igrač sa telefona i vlasnik objekta iz backoffice-a (potvrda, odbijanje, otkazivanje). Zato sukob iz stavke 3 nastaje između igrača i vlasnika.

**Zašto nije izabran backoffice.** Vlasnik radi iz kancelarije ili sa recepcije, gde je internet stabilan. Njegove glavne odluke (potvrda rezervacije, blokada termina, radno vreme) zavise od zauzetosti terena o kojoj odlučuje server, pa ne smeju da se donose nad starim podacima. Potvrda bez mreže bi mogla da potvrdi termin koji je u međuvremenu blokiran. Pored toga, naš backoffice je u KT2 rađen prvenstveno za pregledač, a pregledač po zadatku ionako radi samo uz mrežu.

**Šta bi se u kodu promenilo da je izabran backoffice.** Lokalna baza (drift) i red operacija bi bili u `apps/backoffice` (desktop), nad kalendarom rezervacija i promenama stanja; server, ključ i pravilo sukoba ostaju isti, jer zavise samo od operacije, a ne od klijenta.

**Odbačeno.** *Backoffice na desktopu.* Obrazloženo iznad. *Oba klijenta bez mreže.* Dupli posao za istu garanciju, a zadatak traži jedan.

## 2. Koji ekrani rade bez mreže, a koji samo uz mrežu

**Odluka.**

| Ekran | Bez mreže | Izvor podataka |
| ----- | --------- | -------------- |
| Lista terena (pregled) i detalj terena | da | lokalna baza |
| Moje rezervacije (pregled) i detalj rezervacije | da | lokalna baza |
| Omiljeni tereni | da | lokalna baza |
| Ocena terena | da (upis kroz red) | lokalna baza + red |
| Slobodni termini i nova rezervacija | **samo uz mrežu** | server |
| Prijava | samo uz mrežu | server |

Bez mreže ekrani koji rade samo uz mrežu kažu „Nova rezervacija traži vezu sa serverom.“ i nude ponovni pokušaj, a ne ostaju u učitavanju.

**Implementacija (T77).** `FieldsBloc` i `FieldDetailsBloc` dobijaju `FieldsFeed`, a novi `MyReservationsBloc` čita `MyReservationsFeed`. Ekran prikazuje ono što je u lokalnoj bazi, a osvežavanje sa servera samo upisuje u bazu. Kada osvežavanje ne uspe, sačuvani podaci ostaju na ekranu, a razlog je u stanju (`refreshFailure`). Greška se prikazuje samo kada u bazi još ništa nema. Slobodni termini bez veze daju stanje `AvailabilityNeedsConnection`.

**Implementacija (T78).** Na vrhu svakog ekrana bez mreže (tereni, detalj terena, moje rezervacije, detalj rezervacije, omiljeni) stoji `SyncStatus`, kao lampica u primeru Rafstoran: „Povezivanje…“ (još nije osveženo), „Na vezi sa serverom“, „Nema veze sa serverom“ (server ne odgovara) ili „Osvežavanje nije uspelo“ (server je odgovorio greškom), uz vreme poslednjeg uspešnog osvežavanja (čuva se u lokalnoj bazi, pa ostaje i posle ponovnog pokretanja) i razlog. Stanje veze daje isti `ConnectionCubit` kao u backoffice-u (odluka 12). Kao u primeru, podaci se osvežavaju na svakih 30 s i bez akcije korisnika, pa se prekid vidi sam; liste se osvežavaju i povlačenjem nadole. Kada se veza vrati, red dobija `nudge` (odluka 7), a tereni, rezervacije i omiljeni se ponovo čitaju sa servera. Uređaj ne razlikuje „nema mreže“ od „server ne radi“: za korisnika je oba puta „Nema veze sa serverom“.

**Obrazloženje.** Slobodni termini zastarevaju za nekoliko sekundi, a rezervaciju odobrava server (stavka 2), pa bi njihov prikaz bez mreže obećavao nešto što ne važi.

**Odbačeno.** *Keširani slobodni termini uz upozorenje.* Korisnik bi birao termin koji je možda već zauzet, a rezervacija bez mreže ionako nije dozvoljena.

## 3. Šta se čuva na uređaju, u kom obliku i koliko unapred

**Odluka.** SQLite preko drift-a. Svaki red ima kolone po kojima ekran filtrira i sortira (id, korisnik kome pripada, teren, stanje, početak) i ceo DTO iz ugovora kao JSON tekst. Tako se odgovor servera upisuje bez posebnog prevoda, a čita se istim mapiranjem kao sa mreže (kao u primeru sa vežbi). Čuva se:
- **tereni** iz poslednjeg osvežavanja liste i svaki otvoren detalj;
- **moje rezervacije:** sve buduće i završene iz poslednjih 30 dana (da bi mogle da se ocene);
- **omiljeni tereni** prijavljenog korisnika;
- **red operacija** (odluka 7) i **odbijene operacije** (odluka 10);
- **podaci o sinhronizaciji:** vreme poslednjeg uspešnog osvežavanja i razlog poslednjeg neuspeha, po ekranu.

Token ostaje u `session_storage` iz KT2, ne u lokalnoj bazi. Uz njega se u lokalnoj bazi čuva korisnik i do kada prijava važi (tabela `saved_sessions`, bez tokena), da bi se aplikacija pokrenuta bez mreže otvorila sa prijavljenim korisnikom (`OfflineAuthRepository`). Taj zapis se osvežava pri svakom uspešnom vraćanju prijave, a briše pri odjavi i kada server odbije token. Da li prijava još važi, odlučuje server kada se veza vrati.

**Odbačeno.** *Samo kolone, bez JSON-a.* Svako novo polje u ugovoru bi tražilo migraciju lokalne baze i ručni prevod u oba smera. *Samo JSON, bez kolona.* Ekran ne bi mogao da filtrira niti da prati promene jednog reda.

## 4. Šta se briše pri odjavi i isteku prijave

**Odluka.**
- **Odjava**, i ona bez mreže: briše se token, tereni, rezervacije, omiljeni i podaci o sinhronizaciji te prijave. **Red operacija i odbijene operacije ostaju**, vezani za korisnika koji ih je napravio.
- Odjava bez veze sa serverom prvo pita „Odjaviti se bez veze sa serverom?“, jer prijava traži server, pa se posle odjave niko ne može prijaviti dok se veza ne vrati (kao u primeru Rafstoran).
- Ako u redu ima operacija, odjava pre potvrde kaže: „Imate N izmena koje još nisu poslate. Biće poslate kada se ponovo prijavite na ovom uređaju.“
- **Istek prijave** (`401 token_expired`): isto kao odjava, uz poruku da je prijava istekla. Red staje i čeka da se **isti korisnik** ponovo prijavi.
- Drugi korisnik prijavljen na istom uređaju ne vidi tuđe podatke ni tuđe operacije, i red ih ne šalje u njegovo ime.

**Implementacija (T80).** Kada se prijavljeni korisnik odjavi ili mu prijava istekne, aplikacija zove `clear` na sva tri feed-a (tereni, rezervacije, omiljeni, sa podacima o sinhronizaciji), pa ponovo učitava javni katalog. Red se ne dira. Meni naloga stalno prati red, pa odjava sa operacijama koje čekaju prvo pita, uz poruku `unsentChangesMessage` (sa padežom za broj izmena), i nudi „Ostani prijavljen“. Kada se isti korisnik ponovo prijavi, red kreće sam i šalje njegove operacije.

**Odbačeno.** *Odjava šalje red pre odjave.* Bez mreže to nije moguće, pa bi odjava čekala neograničeno. *Brisanje reda pri odjavi.* Korisnik bi tiho izgubio izmene, a to zadatak zabranjuje.

## 5. Koje operacije rade bez mreže, a koje ne smeju

**Odluka.** Bez mreže rade:
- dodavanje i uklanjanje terena iz omiljenih;
- ocena terena posle završene rezervacije;
- otkazivanje svoje rezervacije.

Bez mreže **ne sme**:
- nova rezervacija: zauzima termin o kome odlučuje server, a dva igrača bez mreže bi „dobila“ isti termin;
- prijava i promena podataka naloga.

**Odbačeno.** *Nova rezervacija bez mreže kao „zahtev na čekanju“.* Korisnik bi otišao na teren misleći da ima termin koji je server kasnije dao nekom drugom.

## 6. Čije vreme važi

**Odluka.** Važi **vreme kada je operacija stigla na server**. Vreme nastanka na uređaju se čuva u redu samo da bi ga korisnik video („otkazano u 14:05, čeka slanje“).

Za otkazivanje to znači: ako operacija stigne na server kasnije od 5 sati pre početka, server je odbija sa `422 cancellation_deadline_expired`, a korisnik to vidi kao odbijenu operaciju (odluka 10).

**Obrazloženje.** Rok za otkazivanje štiti vlasnika objekta. Vreme sa telefona igrača ne može da se proveri, jer igrač može da pomeri sat. Primer sa vežbi vreme sa uređaja prihvata samo od osoblja, iz istog razloga.

**Odbačeno.** *Vreme nastanka na uređaju, uz granice (npr. najviše 12 sati unazad).* Pravednije za igrača koji je otkazao na vreme u hali bez signala, ali omogućava kasno otkazivanje pomeranjem sata.

## 7. Kada red šalje i pravilo ponavljanja

**Odluka.** Red šalje bez akcije korisnika:
- odmah posle upisa operacije;
- pri pokretanju aplikacije;
- kada se veza vrati (prvo uspešno osvežavanje ili odgovor servera posle greške mreže);
- po tajmeru, dok u redu ima operacija.

Operacije se šalju jedna po jedna, redom kojim su nastale, i samo operacije prijavljenog korisnika.

| Ishod pokušaja | Šta red radi |
| -------------- | ------------ |
| nema veze, istek vremena (10 s), `5xx`, `409 idempotency_key_in_use` | ponavlja posle 2 s, pa 4, 8, 16, 32 s, zatim svakih 60 s; ne odustaje |
| `401` (istekla ili nevažeća prijava, deaktiviran nalog) | staje i čeka da se isti korisnik prijavi; operacija ostaje u redu |
| ostali `4xx` (server je odbio) | operacija izlazi iz reda i upisuje se u odbijene (odluka 10) |
| `2xx` | operacija izlazi iz reda; lokalna baza se osvežava sa servera |

**Gde je pravilo u kodu.**
- Razmak je `retryDelay` u domenu (`offline/retry_policy.dart`).
- Razvrstavanje odgovora je `outcomeOfRejection` u `api_client` (`http_operation_sender.dart`): `401` i deaktiviran nalog daju `SignInRequired`; `5xx` i `idempotency_key_in_use` daju `TryLater`; ostali `4xx` daju `RefusedByServer`; nema veze daje `TryLater`.
- `QueueRunner` u paketu `blocs` šalje pri pokretanju (`start`), posle upisa i pri povratku veze (`nudge`, razmak kreće ispočetka) i po tajmeru dok u redu ima operacija koje čekaju. Posle odjave ne šalje ništa, a pri ponovnoj prijavi aplikacija zove `nudge`.
- Omiljeni se šalju na `PUT /favorites/{fieldId}` (dodavanje) i `DELETE /favorites/{fieldId}` (uklanjanje), a čitaju sa `GET /favorites`.

**Odbačeno.** *Odustajanje posle N pokušaja.* Operacija bi tiho nestala posle dužeg prekida, a to zadatak zabranjuje. *Stalni razmak od 5 s.* Bez potrebe opterećuje server i bateriju dok je server dugo nedostupan.

## 8. Ključ operacije i koliko ga server pamti

**Odluka.**
- Ključ je UUID v4 koji nastaje **pri upisu operacije u red** i šalje se u zaglavlju `Idempotency-Key` uz svaki pokušaj.
- Server pamti ključ po paru (korisnik, ključ), uz otisak zahteva (metoda, putanja i telo, SHA-256) i sačuvan odgovor.
  - Isti ključ i isti otisak: server vraća sačuvan odgovor (uz zaglavlje `Idempotent-Replayed: true`) i ne pravi novi efekat.
  - Isti ključ i drugi otisak: `422 idempotency_key_reused`.
  - Zahtev sa istim ključem je još u obradi: `409 idempotency_key_in_use`, a red ponavlja kasnije.
  - Odgovor `5xx` se ne pamti, pa sledeći pokušaj ponovo radi posao.
- Server pamti ključ **7 dana**. Igrač može biti bez mreže i duže od dana (vikend na terenima van grada), a operacija koja je stigla na server, a čiji odgovor nije stigao do telefona, mora i tada da dobije isti odgovor.

**Prekid usred slanja i gašenje.**
- Ako veza pukne posle upisa na serveru, a pre odgovora, slanje se računa kao `TryLater`. Operacija ostaje u redu sa istim ključem, a server na ponovljen zahtev vraća sačuvan odgovor, pa je efekat samo jedan.
- `ApiClient.once` čita `Idempotent-Replayed`, a `Delivered.replayed` to prenosi dalje. Kao u primeru Rafstoran, posle ponovljenog odgovora klijent ponovo čita stanje sa servera. To radi `RereadingSender` u paketu `blocs`: omiljeni osvežavaju omiljene, ocena osvežava rezervacije i terene, a otkazivanje osvežava rezervacije. Neuspelo čitanje ne vraća operaciju u red.
- Red se čuva u lokalnoj bazi (T84), pa posle gašenja `QueueRunner.start` šalje ono što je ostalo, sa istim ključem.

**Odbačeno.** *Ključ koji pravi server.* Klijent bez mreže ne može da ga dobije. *24 sata, kao u primeru.* Recepcija iz primera je bez mreže kratko, a igrač može biti duže.

## 9. Pravilo sukoba i ista namera

**Odluka.** **Važi prva izmena koja stigne na server.** Operacija nad rezervacijom nosi stanje koje je uređaj video kada je operacija napravljena. Server menja rezervaciju uslovnim upisom (`UPDATE … WHERE id = @id AND status = @from`, kao u KT2).
- **Sukob:** igrač bez mreže otkaže rezervaciju „na čekanju“, a vlasnik je u međuvremenu **potvrdi**. Kada se veza vrati, otkazivanje se odbija sa `409 invalid_status_transition`, uz to ko je i kada promenio rezervaciju. Igrač je otkazao zato što vlasnik nije odgovarao, a sada ima potvrđen termin, pa odluku ponovo donosi on.
- **Ista namera:** obe strane žele isti ishod. Igrač otkaže, a vlasnik je u međuvremenu odbio ili otkazao istu rezervaciju. Server vraća `200` sa trenutnim stanjem i ne beleži novu promenu; razlog i vreme ostaju od prve izmene.
- Isto važi za omiljene: dodavanje već omiljenog i uklanjanje neomiljenog nisu greška.
- Druga ocena iste rezervacije nije ista namera, nego greška `409 already_rated`, jer bi druga ocena tiho zamenila prvu.

Posle sinhronizacije oba uređaja prikazuju stanje sa servera.

**Kako je urađeno.**
- Telo otkazivanja nosi `expectedStatus`: stanje koje je telefon video kada je operacija napravljena. Bez njega server uzima stanje koje zatekne, kao u KT2. Potvrda i odbijanje uvek očekuju stanje „na čekanju“.
- Ishod bira `decideStatusChange` iz domena: isto ciljno stanje je ista namera, drugo stanje od očekivanog je sukob, a inače se izmena primenjuje.
- Rezervacija pamti ko je i kada poslednji promenio stanje (`status_changed_by`, `status_changed_at`). Automatski prelaz (npr. u „završena“) nema autora.
- Sukob vraća `409 invalid_status_transition`, sa podacima `status`, `changedBy` (uloga) i `changedAt`. Podatke dobija samo neko ko rezervaciju sme da vidi; ostali dobijaju `404`, kao i do sada.
- Upis je i dalje uslovni (`WHERE status = @from`). Ako se stanje promeni između čitanja i upisa, server ponovo čita rezervaciju i bira isto pravilo, pa dva istovremena zahteva ne prolaze oba.
- Testovi su u `apps/server/test/server_test.dart`, grupa „sukob dva korisnika i ista namera“: sukob, ista namera, potvrda posle otkazivanja i dve istovremene potvrde.

**Odbačeno.** *Poslednja izmena važi.* Igrač bi otkazao termin koji je vlasnik upravo potvrdio, a da to nije znao. *Korisnik bira (spajanje).* Za stanje rezervacije nema smislenog spajanja dva ishoda, a vlasnik bi morao da čeka igrača.

## 10. Gde korisnik vidi odbijanje i šta može dalje

**Odluka.**
- Odbijena operacija se upisuje kao odbijena u lokalnu tabelu reda (`queued_operations`, kolone `rejected_at` i `rejection`): šta je pokušano, razlog, ko je i kada promenio podatak (ako je sukob).
- Dok postoji bar jedna odbijena operacija, iznad donje navigacije glavnih ekrana (Početna, Tereni, Rezervacije) stoji obaveštenje „N izmena nije primenjeno“. Važi i posle gašenja aplikacije, i kada korisnik nije na ekranu te operacije.
- Klik vodi na ekran `/rejected` sa spiskom odbijenih izmena i razlogom, bez tehničkog teksta (`RejectedOperationsBloc`).
- Korisnik može da otvori rezervaciju ili teren i ponovi radnju nad novim stanjem, ili da potvrdi da je video odbijanje (jedno ili sva), i ono nestaje iz lokalne baze.
- Lokalno stanje se vraća na stanje sa servera: čim se odbijanje pojavi (i pri svakom pokretanju dok je nepotvrđeno), feed-ovi se ponovo čitaju sa servera, a oznaka „čeka slanje“ nestaje jer operacije više nema među onima koje čekaju.

**Odbačeno.** *Samo kratka poruka (SnackBar) u trenutku odbijanja.* Korisnik je često na drugom ekranu ili aplikacija nije otvorena kada se veza vrati, pa poruku ne bi video.

## 11. Koje greške korisnik vidi, a koje red rešava sam

**Odluka.**
- **Red rešava sam:** nema veze, istek vremena i greške servera `5xx`. Korisnik vidi samo oznaku „čeka slanje“ uz operaciju i stanje veze u zaglavlju.
- **Korisnik vidi:**
  - odbijanje servera (`4xx`) sa razlogom (odluka 10);
  - isteklu prijavu;
  - „Nema veze sa serverom“ na ekranima koji rade samo uz mrežu.
- Poruka uvek razlikuje „nema veze sa serverom“ od „server je odbio“, kao i u KT2 (`ServerUnreachableException` naspram greške domena).

**Kako je urađeno.**
- Sve poruke su u paketu `messages`. `describeError` pokriva greške ocene i `ReservationChangedMeanwhile`. Poruka sukoba kaže ko je i kada promenio rezervaciju, npr. „Vlasnik terena je u međuvremenu potvrdio rezervaciju (03.12. u 14:05)“.
- `sendOutcomeMessage` razlikuje „nema veze sa serverom“, „greška na serveru“, „ista izmena se još šalje“, „prijavite se ponovo“ i „server je odbio: razlog“. Za ekran sa redom postoje `operationTitle` i `queuedOperationMessage` (čeka slanje, još nije poslato, odbijeno uz razlog).
- Tekstovi za lokaciju su takođe u `messages`.
- Učitavanje uvek ima kraj: svaki Bloc hvata grešku i prelazi u stanje greške, a `ApiClient` posle 10 sekundi bez odgovora javlja da server nije dostupan.

**Odbačeno.** *Poruka o grešci uz svaki neuspeli pokušaj slanja.* Bez mreže bi korisnik dobijao poruku na svakih nekoliko sekundi, a ne može ništa da uradi.

## 12. Backoffice u pregledaču bez veze

**Odluka.** Backoffice ostaje samo uz mrežu. U zaglavlju stoji oznaka „Nema veze sa serverom“. `ApiClient` javlja ishod svakog poziva (odgovor servera, čak i greška, znači da je server tu; izostanak odgovora znači da ga nema), a `ConnectionCubit` dok veze nema ponavlja proveru na `/health` svakih 5 s, pa oznaka nestaje sama, bez ponovnog učitavanja stranice. Akcije ostaju dostupne: kada ne uspeju, korisnik dobija poruku „nema veze sa serverom“ kao do sada, razlikovanu od odbijanja servera.

**Odbačeno.** *Samo poruka o grešci posle neuspele akcije.* Korisnik ne bi znao da veze nema dok nešto ne pokuša. *Onemogućene akcije dok veze nema.* Oznaka može kratko da zakasni ili da bude pogrešna, pa bi korisnik ostao bez radnje koja bi uspela; server ionako ne prihvata ništa što ne treba, a neuspeh se objašnjava porukom.

## 13. Mogućnost uređaja kroz sopstveni plugin: lokacija

**Odluka.** Plugin `plugins/terenzo_location` čita trenutnu lokaciju uređaja nativnim kodom: Kotlin (`LocationManager`) i Swift (`CoreLocation`). Veza je definisana Pigeon-om. Aplikacija ga koristi kroz port u zajedničkom paketu, da bi ređala terene po udaljenosti. Tereni zato dobijaju koordinate.
- **Dozvola odbijena:** lista ostaje poređana kao do sada, uz poruku „Lokacija nije dozvoljena, tereni nisu poređani po udaljenosti“ i dugme za ponovno traženje dozvole.
- **Platforma bez implementacije** (desktop, veb): poruka „Lokacija nije dostupna na ovom uređaju“, a ostatak aplikacije radi.

**Obrazloženje.** Pretraga terena po lokaciji je deo teme od prijave (README, opis sistema).

**Kako je urađeno.**
- Domen ima `GeoPoint`, `distanceKm` (haversin) i `byDistance`: najbliži teren je prvi, tereni bez koordinata idu na kraj, a jednaki ostaju redom kojim su stigli.
- Port je `LocationSource` sa ishodima `LocationFound`, `LocationDenied` i `LocationUnavailable`. `NoLocationSource` je podrazumevan za platformu bez implementacije; plugin iz T93 je adapter tog porta.
- Tereni imaju `latitude` i `longitude` (migracija `20261205100000_field_location.sql`, obe ili nijedna, u opsegu). Server odbija pola para ili vrednost van opsega sa `400` i `invalidLocation`.
- `FieldsBloc` dobija port spolja. Redosled „Najbliži meni“ traži lokaciju; odbijena dozvola ostavlja dosadašnji redosled uz dugme „Dozvoli“, a nedostupna platforma samo poruku. Kartica terena pokazuje udaljenost.
- Put novog polja za izmenu uživo: Pigeon definicija i Kotlin/Swift → adapter → `LocationReading` → `FieldsBloc` → `fields_screen.dart`.

**Odbačeno.** *Paket `geolocator` sa pub.dev.* Zadatak ga ne računa. *Dodavanje rezervacije u kalendar uređaja.* Korisno, ali manje vezano za glavni posao teme; ostaje rezerva ako primer sa vežbi (tag `week-11`) bude koristio lokaciju.

## 14. Portovi za rad bez mreže

**Odluka.** Lokalna baza i red stoje iza portova iz paketa `domain` (`lib/src/offline/`), po uzoru na `ScheduleFeed` i `StatusChangeSender` iz primera:
- `FieldsFeed`, `MyReservationsFeed` i `FavoritesFeed`:
  - `watch…` daje tok (`Stream`) poslednjih sačuvanih podataka zajedno sa vremenom osvežavanja (`Synced`), a `null` znači da još nema podataka;
  - `refresh…` čita sa servera i upisuje lokalno, a kada ne uspe baca grešku i ne briše podatke;
  - `clear` briše podatke pri odjavi.
- `OperationQueue`: `enqueue` daje operaciji ključ (`newOperationKey`, UUID v4) i korisnika. `watchQueue` pokazuje samo operacije prijavljenog korisnika, i one koje čekaju i odbijene. `send` šalje redom, jednu po jednu, a `acknowledge` uklanja odbijenu operaciju kada je korisnik vidi.
- `OperationSender`: šalje jednu operaciju sa ključem i vraća ishod: `Delivered`, `RefusedByServer`, `TryLater` ili `SignInRequired` (odluka 7).
- Operacije bez mreže (`OfflineOperation`) su `AddFavorite`, `RemoveFavorite`, `RateField` i `CancelOwnReservation`. Poslednja nosi stanje koje je uređaj video (odluka 9).

Implementacije u memoriji (`InMemory…` u paketu `blocs`) služe za testove Bloc-ova. Implementacije nad drift-om su u mobilnoj aplikaciji (T75), a `OperationSender` je u `api_client` (T85).

**Odbačeno.** *Proširiti postojeće repozitorijume (`ReservationRepository`) tokovima.* Isti port bi tada služio i backoffice-u, koji radi samo uz mrežu, pa bi svaka implementacija morala da ima tokove koje ne koristi.
