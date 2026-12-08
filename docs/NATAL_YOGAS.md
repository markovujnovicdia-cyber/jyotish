# Sažeti natalni popis i Mac sahame

Zajednički SwiftUI prikaz za Mac i iPhone sada nakon natalne karte prikazuje
aktivne natalne yoge za D1. Svaka obitelj pojavljuje se jednom, s nazivom i
hrvatskim značenjem od dvije do šest riječi. Pojedinačne veze vladara i
formacije ostaju u rezultatu izračuna. Prikaz ne dodaje bodovanje, birač
varijanti, izvore ni duga tumačenja. Odabir druge varge ne mijenja natalni D1
temelj popisa, što je naznačeno u naslovu.

`NatalYoga` prenosi 68 registriranih obitelji iz postojećeg
`OriginalPython/core/yoga_engine`. Ne uključuje 27 neregistriranih prijedloga
iz tog izvora. Uvjeti nastanka, uzajamni i jednosmjerni aspekti, povezanost
vladara, iznimke i poništenja slijede taj modul. Kemadruma se ne prikazuje
kad je poništena; Neecha Bhanga nije automatski označena kao Raja yoga.
Nabhasa računa sedam klasičnih planeta, bez čvorova. Priroda Mjeseca i
Merkura slijedi jednu zadanu konvenciju izvornog natalnog modula.

Ovo je provjera prijenosa postojećeg projektnog izračuna, a ne nova tvrdnja
o podudaranju svih natalnih yoga s PL9 ili o neovisnoj potvrdi svih klasičnih
tumačenja. Astronomski PL9 profil, godišnje Tajika yoge, sahame i SB nisu
promijenjeni ovim dodatkom.

Reproducibilni izvoz:

```sh
.venv/bin/python research/NatalYoga/export_reference.py
bash scripts/test-core.sh
```

Referentni skup sadrži 574 determinističke karte: 250 nasumičnih, 300
rotiranih obrazaca i 24 karte digniteta. Uspoređuje svaku aktivnu obitelj,
skup sudjelujućih planeta i referentnu točku. Pozitivni primjeri pokrivaju
67 obitelji. Izvorno pravilo Sarpa zahtijeva da tri malefika zauzmu sve
četiri kendre, pa pod njegovom zadanom konvencijom nema pozitivan primjer.
To ograničenje ostaje dokumentirano; ne prikazuje se izmišljena formacija.
Fixture bilježi SHA-256 izvornih Python datoteka radi ponovljivosti.

Mac sahame umjesto široke tablice koriste retke prilagođene širini prozora.
Naziv i položaj su u prvom retku, a kuća, vladar, brojčana snaga i
klasifikacija ispod. Od 8. prosinca 2026. sahame su zasebna stavka glavnog
izbornika, s natalnim/godišnjim/mjesečnim popisom, postojećim filtrima i
poretkom te vezanim izborom Mase. Nema otvaranja detalja niti popisa na
dnu stranica karata. Nema vodoravnog listanja ni smanjivanja fonta; cijeli
popis i dalje se može listati okomito. Uži prikaz iPhonea ostaje prilagođen
njegovu ekranu. Izbor mjeseca koristi zajednički datum pregleda, opisan u
[Tithi i zajedničkom razdoblju](TITHI_AND_SHARED_PERIOD.md).

Linux može provjeriti jezgru, stvarni nativni adapter, sintaksu SwiftUI
datoteka i strukturu Xcode projekta. Apple SDK kompilacija i vizualni
pregled na Macu/iPhoneu zahtijevaju Xcode na macOS-u.

Povijesna Debug provjera prvog natalnog dodatka: 289 testova prošlo je bez grešaka, uključujući svih
574 referentnih karata. Izvršavanje stvarnog nativnog adaptera za Markovu
kartu daje 31 formaciju objedinjenu u 13 redaka; tada je katalog imao 376
sahama. Nakon uklanjanja izvedenih sahama 6. 12. 2026. ostaje 75 klasičnih
sahama, sedam SB redaka i Gulika. Provjera sintakse sučelja i statičke
strukture Xcode projekta također prolazi.
