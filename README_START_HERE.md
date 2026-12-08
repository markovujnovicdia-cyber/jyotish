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

## Implementirano u nativnom računanju i sučelju

- Lahiri ayanamsha, siderealni zodijak, Mean Rahu/Ketu i Whole Sign kuće.
- Natalna karta i stvarni sjevernoindijski dijagram; D1/D7/D9/D10/D12 za planete i lagnu.
- Sažeti popis aktivnih natalnih yoga za D1, s nazivom i vrlo kratkim hrvatskim
  značenjem. Jedan redak po obitelji; izračun zadržava sve pojedinačne formacije.
- Nakshatre/pade, Arudha Lagna, Upapada, Darapada, Bhrigu Bindu i Gulika.
- Popisi položaja natalne D1 karte, Varshaphale i Mase uključuju lagnu i njezinu nakshatru.
- Vimshottari kroz svih pet razina, puni početni period i pregled podrazdoblja.
- Varshaphala/aktivna godišnja karta, Muntha, svih pet kandidata Varsheshe i
  svih pet komponenti Panchavargiya Bale.
- Snaga svih sedam planeta: natalni SB/Shadbala sa šest sastavnica, rupama,
  omjerom potrebne snage i poretkom te Panchavargiya i Harsha Bala
  u godišnjoj i svakoj mjesečnoj karti, s brojčanim vrijednostima i sastavnicama.
- Tajika aspekti i popis podržanih aktivnih yoga u Varshaphali i svakoj Masa
  Praveši, bez odabira kuće; osam podržanih obitelji uključuje Ruddu i
  Duphali-Kuttu, a osam ostaje izričito nepotvrđeno. Yoge i aspekti koriste
  isti PL9 model odnosa. Zadržana su Mudda razdoblja.
- Sahama Analysis Engine: samo **75 klasičnih sahama**. Izvedene sahame i
  dodatni identitet Labha uklonjeni su iz kataloga i izračuna. Jedna Balabhadrina metoda, bez
  birača varijanti. Svaki naziv ima opis u dvije hrvatske riječi u istom stupcu.
  Zasebna stavka **Sahame** prikazuje samo popis, s izborom natalnih,
  godišnjih i mjesečnih sahama te postojećim filtrima i poretkom. Mjesečni
  prikaz ima izbor Mase. Nema otvaranja detalja, a Mac popis stane u širinu
  prozora bez vodoravnog listanja. Jezgra zadržava aspekte, uvjete procjene,
  brojčanu snagu, Kisimu, Yadavinu metodu i dopunske tranzitne postupke.
  [Izvještaj nadogradnje](docs/SAHAMA_ANALYSIS_ENGINE.md) navodi formule,
  izvore, tekstualne odluke i opseg provjere.
- Zasebna stavka **Tithi** s natalnim tithijem te godišnjim i mjesečnim
  Tithi Praveša povratcima. Sažetak sadrži tithi i kratko značenje, vladara
  tithija, vladara hore, lagnu i njezinu nakshatru. Uz sažetak su natalni
  dijagram te godišnja i mjesečna Tithi Praveša karta s položajima planeta.
  Godišnji ciklus zadržava 12 ili 13 stvarnih lunarnih mjeseci.
- Jedan **Datum pregleda** povezuje daše, tranzite, Varshaphalu, Masu,
  sahame i Tithi. Promjena datuma, solarne godine, Mase ili mjesečnog
  Tithi povratka ažurira isti trenutak pregleda u ostalim prikazima.
  [Tithi i zajedničko razdoblje](docs/TITHI_AND_SHARED_PERIOD.md) opisuju
  pravilo povratka, izvore i razliku lunarnih i solarnih granica.
- Svih 12 Masa Praveša te zajednički natalni/tranzitni dijagram s kućama od lagne i Mjeseca.
- Ashtakavarga: svih sedam BAV tablica, SAV i graf po znakovima, bez stalnih zbrojeva u sučelju.
- Offline odabir mjesta rođenja iz 36.895 zapisa, s automatskim koordinatama i IANA zonom.
- Lokalno spremanje, uređivanje i brisanje osoba; računanje u pozadini.

Nativni prikazi sadrže podatke i izračune; natalne yoge imaju traženo kratko značenje.
`OriginalPython/` ostaje nepromijenjen referentni izvor, uključujući njegove
stare analize i izvještaje. Ostali Python moduli (primjerice sinastrija,
Argala, Bhava Chalit i PDF izvoz) nisu preneseni
u ovu nativnu inačicu; njihov izvor nije uklonjen ni zamijenjen.
Natalni yoga engine prenesen je prema postojećim formacijskim pravilima projekta.
Opseg i provjere opisani su u [natalnim yogama](docs/NATAL_YOGAS.md).

## Testovi i provjerene razlike

Usporedba s dostavljenim izvještajima **Parashara’s Light 9** za Varshaphalu
2026.–2027. sada pokriva natalne položaje planeta, Ithasala/Esharpha i Manau
parove, potpuni godišnji Harsha/Panchavargiya prikaz, svih 90 referentnih
Mudda početaka i svih 12 mjesečnih povrataka. Obje aplikacije koriste
korekcije u istoj jezgri. Potvrđene postavke uključuju Vimshottari godinu od
365,25 dana i ostatak prema stupnju Mjeseca. Aktualni profil
`parasharaLight2000` koristi potpuni Swiss 2.00.00 model ΔT te PL9 geometriju
lagne i Sripati kuća; povratak je 27.12.2026. u 07:43:22,669 CET, odnosno
0,331 sekundu prije tiskanog vremena. Regresijski API za prethodnih
**20 PL9 sahama** slaže se s izvještajem unutar **1 lučne sekunde**.
Novo prošireno sučelje koristi Balabhadrine formule; ta se tvrdnja o
podudarnosti ne prenosi na novi katalog. Za usporedbu
ove osobe ručno unesite širinu 45,45 i dužinu
16,3666666667, uz Europe/Zagreb. Astronomski i povratni profil ostaje PL9,
a novi Sahama modul ima jednu određenu Balabhadrinu metodu. To nije
potpuno podudaranje svih PL9 izračuna:
preostale razlike, točnost vremenskih usporedbi i nedostajuće postavke navedene
su u [referentnoj usporedbi](docs/PARASHARA_REFERENCE.md).

Tri nova Tajika izvještaja, za korisnički potvrđene godine 2025., 2026. i
2027., podudaraju se sa svih 24 podržanih oznaka i 54 navedena para. Sačuvano
je svih 48 izvornih oznaka, uključujući pozitivne Nakatu i Yamayu, koje još
nisu potvrđene u aplikacijskom modelu. To nije potvrda svih 16 yoga; izvori,
verzijska oznaka `05/19/2022` i granice provjere opisani su u
[ispravku Tajika izračuna](docs/PL9_TAJIKA_NOVEMBER_FIX.md).

```sh
bash scripts/test-core.sh
bash scripts/test-core.sh -c release
python3 scripts/validate_xcode_project.py
```

U ovom Linux okruženju stvarno je kompajlirana C/Swift računska jezgra.
Aktualni puni Debug prolaz ima **321 test bez pogrešaka**, uključujući
Tithi povratke, vladare tithija i hore te granice zajedničkog razdoblja. Stvarni aplikacijski most
dodatno je izvršen kroz promjenu datuma, Mase, solarne godine i Tithi
mjeseca, uz provjeru istog trenutka u povezanim prikazima.
Prije dodavanja Tithi prikaza i zajedničkog razdoblja prolazilo je
**296 XCTest testova u Debug konfiguraciji**. Povijesni
prolaz 265 testova pokrivao je Debug i Release; raniji
rezultati s 203 i 190 testova pripadaju prethodnim referentnim inačicama. Referentni slučajevi
pokrivaju četiri natalne, pet godišnjih i 60 mjesečnih karata te stotine Tajika
provjera. Položaji se s istim Swiss datotekama uspoređuju unutar 1e-7 stupnja.
Ispravljena je i pogreška simulatora: Swiss Ephemeris tiho odbacuje putanje
dulje od 242 UTF-8 bajta. Takve se ugrađene efemeride sada pripremaju kao
identična kopija u kratkoj lokalnoj mapi. Za provjeru stvarnih resursa u putanji
duljoj od 350 bajtova na Linuxu pokrenite `bash scripts/test-long-resource-path.sh`
nakon builda. Priprema putanje ne mijenja izračune; tihi Moshier fallback
i dalje se odbija.

Dodatno su provjereni izvorni aplikacijski računski most i spremanje osoba na
Linuxu uz privremenu Combine zamjenu. Raniji prolaz prije uklanjanja izvedenih
sahama provjeravao je 376 redaka po karti i 4512 mjesečnih aktivacija.
Aktualni katalog ima 75 klasičnih redaka po karti i 900 mjesečnih aktivacija.
Aktualna provjera stvarnog mosta obuhvaća 5700 rezultata kroz natalnu kartu
te godišnje, svih 12 mjesečnih i godišnje točke u mjesečnim kartama za
2025., 2026. i 2027. Svi imaju izračunatu završnu procjenu i brojčanu snagu,
opise od dvije riječi te sačuvane aspekte u proračunu.
Ranije potvrđeni SB, vladari i
regresijske PL9 formule ostaju sačuvani.
Na širini većoj od 65° po apsolutnoj vrijednosti aplikacija izričito koristi
Swiss geometriju; podudarnost PL9 kutova na tim širinama nije ustanovljena. To nije
zamjena za SwiftUI/iOS test.

Izvorni Python paket: **225 prolazi, dva PDF testa padaju** zbog prethodno
postojećeg problema s hrvatskim znakovima u fontu Helvetica. Svih 128 datoteka
`OriginalPython/` ostalo je jednako ZIP izvoru.

Povijesna [numerička usporedba](docs/NUMERICAL_PARITY.md) čuva nalaze
izvornog Python modela: bez `.se1` datoteka prelazio je na Moshier, a za neka
rođenja 31. dana solarni povratak nije bio pravilno omeđen. Nova aplikacija
ugrađuje Swiss podatke, odbija tihi fallback i čuva sekunde te stvarnu zonu
rođenja. Aktualne PL9 konvencije, uključujući ispravljenu Hudda tablicu i
formule postojećih sahama, opisane su u
[referentnoj usporedbi](docs/PARASHARA_REFERENCE.md); stare konvencije ostaju
samo u zasebnim regresijskim API-jima jezgre.

Efemeridne datoteke pokrivaju 1800–2399; godišnji izbor završava 2398 jer treba
i sljedeći povratak. Za zahtjev čiji stvarni povratak izlazi iz dostupnih
podataka prikazuje se pogreška. Izlazak/zalazak na polarnim lokacijama može biti
nedostupan; takva Gulika vrijednost nije izmišljena.

## Licenca i status distribucije

Swiss Ephemeris traži **AGPL ili Professional License** prije distribucije.
Licencni izbor za cijelu aplikaciju nije donesen i profesionalni ugovor nije
pribavljen. Projekt nije objavljen na App Storeu. Detalji, izvorni pravni tekstovi
i porijeklo podataka su u [licencnoj bilješci](docs/SWISS_EPHEMERIS_LICENSE.md).

[Odabir gradova, novi tranziti i Ashtakavarga](docs/CITIES_TRANSITS_ASHTAKAVARGA.md).

[Dokaz i ograničenja Xcode provjera](docs/XCODE_VALIDATION.md).


[PL9 prikazi yoga i aspekata te čitljivije sučelje](docs/PL9_REPORTS_ACCESSIBILITY.md).

[Snaga planeta: mjere, usporedba s PL9 i ograničenja natalne Shadbale](docs/PLANETARY_STRENGTH.md).

[Numerička provjera osam novih PL9 izvještaja](docs/PL9_UPLOADED_REPORT_AUDIT.md).

[Provjera natalnog Shadbala izvještaja i SB omjera](docs/PL9_SHADBALA_AUDIT.md).

[Nativni SB izračun, prikaz i preostale PL9 razlike](docs/SHADBALA_NATIVE.md).

[Literatura i izvori provjere PL9 formula](docs/PL9_LITERATURE.md).

[Ispravak Masa Pravesha: svih 12 vladara odgovara PL9 izvještaju](docs/MASA_LORD_PL9_FIX.md).

[Ispravak postojećih 20 sahama, geometrije i vremena bez dodavanja novih](docs/SAHAMS_EXISTING_CORRECTION.md).

[Tajika: osam podržanih obitelji i tri provjerena godišnja izvještaja](docs/PL9_TAJIKA_NOVEMBER_FIX.md).

[Povijesni audit svih 16 Tajika yoga i preostale razlike](docs/TAJIKA_ALL16_AUDIT.md).
