# Sahama Analysis Engine: pravila snage i manifestacije

Izvor: Balabhadra, **Hāyanaratna**, u kritičkom izdanju i prijevodu
Martina Ganstena, Brill 2020., poglavlje **4.6, tiskane str. 395–417**.
PDF stranica je tiskana stranica +14. Bibliografski podaci i hash
pregledane knjige nalaze se u [provjeri klasičnih izvora](TAJIKA_KLASICNI_IZVORI.md).
Svi sažeci u nastavku odnose se na tradicionalne uvjete, bez tvrdnji o
stvarnoj vjerojatnosti događaja.

## Odvojene veličine

`SahamaStrengthAssessment` opisuje položaje, dostojanstva i snagu
vladara. `SahamaManifestationAssessment` odvojeno vraća tradicionalnu
podršku simbolici, kvalitetu rezultata, trag primijenjenih pravila,
konflikte i tehnički indeks. Snažna simbolika bolesti, siromaštva,
neprijateljstva i sličnoga ne prevodi se automatski u povoljan rezultat.
U aplikacijske rezultate nisu unesene dijagnoze ili predviđanja smrti.

Postojeći Panchavargiya i Harsha izračuni prikazuju se kao zasebni
brojčani podaci. Nisu korišteni izmišljeni pragovi za klasifikaciju
snage iz odjeljka 4.6. Odabir sahama ne mijenja efemeride ni ayanamshu.

## Opća pravila i logički uvjeti

| Skupina identifikatora | Izvor i operativni uvjet |
|---|---|
| `Samarasimha.LordStrength` | Str. 395, Samarasiṃha, Tājikaśāstra: vlastiti znak/egzaltacija/hudda/dekan/navamsha i aspekt lagne daju potvrdu snage. Balabhadrin slijed dekana iz 2.5, str. 191–193, dopunjuje svih pet dostojanstava. Str. 187 izričito isključuje snagu bez dostojanstva; izostanak aspekta lagne ograničava snagu i uz više dostojanstava. |
| `Romaka.SahamaStrength` | Str. 395: kontakt vlastitog vladara i benefika **ili** snažan vladar. |
| `Romaka.SahamaWeakness` | Ista rečenica izričito određuje slabost kao suprotno navedenim uvjetima snage. Negativna grana sada daje ograničenje i dijeli isti kriterij snage, bez dodatnog brojčanog glasa. |
| `Romaka.RuinousLord` | Str. 395, bilješka 45: nepovoljna kuća vladara znači **6, 8 ili 12**. |
| `Romaka.BeneficCancellation` | Isti odlomak: benefički kontakt sahame poništava opisanu nepovoljnost položaja vladara. Poništeno pravilo ostaje u tragu. |
| `Romaka.EighthAndMaleficIthasala` | Str. 395: konjunkcija vladara osme kuće **i** malefička Ithasala. Jedan uvjet sam za sebe nije zabrana manifestacije. |
| `Yadava.SupportAndVisibility` | Str. 397, Tājikayogasudhānidhi 11.32: kontakt vladara/prijatelja/benefika **i** heliakalno izišli vladar. |
| `Nilakantha.NatalGate` | Str. 397, Saṃjñātantra 3.30 i Balabhadrin komentar: natalni potencijal prethodi godišnjoj procjeni. Jedna slabost nije dokaz slabosti prema svim provjerenim kriterijima. |
| `Nilakantha.NatalHouseAnnualAffliction` | Str. 399, Saṃjñātantra 3.35–36: nepovoljna natalna kuća **i** godišnji malefički utjecaj. |
| `Nilakantha.BurntLord` | Isti odlomak: spaljenost vladara zaseban je uvjet. Nepoznata verificirana granica spaljenosti ne prevodi se u pozitivan ili negativan rezultat. |
| `Samarasimha.YearLordOccupation` | Str. 399, Tājikaśāstra: položaj vladara godine ili lagne na sahami. Ugrađena je konzervativna provjera egzaktne longitude; 1e−9° služi isključivo jednakosti računalnih brojeva. Nije uveden novi tradicionalni orbis. |
| `Nilakantha.HalfYearAdverseThenGood` i `...GoodThenAdverse` | Str. 397, Saṃjñātantra 3.33: malefička konjunkcija uz benefički aspekt, odnosno benefička konjunkcija uz malefički aspekt. Balabhadra dijeli godinu na dvije polovice od šest mjeseci. Konjunkcija i aspekt nisu međusobno zamijenjeni. |

Orb za kontakt pripada planetu; sahami nije dodijeljen vlastiti orbis.
Snaga aspekta i priroda njegova djelovanja zasebni su podaci.
Kretanje planeta prema fiksnoj točki ne proglašava se automatski
planetarnom Ithasalom. Složeno Romakino pravilo zato ostaje nepotpuno
ako nedostaje verificirana konfiguracija. API prima tu konfiguraciju
zasebnim argumentom, a ne izvodi je iz samog predznaka brzine.

Izostanak vidljivosti iz ulaznih podataka znači **nepoznato**, ne
spaljeno i ne heliakalno izišlo. Izostanak natalne karte daje nepotpunu
analizu, bez proglašavanja natalne sahame slabom.

## Posebna pravila

Zasebne sahame imaju zasebne identifikatore `Specific.<naziv>.*` i
konkretno mjesto u tekstu. Nije napravljen predložak koji proizvoljno
primjenjuje sva posebna pravila na cijeli katalog.

- **Str. 401:** Punya, Guru, Vidya i Yashas. Za Punya su odvojeni snaga,
  nepovoljna kuća i kasnije poništenje nepovoljnosti. Yashas ima složeni
  uvjet osme kuće vladara i malefičkog utjecaja.
- **Str. 403:** Mitra, Mahatmya, Asha, Samarthata, Bhratri i Gaurava.
  Asha posebno zahtijeva odsutnost šeste, osme i dvanaeste kuće.
- **Str. 405:** Rajya, uz podršku i sahami i njezinu vladaru. Predikati
  izvornih tvrdnji o smrti roditelja nisu pretvoreni u predviđanja.
- **Str. 407:** Jala, Karma i Roga/Māndya. Za Karma su odvojeni podrška
  snažnom vladaru bez malefičke konjunkcije i retrogradnost vladara.
  Za Roga su odvojeni malefički vladar pod malefičkim utjecajem i
  benefički vladar pod benefičkim utjecajem.
- **Str. 409:** Manmatha, Kshama, Shastra, Bandaka, Paradesa i Artha.
- **Str. 411:** Anyadara, Anyakarma, Vanij, Karyasiddhi i Prasuti.
- **Str. 413:** Shraddha, Preeti, Bala, Vyapara, Ripu, Jadya,
  Paniyapatana i Santapa. **Jadya** izričito razlikuje benefičku
  konjunkciju od kontakta vladara i malefika. **Ripu** uz malefičku
  konjunkciju ograničava simboliku neprijateljstva. Za **Santapa**
  kritička bilješka 77 potvrđuje neobično nepovoljne obje alternative;
  zato kvaliteta Santape daje nepovoljan zaključak u obje konfiguracije.
- **Str. 415:** Upaya, Daridra, Guruta, Jalapatha, Bandhana, Bharya,
  Gaja, Ashva, Ushtra, Chatushpada, Bhritya, Sanmati i Vyasana.
  **Bandhana**, Saṃjñātantra 3.51: vlastiti vladar ograničava simboliku
  zatočenja; malefički kontakt zasebno je podupire. **Daridra** uz
  malefički kontakt smanjuje simboliku siromaštva. Ova posebna pravila
  imaju prednost pred proturječnom općom podrškom.
- **Str. 417:** Pitrivya i Akhetaka.

Nisu izmišljena posebna pravila za tražene nazive za koje ih pregledani
odlomak ne daje. Uvjeti koji traže neodređenu heliakalnu vidljivost ili
nerazjašnjenu izravnu Ithasalu sahame ostaju odvojeni od ispunjenih
predikata.

## Klasifikacija, prioritet i tehnički indeks

Klasifikacija proizlazi iz logičkih pravila: potvrđeno natalno
ograničenje ili složena Romakina zabrana imaju prednost; nedostupni
natalni podaci ostaju nepotpuni; istodobni pozitivni i ograničavajući
uvjeti ostaju mješoviti. Izričita poništenja i posebna pravila nose
popis nadjačanih identifikatora. Popis ispunjenih pravila ne briše
izvorni trag uvjeta. Uz potpunu natalnu kartu svih pet dostojanstava i
obje Romakine grane daju završnu klasifikaciju. Slučaj bez aktivnog
pokazatelja odvojen je od stvarnog nedostatka natalnih podataka; ne
proglašava se automatski povoljnim. Kvaliteta razlikuje izravna pravila,
suprotne pokazatelje, simboliku i podršku/ograničenje. Bez prevage označava
izostanak aktivnog pokazatelja kvalitete, bez tvrdnje o neutralnom događaju.
Pojedinačni nepoznati ulazi ostaju u računskom tragu, bez pretvaranja u
neispunjen uvjet. Dnevni/noćni tripliciteti za izbor vladara godine ne
zamjenjuju Balabhadrine dekane u ovom postupku.

Indeks 0–100 dodatni je **tehnički pokazatelj ispunjenosti odabranih
kriterija**, a ne klasična formula ili statistička vjerojatnost.
`SahamaIndexConfiguration` čuva zasebne težine. Zadano svaki različiti
kriterij ima težinu 1; ponovljena pravila koja koriste istu značajku
dijele jedan doprinos. Neispunjen poznati pozitivni kriterij doprinosi
0, ispunjeni pozitivni kriterij 1, aktivno ograničenje 0. Nepoznate
alternative i međusobno suprotni doprinosi istog kriterija izostavljaju
se iz indeksa i ostaju vidljivi u tragu. Njegova vrijednost ne poništava
klasično ograničenje ili nepotpunost. Indeks se može isključiti bez
promjene tradicionalne klasifikacije.

## Provjere

`SahamaRulesTests` obuhvaća: aspekt lagne uz dostojanstvo; nepotpunu
natalnu analizu; zabranu zaključivanja iz jednog slabog uvjeta;
Romakinu vezu AND; poništenje benefičkim kontaktom; prvenstvo posebnog
pravila Bandhana; uklanjanje višestrukog doprinosa; razliku
konjunkcije i aspekta u dvije polovice godine; te razliku snažne
nepoželjne simbolike i povoljnog rezultata.

Dva odabrana tekstualna čitanja (Gamagama i Ushtra) daju determinističan
brojčani rezultat i uvjetnu procjenu kriterija. `strictManifestation` ih
isključuje iz užeg klasično potvrđenog podskupa; jedan izabrani izračun
ne dokazuje da tekst ima samo jedno moguće čitanje. Metapodaci izvora
ostaju uz rezultat, bez birača varijanti ili takvih oznaka u sučelju.
