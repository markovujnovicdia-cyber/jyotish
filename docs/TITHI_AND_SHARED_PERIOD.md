# Tithi, zasebne sahame i zajedničko razdoblje

Promjene od 8. prosinca 2026. koriste isto SwiftUI sučelje i lokalnu jezgru
na iPhoneu i Mac Catalystu. Stavke **Sahame** i **Tithi** nalaze se u glavnom
izborniku. Postojeće stranice karata, Varshaphale i Mase više ne završavaju
dugim popisom sahama.

## Sahame

Stranica prikazuje samo popis 75 klasičnih sahama. Zadržani su naziv s
opisom od dvije hrvatske riječi u istom stupcu, izračunati položaj, kuća,
vladar, brojčana snaga i klasifikacija. Postojeći izbori poretka, znaka,
vladara i manifestacije ostaju dostupni. Novi izbor vrste otvara natalni,
godišnji ili mjesečni izvještaj; mjesečni prikaz dodatno bira Masu.

Retci nisu gumbi i nema detaljnih prozora. Formule, aspekti, procjene,
pravila i vremenski postupci ostaju u jezgri. Ova promjena mjesta i opsega
prikaza ne mijenja katalog ni formule prethodno provjerenih 75 sahama.

## Tithi i pravilo povratka

Tithi je određen normaliziranom razlikom dužina Mjeseca i Sunca. Svakih
12° daje jedan od 30 tithija; prvih 15 pripada Shukla pakshi, a drugih
15 Krishna pakshi. Prikaz navodi naziv, kratko značenje, pakshu, broj u
polovici i cijeloj lunaciji te protekli dio tithija.

Odabrano pravilo Tithi Praveše glasi: prvi egzaktni povratak natalne
razlike Mjesec–Sunce na ulasku Sunca u natalni sideralni znak ili poslije njega. Godišnji
povratak pronalazi se tim pravilom, a mjesečni slijede stvarne ponovne
pojave iste faze do sljedećeg godišnjeg povratka. Zadržani su svi mjeseci,
uključujući trinaesti kada ga ciklus sadrži. Godišnji i mjesečni prikazi
imaju vlastite karte, točne početke i sljedeće granice. Natalni prikaz
zadržava stvarni trenutak rođenja.

Smjer pretrage prati tehničku rekonstrukciju
[Ganaka](https://github.com/rhuan28/ganaka/tree/08589fa0c0b2b75bb4c99303016f1c651f610035),
`panchanga/tithiPravesh.ts`. Taj neovisni projekt nije proizvođačev
izvorni kod ni dokaz jednakosti svih PL9 rezultata. Ovdje se rješava
egzaktna fazna jednadžba u odabranom Swiss/PL9 vremenskom profilu; ne
preuzima se njegova približna korekcija u tri koraka. Ovo je jedna jasno
odabrana konvencija, bez birača varijanti i bez tvrdnje da neovisni izvor
potvrđuje svaku moguću tradiciju Tithi Praveše.

## Kratko značenje uz naziv

Uz naziv tithija prikazuje se tradicionalna peteročlana kategorija i
njezin kratki doslovni hrvatski smisao:

| Kategorija | Kratko značenje |
|---|---|
| Nanda | radost |
| Bhadra | dobrobit |
| Jaya | pobjeda |
| Rikta | praznina |
| Purna | punoća |

Izvor je Balabhadrina **Hāyanaratna**, kritičko izdanje i prijevod Martina
Ganstena, Brill 2020., odjeljak **1.7, tiskana str. 129, bilješka 58**.
Bilješka navodi doslovne nazive i ponavljanje pet kategorija tri puta u
svakoj polovici mjeseca. Kratki smisao nije jedinstveno predviđanje dobrog
ili lošeg događaja; tekst navodi i pojedinačne iznimke procjene.
Bibliografski podaci i pregledana knjiga zabilježeni su u
[provjeri klasičnih izvora](TAJIKA_KLASICNI_IZVORI.md).

## Jedan datum pregleda

`ReviewPeriodModel` čuva jedan potvrđen apsolutni trenutak. `SolarPeriod`
iz njega pronalazi stvarnu solarnu godinu i jedan od 12 solarnih mjeseci.
Granice su iste one koje koristi postojeća Varshaphala i Masa, uz isti
PL9 vremenski profil; ne koriste se brojevi gregorijanskih mjeseci kao
zamjena za solarne ulaske.

- Promjena **Datuma pregleda** ažurira trenutak te pripadajuću Varshaphalu,
  Masu, sahame, daše, tranzite i Tithi ciklus.
- Promjena solarne godine zadržava odabrani solarni mjesec i pomiče datum
  na njegov egzaktni početak u novoj godini.
- Odabir Mase ili mjesečnih sahama pomiče isti datum na odgovarajući
  solarni ulazak. Izbor mjeseca na oba mjesta koristi zajedničko stanje.
- Odabir mjesečnog Tithi povratka pomiče isti datum na početak tog lunarnog
  povratka, nakon čega se ponovno nalaze solarna godina i Masa.
- Promjena osobe zadržava odabrani trenutak gdje je dopušten i prilagođava
  ga granicama podržanih datuma i trenutku rođenja. Promjena stranice ne
  vraća datum na sadašnjost. Sadašnji datum koristi se samo za početni
  odabir i gumb **Sada**.

Intervali su poluotvoreni: trenutak na točnoj novoj granici pripada novom
mjesecu ili godini. Godina i mjesec potvrđuju se zajedno prije pokretanja
prikaza izračuna. Nova korisnička promjena otkazuje prethodni posao;
zakašnjeli rezultat ne može prepisati noviji odabir.

Solarna i lunarna godišnja granica mogu pasti na različite datume.
Zajednički trenutak zato može pripadati različito označenim solarnim i
Tithi godinama, iako svi prikazi obuhvaćaju isti trenutak pregleda.
Na Tithi stranici zajednički godišnji izbor nosi naziv **Solarna godina**,
a sam Tithi izvještaj prikazuje svoju stvarnu godinu i granice. Natalni
položaji i natalni tithi ostaju vezani uz rođenje.

## Provjere i platforme

Puni Debug prolaz: **311 testova, bez pogrešaka**. Dodatno izvršavanje
stvarnog aplikacijskog mosta i `ReviewPeriodModel` prošlo je pet promjena:
izravan datum, izbor Mase/sahama, promjenu solarne godine, izbor Tithi
mjeseca i trinaesti lunarni mjesec. U svakom su provjereni isti datum,
pripadajuća Varshaphala, Masa, sahame, tranziti, pet razina daša i Tithi
godišnje/mjesečno razdoblje. Izračunati rezultat nosi svoj puni zahtjev;
sučelje ne prikazuje stari rezultat pod novim datumom ili vrstom prikaza.

Provjere obuhvaćaju podjelu faze na 12°, promjenu pakše, granice godišnjih
i mjesečnih povrataka, stvarni trinaesti lunarni mjesec, vremenske zone i
DST, odabir prije solarnog povratka te zajedničke datumske promjene preko
granica godina i mjeseci. Posebne provjere uspoređuju solarne datume s
postojećim `Annual.calculate` i `Annual.masa` datumima te čuvaju prethodne
PL9 referentne slučajeve.

Ponovljivi ulazi za jezgru i strukturu projekta:

```sh
bash scripts/test-core.sh
python3 scripts/validate_xcode_project.py
```

SwiftUI sintaksa i struktura projekta mogu se provjeriti na Linuxu.
Kompilacija Appleovim SDK-om, simulator, Catalyst prikaz i vizualna provjera
zahtijevaju Xcode na macOS-u. Povijesni brojevi testova u starijim
izvještajima ostaju vezani uz ta izdanja; novi rezultat provjera ne izvodi
se iz njihovih brojeva.
