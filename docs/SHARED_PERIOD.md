# Zajednički datum pregleda

Na iPhoneu i Mac Catalystu `ReviewPeriodModel` čuva odabrani trenutak.
Promjena prikaza zadržava datum. Kod promjene osobe datum se po potrebi
pomiče u podržani raspon od rođenja te osobe. Lokalni prikaz koristi
vremensku zonu osobe.

## Solarno razdoblje

`SolarPeriod` određuje solarnu godinu i jedan od 12 solarnih mjeseci.
Godišnje granice su uzastopni povratci Sunca na natalnu dužinu. Svaki
sljedeći ulazak za 30° otvara novi mjesec. Trenutak na granici pripada
novom razdoblju. Izbor godine zadržava broj solarnog mjeseca i pomiče
datum na početak tog mjeseca u odabranoj godini. Odabir mjeseca u Māsi
ili mjesečnim sahamama pomiče isti datum na odgovarajući solarni ulazak.

Sahame su zasebna kartica. Dopuštaju izbor natalnog, godišnjeg ili
mjesečnog prikaza, pretraživanje i filtriranje favorita. Formule i izvori
navedeni su uz stavke kataloga.

## Jaimini

Karake i argale polaze od natalne karte D1. Datum pregleda određuje
samo oznake razina natalne Vimšottari daše. Natalni je dio dostupan i
kada nije moguće odrediti solarnu godinu ili aktivne daše.

## Provjere

[SolarPeriodTests](../Packages/JyotishCore/Tests/JyotishCoreTests/SolarPeriodTests.swift)
uspoređuje granice s `Annual.calculate` i svih 12 datuma s `Annual.masa`.
[ContinuityTests](../Packages/JyotishCore/Tests/JyotishCoreTests/ContinuityTests.swift)
uspoređuje natalne položaje, ukupnu Šadbalu, solarni povratak, Māsu,
Vimšottari i Muddu s rezultatima prije uvođenja Jaiminija.

```sh
bash scripts/test-core.sh
bash scripts/test-app-logic.sh
```
