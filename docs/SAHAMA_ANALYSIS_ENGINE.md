# Sahama Analysis Engine — izvještaj nadogradnje

Datum: 5. 12. 2026. Aplikacije za iPhone i Mac Catalyst koriste istu lokalnu
računsku jezgru. Nadogradnja radi bez interneta ili AI servisa.

Naknadna prilagodba prikaza: literatura i citati više se ne prikazuju uz
sahame; izvorni metapodaci ostaju u jezgri. Mjesečevi tranziti prikazuju
se samo kada je Mjesec vladar odabrane sahame. To zamjenjuje prethodni
uvjet podudaranja unutar 24 sata; pretraga ostaje u odabranom razdoblju.
Podržavajuća i ograničavajuća pravila, pripadajući brojači i doprinosi
indeksu te apliciranje/separiranje više se ne prikazuju. Svi ti podaci
i njihov doprinos proračunu ostaju u jezgri. Mac detalji široki su najviše 640 točaka i ograničeni
stvarnim prostorom prozora; duge vrijednosti prelamaju se uz zadržanu
veličinu teksta. Nakon tih izmjena prolazi **271 test u Debugu**, uključujući
šest provjera prikaza prema vladaru sahame. Appleov vizualni prikaz ovdje nije
izvršen. Brojevi Debug/Release u nastavku opisuju prvotno izdanje jezgre.

## Jedan određeni izračun

Aplikacija koristi **jednu Balabhadrinu metodu**. Nema izbora autora,
varijanti formule ili orbisa. Efemeride, Lahiri ayanamsha, srednji čvorovi,
PL9 vremenski profil, postojeći izračuni povrataka i spremljeni podaci rođenja
ostaju sačuvani. Postojećim korisnicima prikazuje se jednokratna obavijest o
nadogradnji sahama, bez birača modela.

**Svih 75 traženih klasičnih sahama ima izračunatu longitudu.** Dodatno se
računa 300 obiteljskih izvedenih sahama (75 za oca, majku, braću i suprugu)
i zadržana Labha: ukupno **376 zasebnih identiteta po karti**. Labha i
Prapti nisu spojene iako imaju istu formulu. Broj 300 označuje primjene
općeg pravila izvođenja, ne 300 zasebnih naziva izričito nabrojenih u knjizi.

Naziv i jedna hrvatska riječ nalaze se u istom stupcu, primjerice
**Punya – Sreća**, **Vivaha – Brak**, **Preeti – Ljubav**. Značenje nema
zaseban stupac. Jednako pravilo vrijedi za izvedene nazive.

Mandi je uklonjen iz aktivnih Swift izračuna, rezultata i prikaza. Gulika
ostaje izračunata sezonskom metodom. Izvorni Python arhiv i povijesni
referentni PDF/JSON podaci nisu prepravljani.

## Brojevi i izvori

- 75 klasičnih formula implementirano je brojčano; 73 imaju potvrđeno
  odabrano čitanje, a dvije slijede izričito zabilježenu tekstualnu odluku.
- 300 izvedenih primjena pravila Tājikamuktāvali 33–34; Labha zadržana
  kao postojeći dodatni identitet.
- 56 klasičnih identiteta dodano je uz prethodnih 19 podudarnih klasičnih
  identiteta; prethodni dvadeseti naziv bio je Labha.
- 70 različitih identifikatora pravila snage i procjene pojavljuje se u
  aplikacijskom prolazu. Njihovi uvjeti, prioriteti, izvori i brojčane vrijednosti
  putuju uz rezultat. Broj ne uključuje geometrijske formule i pomoćne uvjete.

Primarni izvor je Balabhadrina **Hāyanaratna**, kritičko izdanje i prijevod
Martina Ganstena, Brill 2020. Pregledani su stvarni tekst i stranice knjige:

| Područje | Odjeljak i tiskane stranice |
|---|---|
| Numerička snaga aspekta | 2.3, str. 171–179; odabrana Tūkina metoda koju Balabhadra preporučuje, s navedenom Samarasiṃhinom korekcijom sekstila |
| Dostojanstva | 2.5, str. 185–197, uz postojeće zasebne Panchavargiya/Harsha podatke |
| Planetarne yoge | 3, str. 251–353 |
| Svih 75 naziva | 4.1, str. 355–357 |
| Punya i korekcija luka | 4.2, str. 357–371 |
| Ostale formule | 4.3, str. 373–387 |
| Ascenzije i kritičke napomene | 4.4, str. 387–391 |
| Izvedene sahame | 4.5, str. 391–395 |
| Pravila procjene | 4.6, str. 395–417 |
| Kisima, Yadava i značenja | 4.7, str. 418–421 |

Samarasiṃha, Nīlakaṇṭha/Saṃjñātantra, Tājikamuktāvali, Yādava i Romaka
navode se s autorom i stihovima koje citira Hāyanaratna. Ne tvrdi se da su
pregledana neovisna potpuna izdanja svakoga izgubljenog ili citiranog djela.
Podaci skena, SHA-256 i poveznice nalaze se u
[provjeri klasičnih izvora](TAJIKA_KLASICNI_IZVORI.md).

## Matematičke promjene i odluke

U novom se sustavu noćna zamjena primjenjuje pojedinačno, prema formuli.
Longitude su normalizirane u [0°, 360°). Balabhadrino pravilo dodatnog znaka
provjerava usmjereni luk s uključenim krajevima. Stara PL9 granica isključuje
završetak; oba pravila ostaju odvojena u regresijskim API-jima, bez birača u
aplikaciji.

| Formula ili uvjet | Odabrano ponašanje |
|---|---|
| Mitra | Guru − Punya + Venera, prema Saṃjñātantri 3.7; stari PL9 API koristi Jupiter − Punya + Venera. |
| Roga | Lagna − Mjesec + Lagna, u obje sekte; stari PL9 API koristi Saturn/Mjesec uz noćnu zamjenu. |
| Suta / Putra | Jupiter − Mjesec + Lagna bez univerzalne noćne zamjene. |
| Samarthata | Posebna grana kada je Mars lagneša slijedi Balabhadrin komentar, str. 375. |
| Pitrivya | Sunce − Saturn po sanskrtskom stihu Tājikamuktāvali 30, uz noćnu zamjenu. Obrnuti redoslijed u engleskom prijevodu, str. 387, zabilježen je uz izvor. |
| Gamagama | Jedno kontekstualno čitanje tathaiva: Sunce − Saturn danju, obrnuto noću. |
| Ushtra | Jedan odabrani početak Jarca, 270°, prema referentnoj točki stiha. U bilješci 33 postoji i drugo čitanje; nije ponuđeno kao drugi model. |
| Izvedene sahame | Relativna kuća postaje lagna; rotiraju se i kućni operandi. |

Metapodaci za Gamagamu i Ushtru čuvaju tekstualnu odluku. Brojčani rezultat
i uvjetna primjena kriterija izračunavaju se jednako reproducibilno kao za
ostale retke; `strictManifestation` ih izostavlja iz užeg potvrđenog klasičnog
podskupa. Nije izmišljena druga formula ili skriveni korektiv za određenu osobu.
U sučelju nema oznake „nije verificirano”, izbora varijanti ili dugih napomena.

[Strojno čitljiva provjera](SAHAMA_ANALYSIS_AUDIT.json) uspoređuje starih 20
PL9 vrijednosti s novom Balabhadrinom metodom za godišnju kartu 2026. U tom
konkretnom dnevnom primjeru razlikuju se Mitra i Roga; ostalih 18 vrijednosti
jednako je. To nije tvrdnja o jednakosti svih noćnih formula. Stari PL9 API
zadržava prethodne rezultate; nova metoda nije predstavljena kao potpuno
podudaranje svih 75 sahama s PL9.

## Analiza, vrijeme i prikaz

Natalna, godišnja, mjesečna i godišnja sahama unutar mjesečne karte imaju
odvojene zapise. Mjesečni kontekst zadržava stvarnog vladara godine; ne
zamjenjuje ga mjesečnim vladarom. Svih 12 mjeseci ima aktivacije za svaki
identitet. Neizračunata natalna karta ne proglašava se slabom.

Snaga vladara, podrška simbolici i kvaliteta zasebni su podaci. Složeni
uvjeti AND/OR, posebna pravila, poništenja i konflikti ostaju u tragu.
Ponavljena karakteristika ne dobiva više glasova u tehničkom indeksu.
Indeks 0–100 mjeri ispunjenost odabranih kriterija; nije klasična ponderirana
formula ili statistička vjerojatnost događaja.

Planet ima vlastiti orbis; sahama nema izmišljeni planetarni orbis. Stvarna
brzina služi geometrijskom apliciranju, separiranju i stacionarnosti prema
fiksnoj točki, bez automatskog proglašavanja planetarne Ithasale.

Kisima koristi jednu pretvorbu u solarne dane i kose ascenzije po dijelovima
znakova. Yadavina metoda nalazi ulazak Sunca u izračunati znak, ne u proizvoljno
zamjenski stupanj. Glavni datum u tablici uzima Yadavinu metodu. Mudda je
zasebno povezivanje s postojećim periodima. Egzaktni tranziti dopunski su
geometrijski pregled, s ponavljanjima zbog retrogradnosti; ne mijenjaju
klasičnu snagu. Podržano je šest vrsta ciljeva i opcionalni čvorovi.

iPhone koristi kompaktne retke, Mac vodoravnu tablicu i prilagodljiv prozor.
Sortiranje pokriva naziv, vladara, kuću, longitudu, snagu, manifestaciju i datum;
filtri pokrivaju znak, vladara, kategoriju i procjenu. Detalji imaju formule,
činjenice, aspekte, aktivne yoge, trag pravila, vrijeme, periode, tranzite,
mjesece i izvore. Nema generativnih astroloških interpretacija.

## Granice klasičnih tvrdnji

Katalog yoga sadrži svih 16 obitelji. Za jednoznačne sadašnje uvjete postoje
pozitivni dokazi i izvorni primjeri Nakate i Yamaye. Nije proglašena potpuna
računalna potvrda Gairikambule, Duphali-Kutte, Tambire i Kutthe. Širi nedokazani
uvjet ne vraća automatski false. Khallasara čuva Balabhadrino imenovano čitanje.
Postojeći PL9 popisi yoga i aspekata nisu zamijenjeni tim novim tvrdnjama.

Poglavlje 4.4 ima kritički sporne postupke miješanih ascenzija, pa nije dodana
izmišljena korekcija longitude. Izvorno nepotpuna formula Munthae i sporne
zasebne planetarne/kućne sahame iz 4.5 nisu pretvorene u lažne numeričke retke;
implementirano je dokumentirano obiteljsko izvođenje. Helijakalna vidljivost
ne izvodi se samo iz odsutnosti spaljenosti. Bez potvrđenih ulaza ta se
pravila ne pretvaraju u pozitivnu ili negativnu tvrdnju. Na polarnim širinama
nepostojeća kosa ascenzija nije zamijenjena nulom.

Zahtjev za brojčanim rezultatom svake od 75 sahama ispunjen je u provjerenim
potpunim kartama. To nije matematička mogućnost stvaranja nedostajuće
helijakalne opservacije ili koordinate koja se na polarnom krugu ne definira.

## Testovi i build

- **265 XCTest testova, 0 pogrešaka, Debug i Release.** Od toga 49 novih
  testova; izvornih 216 nastavlja prolaziti uz uklanjanje zahtjeva za Mandi.
- Računski primjeri iz knjige: Punya dan/noć, posebni vladari, izvorni
  primjeri Nakate i Yamaye, Tūkini numerički koeficijenti.
- Provjereni su prelazak 0°, dodatni znak, ovisnosti, noćne iznimke, pravi
  predznak brzine, stacionarne točke, tri ponovljena prijelaza, granice
  orbisa, širine/polarna geometrija, sukobi i nedostajući natalni podaci.
- Aplikacijski most: 75 klasičnih i 301 dodatni redak po karti; natalna,
  godišnja, 12 mjesečnih i jedna polarna natalna karta: **5640 brojčanih
  redaka**, **4512 godišnjih točaka u mjesečnim kartama** i **4512 aktivacija**.
- Sve mjesečne sahame imaju šest odvojenih domena tranzitnih ciljeva.
  Stvarni Swiss primjer s čvorovima, 35 dana: 16 korijena; najveće
  odstupanje manje od 5e−9°.
- Sačuvane PL9 provjere: 24/24 prisutnosti, 54/54 ispisana para i 36
  neovisno preračunatih mjesečnih izvještaja za 2025.–2027.
- Stvarna jezgra C/Swift kompajlirana je na Linuxu. Računski most i izvor
  hostanih native testova tipovno su provjereni. SwiftUI sintaksa i Xcode
  struktura prolaze provjeru (64 objekta, tri targeta).
- `validate-ios.sh` i `validate-mac.sh` pokrenuti su; stali su na provjeri
  preduvjeta: ovo okruženje nema macOS, Xcode ni Apple SDK. Nije zabilježen
  uspješan Apple build, simulator, Catalyst prikaz ili `.xcresult`.

Ponovljivi testovi jezgre i Appleovi postupci ostaju u `scripts/`.
Nove provjere računske integracije uključene su i u
`JyotishTests/NativeCalculationTests.swift` za izvršavanje u Xcode test hostu.

## Dodani klasični identiteti (56)

Guru, Mahatmya, Asha, Samarthata, Gaurava, Jivita, Jala, Manmatha, Kali, Kshama, Bandaka, Mrityu, Anyadara, Anyakarma, Vanij, Karyasiddhi, Prasuti, Santapa, Bala, Deha, Jadya, Paniyapatana, Ripu, Shaurya, Upaya, Daridra, Guruta, Jalapatha, Bandhana, Duhitri, Ashva, Bharya, Bandhamoksha, Duhkha, Pitrivya, Klesha, Gamagama, Gaja, Sanmati, Ghata, Ushtra, Chatushpada, Vyasana, Krishi, Drishti, Akhetaka, Bhritya, Anga, Prapti, Nidhi, Jnati, Rina, Buddhi, Garbha, Dhairya, Satya.

## Svih 75 naziva s jednom hrvatskom riječju

| Naziv |
|---|
| Punya – Sreća |
| Guru – Učitelj |
| Vidya – Znanje |
| Yashas – Ugled |
| Mitra – Prijateljstvo |
| Mahatmya – Veličina |
| Asha – Nada |
| Samarthata – Snaga |
| Bhratri – Braća |
| Gaurava – Poštovanje |
| Rajya – Vlast |
| Pitri – Otac |
| Matri – Majka |
| Suta – Djeca |
| Jivita – Život |
| Jala – Sjaj |
| Karma – Rad |
| Roga – Bolest |
| Manmatha – Želja |
| Kali – Sukob |
| Kshama – Strpljenje |
| Shastra – Nauk |
| Bandhu – Rodbina |
| Bandaka – Ovisnost |
| Mrityu – Smrt |
| Paradesa – Inozemstvo |
| Artha – Bogatstvo |
| Anyadara – Preljub |
| Anyakarma – Ropstvo |
| Vanij – Trgovina |
| Karyasiddhi – Uspjeh |
| Vivaha – Brak |
| Prasuti – Rođenje |
| Santapa – Tjeskoba |
| Shraddha – Vjera |
| Preeti – Ljubav |
| Bala – Vojska |
| Deha – Tijelo |
| Jadya – Smetenost |
| Vyapara – Poslovanje |
| Paniyapatana – Utapanje |
| Ripu – Neprijatelji |
| Shaurya – Junaštvo |
| Upaya – Sredstva |
| Daridra – Siromaštvo |
| Guruta – Namjesništvo |
| Jalapatha – Plovidba |
| Bandhana – Zatočeništvo |
| Duhitri – Kćeri |
| Ashva – Konji |
| Bharya – Supruga |
| Bandhamoksha – Oslobođenje |
| Duhkha – Patnja |
| Pitrivya – Stric |
| Klesha – Tegobe |
| Gamagama – Putovanje |
| Gaja – Slonovi |
| Sanmati – Razboritost |
| Ghata – Ubijanje |
| Ushtra – Deve |
| Chatushpada – Četveronošci |
| Vyasana – Porok |
| Krishi – Poljodjelstvo |
| Drishti – Vid |
| Akhetaka – Lov |
| Bhritya – Sluge |
| Anga – Tijelo |
| Prapti – Dobitak |
| Nidhi – Blago |
| Jnati – Srodnici |
| Rina – Dugovi |
| Buddhi – Razum |
| Garbha – Trudnoća |
| Dhairya – Mudrost |
| Satya – Istina |

## Izmijenjene i dodane datoteke

- `Jyotish.xcodeproj/project.pbxproj`
- `JyotishTests/NativeCalculationTests.swift`
- `Packages/JyotishCore/Sources/JyotishCore/Ephemeris.swift`
- `Packages/JyotishCore/Sources/JyotishCore/SahamaAnalysisEngine.swift`
- `Packages/JyotishCore/Sources/JyotishCore/SahamaAspectEngine.swift`
- `Packages/JyotishCore/Sources/JyotishCore/SahamaCalculator.swift`
- `Packages/JyotishCore/Sources/JyotishCore/SahamaCatalog.swift`
- `Packages/JyotishCore/Sources/JyotishCore/SahamaManifestationEngine.swift`
- `Packages/JyotishCore/Sources/JyotishCore/SahamaModels.swift`
- `Packages/JyotishCore/Sources/JyotishCore/SahamaStrengthEngine.swift`
- `Packages/JyotishCore/Sources/JyotishCore/SahamaTimingEngine.swift`
- `Packages/JyotishCore/Sources/JyotishCore/SahamaTransitEngine.swift`
- `Packages/JyotishCore/Sources/JyotishCore/SahamaYogaEngine.swift`
- `Packages/JyotishCore/Sources/JyotishCore/SpecialPoints.swift`
- `Packages/JyotishCore/Tests/JyotishCoreTests/NatalTests.swift`
- `Packages/JyotishCore/Tests/JyotishCoreTests/PythonParityTests.swift`
- `Packages/JyotishCore/Tests/JyotishCoreTests/SahamaAnalysisIntegrationTests.swift`
- `Packages/JyotishCore/Tests/JyotishCoreTests/SahamaAspectTests.swift`
- `Packages/JyotishCore/Tests/JyotishCoreTests/SahamaCalculatorTests.swift`
- `Packages/JyotishCore/Tests/JyotishCoreTests/SahamaRulesTests.swift`
- `Packages/JyotishCore/Tests/JyotishCoreTests/SahamaTimingTests.swift`
- `Packages/JyotishCore/Tests/JyotishCoreTests/SahamaTransitTests.swift`
- `Packages/JyotishCore/Tests/JyotishCoreTests/SahamaYogaEngineTests.swift`
- `README_START_HERE.md`
- `docs/SAHAMA_ANALYSIS_AUDIT.json`
- `docs/SAHAMA_ANALYSIS_ENGINE.md`
- `docs/SAHAMA_ASPEKTI_IZVOR.md`
- `docs/SAHAMA_RULES.md`
- `docs/SAHAMA_TIMING.md`
- `docs/SAHAMS_EXISTING_CORRECTION.md`
- `iPhoneSwiftUI/ContentView.swift`
- `iPhoneSwiftUI/EphemerisClient.swift`
- `iPhoneSwiftUI/SahamaViews.swift`
