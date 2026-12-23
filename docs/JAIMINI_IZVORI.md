# Jaimini u aplikaciji Jyotish

## Provjerena izdanja

Izvorne poveznice na [treće izdanje prijevoda B. Suryanaraina Raoa iz 1949.](https://www.ebharatisampat.in/pdfs/ebharati-pdf-1619416068Jaimini-Sutras-Suryanarain-Rao-1949.pdf), [Santhanamov prvi svezak](https://storage.yandexcloud.net/j108/library/hr6fkynz/Maharishi_Parashara_-_Brihat_Parasara_Hora_Sastra_%28Vol._1%29.pdf#page=312) i [dodatni tekst BPHS-a](https://www.astrosumitbajaj.com/wp-content/uploads/2020/04/Brihat-Parasara-Hora-Shastra.pdf) vratile su HTTP 403. Pravila i bilješke provjereni su u sljedećim dostupnim primjercima.

- **Rao** — B. Suryanarain Rao, *Jaiminisutras*, peto izdanje, IBH Prakashana, Bangalore, uredio i dopunio B. V. Raman. [Prijepis prijevoda i bilježaka](https://github.com/arpitsingh40/SweetAstro/blob/c2516670f93de2a8b785c6f5fcd8fa4b7239c72a/data/library/sources/jaimini_sutras.txt) sadrži pogreške optičkog prepoznavanja. Brojevi sūtri i stranice ovdje prate prvu pādu prvog poglavlja toga izdanja. Istovjetnost prijepisa s trećim izdanjem nije provjerena.
- **BPHS** — *Bṛhat Parāśara Horā Śāstra*, sv. I, prijevod, komentar i redakcija R. Santhanama, Ranjan Publications, New Delhi. [Snimka knjige](https://raw.githubusercontent.com/shivchro-blip/FinAstro2027/a5edf5d3402faf83c02a539a1601e3da56be9046/Reference_materials/Others/BPHS/BPHS%20-%201%20RSanthanam.pdf#page=311) potvrđuje numeraciju, tablice i primjere. Ovdje su navedene tiskane stranice. Primjerice, tiskane str. 313–314 odgovaraju stranicama 312–313 u PDF-u. Za usporedbu poglavlja 3, 6, 8, 27, 31 i 32 poslužio je i [engleski prijepis](https://raw.githubusercontent.com/shivchro-blip/FinAstro2027/a5edf5d3402faf83c02a539a1601e3da56be9046/Reference_materials/Others/BPHS/BPHS.HTM). U njemu nedostaje dio komentara uz 31. poglavlje.

## Karake i aspekti znakova

| Pravilo | Mjesto u izvoru | Odabrano čitanje u aplikaciji |
|---|---|---|
| Sedam čara karaka | Rao I.1.11–19, str. 13–23. Usporedba s BPHS 32.1–8 i 13–17, str. 316–319. | Sunce, Mjesec, Mars, Merkur, Jupiter, Veneru i Saturn poredamo silazno prema stupnju u znaku. Tim se redom dodjeljuju AK, AmK, BK, MK, PK, GK i DK. MK i PK ostaju zasebne. Izabrana je mogućnost sa sedam planeta iz I.1.11 i redoslijed iz I.1.13–18. Santhanamov primjer na str. 319 koristi osam uloga. |
| Stupanj i jednakost | Rao I.1.11, posebno primjer na str. 17. BPHS 32.3–8, str. 317. | Dužina u rasponu [0°, 360°) daje ostatak pri dijeljenju s 30°. Usporedba čuva punu preciznost bez korekcije za retrogradnost. Potpuna jednakost daje zajednički rang. Prema specifikaciji aplikacije uloge unutar te skupine ostaju nerazriješene, bez popunjavanja Rahuom. Nedostaje li ijedan od sedam položaja, nema poretka. |
| Kuća, dispozitor i D9 | BPHS 4.6–24, str. 50–53 i 6.12, tablica na str. 72. [Postojeći izračun vargi](../Packages/JyotishCore/Sources/JyotishCore/Natal.swift). | Znak lagne je prva kuća, a dispozitor je vladar znaka planeta u D1. Devet odsječaka od 3°20′ počinje od istog znaka za pokretne, od devetog za fiksne i od petog za dvojne. Traži se znak u D9 istog planeta koji je dobio ulogu u D1. |
| Rāśi dṛṣṭi | Rao I.1.2–4, str. 2–6. BPHS 8.1–3, tablica za svih 12 znakova na str. 106. | Pokretni i fiksni znakovi međusobno se aspektiraju osim susjednog para. Dvojni znak aspektira ostala tri dvojna. Prikazuju se znakovi i njihovi planeti. Stupnjevi i orbisi nisu dio ove provjere. |

## Argale i virodhargale

1. **Polazište.** BPHS 31.2–9 i bilješka na str. 312 traže da se oba položaja broje od iste kuće ili planeta. U aplikaciji je početni znak D1 položaj 1. Za karaku je to znak njezina planeta. Na primjer, DK i sedma kuća ostaju zasebni izbori i kad su u istom znaku.
2. **Smjer.** Rao I.1.10 izdvaja Ketua, a bilješka na str. 12 obuhvaća i Rahua. BPHS na str. 313 od samog Rahua broji unatrag do drugog položaja sa Suncem i Merkurom te do dvanaestog s Marsom. U aplikaciji je znak položaja `n` jednak početnom znaku pomaknutom za `n − 1` mjesta u krugu od 12 znakova. Smjer je obrnut samo za izravno odabranog Rahua ili Ketua. Oba čvora ulaze u popis planeta s obje strane argale neovisno o njihovu izostavljanju iz poretka karaka.
3. **Četiri para.** BPHS 31.2–9, tablica na str. 312 i primjer na str. 313 daju glavne parove 2/12, 4/10, 11/3 i dodatni 5/9. U jednoj rečenici bilješke na str. 312 zamijenjene su uloge 11. i 3. položaja. Primjer na idućoj stranici potvrđuje tablicu s Jupiterom u 11. nasuprot Mjesecu i Rahuu u 3. položaju. Prazna strana argale daje „Nema argale”. Prazna suprotna strana uz postojeću argalu daje „Bez zapreke”.
4. **Četvrtine.** Komentar uz BPHS 31.10, str. 314, navodi dva usmjerena odnosa. Zapreka iz četvrte četvrtine suprotnog znaka djeluje na prvu četvrtinu argale, a zapreka iz treće na drugu. Smjer zapisa od argale prema zapreci je **1 → 4** i **2 → 3**. Za račun su odabrani intervali [0°, 7°30′), [7°30′, 15°), [15°, 22°30′) i [22°30′, 30°). To su četvrtine cijelog znaka.
5. **Brojnost i snaga.** BPHS 31.2–9, str. 312, te Rao I.1.8 i bilješka na str. 12 daju prednost brojnijoj ili dokazano jačoj argali. Aplikacija za brojčanu prednost uspoređuje ukupan broj planeta u dvama znakovima para. Posebno prikazuje koji planeti zadovoljavaju uvjet četvrtina. Svaki se planet broji jednom, čak i kad sudjeluje u više podudarnih kombinacija. U ovim odlomcima nema mjerila za numeričku usporedbu snage pojedinih sudionika. BPHS 27, osobito 27.13 na str. 270–272, opisuje sastavnice Šadbale. Nema upute kojom bi se njihov zbroj pretvorio u mjeru snage argale. Zato se slučaj unaprijed poznate jače argale provjerava na probnim podacima, a iz same natalne karte aplikacija ne pretpostavlja tu prednost.
6. **Pojedinačni ishodi.** Prema bilješci uz 31.10, za planet bez odgovarajuće četvrtine na suprotnoj strani zapreka ne djeluje. Kod jednoznačnog susreta jedan na jedan zapreka djeluje ako nema prednosti argale po brojnosti ili potvrđenoj snazi. Kad više mogućih povezivanja onemogućuje jednoznačnu dodjelu zapreke pojedinom planetu, aplikacija za te članove prikazuje „Ishod neodređen”. To je odluka aplikacije o prikazu granica pravila. Redoslijed imena, daše i Tājika bala ne određuju ishod.
7. **Viparīta argala.** BPHS 31.2–9, str. 312 i komentar uz I.1.6 u izdanju B. Suryanaraina Raoa, str. 10–11, daju prag od najmanje triju malefika u trećem položaju. Provjera je zasebna od para 11/3. Prema osnovnom pravilu BPHS 3.11, str. 27, malefici su Sunce, Mars, Saturn, Rahu, Ketu, padajući Mjesec i Merkur uz malefika. Projekt računa da Mjesec pada ako je usmjereni luk od Sunca do Mjeseca u [180°, 360°), a za Merkur gleda isti znak kao u [postojećem računu](../Packages/JyotishCore/Sources/JyotishCore/ShadbalaTimeStrength.swift). Dodatne iznimke iz komentara na str. 27–28 za Mjesec uz benefika ili Merkura nisu dio tog odabira.
8. **Vrijeme.** BPHS 31.2–9 na str. 312 povezuje razdoblje s planetom ili znakom. Aplikacija prema specifikaciji uzima prve tri razine [natalne Vimšottari daše](../Packages/JyotishCore/Sources/JyotishCore/Dasha.swift) i označava sva podudaranja s planetom. Promjena datuma ne mijenja natalni poredak, brojnost ni zaključak o zapreci. Status opisuje odnos položaja u karti, bez prognoze događaja.

## Kako se provjeravaju pravila

Brojnost se uspoređuje za cijele dvije strane para. Uz brojeve svih planeta zasebno se prikazuje koliko različitih mogućih zapreka zadovoljava pravilo četvrtina. Primjerice, ako dvije argale iz prve četvrtine imaju zajedničku zapreku u četvrtoj, a drugi je planet suprotne strane u prvoj, omjer je 2 prema 2. Kvalificira se samo jedna zapreka. Dodjela nije jednoznačna, pa oba člana imaju neodređen ishod. U testu jače argale prednost je zadana kao pretpostavka. U stvarnoj karti iz samih položaja nema dovoljno podataka da se takva prednost potvrdi.

[Jedinični testovi JaiminiTests](../Packages/JyotishCore/Tests/JyotishCoreTests/JaiminiTests.swift) koriste izravne anonimne položaje, bez čitanja baze osoba.

| Pravilo | Test |
|---|---|
| Sedam uloga, dispozitori, D9 i natalne kuće | `testSevenKarakaRolesHousesAndNavamsha` |
| Puna preciznost, zajednički rang i nepotpuni podaci | `testFullPrecisionTieAndMissingData` |
| Granice znakova, četvrtina i svih 108 navamši | `testEverySignQuarterAndNavamshaBoundary` |
| Uzajamnost aspekata svih znakova i njihovi planeti | `testRashiDrishtiAcrossAllSigns` |
| Četiri para, sedma kuća, DK i AK | `testSeventhHouseFourUnopposedPairs`, `testDarakarakaAndAtmakarakaShareSagittarius` |
| Čvorovi i svih 288 kombinacija polazišta, položaja i smjera | `testOnlyNodeOriginsReverseCounting` |
| Usmjerene četvrtine, brojnost, uvjet snage i dijeljene zapreke | `testSixteenDirectedQuarterCombinations`, `testNumberAndStrengthAndAmbiguousObstructions` |
| Dva i tri malefika, Mjesec, Merkur i čvorovi | `testViparitaThirdIsIndependentOfRegularPair`, `testMaleficsNodesWaningMoonAndMercuryAssociation` |
| Sve tri razine Vimšottarija i promjena datuma | `testPeriodBadgesDoNotChangeGeometryOrOutcomes` |

[Integracijski testovi](../JyotishTests/NativeCalculationTests.swift) uspoređuju razine s prikazom Daše, mijenjaju osobu tijekom izračuna, provjeravaju kraj podržanog raspona i učitavaju probni izvoz u izdvojenoj pohrani. [Kontrolna karta](../Packages/JyotishCore/Tests/JyotishCoreTests/ContinuityTests.swift) čuva rezultate revizije `67fd40b`. [Testovi sučelja](../JyotishUITests/OfflineFlowTests.swift) provjeravaju navigaciju, prikaz velikih slova i povratak na odabrano polazište. Snimke zaslona s probnom osobom pohranjuju se kao privici u rezultatu `JyotishUITests.xcresult`.
