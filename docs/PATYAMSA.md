# Pātyāṃśa u Varši i Māsi

U godišnjoj karti raspored traje od jednog solarnog povratka do drugog. U mjesečnoj karti traje od jednog Sunčeva ulaska do sljedećeg, nakon pomaka od 30°. Dvanaesta Māsa završava točno na početku sljedeće Varše.

Prva Māsa koristi istu kartu kao Varša. Redoslijed i udjeli su jednaki, dok se datumi završetka pojedinih daša razlikuju. Od druge Māse svaka nova karta određuje svoj raspored. Prikaz Rāśi ili Bhāva Chalit i odabir vremenske zone ne mijenjaju izračunate trenutke.

## Od položaja do trajanja

1. Uzmi položaj Lagne i sedam planeta od Sunca do Saturna unutar njihovih znakova, od 0° do manje od 30°. Rāhu i Ketu ne ulaze u izračun.
2. Poredaj položaje po rastućim stupnjevima bez zaokruživanja. Od svakog oduzmi najbližu strogo manju vrijednost. Za prvi položaj oduzima se 0°.
3. Podijeli razliku zbrojem svih razlika. Pomnoži taj udio stvarnim trajanjem godine ili mjeseca. Aplikacija koristi proteklo vrijeme u sekundama i prikazuje datume u odabranoj zoni.
4. Za podrazdoblja zadrži iste udjele. Počni vladarom glavnog razdoblja i nastavi redom. Poslije zadnjeg slijedi prvi. Početni trenutak pripada novom razdoblju.

Ako Merkur ima 3°, Venera 5°, a zbroj razlika svih osam položaja iznosi 25°, Veneri pripada (5 − 3) / 25 = 8 %. U primjeru s mjesecom od 30 dana to je 2,4 dana. U aplikaciji stvarni solarni mjesec može biti dulji ili kraći.

## Izbori i granični slučajevi

- Za oba prikaza koristi se varijanta s razlikama stupnjeva. U tekstu postoje i druge metode. Inačica s izravnim udjelima stupnjeva i nekadašnji izračun Mudda nisu opcije u sučelju.
- Dva jednaka stupnja dobivaju jednaku razliku do prethodnoga manjeg stupnja. Kod točnog izjednačenja prednost ima veća Pañcavargīya bala, zatim sporije apsolutno gibanje. Za Lagnu aplikacija uzima snagu i brzinu njezina vladara. Ako su i dalje jednaki, koristi se redoslijed Lagna, Sunce, Mjesec, Mars, Merkur, Jupiter, Venera, Saturn. To je programska aproksimacija jer se zasebna snaga Lagne i redoslijed izlaženja prema Suncu ovdje ne računaju.
- Točnih 0° na početku daje udio nula. Takav se redak izostavlja. Ako je svih osam položaja na točno 0°, izračun prijavljuje nevaljan raspon.

## Izvori i kontrole

Balabhadra, *Hāyanaratna*, kritičko izdanje i prijevod Martina Ganstena (2020).

- [7.1](https://www.wisdomlib.org/hinduism/book/hayanaratna-the-jewel-of-annual-astrology/d/doc1500965.html) donosi postupak iz Varṣatantre 17.1–4, pravilo za jednake stupnjeve i mjesečnu prilagodbu iz Tājikamuktāvali-ṭippaṇī 3.14–15.
- [7.8](https://www.wisdomlib.org/hinduism/book/hayanaratna-the-jewel-of-annual-astrology/d/doc1500980.html) opisuje podrazdoblja. Test primjenjuje formulu i ispravak iz bilješke 2.
- [8.7](https://www.wisdomlib.org/hinduism/book/hayanaratna-the-jewel-of-annual-astrology/d/doc1500999.html) objašnjava prilagodbu trajanju mjeseca.
- [Testovi izračuna](../Packages/JyotishCore/Tests/JyotishCoreTests/PatyamsaTests.swift) uključuju primjer iz 7.1, početak i kraj razdoblja te svih dvanaest mjeseci. [Testovi aplikacije](../JyotishTests/NativeCalculationTests.swift) provjeravaju isti redoslijed Varše i prve Māse na stvarnim efemeridama.
