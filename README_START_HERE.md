# Jyotish · nativni iPhone projekt

SwiftUI aplikacija za iOS 17+ sada koristi **lokalni Swift paket JyotishCore i
ugrađeni Swiss Ephemeris C 2.10.03**. Za računanje na iPhoneu nije potreban Mac,
Python, internet ni vanjski server. Xcode na Macu potreban je za kompilaciju,
simulator i instaliranje razvojne aplikacije.

## Navamša u popisu planeta

U natalnoj karti D1, Varshaphali i Māsa Praveši uz nakšatru, padu i vladara
prikazuje se znak navamše (D9) za svaki planet i Lagnu. Znak se računa iz
položaja u odabranoj karti. Ostaje isti pri prelasku s Rāśija na Bhāva Chalit.

## Godišnje i mjesečne daše

U **Varshaphali** otvori **Godišnje daše · Pātyāṃśa**. U **Māsa Praveši** odaberi
mjesec, zatim potraži **Mjesečne daše · Pātyāṃśa**. Dodirni redak za podrazdoblja.
Oznaka „na datum pregleda” prati odabrani trenutak. Natalna Vimšottari ostaje
u kartici za daše. [Način izračuna i provjere](docs/PATYAMSA.md).

Ovo je cjelovit projekt s prikazom Bhāva Chalit. Raspakiraj ga u zasebnu mapu
i otvori `Jyotish.xcodeproj`. Za nadogradnju na istom uređaju zadrži svoj
postojeći Team i Bundle Identifier. Nemoj brisati instaliranu aplikaciju
ni postojeći projekt.

## Rāśi i Bhāva Chalit

Na natalnoj D1, u Varshaphali i u Māsa Praveši promijeni prikaz iznad karte. Podaci uz planet usporedno pokazuju kuću po znakovima i kuću po Śrīpatiju. [Upute, izvor i primjer izračuna](docs/BHAVA_CHALIT.md).

## Jaimini

Na iPhoneu pomaknite gornji red kartica ulijevo do kartice **Jaimini**. Na Macu je
ista stavka u bočnom izborniku. U prikazu **Karake** dodirnite redak za detalje
i odaberite **Prikaži argale**. U prikazu **Argale** možete promijeniti polazište
i otvoriti obrazloženje ispod svakog para. [Izvori i provjere](docs/JAIMINI_IZVORI.md)
opisuju pravila za oba prikaza i ograničenja usporedbe snage.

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

Naredba `bash scripts/validate-mac.sh` gradi operativnu inačicu za Mac Catalyst
i u njoj pokreće `JyotishTests` s lokalnim ad hoc potpisom. Za provjeru je
potreban puni Xcode. Testovi koriste izdvojenu pohranu. Izvještaji su u
`.validation/mac/`. Provjera navigacije u `JyotishUITests` izvodi se u iPhone
simulatoru.

## Pokretanje iPhone aplikacije u Xcodeu

1. Na Macu otvorite `Jyotish.xcodeproj` u punom Xcodeu.
2. Odaberite zajedničku shemu `Jyotish` i iPhone simulator s iOS-om 17 ili novijim.
3. Pokrenite aplikaciju i dodajte osobu: lokalni datum/vrijeme rođenja, koordinate
   i IANA vremensku zonu. Postojeća ponavljanja sata pri DST-u traže odabir
   stvarnog trenutka; nepostojeće vrijeme se odbija.
4. Za fizički iPhone u Signing & Capabilities postavite svoj Team i Bundle ID.

Pokretanje provjere na macOS-u

```sh
bash scripts/validate-ios.sh
```

Skripta gradi i testira aplikaciju u simulatoru te sprema zapis i novi `.xcresult`.
Istu provjeru izvodi `.github/workflows/ios.yml` kada promjene stignu u GitHub
repozitorij. Za rezultat provjere otvorite GitHub Actions za odgovarajući commit.

## Klasični izračuni

[Pravila, izvori, provjere i otvorena pitanja](docs/KLASICNI_IZRACUNI.md) opisuju aktualnu granu. Stariji izvještaji o PL9 ostaju povijesna dokumentacija.

## Licenca i status distribucije

Swiss Ephemeris traži **AGPL ili Professional License** prije distribucije.
Licencni izbor za cijelu aplikaciju nije donesen i profesionalni ugovor nije
pribavljen. Projekt nije objavljen na App Storeu. Detalji, izvorni pravni tekstovi
i porijeklo podataka su u [licencnoj bilješci](docs/SWISS_EPHEMERIS_LICENSE.md).
