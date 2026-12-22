# Jyotish · nativni iPhone projekt

SwiftUI aplikacija za iOS 17+ sada koristi **lokalni Swift paket JyotishCore i
ugrađeni Swiss Ephemeris C 2.10.03**. Za računanje na iPhoneu nije potreban Mac,
Python, internet ni vanjski server. Xcode na Macu potreban je za kompilaciju,
simulator i instaliranje razvojne aplikacije.

## Pokretanje na Macu (Mac Catalyst)

U punom Xcodeu otvorite `Jyotish.xcodeproj`, odaberite shemu `Jyotish` i
odredište **My Mac (Mac Catalyst)** pa pokrenite aplikaciju. Potreban je
macOS 14 ili noviji. Mac izdanje koristi bočnu navigaciju, kartu i položaje
planeta jedan uz drugi, obrasce prilagođene prozoru te **⌘N** za novu osobu.
Raspored se prilagođava stvarnoj širini prozora, uključujući iOS aplikaciju
pokrenutu na Macu. Na širokom prozoru karta je ograničena na 420 točaka,
uz nju je sažeta tablica planeta, a godišnji detalji raspoređeni su u dva
stupca. Pri užem prozoru prikazuje se jedan stupac. Varshaphala prvo
prikazuje kartu, zatim pojedinosti; sadržaj je ograničen na širinu od 1180
točaka radi čitljivosti na laptopu.
Podaci ostaju lokalno na uređaju; prijenos osoba s iPhonea nije automatski.

Za provjeru kompilacije na Macu: `bash scripts/validate-mac.sh`.
Ova prilagodba nije kompilirana niti vizualno provjerena u Linux okruženju;
za to su potrebni Appleovi SDK-ovi i pokretanje na Macu.

## Pokretanje iPhone aplikacije u Xcodeu

1. Na Macu otvorite `Jyotish.xcodeproj` u punom Xcodeu.
2. Odaberite zajedničku shemu `Jyotish` i iPhone simulator s iOS-om 17 ili novijim.
3. Pokrenite aplikaciju i dodajte osobu: lokalni datum/vrijeme rođenja, koordinate
   i IANA vremensku zonu. Postojeća ponavljanja sata pri DST-u traže odabir
   stvarnog trenutka; nepostojeće vrijeme se odbija.
4. Za fizički iPhone u Signing & Capabilities postavite svoj Team i Bundle ID.

**Korisnik je potvrdio rad prethodne inačice u svojem okruženju.** Ovi novi
dodaci još nisu potvrđeni u simulatoru. Razvojno okruženje je Linux, bez Apple SDK-a. Pripremljena je ponovljiva provjera na macOS-u:

```sh
bash scripts/validate-ios.sh
```

Skripta gradi i testira aplikaciju u simulatoru te sprema zapis i novi `.xcresult`.
Istu provjeru izvodi `.github/workflows/ios.yml` kada promjene stignu u GitHub
repozitorij. Rezultati workflowa nisu potvrđeni u ovom radu.

## Klasični izračuni

[Pravila, izvori, provjere i otvorena pitanja](docs/KLASICNI_IZRACUNI.md) opisuju aktualnu granu. Stariji izvještaji o PL9 ostaju povijesna dokumentacija.

## Licenca i status distribucije

Swiss Ephemeris traži **AGPL ili Professional License** prije distribucije.
Licencni izbor za cijelu aplikaciju nije donesen i profesionalni ugovor nije
pribavljen. Projekt nije objavljen na App Storeu. Detalji, izvorni pravni tekstovi
i porijeklo podataka su u [licencnoj bilješci](docs/SWISS_EPHEMERIS_LICENSE.md).
