# terenzo_location

Trenutna lokacija uređaja, nativnim kodom: Kotlin (`LocationManager`) na Androidu i Swift (`CoreLocation`) na iOS-u.
Koristi se za redosled terena „Najbliži meni“ (KT3, odluka 13). Bez paketa sa pub.dev koji radi istu stvar.

## Kako je povezano

| Sloj | Gde |
| ---- | --- |
| Port | `LocationSource` u `packages/domain` (`lib/src/location/location_port.dart`), ishodi `LocationFound`, `LocationDenied`, `LocationUnavailable` |
| Veza Darta i nativnog koda (jedino mesto) | `pigeons/location_api.dart` (Pigeon) |
| Adapter | `PlatformLocationSource` u `lib/src/platform_location_source.dart` |
| Android | `android/src/main/kotlin/rs/terenzo/terenzo_location/TerenzoLocationPlugin.kt` |
| iOS | `ios/terenzo_location/Sources/terenzo_location/TerenzoLocationPlugin.swift` |
| Aplikacija | `MyApp(locationSource: createLocationSource())` u `apps/mobile/lib/main.dart` |

Generisani fajlovi (`*.g.dart`, `*.g.kt`, `*.g.swift`) ne menjaju se ručno. Posle izmene definicije:

```powershell
cd plugins/terenzo_location
dart run pigeon --input pigeons/location_api.dart
```

## Ishodi

| Ishod | Kada | Šta korisnik vidi |
| ----- | ---- | ----------------- |
| `LocationFound` | lokacija je pročitana | tereni poređani po udaljenosti, udaljenost na kartici |
| `LocationDenied` | korisnik je odbio dozvolu | lista ostaje u dosadašnjem redosledu, poruka i dugme „Dozvoli“ |
| `LocationUnavailable` | servisi za lokaciju su isključeni, vreme (10 s) je isteklo, ili platforma nema implementaciju | poruka „Lokacija nije dostupna na ovom uređaju“, ostatak aplikacije radi |

`createLocationSource()` vraća nativni izvor na Androidu i iOS-u, a na desktopu i u pregledaču `NoLocationSource`.
`PlatformLocationSource` ne baca grešku: `MissingPluginException` i `PlatformException` postaju `LocationUnavailable`.

## Dozvole

- **Android:** `ACCESS_COARSE_LOCATION` i `ACCESS_FINE_LOCATION` su u manifestu plugina i spajaju se u aplikaciju.
  Dijalog dozvole prikazuje nativni kod kada dozvola još ne postoji. Uz približnu dozvolu čita se samo mrežni izvor.
  Poslednja poznata lokacija koristi se samo kada novo čitanje ne stigne za 10 s ili su servisi isključeni.
- **Odbijena trajno** („Ne pitaj ponovo“ na Androidu, odbijena dozvola na iOS-u): sistem više ne prikazuje dijalog, pa dugme „Dozvoli“ otvara podešavanja aplikacije, a lokacija se čita pri sledećem dodiru.
- **iOS:** aplikacija mora da ima `NSLocationWhenInUseUsageDescription` u `Info.plist`
  (npr. „Terenzo koristi vašu lokaciju da poređa terene po udaljenosti.“). Mobilna aplikacija trenutno nema `ios/`
  folder, pa se taj ključ dodaje kada se napravi.

## Testovi

```powershell
cd plugins/terenzo_location
flutter test
```

Testovi pokrivaju adapter (sva tri ishoda, nevažeće koordinate, platforma bez implementacije i izbor izvora po
platformi). Nativni kod se proverava na uređaju: Android `flutter build apk` u `apps/mobile`; Swift kod nije
preveden na Windows-u.
