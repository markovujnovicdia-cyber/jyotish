# Provjera trenutačnog izračuna sahama — 10.12.2026.

## Zaključak

Trenutačni aplikacijski tok računa 75 klasičnih sahama prema odabranom čitanju Balabhadrine **Hāyanaratne**. To nije isto što i potpuno brojčano podudaranje s PL9: u dostavljenom godišnjem izvještaju za 2026.–2027. **33 od 36 usporedivih stavki** podudaraju se unutar 1″. Razlikuju se Gaurava, Mitra i Roga. U dvama dodatnim noćnim primjerima razlikuje se i Putra/Suta.

Pregledom je pronađena i ispravljena zasebna programska pogreška: procjena simbolike koristila je nepotpun drugi popis umjesto kataloga. Ghata je zbog toga mogla dobiti povoljnu kvalitetu kada je njezina manifestacija podržana. Procjena sada koristi jedinu klasifikaciju iz `SahamaCatalog`, uključujući njegove alternativne zapise naziva. Položaji sahama ovim ispravkom nisu promijenjeni.

## Stvarni aplikacijski rezultat prema dostavljenom PL9 izvještaju

Ulaz: Marko, 26.12.1976. 11:55, Europe/Zagreb; 45°27′ N, 16°22′ E. Godišnji povratak: 2026. Profil efemerida i vremena: `parasharaLight2000`, Lahiri, srednji čvorovi. Usporedba poziva `NativeCalculations.calculate` za `.masa`, zatim čita **`annualSahamas.rows`**, dakle upravo novi popis koji koristi aplikacija.

| Sahama | PL9 | Trenutačna aplikacija | Razlog razlike |
|---|---|---|---|
| Gaurava | Strijelac 17°16′06″ | Jarac 17°16′06″ | Odabrana klasična formula i usmjereni luk daju dodatnih 30° |
| Mitra | Škorpion 29°38′03″ | Lav 24°14′38″ | Klasična formula koristi Guru-sahamu; postojeći PL9 profil koristi planet Jupiter |
| Roga | Rak 29°43′46″ | Ovan 28°02′59″ | Klasična formula koristi `2 × lagna − Mjesec`; PL9 koristi `Saturn − Mjesec` s dnevnim/noćnim pravilom |

Najveća pogreška među 33 podudarne stavke iznosi **0,862″**. U izvještaju postoji ukupno 37 redaka. **Apamrityu** nema odgovarajuću stavku među postojećih 75 te nije uračunata u nazivnik i nije zamijenjena drugom sahamom.

Pri usporedbi su povezani ekvivalentni nazivi: Yasha→Yashas, Samartha→Samarthata, Putra→Suta, Jeeva→Jivita, Sastra→Shastra, Paradara→Anyadara, Vanik→Vanij, Sraddha→Shraddha, Satru→Ripu, Jalapathana→Jalapatha, Prasava→Prasuti i Labha→Prapti. Jalapathana znači vodeno putovanje; nije Paniyapatana.

## Neovisni dnevni i noćni primjeri

`PL9SahamsDayNight.json` čuva ispisane položaje i rezultate iz tri dodatna PL9 primjera, s navedenim izvorom i kontrolnim sažecima. Za ovaj pregled iste položaje dobiva novi `SahamaCalculator` koji koristi aplikacija. Budžet je 3″ zbog zaokruženih ulaznih položaja.

| Primjer | Dan/noć | Podudaranje | Razlike |
|---|---|---|---|
| ref-0003 | Dan | 15/17 | Mitra, Roga |
| ref-0004 | Noć | 14/17 | Mitra, Putra, Roga |
| ref-0006 | Noć | 14/17 | Mitra, Putra, Roga |

Putra/Suta u odabranom klasičnom čitanju zadržava dnevni redoslijed i noću, dok ga PL9 obrće. Ovi primjeri ne sadrže Gauravu niti kućne sredine pa ne mogu potvrditi njihovo ponašanje. Prolaz postojećih testova starog API-ja s 20 PL9 sahama nije dokaz podudarnosti novog aplikacijskog popisa sa 75.

## Provjera svih 75 formula prema primarnom tekstu

Pregledani su operandi, referentni položaji, dan/noć, posebni uvjeti i ovisnosti svih 75 zapisa u `SahamaCalculator.canonicalFormulas`:

- Punya i opća korekcija: Hāyanaratna 4.2, str. 357–371.
- Guru–Mrityu: 4.3, str. 373–379.
- Paradesa–Ashva: 4.3, str. 379–385.
- Bharya–Satya: 4.3, str. 385–387.

Za valjane ulazne karte nije pronađena dodatna pogreška formule u odnosu na **odabrano tekstualno čitanje**. Ovo ne izjednačava različite tradicije niti dokazuje da PL9 koristi iste formule. Samarthata s Marsom kao lagnešom slijedi Balabhadrin izričiti komentar na str. 375; Pitrivya slijedi sanskrt, koji se razlikuje od smjera oduzimanja u engleskom prijevodu. Za Gamagamu noćni obrat proizlazi iz konteksta `tathaiva`; Ushtra koristi odabrani početak Jarca, 270°. To su postojeće odluke jedinstvenog računskog toka, a ne dodatni korisnički izbori.

Izvor: Balabhadra, *The Jewel of Annual Astrology*, prijevod Martin Gansten, Brill 2020; PDF SHA-256 `3ca9e7ca00ca4651a0c281a4a18cd2db4abdbfaae7f2533ce38d9bae43c3d4a6`.

## Povezivanje i procjena

Natalni, godišnji i mjesečni konteksti zadržavaju isti profil vremena, koordinata i čvorova. Mjesečne sahame koriste godišnjeg vladara i odgovarajućeg mjesečnog vladara Munthe. Natalna osnova povezuje se po ID-ju sahame. Godišnje sahame u mjesečnim kartama zadržavaju godišnji položaj i ponovno računaju kontakte s mjesečnim planetima. U ovom povezivanju nije pronađena dodatna pouzdana greška.

Heliakalna vidljivost, podaci o spaljenosti i neovisno potvrđena posebna Ithasala nisu potpuno popunjeni u svim kontekstima; uvjeti koji ih trebaju ostaju zasebno nepoznati u internom tragu. Izračunata procjena zato nije dokaz potpune provjere svih pravila prema PL9. Ta se ograničenja ne pretvaraju u lažne negativne uvjete.

## Provedene provjere

- `bash scripts/test-core.sh`: **325 testova, 0 pogrešaka**, uključujući nove regresije za podržanu/ograničenu Ghatu, neutralne i kontekstualne sahame te kataloške aliase.
- Aktualni izvorni kod `EphemerisClient.swift` i `AstroMath.swift` povezan je s ponovno izgrađenim `JyotishCore` i pokrenut za Markovu natalnu kartu te godine 2025., 2026. i 2027.
- Ukupno **5700 redaka**: natalnih 75; za svaku od triju godina godišnjih 75, mjesečnih 12 × 75 i godišnjih u mjesečnim kartama 12 × 75. Provjereni su identiteti svih 75 stavki, konačni brojčani položaji i snage, dovršene procjene, sačuvani aspekti i izostanak računskih pogrešaka. Tehnički indeks, kada postoji, mora biti konačan broj; stvarni sukob pokazatelja nije prisilno pretvoren u broj.
- Provjereno je i 900 mjesečnih aktivacija po godini. Ove provjere cjelovitosti nisu vanjska potvrda pojedinačnih mjesečnih vrijednosti prema PL9.
- Numeričke pojedinosti svih usporedbi nalaze se u [SAHAMA_CURRENT_AUDIT_2026-12-10.json](SAHAMA_CURRENT_AUDIT_2026-12-10.json).

Provjera matematike provedena je na Linuxu. Zasebna izgradnja macOS/iOS sučelja nije provedena; oba koriste ovaj zajednički računarski modul. Stariji `SAHAMA_ANALYSIS_AUDIT.json` prikazuje povijesni pregled prije uklanjanja izvedenih sahama i ne opisuje današnji opseg.
