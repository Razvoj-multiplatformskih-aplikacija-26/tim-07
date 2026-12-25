# KT4 odluke

Ovaj dokument beleži odluke za KT4 (javni veb, brisanje naloga, testovi i isporuka) po redovima „Zavisno od teme“ iz zadatka. Za svaku odluku navedeno je obrazloženje iz naše teme i bar jedna odbačena mogućnost.

**Četiri pravila iz kojih sledi skoro sve:**

1. Što se retko menja, nastaje **pri build-u**. Što se menja stalno, čita **ostrvo**.
2. Pravilo, tekst i boja postoje na **jednom mestu**, u paketu bez Flutter-a.
3. Brisanje naloga briše **ko je korisnik**, a ostavlja **da je termin bio zauzet**.
4. Svaki **push** pokreće testove, **main** pravi buildove, **tag** pravi Release.

**Dve reči koje se ponavljaju:**

- **Build** je trenutak kada od koda i podataka nastaju gotovi HTML fajlovi.
- **Ostrvo** je deo stranice koji posle učitavanja radi u pregledaču i sam pita server. Ostatak stranice je običan HTML.

---

# Javni veb

## 1. Kada nastaju stranice: pri build-u

**Odluka.** Sve javne stranice nastaju pri build-u (Jaspr, režim `static`). Podatke o terenima build čita sa API servera.

| Podatak | Gde se čita | Koliko sme da bude star |
| ------- | ----------- | ----------------------- |
| naziv, opis, adresa, cena, radno vreme | HTML iz build-a | do sledećeg build-a |
| slobodni termini | ostrvo, sa servera | ne sme da bude star |

**Obrazloženje.** Vlasnik retko menja podatke o terenu, a čitaju ih svi posetioci. Gotova stranica se čita i kada API server ne radi.

**Odbačeno.** *Pravljenje stranice pri svakom zahtevu.* Podaci bi uvek bili sveži, ali bez API servera stranica ne bi mogla da nastane.

**Rečenica za odbranu.** „Teren se menja retko, pa ide u build. Termin se menja stalno, pa ide u ostrvo.“

## 2. Adresa stranice terena: `/tereni/<id>`

**Odluka.** Stranica terena ima adresu sa brojem terena, na primer `/tereni/1`.

**Obrazloženje.** Vlasnik može da promeni naziv terena, a dva terena mogu da se zovu isto. Id se ne menja, pa sačuvan link ostaje ispravan.

**Odbačeno.** *Naziv u adresi* (`/tereni/balon-vracar`). Lepši je za čitanje, ali link puca kada se naziv promeni.

**Rečenica za odbranu.** „Naziv može da se promeni, a id ne može.“

## 3. Teren dodat, uklonjen ili promenjen posle build-a

**Odluka.**

| Šta se desilo posle build-a | Šta posetilac vidi do sledećeg build-a |
| --------------------------- | -------------------------------------- |
| teren je dodat ili odobren | nema ga na spisku, a njegova adresa daje 404 |
| teren je deaktiviran | stranica postoji, ali ostrvo kaže da teren više nije dostupan |
| cena je promenjena | stranica prikazuje staru cenu |

**Obrazloženje.** Ovo je posledica odluke 1. Zastarela stranica ne može da napravi pogrešnu rezervaciju: rezerviše se samo u aplikaciji, a dostupnost i cenu uvek proverava server.

**Odbačeno.** *Automatski nov build posle svake izmene terena.* Server bi morao da pokreće build, a ceo sistem radi na jednom računaru.

**Rečenica za odbranu.** „Stranica sme da kasni, jer o rezervaciji odlučuje server.“

## 4. Ko vraća 404: naš statički server

**Odluka.** Mali Dart server `apps/public_web/tool/serve.dart` šalje gotove fajlove na portu 8084. Kada fajl ne postoji, vraća našu stranicu „Nije pronađeno“, sa statusom 404 i linkom ka `/tereni`.

**Obrazloženje.** Samo program koji šalje fajlove zna da fajl ne postoji. Status mora da bude 404, jer bi pretraživač stranicu sa statusom 200 upisao kao pravu.

**Odbačeno.** *`python3 -m http.server`.* Vraća status 404, ali sa svojom stranicom, bez linka ka terenima.

**Rečenica za odbranu.** „Ima fajla, 200. Nema fajla, naša stranica i 404.“

## 5. Ostrvo: slobodni termini na stranici terena

**Odluka.** Na stranici terena ostrvo prikazuje slobodne termine za izabrani dan. Stanje vodi `AvailabilityBloc` iz `packages/blocs`, isti koji koristi mobilna aplikacija. Ostrvo zove API server direktno iz pregledača, pa se `http://localhost:8084` dodaje u `CORS_ORIGINS`.

| Situacija | Šta se vidi |
| --------- | ----------- |
| sve radi | dani i termini |
| API server ne radi | poruka da nema veze i „Pokušaj ponovo“; ostatak stranice se čita |
| nema JavaScript-a, ili stranicu čita pretraživač | svi podaci o terenu i radno vreme, a umesto termina rečenica da se učitavaju u pregledaču |

**Obrazloženje.** Slobodni termini su jedini podatak na stranici koji se menja iz minuta u minut.

**Odbačeno.** *Termini u HTML-u iz build-a.* Zastareli bi čim neko rezerviše.

**Rečenica za odbranu.** „Stranica je gotov HTML, a samo termini ožive u pregledaču.“

## 6. Jedan izvor za tekstove i boje

**Odluka.** Nazivi sportova i formati datuma, vremena i cene su u postojećem paketu `packages/messages`. Boje, tipografija i razmaci su u novom paketu `packages/design_tokens`. Oba paketa su čist Dart. Flutter od vrednosti pravi temu, a Jaspr CSS promenljive.

**Obrazloženje.** Jaspr aplikacija ne može da uveze Flutter, pa zajednički kod mora da bude bez njega.

**Odbačeno.** *Prepisivanje boja u CSS.* Posle prve promene boje aplikacija i sajt bi se razlikovali.

**Rečenica za odbranu.** „Boja je broj u Dart paketu, a čitaju ga i Flutter i CSS.“

---

# Brisanje naloga

## 7. Šta se briše, a šta ostaje

**Odluka.** Korisnik briše nalog iz mobilne aplikacije, uz lozinku i potvrdu. Server sve radi u jednoj transakciji. Red u tabeli `users` ostaje, ali bez ličnih podataka i sa vremenom brisanja.

| Podatak | Posle brisanja |
| ------- | -------------- |
| ime, prezime, e-mail, telefon, datum rođenja, heš lozinke | obrisano |
| omiljeni tereni i ključevi operacija | obrisano |
| komentar uz ocenu i razlog otkazivanja | obrisano, jer je to slobodan tekst u kome može da piše bilo šta |
| buduće rezervacije | otkazane, a termini su slobodni |
| prošle rezervacije i broj zvezdica | ostaju, bez podataka o korisniku |

**Rok od 5 sati.** Brisanje naloga otkazuje i rezervaciju koja počinje za manje od 5 sati. Rok važi za obično otkazivanje, a brisanje naloga ne sme da čeka termin. Rezervacija koja je već počela ostaje.

**Ko može.** Samo korisnik mobilne aplikacije. Vlasnik ima terene i tuđe rezervacije, pa se obraća administratoru.

**Obrazloženje.** Vlasniku trebaju prošle rezervacije za statistiku, a terenu ocena. Za to nije potrebno ime korisnika.

**Odbačeno.** *Brisanje celog reda iz `users`.* Prošle rezervacije pokazuju na taj red, pa bi morale da se obrišu i one. *Samo deaktivacija naloga.* Lični podaci bi ostali u bazi.

**Rečenica za odbranu.** „Brišemo ko je bio, a ostavljamo da je termin bio zauzet.“

## 8. Kako server odbija stari token

**Odluka.** Server pri svakom zahtevu sa tokenom traži korisnika u bazi (`_verify` u `apps/server/lib/src/sessions.dart`). Obrisan nalog se računa kao da ne postoji, pa je odgovor 401. Ni nova prijava ne prolazi, jer e-mail i heš lozinke više ne postoje.

**Cena po zahtevu.** Jedan upit po primarnom ključu. Taj upit postoji još od KT2, zbog deaktivacije naloga, pa brisanje ne dodaje nov.

**Obrazloženje.** Potpis tokena ostaje ispravan do isteka, pa sam token ne može da pokaže da je nalog obrisan. To zna samo baza.

**Odbačeno.** *Spisak poništenih tokena.* Još jedna tabela i još jedan upit za isti rezultat.

**Rečenica za odbranu.** „Token je ispravan, ali njegovog korisnika više nema.“

---

# Testovi

## 9. Tri najskuplja pravila

**Odluka.**

| Pravilo | Šta košta kada se pokvari | Gde ga test hvata |
| ------- | ------------------------- | ----------------- |
| isti teren nema dve rezervacije u isto vreme | dve ekipe dođu na isti teren | domen, i server nad pravom bazom |
| otkazivanje najkasnije 5 sati pre početka | vlasnik ostane sa praznim terminom | domen |
| cena prati trajanje termina | korisnik plati pogrešan iznos | domen |

**Obrazloženje.** Greška u ova tri pravila košta novca ili dolaska uzalud. Pravila su funkcije u paketu `domain`, pa ih testovi proveravaju brzo i bez servera. Preklapanje ima i serverski test, jer kada dvoje rezerviše u istom trenutku, odlučuje baza.

**Odbačeno.** *Pravilo da se ocenjuje samo završena rezervacija.* I ono ima testove, ali pogrešna ocena nikoga ne košta novca ni termina.

**Rečenica za odbranu.** „Izabrali smo pravila kod kojih greška košta novca ili termina.“

## 10. Integracioni test: rezervacija termina, nad lažnim podacima

**Odluka.** Test na uređaju prolazi glavni tok: posetilac izabere teren i termin, prijavi se, rezerviše i vidi rezervaciju „Na čekanju“. Podaci su lažni, iz memorije. U CI-ju se pokreće na `main`-u i na tagu.

| | Hvata | Ne hvata |
| - | ----- | -------- |
| integracioni test, lažni podaci | ekrane, navigaciju i Bloc zajedno | mrežu, JSON i server |
| testovi `api_client` i `server` | zahteve, odgovore i bazu | ekrane |

**Obrazloženje.** Zbog tog toka aplikacija postoji. Sa lažnim podacima test prolazi u svako doba dana i bez Docker-a.

**Odbačeno.** *Test nad pravim serverom.* Uhvatio bi i grešku u mreži, ali bi pao i kada je problem u Docker-u, a ne u aplikaciji.

**Rečenica za odbranu.** „Ovaj test čuva ekrane, a mrežu i server čuvaju njihovi testovi.“

---

# CI/CD

## 11. Šta se kada pokreće

**Odluka.**

| Događaj | Šta radi |
| ------- | -------- |
| push na bilo koju granu | svi testovi osim integracionog |
| push na `main` | svi testovi, integracioni test i svi buildovi |
| tag `v*` | isto kao `main`, i GitHub Release |

- Pull request nema poseban okidač. Oba člana rade u istom repozitorijumu, pa je push na granu već pokrenuo testove.
- Backoffice se gradi za veb i Windows (MSIX). Nijedan posao ne koristi macOS.
- iOS se ne gradi, jer mobilna aplikacija radi samo na Androidu.

**Obrazloženje.** Testovi treba da jave grešku pre spajanja u `main`. Buildovi i emulator traju dugo, a potrebni su tek za ono što se objavljuje. Vlasnik radi na računaru na recepciji, najčešće sa Windows-om.

**Odbačeno.** *Svi buildovi na svakoj grani.* Čekanje bi bilo duže, a organizacija ima 20 poslova istovremeno za sve timove. *DMG za macOS.* Mesta za macOS poslove ima samo 5 za sve timove.

**Rečenica za odbranu.** „Grana se testira, main se gradi, tag se objavljuje.“

## 12. Šta je tajna i gde se čuva

**Odluka.**

| Tajna | Gde je | Kako stiže do programa |
| ----- | ------ | ---------------------- |
| ključ za potpis Android aplikacije i njegove lozinke | GitHub Secrets, uz rezervnu kopiju van repozitorijuma | CI ih upiše u fajlove na početku posla |
| `JWT_SECRET`, `POSTGRES_PASSWORD`, `DEMO_PASSWORD` | `.env`, koji nije u git-u | Docker Compose ih prosledi serveru i bazi |

Vrednosti u `.env.example` su namerno javne. Služe samo za lokalno pokretanje i testove u CI-ju.

**Obrazloženje.** Ko ima ključ, može da potpiše aplikaciju u naše ime. Ko ima `JWT_SECRET`, može da napravi token za bilo kog korisnika.

**Odbačeno.** *Šifrovan ključ u repozitorijumu.* Zadatak traži da ključ nikada ne bude u istoriji, a iz istorije se teško uklanja.

**Rečenica za odbranu.** „U repozitorijumu piše kako se tajna zove, a ne koliko iznosi.“

## 13. Adresa servera u build-u i šta ako nešto nedostaje

**Odluka.** Build dobija adresu API servera kroz `SERVER_URL`, a CI je čita iz promenljive repozitorijuma. Adresa nije tajna, jer je vidi svaki pregledač.

| Šta nedostaje | Šta se dešava |
| ------------- | ------------- |
| `SERVER_URL` | build koristi lokalnu adresu: `localhost:8080`, a na Android emulatoru `10.0.2.2:8080` |
| ključ za potpis, u CI-ju | posao pada sa jasnom porukom |
| ključ za potpis, na našem računaru | koristi se debug ključ |

**Obrazloženje.** Ceo sistem se pokreće na jednom računaru, pa je lokalna adresa ispravna podrazumevana vrednost. Za potpis takva vrednost ne postoji.

**Odbačeno.** *Debug potpis i u CI-ju kada nema ključa.* Run bi bio zelen, a AAB pogrešno potpisan.

**Rečenica za odbranu.** „Bez adrese postoji dobra zamena, a bez ključa ne postoji.“

## 14. Verzija aplikacije

**Odluka.** Ime verzije dolazi iz taga: `v1.2.0` daje 1.2.0. `versionCode` je redni broj pokretanja CI-ja (`github.run_number`).

**Obrazloženje.** Android prihvata nadogradnju samo ako `versionCode` nije manji od instaliranog, a prodavnica traži veći za svaku objavu. Redni broj pokretanja uvek raste, bez našeg rada.

**Odbačeno.** *Ručno povećavanje broja u `pubspec.yaml`.* Lako se zaboravi, a greška se vidi tek pri objavi.

**Rečenica za odbranu.** „Ime verzije biramo tagom, a broj raste sam.“
