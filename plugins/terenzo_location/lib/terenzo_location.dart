/// Trenutna lokacija uređaja nativnim kodom (Kotlin na Androidu, Swift na iOS-u).
///
/// Aplikacija koristi mogućnost kroz port `LocationSource` iz paketa `domain`;
/// ovaj paket je njegov adapter. Veza sa nativnim kodom je definisana na jednom
/// mestu: `pigeons/location_api.dart`.
library;

export 'src/platform_location_source.dart';
