# Kako čitati Rāśi i Bhāva Chalit

Na natalnoj D1, u Varshaphali i u Māsa Praveši iznad karte odaberi **D1 · Rāśi** ili **Bhāva Chalit**. Prvi put otvara se Rāśi. Aplikacija pamti zadnji odabir za ta tri prikaza. U divizijskim kartama D7, D9, D10 i D12 ostaje dosadašnji prikaz.

U karti Rāśi brojevi označavaju znakove zodijaka, počevši od Ovna kao prvog znaka. U karti Bhāva Chalit brojevi označavaju kuće od prve do dvanaeste. Uz svaki planet možeš usporediti oba položaja.

| Podatak uz planet | Značenje |
|---|---|
| Znak i stupanj | Stvarna sideralna dužina unutar znaka. Ostaje jednaka u oba prikaza. |
| Rāśi | Redni broj znaka brojeći od znaka Lagne kao prvog. |
| Bhāva | Kuća prema stvarnim granicama izračunanima po Śrīpatiju. |
| Oznaka 7/8 | Planet je na granici sedme i osme kuće. Ispod karte navedene su obje kuće. |

Otvori **Granice i središta kuća · Śrīpati** za svih 12 početaka, središta i završetaka. Aplikacija uzima puni položaj planeta prije zaokruživanja prikaza. Ako kuće nije moguće pouzdano odrediti, prikazuje objašnjenje uz Rāśi.

## Primjena u Tājiki

Balabhadra u [Hāyanaratni 1.9](https://www.wisdomlib.org/hinduism/book/hayanaratna-the-jewel-of-annual-astrology/d/doc1500890.html) citira stih 1.28 iz Nīlakaṇṭhine Saṃjñātantre. Kada čitaš učinak planeta smještenog u pojedinoj kući, koristi kuću između granica. Za ostale prosudbe Tājike, primjerice za dostojanstva i međusobne aspekte planeta, koristi njihove izvorne položaje u znakovima. Vidi i [sanskrt, prvo poglavlje](https://www.wisdomlib.org/hinduism/book/hayanaratna-by-balabhadra-sanskrit/d/doc1501012.html) te bilješku 17 u prijevodu Martina Ganstena. Ovo je pravilo za navedenu tradiciju. Dodatni natalni prikaz služi usporedbi.

U sljedećem primjeru godišnja karta ima središte sedme kuće na 24°23′29″ Raka i granicu sedme i osme kuće na 12°45′43″ Lava.

| Točka | Znak i stupanj | Rāśi | Bhāva |
|---|---|---:|---:|
| Jupiter | Lav 00°30′07″ | 8 | 7 |
| Mjesec | Lav 21°24′18″ | 8 | 8 |
| Venera | Vaga 00°27′43″ | 10 | 9 |

Jupiter i Mjesec su u istom znaku, s različitih strana granice kuća. Venera i dalje ima dostojanstvo vlastitog znaka Vage.

## Izračun i opseg izmjena

Postojeći lokalni Swiss Ephemeris izračunava središta kuća podjelom lukova između horizonta i meridijana na trećine. Nova struktura BhavaChalit računa granice na polovici usmjerenog luka između susjednih središta, uključujući prijelaz kroz 0° Ovna. Za usporedbu na granici koristi se brojčana tolerancija od 10⁻⁹ stupnjeva. Svaka mjesečna karta koristi vlastiti trenutak. Položaj Munthe prikazuje se u oba sustava za godišnji i mjesečni prikaz.

Prebacivanje prikaza ne mijenja izračune planeta, nakšatri, daša, aspekata, joga, sahama, snage planeta ni izbora vladara. Spremanje osoba i postavke potpisa ostaju kao u izvornom projektu.

Testovi u BhavaChalitTests.swift provjeravaju i primjer iznad s vremenom zaokruženim na minutu. Testovi u NativeCalculationTests.swift provjeravaju prijenos podataka do natalnog, godišnjeg i mjesečnog prikaza.
